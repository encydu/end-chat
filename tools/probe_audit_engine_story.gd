extends SceneTree
## Audit probe (Area A): story engine day sequence, single-trigger quests, save/resume, delays.
##
## Headless:
##   Godot --headless --path <worktree> --script res://tools/probe_audit_engine_story.gd
##
## Drives lucia_pilihan_sendiri through every day with the real StoryEngine and
## the same reactions main.gd wires (day_completed -> open_next_day, pump_quests
## after every engine change), then checks:
##   - days complete in authored order (no skip, no duplicate day, no double route);
##   - the single-trigger quest lucia_baru fires once (no quest_due double, no
##     re-arm after its day was opened, armed entry consumed by the day route);
##   - snapshot -> JSON -> restore round-trips the engine fields the game needs,
##     including pending_delays and armed_quests;
##   - engine.reset() drops pending_delays;
##   - SaveRepository write/read + GameSnapshot apply resumes to the same state;
##   - an expired pending_delay never blocks the thread after load;
##   - resuming at every day boundary (2..20) continues to the same history/flags.

const StoryRepositoryScript = preload("res://src/domain/story_repository.gd")
const StoryEngineScript = preload("res://src/domain/story_engine.gd")
const SaveRepositoryScript = preload("res://src/infrastructure/save_repository.gd")
const GameSnapshotScript = preload("res://src/infrastructure/game_snapshot.gd")
const SaveCompatibilityScript = preload("res://src/domain/save_compatibility.gd")

const STORY_ID := "lucia_pilihan_sendiri"
const THREAD := "mc_lucia"

const SNAPSHOT_FIELDS := ["thread_state", "histories", "unlocked_threads", "unlocked_media",
	"favorite_media", "viewed_media", "flags", "choices", "pending_choices", "pending_monologues",
	"pending_scenes", "live_progress", "vn_progress", "pending_payments", "pending_links",
	"pending_waits", "pending_inputs", "pending_delays", "variables", "clock", "thread_clocks",
	"day", "day_id", "reached_days", "armed_quests", "started_quests", "started_steps",
	"activity_order", "age_confirmed", "ending_seen_version", "player_first_name", "player_last_name"]

var _checks := 0
var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)

func _new_engine() -> StoryEngine:
	var repository = StoryRepositoryScript.new()
	repository.load_story(STORY_ID)
	var engine = StoryEngineScript.new(repository)
	Engine.set_meta("ec_story_engine", engine)
	return engine

func _run() -> void:
	await process_frame

	# ---------------------------------------------------------------- A. play 1 -> 20
	var trace := _play_all()
	var engine: StoryEngine = trace["engine"]
	var engine_repo: StoryRepository = engine.repository
	var days: Array = engine_repo.get_days()
	var expected_days: Array[String] = []
	for index in days.size():
		expected_days.append(str(days[index].get("id", "")))
	print("[A] days_completed=%s" % str(trace["days_completed"]))
	print("[A] day_started=%s" % str(trace["day_started"]))
	print("[A] quest_due=%s" % str(trace["quest_due"]))
	print("[A] visited_blocks=%d duplicate_blocks=%s" % [(trace["visited"] as Array).size(), str(trace["duplicate_blocks"])])
	print("[A] steps=%d stalled=%s" % [trace["steps"], trace["stalled"]])

	_check(trace["days_completed"] == expected_days, "days complete in authored order (got %s)" % str(trace["days_completed"]))
	_check(trace["day_started"] == expected_days.slice(1), "day_started fires once per next day in order (got %s)" % str(trace["day_started"]))
	_check((trace["duplicate_blocks"] as Array).is_empty(), "no block visited twice: %s" % str(trace["duplicate_blocks"]))
	_check((trace["quest_due"] as Array).is_empty(), "no quest_due fires during lucia_baru: %s" % str(trace["quest_due"]))
	_check(trace["stalled"] == "", "story never stalls (stalled at %s)" % trace["stalled"])

	var missing_flags: Array[String] = []
	for day_number in range(1, 21):
		var flag := "lucia_baru_%02d_done" % day_number
		if day_number == 12: flag = "lucia_ch1_selesai"
		elif day_number == 20: flag = "lucia_ch2_selesai"
		if not bool(engine.flags.get(flag, false)):
			missing_flags.append(flag)
	_check(missing_flags.is_empty(), "all day completion flags set: missing %s" % str(missing_flags))
	_check(engine.started_steps.has("lucia_baru_12"), "quest step lucia_baru_12 started")
	_check(not engine.armed_quests.has("lucia_baru"), "armed lucia_baru consumed once day 12 opened: %s" % str(engine.armed_quests))
	_check(engine.day == days.size() and engine.day_id == expected_days[days.size() - 1], "ends on last day (%d, %s)" % [engine.day, engine.day_id])
	_check(engine.is_story_exhausted(), "story exhausted after the last day")
	var id_counts := {}
	for item in engine.get_history(THREAD):
		var sid := str((item as Dictionary).get("id", ""))
		if not sid.is_empty(): id_counts[sid] = int(id_counts.get(sid, 0)) + 1
	var replayed: Array[String] = []
	for sid in id_counts:
		if int(id_counts[sid]) > 1: replayed.append("%s x%d" % [str(sid), int(id_counts[sid])])
	_check(replayed.is_empty(), "no history step replayed twice: %s" % str(replayed))

	# ------------------------------------------------- B. single-trigger around day 11 -> 12
	_test_single_trigger()

	# ------------------------------------------------- C. snapshot / restore / delay / save
	_test_snapshot_roundtrip()
	_test_delay_lifecycle()
	_test_save_repository_roundtrip()

	# ------------------------------------------------- D. resume at each day boundary
	_test_resume_at_boundaries(trace["history_ids"], trace["final_flags"])

	# ------------------------------------------------- E. variant message text on reload
	_test_variant_texts(engine)

	print("[probe] checks=%d failures=%d" % [_checks, _failures.size()])
	for message in _failures:
		print("  FAIL: %s" % message)
	var code := 1 if not _failures.is_empty() else 0
	# Release the engine before quitting: a live Engine meta at script teardown
	# crashes the headless process after quit().
	Engine.remove_meta("ec_story_engine")
	engine = null
	trace.clear()
	await process_frame
	await process_frame
	quit(code)

# ---------------------------------------------------------------- driving

func _drive(engine: StoryEngine, days_completed: Array, day_started: Array, quest_due: Array,
		visited: Array, duplicates: Array, stop_day: int = 0) -> Dictionary:
	var steps := 0
	var stalled := ""
	var previous_block := ""
	var auto_open := func(day_id: String) -> void:
		days_completed.append(day_id)
		SaveCompatibilityScript.open_next_day(engine)
	engine.day_completed.connect(auto_open)
	engine.day_started.connect(func(day_id: String, _number: int) -> void:
		day_started.append(day_id))
	engine.quest_due.connect(func(quest_id: String, _thread_id: String) -> void:
		quest_due.append(quest_id))
	var total_days: int = engine.repository.get_days().size()
	while steps < 80000:
		steps += 1
		var block := engine.thread_block(THREAD)
		if block != previous_block:
			previous_block = block
			if not block.is_empty():
				if visited.has(block): duplicates.append(block)
				else: visited.append(block)
		if stop_day > 0 and engine.day >= stop_day and engine.thread_block(THREAD) == str(engine.repository.day_start(engine.day_id).get("block", ""))\
		and int((engine.thread_state.get(THREAD, {}) as Dictionary).get("cursor", 0)) == 0:
			break
		if not engine.get_pending_choice(THREAD).is_empty():
			engine.choose(THREAD, 0)
			engine.pump_quests()
			continue
		if not engine.get_pending_monologue(THREAD).is_empty():
			engine.acknowledge_monologue(THREAD)
			engine.pump_quests()
			continue
		var scene: Dictionary = engine.get_pending_scene(THREAD)
		if not scene.is_empty():
			if str(scene.get("kind", "")) == "vn_scene":
				engine.finish_vn(THREAD)
			engine.acknowledge_scene(THREAD)
			engine.pump_quests()
			continue
		if not engine.get_pending_payment(THREAD).is_empty():
			engine.settle_payment(THREAD, true)
			engine.pump_quests()
			continue
		if not engine.get_pending_link(THREAD).is_empty():
			engine.acknowledge_link(THREAD)
			engine.pump_quests()
			continue
		if not engine.get_pending_input(THREAD).is_empty():
			engine.answer_input(THREAD, "audit")
			engine.pump_quests()
			continue
		if not engine.get_pending_wait(THREAD).is_empty():
			engine.raise_flag(str(engine.get_pending_wait(THREAD).get("flag", "")), true)
			engine.pump_quests()
			continue
		if engine.is_pausing(THREAD):
			engine.pending_delays[THREAD] = Time.get_unix_time_from_system() - 1.0
			continue
		if engine.can_advance(THREAD):
			engine.advance(THREAD)
			engine.pump_quests()
			continue
		if engine.day >= total_days and SaveCompatibilityScript.is_day_finished(engine, engine.day_id):
			break
		if SaveCompatibilityScript.open_next_day(engine).is_empty():
			stalled = engine.day_id
			break
	engine.day_completed.disconnect(auto_open)
	return {"steps": steps, "stalled": stalled}

func _history_ids(engine: StoryEngine) -> Array:
	var out: Array = []
	for item in engine.get_history(THREAD):
		var sid := str((item as Dictionary).get("id", ""))
		if not sid.is_empty(): out.append(sid)
	return out

func _flag_map(flags: Dictionary) -> Dictionary:
	var out := {}
	for key in flags:
		out[str(key)] = bool(flags[key])
	return out

func _play_all() -> Dictionary:
	var engine := _new_engine()
	var days_completed: Array = []
	var day_started: Array = []
	var quest_due: Array = []
	var visited: Array = []
	var duplicates: Array = []
	var driven := _drive(engine, days_completed, day_started, quest_due, visited, duplicates)
	return {
		"engine": engine,
		"days_completed": days_completed,
		"day_started": day_started,
		"quest_due": quest_due,
		"visited": visited,
		"duplicate_blocks": duplicates,
		"steps": driven["steps"],
		"stalled": driven["stalled"],
		"history_ids": _history_ids(engine),
		"final_flags": _flag_map(engine.flags),
	}

# Play up to the point day 11 arms lucia_baru, then check it rings once only.
func _test_single_trigger() -> void:
	var engine := _new_engine()
	var days_completed: Array = []
	var day_started: Array = []
	var quest_due: Array = []
	var visited: Array = []
	var duplicates: Array = []
	var steps := 0
	# Lambdas capture locals by value, so the changed-signal hook records into this shared dict.
	var armed := {"seen": false, "day": 0, "time": "", "step": "", "pumped": false}
	var day12_route_count := 0
	var armed_after_day12 := {}
	var previous_block := ""
	var day12_arrivals: Array[int] = []
	engine.day_completed.connect(func(day_id: String) -> void:
		days_completed.append(day_id)
		SaveCompatibilityScript.open_next_day(engine))
	engine.day_started.connect(func(day_id: String, _number: int) -> void:
		day_started.append(day_id))
	engine.quest_due.connect(func(quest_id: String, _thread_id: String) -> void:
		quest_due.append(quest_id))
	# advance() emits changed right after appending day_end, before day_completed,
	# so this is the exact moment the day-11 arm_quest effect is still live.
	engine.changed.connect(func() -> void:
		if engine.day != 11 or bool(armed["pumped"]): return
		if not engine.armed_quests.has("lucia_baru"): return
		armed["seen"] = true
		var entry: Dictionary = engine.armed_quests["lucia_baru"]
		armed["day"] = int(entry.get("day", 0))
		armed["time"] = str(entry.get("time", ""))
		armed["step"] = str(entry.get("step", ""))
		# main.gd pumps quests on every changed signal; on day 11 the day-12
		# appointment must not ring yet.
		armed["pumped"] = engine.pump_quests())
	while steps < 40000:
		steps += 1
		if engine.day >= 13:
			break
		var block := engine.thread_block(THREAD)
		if block != previous_block:
			previous_block = block
			if block == "D12_KARDUS":
				day12_route_count += 1
				day12_arrivals.append(engine.day)
				if day12_route_count == 1:
					armed_after_day12 = engine.armed_quests.duplicate(true)
		if not engine.get_pending_choice(THREAD).is_empty():
			engine.choose(THREAD, 0)
			engine.pump_quests()
			continue
		if not engine.get_pending_monologue(THREAD).is_empty():
			engine.acknowledge_monologue(THREAD)
			engine.pump_quests()
			continue
		var scene: Dictionary = engine.get_pending_scene(THREAD)
		if not scene.is_empty():
			if str(scene.get("kind", "")) == "vn_scene":
				engine.finish_vn(THREAD)
			engine.acknowledge_scene(THREAD)
			engine.pump_quests()
			continue
		if engine.is_pausing(THREAD):
			engine.pending_delays[THREAD] = Time.get_unix_time_from_system() - 1.0
			continue
		if engine.can_advance(THREAD):
			engine.advance(THREAD)
			engine.pump_quests()
			continue
		if SaveCompatibilityScript.open_next_day(engine).is_empty():
			break
	_check(bool(armed["seen"]), "day 11 arm_quest effect arms lucia_baru")
	_check(str(armed["step"]) == "lucia_baru_12", "lucia_baru is armed for its day-12 step (got %s)" % str(armed["step"]))
	_check(int(armed["day"]) == 12 and str(armed["time"]) == "19:12", "lucia_baru is armed for day 12 at 19:12 (got day %d at %s)" % [int(armed["day"]), str(armed["time"])])
	_check(not bool(armed["pumped"]), "pump_quests on day 11 does not ring the day-12 appointment")
	_check(day12_route_count == 1, "D12_KARDUS routed exactly once (got %d)" % day12_route_count)
	_check(day12_arrivals == [12], "D12_KARDUS entered on day 12 only (got %s)" % str(day12_arrivals))
	_check(not engine.started_steps.has("lucia_baru_13") or engine.day >= 12, "quest step lucia_baru_13 not started before day 12 ends")
	_check(not quest_due.has("lucia_baru"), "lucia_baru never fires through quest_due (day route owns it): %s" % str(quest_due))
	_check(armed_after_day12.is_empty(), "armed lucia_baru cleared once day 12 opened: %s" % str(armed_after_day12))
	_check(engine.day == 13, "probe stopped at day 13 (day %d)" % engine.day)

# ---------------------------------------------------------------- C helpers

func _test_snapshot_roundtrip() -> void:
	var engine := _play_to_day_start(3)
	# Put one live delay and one armed quest into the snapshot on purpose.
	engine.pending_delays[THREAD] = Time.get_unix_time_from_system() + 120.0
	engine.armed_quests["probe_quest"] = {"step": "probe_step", "thread": THREAD, "block": "P_LOBI", "time": "23:59", "day": engine.day + 1}
	var before: Dictionary = engine.snapshot()
	var restored := _new_engine()
	var parsed = JSON.parse_string(JSON.stringify(before))
	_check(parsed is Dictionary, "snapshot serialises to JSON")
	var accepted: bool = restored.restore(parsed)
	_check(accepted, "restore accepts the JSON-round-tripped snapshot")
	_check(restored.pending_delays.has(THREAD), "pending_delays survives snapshot -> JSON -> restore")
	_check(restored.armed_quests.has("probe_quest"), "armed_quests survives snapshot -> JSON -> restore")
	var mismatches := _diff_fields(before, restored.snapshot())
	_check(mismatches.is_empty(), "snapshot -> JSON -> restore keeps every field (mismatched: %s)" % str(mismatches))
	_check(restored.day == engine.day and restored.day_id == engine.day_id, "day/day_id survives restore")

	# reset() must clear pending_delays (engine reuse between days/slots).
	restored.reset()
	_check(restored.pending_delays.is_empty(), "reset() clears pending_delays")
	_check(restored.armed_quests.is_empty(), "reset() clears armed_quests")

func _test_delay_lifecycle() -> void:
	var engine := _new_engine()
	var paused_at := ""
	var steps := 0
	while steps < 20000:
		steps += 1
		if not engine.get_pending_choice(THREAD).is_empty():
			engine.choose(THREAD, 0)
			continue
		if not engine.get_pending_monologue(THREAD).is_empty():
			engine.acknowledge_monologue(THREAD)
			continue
		var scene: Dictionary = engine.get_pending_scene(THREAD)
		if not scene.is_empty():
			if str(scene.get("kind", "")) == "vn_scene":
				engine.finish_vn(THREAD)
			engine.acknowledge_scene(THREAD)
			continue
		if engine.is_pausing(THREAD):
			paused_at = engine.thread_block(THREAD)
			break
		if engine.can_advance(THREAD):
			engine.advance(THREAD)
			continue
		if SaveCompatibilityScript.open_next_day(engine).is_empty():
			break
	_check(not paused_at.is_empty(), "a delay step pauses the thread (found at %s)" % paused_at)
	if paused_at.is_empty():
		return
	var cursor_before := int((engine.thread_state.get(THREAD, {}) as Dictionary).get("cursor", 0))
	var snapshot: Dictionary = engine.snapshot()
	var parsed = JSON.parse_string(JSON.stringify(snapshot))
	var restored := _new_engine()
	restored.restore(parsed)
	_check(restored.is_pausing(THREAD), "restored engine still pauses while the delay is in the future")
	_check(restored.pending_delays.has(THREAD), "restored engine keeps the pending delay")
	# Expire the delay on the restored engine and keep playing: it must continue
	# past the delay step (never re-run the delayed step).
	restored.pending_delays[THREAD] = Time.get_unix_time_from_system() - 1.0
	_check(not restored.is_pausing(THREAD), "expired delay no longer pauses")
	_check(int((restored.thread_state.get(THREAD, {}) as Dictionary).get("cursor", 0)) == cursor_before, "cursor stays past the delay step")
	var before_count: int = restored.get_history(THREAD).size()
	restored.advance(THREAD)
	_check(restored.get_history(THREAD).size() > before_count, "thread continues after an expired delay")

	# Save written with an already-expired delay: restore() drops it, thread must not stall.
	var expired := snapshot.duplicate(true)
	expired["pending_delays"] = {THREAD: Time.get_unix_time_from_system() - 5.0}
	var restored_expired := _new_engine()
	restored_expired.restore(JSON.parse_string(JSON.stringify(expired)))
	_check(not restored_expired.is_pausing(THREAD), "expired pending_delay in the save does not pause after load")
	_check(restored_expired.can_advance(THREAD), "thread can advance after loading an expired delay")

func _test_save_repository_roundtrip() -> void:
	var saves = SaveRepositoryScript.new("user://audit_probe_saves_%d" % OS.get_process_id(), "user://audit_probe_legacy_%d.json" % OS.get_process_id())
	saves.clear_all()
	var engine := _play_to_day_start(4)
	engine.pending_delays[THREAD] = Time.get_unix_time_from_system() + 90.0
	var sections: Dictionary = GameSnapshotScript.collect(engine, null, null, null)
	var written: bool = saves.write(SaveRepositoryScript.AUTO_SLOT, sections, 12.5, "probe", engine.repository)
	_check(written, "SaveRepository writes the AUTO slot")
	var payload: Dictionary = saves.read(SaveRepositoryScript.AUTO_SLOT)
	_check(not payload.is_empty(), "SaveRepository reads the AUTO slot back")
	var restored := _new_engine()
	var applied: bool = GameSnapshotScript.apply(payload.get("sections", {}), restored, null, null, null, false)
	_check(applied, "GameSnapshot.apply accepts the written save")
	_check(restored.pending_delays.has(THREAD), "pending_delays survives the save file round-trip")
	var mismatches := _diff_fields(engine.snapshot(), restored.snapshot())
	_check(mismatches.is_empty(), "save -> read -> apply keeps the engine state (mismatched: %s)" % str(mismatches))
	saves.clear_all()

func _play_to_day_start(day_number: int) -> StoryEngine:
	var engine := _new_engine()
	var days_completed: Array = []
	var day_started: Array = []
	var quest_due: Array = []
	var visited: Array = []
	var duplicates: Array = []
	_drive(engine, days_completed, day_started, quest_due, visited, duplicates, day_number)
	return engine

func _diff_fields(before: Dictionary, after: Dictionary) -> Array[String]:
	var mismatches: Array[String] = []
	for field in SNAPSHOT_FIELDS:
		if _norm(before.get(field)) != _norm(after.get(field)):
			mismatches.append(field)
	return mismatches

func _norm(value: Variant) -> Variant:
	# JSON turns every number into a float; normalise numbers so the comparison
	# only flags real differences.
	if value is int or value is float:
		return float(value)
	if value is Array:
		var out: Array = []
		for item in value:
			out.append(_norm(item))
		return out
	if value is Dictionary:
		var out: Dictionary = {}
		for key in value:
			out[str(key)] = _norm(value[key])
		return out
	return value

# ---------------------------------------------------------------- E. variant texts

# History keeps the resolved variant text the player saw. Reload must not swap it
# back to the authored base body, and must not switch to the other variant when a
# flag flips after the message was logged.
func _test_variant_texts(engine: StoryEngine) -> void:
	var variants := {}
	for block_id in engine.repository.flow.get("blocks", {}):
		for step_v in engine.repository.get_block(str(block_id)):
			if not (step_v is Dictionary) or not (step_v as Dictionary).has("variant"):
				continue
			var step: Dictionary = step_v
			var variant: Variant = step.get("variant")
			if not (variant is Dictionary):
				continue
			var base_text := _variant_texts(step)
			var variant_text := _variant_texts(variant as Dictionary)
			variants[str(step.get("id", ""))] = {
				"flag": str((variant as Dictionary).get("flag", "")),
				"base": base_text,
				"variant": variant_text,
			}

	var shown_variant: Array = []
	var shown_base: Array = []
	for item_v in engine.get_history(THREAD):
		if not (item_v is Dictionary):
			continue
		var item: Dictionary = item_v
		var sid := str(item.get("id", ""))
		if not variants.has(sid):
			continue
		var info: Dictionary = variants[sid]
		var body := str(item.get("body", ""))
		if body == str((info["variant"] as Dictionary).get("body", "")) and body != str((info["base"] as Dictionary).get("body", "")):
			shown_variant.append({"item": item, "info": info, "sid": sid})
		elif body == str((info["base"] as Dictionary).get("body", "")) and body != str((info["variant"] as Dictionary).get("body", "")):
			shown_base.append({"item": item, "info": info, "sid": sid})
	print("[E] variant_items_shown_as_variant=%d shown_as_base=%d of %d variant steps in content" % [shown_variant.size(), shown_base.size(), variants.size()])
	_check(not shown_variant.is_empty(), "the playthrough displays at least one variant message")

	var saved_flags := engine.flags.duplicate(true)
	# 1. Variant shown while the flag is on: turning the flag off must not revert it.
	var reverted: Array[String] = []
	for entry in shown_variant:
		var info: Dictionary = entry["info"]
		var item: Dictionary = entry["item"]
		var flag := str(info["flag"])
		engine.flags[flag] = false
		SaveCompatibilityScript.refresh_history_texts(engine)
		if str(item.get("body", "")) != str((info["variant"] as Dictionary).get("body", "")):
			reverted.append(str(entry["sid"]))
		engine.flags[flag] = true
	_check(reverted.is_empty(), "variant message keeps its shown text when the flag turns off: %s" % str(reverted))

	# 2. Base shown while the flag is off: turning the flag on must not rewrite it.
	var rewritten: Array[String] = []
	for entry in shown_base:
		var info: Dictionary = entry["info"]
		var item: Dictionary = entry["item"]
		var flag := str(info["flag"])
		engine.flags[flag] = true
		SaveCompatibilityScript.refresh_history_texts(engine)
		if str(item.get("body", "")) != str((info["base"] as Dictionary).get("body", "")):
			rewritten.append(str(entry["sid"]))
		engine.flags[flag] = false
	_check(rewritten.is_empty(), "base message keeps its shown text when the flag turns on: %s" % str(rewritten))

	# 3. Steady state: with flags unchanged a reload refresh changes nothing.
	engine.flags = saved_flags.duplicate(true)
	var before := _copy_history_bodies(engine)
	var changed: int = SaveCompatibilityScript.refresh_history_texts(engine)
	_check(changed == 0, "refresh_history_texts is a no-op on a freshly loaded save (changed=%d)" % changed)
	_check(_copy_history_bodies(engine) == before, "refresh_history_texts leaves shown texts untouched")

func _variant_texts(source: Dictionary) -> Dictionary:
	var out := {}
	for key in source:
		var name := str(key)
		if name == "body" or name.begins_with("body_"):
			out[name] = str(source[key])
	return out

func _copy_history_bodies(engine: StoryEngine) -> Array:
	var out: Array = []
	for item_v in engine.get_history(THREAD):
		if item_v is Dictionary:
			out.append(str((item_v as Dictionary).get("body", "")))
	return out

# ---------------------------------------------------------------- D. resume

func _test_resume_at_boundaries(full_history: Array, final_flags: Dictionary) -> void:
	for boundary in range(2, 21):
		var engine := _play_to_day_start(boundary)
		var snapshot: Dictionary = engine.snapshot()
		var parsed = JSON.parse_string(JSON.stringify(snapshot))
		var resumed := _new_engine()
		resumed.restore(parsed)
		var report: Dictionary = SaveCompatibilityScript.reconcile(resumed, "", true)
		_check(str(report.get("new_day", "")) == "", "resume at day %d does not silently open another day" % boundary)
		var mismatches := _diff_fields(engine.snapshot(), resumed.snapshot())
		_check(mismatches.is_empty(), "resume at day %d keeps the state after reconcile (mismatched: %s)" % [boundary, str(mismatches)])
		var tail := _finish_from(resumed)
		_check(tail["history_ids"] == full_history, "resume at day %d produces the same history ids (%d vs %d)" % [boundary, (tail["history_ids"] as Array).size(), full_history.size()])
		_check(tail["flags"] == final_flags, "resume at day %d ends with the same flags" % boundary)
		_check(tail["stalled"] == "", "resume at day %d does not stall (%s)" % [boundary, tail["stalled"]])

func _finish_from(engine: StoryEngine) -> Dictionary:
	var days_completed: Array = []
	var day_started: Array = []
	var quest_due: Array = []
	var visited: Array = []
	var duplicates: Array = []
	var driven := _drive(engine, days_completed, day_started, quest_due, visited, duplicates)
	return {"history_ids": _history_ids(engine), "flags": _flag_map(engine.flags), "stalled": driven["stalled"]}
