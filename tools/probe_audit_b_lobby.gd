extends SceneTree
## Audit B probe: Lobby narrative flow smoke (headless, isolated user data).
##
## Run with Godot 4.7.2 and a temporary APPDATA / user data directory:
##   godot --headless --path <worktree> --script tools/probe_audit_b_lobby.gd
##
## Mirrors the LobbyNarrative contract without booting main.tscn (the known-hang
## tools/test_lobby_narrative.gd is intentionally not run):
##   fresh day-one restore, offer idempotence, choice/link flow, deferred path,
##   link validation, snapshot restore, legacy restore fallback, first-day
##   history fallback, and shift payment narration once.

const LobbyScript = preload("res://src/services/lobby_narrative.gd")
const RepositoryScript = preload("res://src/domain/story_repository.gd")
const EngineScript = preload("res://src/domain/story_engine.gd")
const PackageScript = preload("res://src/domain/package_shift_state.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")

const THREAD:= "mc_lobby_guard"
const LINK:= "package://shift/orientation_lobby"
const STORY:= "lucia_pilihan_sendiri"

var _checks:= 0
var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	UiPreferences.set_language_id("id")
	print("AUDIT_B_LOBBY user_dir=%s" % ProjectSettings.globalize_path("user://"))
	PackageScript.reset()

	# --- fresh day-one save stays on its original story -------------------
	var engine: Variant = _new_engine()
	_check_contract(engine)
	_check(not engine.unlocked_threads.has(THREAD), "fresh day-one engine has no guard thread")
	_check(not LobbyScript.reconcile_after_restore(engine), "fresh day-one save does not get an offer on restore")
	_check(LobbyScript.on_day_completed(engine, engine.repository.first_day_id()), "day-one completion offers the job")
	_check(not LobbyScript.on_day_completed(engine, engine.repository.first_day_id()), "day-one offer is not repeated")
	_check(not LobbyScript.offer_once(engine), "offer_once is idempotent after the offer")
	_check(engine.unlocked_threads.has(THREAD), "guard thread unlocked by the offer")
	_advance_to_choice(engine, THREAD)
	_check(not engine.get_pending_choice(THREAD).is_empty(), "offer shows a real choice")
	_check(engine.get_history(THREAD).size() == 1, "only the invitation arrives before the answer")
	_check(str(engine.get_history(THREAD)[0].get("sender", "")) == "lobby_guard", "invitation sender is the guard")
	_check(engine.get_profile_name("lobby_guard") != engine.get_profile_name("mc_lucia"), "guard is not rendered as the main heroine")

	# accept -> blocking shift link
	engine.choose(THREAD, 0)
	_advance_to_link(engine, THREAD)
	_check(str(engine.get_pending_link(THREAD).get("url", "")) == LINK, "accept produces the orientation_lobby link")
	_check(bool(engine.flags.get(LobbyScript.FLAG_ACCEPTED, false)), "accept is persisted in flags")
	for bad_url in ["package://shift/", "package://shift/other/extra", "https://package/shift/orientation_lobby", "package://shift/not_a_shift", "package://shift/unusual_manifest"]:
		_check(int(LobbyScript.start_from_link(engine, bad_url)) == int(LobbyScript.Action.UNAVAILABLE), "rejects unsafe/locked link: " + bad_url)
	_check(not PackageScript.has_active_shift("mc_main"), "rejected links leave package state untouched")
	_check(int(LobbyScript.start_from_link(engine, LINK)) == int(LobbyScript.Action.START), "valid link starts the first shift")
	_check(PackageScript.active_shift_id("mc_main") == "orientation_lobby", "active shift belongs to the device")
	_check(bool(engine.flags.get(LobbyScript.FLAG_WORK_STARTED, false)), "work start flag set")
	_check(int(LobbyScript.start_from_link(engine, LINK)) == int(LobbyScript.Action.RESUME), "reopening an active shift resumes")
	_check(int(LobbyScript.start_from_link(engine, "package://shift/busy_evening")) == int(LobbyScript.Action.UNAVAILABLE), "sibling link cannot swap active shift")
	engine.acknowledge_link(engine.thread_waiting_for_link(LINK))
	_check(engine.get_pending_link(THREAD).is_empty(), "link acknowledgement empties the pending link")

	# --- snapshot restore --------------------------------------------------
	var saved: Dictionary = engine.snapshot()
	var restored: Variant = _new_engine()
	_check(restored.restore(saved), "snapshot restores into a fresh engine")
	_check(not LobbyScript.offer_once(restored), "restored save does not resend the invitation")
	_check(bool(restored.flags.get(LobbyScript.FLAG_WORK_STARTED, false)), "work start flag survives the snapshot")
	_check(restored.get_history(THREAD).size() == engine.get_history(THREAD).size(), "guard history survives the snapshot")

	# --- payment narration once -------------------------------------------
	var summary: Dictionary = _complete_shift("orientation_lobby")
	_check(int(summary.get("accuracy", 0)) == 100, "perfect shift completes with accuracy 100 (got %s)" % str(summary.get("accuracy", 0)))
	_check(str(summary.get("shift_id", "")) == "orientation_lobby", "summary reports shift_id orientation_lobby")
	_check(LobbyScript.on_shift_paid(restored, summary, 10.0), "first valid payment generates narration")
	_check(bool(restored.flags.get("lobby_paid_orientation_lobby", false)), "paid marker persisted")
	_check(str(restored.flags.get(LobbyScript.FLAG_ACTIVE_SHIFT, "x")) == LobbyScript.NO_SHIFT, "active shift flag cleared after payment")
	_check(not LobbyScript.on_shift_paid(restored, summary, 10.0), "repeat payment narration is refused")
	_check(not LobbyScript.on_shift_paid(restored, summary, 0.0), "zero-bonus payment generates no narration")

	# --- deferred path -----------------------------------------------------
	PackageScript.reset()
	var deferred: Variant = _new_engine()
	_check(LobbyScript.offer_once(deferred), "deferred scenario receives the invitation")
	_advance_to_choice(deferred, THREAD)
	deferred.choose(THREAD, 1)
	_advance_to_end(deferred, THREAD)
	LobbyScript.observe_progress(deferred)
	_check(bool(deferred.flags.get(LobbyScript.FLAG_DEFERRED, false)), "Lain kali is persisted as deferred")
	_check(deferred.get_pending_link(THREAD).is_empty(), "deferral produces no job link")
	_check(int(LobbyScript.start_from_link(deferred, LINK)) == int(LobbyScript.Action.START), "manual later start is accepted")
	LobbyScript.observe_progress(deferred)
	_check(bool(deferred.flags.get(LobbyScript.FLAG_ACCEPTED, false)) and not bool(deferred.flags.get(LobbyScript.FLAG_DEFERRED, false)), "real acceptance supersedes deferral")
	_check(bool(deferred.flags.get(LobbyScript.FLAG_WORK_STARTED, false)), "manual acceptance records work start")

	# --- legacy post-day-one restore fallback ------------------------------
	PackageScript.reset()
	var legacy: Variant = _new_engine()
	var record: Dictionary = legacy.snapshot()
	record.day = 4
	var migrated: Variant = _new_engine()
	_check(migrated.restore(record), "legacy day-4 save restores")
	_check(not migrated.flags.has(LobbyScript.FLAG_SEEN), "legacy fixture has no offer flag")
	_check(LobbyScript.reconcile_after_restore(migrated), "legacy post-day-one save gets the fallback offer")
	_check(not LobbyScript.reconcile_after_restore(migrated), "legacy reconciliation does not duplicate")

	# --- first-day history fallback ----------------------------------------
	PackageScript.reset()
	_check(_check_first_day_history_fallback(), "first-day day_end history supplies the legacy invitation once")

	print("AUDIT_B_LOBBY checks=%d failures=%d" % [_checks, _failures.size()])
	if not _failures.is_empty():
		for failure in _failures:
			print("AUDIT_B_LOBBY FAIL: " + failure)
		print("Lobby audit probe: FAIL (%d failures/%d checks)" % [_failures.size(), _checks])
	else:
		print("Lobby audit probe: PASS (%d checks)" % _checks)
	PackageScript.reset()
	quit(0 if _failures.is_empty() else 1)

func _new_engine() -> Variant:
	var repository = RepositoryScript.new()
	_check(repository.load_story(STORY), "repository loads %s" % STORY)
	LobbyScript.install(repository)
	return EngineScript.new(repository)

func _check_contract(engine: Variant) -> void:
	var repository: Variant = engine.repository
	var original: Dictionary = repository.flow.blocks.duplicate(true)
	var count_before: int = repository.threads.size()
	LobbyScript.install(repository)
	LobbyScript.install(repository)
	var preserved:= true
	for block_id in original:
		if repository.flow.blocks.get(block_id, []) != original[block_id]:
			preserved = false
	_check(preserved, "install preserves pre-existing blocks")
	_check(repository.threads.size() == count_before, "a second install adds no duplicate thread")
	var guard_threads:= 0
	for thread in repository.threads:
		if str(thread.get("id", "")) == THREAD:
			guard_threads += 1
	_check(guard_threads == 1, "guard thread installed exactly once")
	for id in ["LOBBY_JOB_OFFER", "LOBBY_ACCEPT", "LOBBY_LATER", "LOBBY_PAID_PERFECT", "LOBBY_PAID_REVIEW"]:
		_check(not repository.get_block(id).is_empty(), "installed narrative block: " + id)

func _complete_shift(shift_id: String) -> Dictionary:
	var device:= "mc_main"
	if PackageScript.active_shift_id(device).is_empty():
		if not PackageScript.start_shift(device, shift_id):
			return {}
	for _step in range(32):
		if not PackageScript.has_active_shift(device):
			break
		var view: Dictionary = PackageScript.current_view(device)
		if bool(view.get("resolved", false)):
			if int(view.index) >= int(view.count) - 1:
				break
			PackageScript.advance_case(device)
			continue
		var full: Dictionary = PackageScript.find_package(str((view.get("package", {}) as Dictionary).get("id", "")))
		var expected: Dictionary = full.get("expected", {})
		var result: Dictionary = PackageScript.resolve_case(device, str(expected.get("room", "")), str(expected.get("verdict", "")))
		if result.is_empty():
			return {}
		if int(view.index) >= int(view.count) - 1:
			break
		PackageScript.advance_case(device)
	return PackageScript.complete_shift(device)

func _check_first_day_history_fallback() -> bool:
	var legacy: Variant = _new_engine()
	var record: Dictionary = legacy.snapshot()
	record["day"] = 1
	var histories: Dictionary = record.get("histories", {})
	histories["mc_lucia"] = [{"kind": "day_end", "id": "probe_day_end"}]
	record["histories"] = histories
	var unlocked: Array = record.get("unlocked_threads", [])
	if not unlocked.has("mc_lucia"):
		unlocked.append("mc_lucia")
	record["unlocked_threads"] = unlocked
	var restored: Variant = _new_engine()
	_check(restored.restore(record), "first-day legacy save restores")
	_check(restored.day == 1, "restored legacy day is still 1")
	_check(restored.get_history("mc_lucia").size() == 1 and str(restored.get_history("mc_lucia")[0].get("kind", "")) == "day_end", "restored fixture keeps its day_end history")
	var first:= bool(LobbyScript.reconcile_after_restore(restored))
	var second:= bool(LobbyScript.reconcile_after_restore(restored))
	_check(first, "day_end history supplies the missing legacy invitation")
	_check(not second, "history-based migration offers only once")
	return first and not second

func _advance_to_choice(engine: Variant, thread: String) -> void:
	for _step in range(24):
		if not engine.get_pending_choice(thread).is_empty():
			return
		engine.advance(thread)

func _advance_to_link(engine: Variant, thread: String) -> void:
	for _step in range(24):
		if not engine.get_pending_link(thread).is_empty():
			return
		engine.advance(thread)

func _advance_to_end(engine: Variant, thread: String) -> void:
	for _step in range(24):
		if not engine.get_pending_choice(thread).is_empty() or not engine.get_pending_link(thread).is_empty():
			return
		var previous: Dictionary = engine.thread_state.get(thread, {}).duplicate(true)
		engine.advance(thread)
		if engine.thread_state.get(thread, {}) == previous:
			return

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if condition:
		print("AUDIT_B_LOBBY ok   %s" % label)
	else:
		_failures.append(label)
		print("AUDIT_B_LOBBY FAIL %s" % label)
