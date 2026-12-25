class_name SaveCompatibility

const JournalScript = preload("res://src/services/game_journal.gd")

static func reconcile(engine: StoryEngine, saved_version: String = "", repair_blocks:= true) -> Dictionary:
	var report:= {
		"added_threads": [],
		"repaired_threads": [],
		"dropped_days": [],
		"new_day": "",
		"from_version": saved_version,
		"to_version": SaveMigrations.current_game_version(),
	}
	if engine == null or engine.repository == null:
		return report

	var repository:= engine.repository
	report["added_threads"] = _seed_new_threads(engine, repository)
	var repaired: Array = _repair_missing_blocks(engine, repository) if repair_blocks else []
	report["dropped_days"] = _drop_unknown_days(engine, repository)
	var premature: Array = _repair_premature_day(engine, repository)
	for thread_id in premature:
		if not repaired.has(thread_id): repaired.append(thread_id)
	report["repaired_threads"] = repaired

	if not premature.is_empty(): engine.pump_quests()
	report["new_day"] = open_next_day(engine)

	report["relit_ntr_quests"] = relight_ntr_quests(engine)

	report["refreshed_texts"] = refresh_history_texts(engine)
	engine.changed.emit()
	return report

static func refresh_history_texts(engine: StoryEngine) -> int:
	if engine == null or engine.repository == null:
		return 0
	var index:= _step_index(engine.repository)
	var refreshed:= 0
	for thread_id in engine.histories:
		for item_v in (engine.histories[thread_id] as Array):
			if not (item_v is Dictionary):
				continue
			var item: Dictionary = item_v
			if bool(item.get("chosen_reply", false)):
				refreshed += _refresh_reply(engine, index, item)
				continue
			var step_v = index.get(str(item.get("id", "")))
			if not (step_v is Dictionary):
				continue
			# A step can be shown through its flag-selected variant and the history kept
			# that resolved copy. Refresh against the copy the player actually saw: the
			# authored base body would revert every read variant message to wording the
			# player never saw, on each load. A flag that flipped after the message was
			# logged must not rewrite it either, so the stored copy decides.
			var step: Dictionary = _shown_step(engine, step_v, item)

			if str(step.get("kind", "")) != str(item.get("kind", "")):
				continue
			refreshed += _copy_texts(step, item)

	for thread_id in engine.pending_choices:
		var pending_v = engine.pending_choices[thread_id]
		if not (pending_v is Dictionary):
			continue
		var pending: Dictionary = pending_v
		var step_v = index.get(str(pending.get("id", "")))
		if not (step_v is Dictionary):
			continue
		var step: Dictionary = _shown_step(engine, step_v, pending)
		if str(step.get("kind", "")) != "choice":
			continue
		refreshed += _copy_texts(step, pending)
		var pending_options: Array = pending.get("options", [])
		var flow_options: Array = step.get("options", [])
		for i in pending_options.size():
			if not (pending_options[i] is Dictionary):
				continue
			var pending_option: Dictionary = pending_options[i]
			var pending_key:= str(pending_option.get("key", i))
			for j in flow_options.size():
				var flow_option: Dictionary = flow_options[j]
				if str(flow_option.get("key", j)) == pending_key:
					refreshed += _copy_texts(flow_option, pending_option)
					break
	return refreshed

static func _shown_step(engine: StoryEngine, step: Dictionary, shown: Dictionary) -> Dictionary:
	if not step.has("variant"):
		return step
	var resolved: Dictionary = engine._with_variant(step)
	# The step text the history kept is the variant that was active when it was
	# shown. Prefer that copy so later flag or translation changes cannot swap the
	# wording; fall back to the current resolution when neither copy matches.
	if _texts_match(resolved, shown):
		return resolved
	if _texts_match(step, shown):
		return step
	var variant: Variant = step.get("variant")
	if variant is Dictionary:
		var applied: Dictionary = step.duplicate()
		applied.erase("variant")
		for key in (variant as Dictionary):
			if str(key) != "flag":
				applied[key] = (variant as Dictionary)[key]
		if _texts_match(applied, shown):
			return applied
	return resolved

static func _texts_match(source: Dictionary, target: Dictionary) -> bool:
	var compared:= 0
	for key in source:
		var name:= str(key)
		if not _is_text_field(name):
			continue
		compared += 1
		if str(target.get(name, "")) != str(source[key]):
			return false
	return compared > 0


static func _step_index(repository: StoryRepository) -> Dictionary:
	var index:= {}
	for block_id in repository.flow.get("blocks", {}):
		for step in repository.get_block(str(block_id)):
			if step is Dictionary:
				var sid:= str((step as Dictionary).get("id", ""))
				if not sid.is_empty():
					index[sid] = step
	return index

static func _is_text_field(name: String) -> bool:
	for prefix in ["body", "label", "title", "prompt"]:
		if name == prefix or name.begins_with(prefix + "_"):
			return true
	return false

static func _copy_texts(source: Dictionary, target: Dictionary) -> int:
	var changed:= 0
	for key in source:
		var name:= str(key)
		if not _is_text_field(name):
			continue
		if str(target.get(name, "")) != str(source[key]):
			target[name] = str(source[key])
			changed = 1
	return changed

static func _refresh_reply(engine: StoryEngine, index: Dictionary, item: Dictionary) -> int:
	var sid:= str(item.get("id", ""))
	if not sid.ends_with("_reply"):
		return 0
	var choice_id:= sid.trim_suffix("_reply")
	var step_v = index.get(choice_id)
	if not (step_v is Dictionary) or str((step_v as Dictionary).get("kind", "")) != "choice":
		return 0
	var chosen:= str(engine.choices.get(choice_id, ""))
	if chosen.is_empty():
		return 0
	var options: Array = (step_v as Dictionary).get("options", [])
	for i in options.size():
		if not (options[i] is Dictionary):
			continue
		var option: Dictionary = options[i]
		if str(option.get("key", i)) != chosen:
			continue
		var changed:= 0
		for key in option:
			var name:= str(key)
			if name != "label" and not name.begins_with("label_"):
				continue
			var body_name:= "body" + name.substr("label".length())
			if str(item.get(body_name, "")) != str(option[key]):
				item[body_name] = str(option[key])
				changed = 1
		return changed
	return 0

static func is_noteworthy(report: Dictionary) -> bool:
	return not str(report.get("new_day", "")).is_empty()\
	or not (report.get("added_threads", []) as Array).is_empty()\
	or not (report.get("repaired_threads", []) as Array).is_empty()

static func open_next_day(engine: StoryEngine) -> String:
	if engine == null or engine.repository == null:
		return ""
	if not is_day_finished(engine, engine.day_id):
		return ""

	var next_id:= next_day_id(engine)
	if next_id.is_empty():
		return ""

	var start:= engine.repository.day_start(next_id)
	var thread:= str(start.get("thread", ""))
	var block:= str(start.get("block", ""))
	if thread.is_empty() or block.is_empty() or engine.repository.get_block(block).is_empty():
		return ""

	engine.day_id = next_id
	var day_number:= engine.day_number_for(next_id)
	if day_number > 0:
		engine.day = day_number
	# Start the new day at 00:00 so the first clock_sync of the day cannot
	# mistake the earlier hour for a rollover into the previous day.
	engine.clock = "00:00"
	if not engine.reached_days.has(next_id):
		engine.reached_days.append(next_id)
	engine.route_thread(thread, block)
	engine.unlock_thread(thread)
	if day_number > 0:
		engine.day_advanced.emit(day_number)
		engine.day_started.emit(next_id, day_number)
	engine.changed.emit()
	return next_id

static func next_day_id(engine: StoryEngine) -> String:
	var days:= engine.repository.get_days()
	var index:= engine.repository.day_index(engine.day_id)
	if index < 0 or index + 1 >= days.size():
		return ""
	var candidate:= str(days[index + 1].get("id", ""))
	return "" if candidate.is_empty() or engine.reached_days.has(candidate) else candidate

static func is_day_finished(engine: StoryEngine, day_id: String) -> bool:
	if day_id.is_empty():
		return false
	for thread_id in engine.histories:
		for item in engine.histories[thread_id]:
			if str(item.get("kind", "")) != "day_end":
				continue

			if str(item.get("day_id", day_id)) == day_id:
				return true
	return false

const NTR_ROUTE_FLAG:= "route_ntr"
const CATFISH_ROUTE_FLAG:= "route_catfish"
const NTR_PROLOGUE_DONE_FLAG:= "prologue_ntr_done"

const NTR_PROLOGUE_END_STEP:= "ch1_frn_016"

const NTR_FIRST_STEP:= "sonia_coup_de_main"

static func is_ntr_route(engine: StoryEngine) -> bool:
	if engine == null: return false
	return bool(engine.flags.get(NTR_ROUTE_FLAG, false))\
	and not bool(engine.flags.get(CATFISH_ROUTE_FLAG, false))

static func is_ntr_prologue_done(engine: StoryEngine) -> bool:
	if not is_ntr_route(engine): return false
	if bool(engine.flags.get(NTR_PROLOGUE_DONE_FLAG, false)): return true
	for thread_id in engine.histories:
		for item in engine.histories[thread_id]:
			if str((item as Dictionary).get("id", "")) == NTR_PROLOGUE_END_STEP: return true
	return false

static func ntr_content_ready(engine: StoryEngine) -> bool:
	if engine == null or engine.repository == null: return false
	for quest in engine.repository.quests:
		for step in (quest as Dictionary).get("steps", []):
			if str((step as Dictionary).get("id", "")) == NTR_FIRST_STEP: return true
	return false

static func _device_directory() -> Node:
	var loop:= Engine.get_main_loop()
	return (loop as SceneTree).root.get_node_or_null("DeviceDirectory") if loop is SceneTree else null

static func quests_app_enabled() -> bool:
	var directory:= _device_directory()
	if directory == null or not directory.has_method("applications_for_current_device"): return true
	return bool((directory.call("applications_for_current_device") as Dictionary).get("quests", false))

static func relight_ntr_quests(engine: StoryEngine) -> bool:
	if not is_ntr_prologue_done(engine) or quests_app_enabled(): return false
	if _device_directory() == null: return false
	engine._apply_effect({"effect": "enable_app", "args": {"app": "quests"}})
	JournalScript.write("save", "Quests re-armed: save at the end of the prologue", {
		"day": engine.day, "time": engine.clock})
	return true

static func _seed_new_threads(engine: StoryEngine, repository: StoryRepository) -> Array:
	var added: Array = []
	for thread in repository.threads:
		var id:= str(thread.get("id", ""))
		if id.is_empty() or engine.thread_state.has(id):
			continue
		engine.thread_state[id] = {"block": str(thread.get("initial_block", "")), "cursor": 0}
		if not engine.histories.has(id):
			engine.histories[id] = []
		added.append(id)
	return added

static func _repair_missing_blocks(engine: StoryEngine, repository: StoryRepository) -> Array:
	var repaired: Array = []
	for id in engine.thread_state.keys():
		var thread_id:= str(id)
		if not engine.unlocked_threads.has(thread_id):
			continue
		var state: Dictionary = engine.thread_state[thread_id]
		var block:= str(state.get("block", ""))
		if block.is_empty() or not repository.get_block(block).is_empty():
			continue
		var opening:= str(repository.get_thread(thread_id).get("initial_block", ""))

		JournalScript.write_problem("resume", "conversation sent back to its opening",
			{"thread": thread_id, "missing scene": block, "opening": opening,
			"bubbles already played": (engine.histories.get(thread_id, []) as Array).size()})
		engine.thread_state[thread_id] = {"block": opening, "cursor": 0}
		engine.pending_choices.erase(thread_id)
		engine.pending_monologues.erase(thread_id)
		repaired.append(thread_id)
	return repaired

static func _drop_unknown_days(engine: StoryEngine, repository: StoryRepository) -> Array:
	var dropped: Array = []
	var kept: Array[String] = []
	for day_id in engine.reached_days:
		if repository.get_day(str(day_id)).is_empty():
			dropped.append(str(day_id))
		else:
			kept.append(str(day_id))
	engine.reached_days.assign(kept)

	if repository.get_day(engine.day_id).is_empty():
		engine.day_id = str(kept[kept.size() - 1]) if not kept.is_empty() else repository.first_day_id()
		if not engine.day_id.is_empty() and not engine.reached_days.has(engine.day_id):
			engine.reached_days.append(engine.day_id)
	return dropped

static func _repaired_thread(repaired: Array, thread_id: String) -> void:
	if not thread_id.is_empty() and not repaired.has(thread_id): repaired.append(thread_id)

static func _authored_step(repository: StoryRepository, step_id: String) -> Dictionary:
	if step_id.is_empty(): return {}
	for steps in repository.flow.get("blocks", {}).values():
		for step in steps:
			if str((step as Dictionary).get("id", "")) == step_id:
				return (step as Dictionary).duplicate(true)
	return {}

static func _refresh_visible_step(saved: Dictionary, authored: Dictionary) -> Dictionary:
	var result:= saved.duplicate(true)
	for key in result.keys():
		var name:= str(key)
		if name == "body" or name.begins_with("body_") or name == "media_id":
			result.erase(key)
	for key in authored.keys():
		var name:= str(key)
		if name in ["kind", "sender", "media_id"] or name == "body" or name.begins_with("body_"):
			result[name] = authored[key]
	return result

static func _repair_premature_day(engine: StoryEngine, repository: StoryRepository) -> Array:
	var repaired: Array = []
	var expected_id:= engine.day_id_for(engine.day)
	var expected_index:= repository.day_index(expected_id)
	var current_index:= repository.day_index(engine.day_id)
	if expected_id.is_empty() or expected_index < 0 or current_index != expected_index + 1:
		return repaired
	var current_start:= repository.day_start(engine.day_id)
	if not str(current_start.get("thread", "")).is_empty()\
	or not str(current_start.get("block", "")).is_empty():
		return repaired

	var ending:= _last_day_end(engine, expected_id)
	if ending.is_empty(): return repaired
	var authored:= _find_authored_step(repository, str(ending.get("id", "")))
	if authored.is_empty(): return repaired

	var anchor:= str(ending.get("thread", ""))
	var anchor_history: Array = engine.histories.get(anchor, [])
	var anchor_index:= int(ending.get("history_index", -1))
	if anchor_index >= 0 and anchor_index + 1 < anchor_history.size():

		var anchor_cut:= _replayed_tail_start(anchor_history)
		if anchor_cut != anchor_index + 1\
		or not _tail_belongs_to_day(anchor_history, anchor_cut, int(ending.get("day", engine.day))):
			return repaired
		anchor_history.resize(anchor_index + 1)
		engine.histories[anchor] = anchor_history
	else:

		var anchor_state: Dictionary = engine.thread_state.get(anchor, {})
		if str(anchor_state.get("block", "")) != str(repository.flow.get("start_block", "")):
			return repaired

	engine.thread_state[anchor] = {
		"block": str(authored.get("block", "")),
		"cursor": int(authored.get("cursor", 0)),
	}
	_clear_pending(engine, anchor)
	repaired.append(anchor)

	for key in engine.histories.keys():
		var thread_id:= str(key)
		if thread_id == anchor: continue
		var state: Dictionary = engine.thread_state.get(thread_id, {})
		if not str(state.get("block", "")).begins_with("CH0_"): continue
		var history: Array = engine.histories.get(thread_id, [])
		var cut:= _replayed_tail_start(history)
		if cut < 0 or not _tail_belongs_to_day(history, cut, int(ending.get("day", engine.day))):
			continue
		history.resize(cut)
		engine.histories[thread_id] = history
		_park_thread(engine, repository, thread_id)
		if not repaired.has(thread_id): repaired.append(thread_id)

	for key in engine.thread_state.keys():
		var thread_id:= str(key)
		if thread_id == anchor or repaired.has(thread_id): continue
		var state: Dictionary = engine.thread_state.get(thread_id, {})
		var block:= str(state.get("block", ""))
		var steps:= repository.get_block(block)
		if not block.begins_with("CH0_") or steps.is_empty()\
		or int(state.get("cursor", 0)) >= steps.size():
			continue
		if not _block_already_in_history(steps, engine.histories.get(thread_id, [])):
			continue
		_park_thread(engine, repository, thread_id)
		repaired.append(thread_id)

	engine.day_id = expected_id
	engine.day = maxi(int(ending.get("day", expected_index + 1)), 1)
	var kept: Array[String] = []
	for reached in engine.reached_days:
		var reached_id:= str(reached)
		var index:= repository.day_index(reached_id)
		if index >= 0 and index <= expected_index: kept.append(reached_id)
	engine.reached_days.assign(kept)
	if not engine.reached_days.has(expected_id): engine.reached_days.append(expected_id)

	var ending_time:= str(ending.get("time", ""))
	if not ending_time.is_empty():
		engine.clock = ending_time
		engine.thread_clocks[anchor] = ending_time
	return repaired

static func _last_day_end(engine: StoryEngine, day_id: String) -> Dictionary:
	var found: Dictionary = {}
	for key in engine.histories.keys():
		var thread_id:= str(key)
		var history: Array = engine.histories.get(thread_id, [])
		for index in history.size():
			var item: Dictionary = history[index]
			if str(item.get("kind", "")) != "day_end": continue
			if str(item.get("day_id", day_id)) != day_id: continue
			found = item.duplicate(true)
			found["thread"] = thread_id
			found["history_index"] = index
	return found

static func _find_authored_step(repository: StoryRepository, step_id: String) -> Dictionary:
	if step_id.is_empty(): return {}
	var blocks: Dictionary = repository.flow.get("blocks", {})
	for key in blocks.keys():
		var steps: Array = blocks[key]
		for index in steps.size():
			if str((steps[index] as Dictionary).get("id", "")) == step_id:
				return {"block": str(key), "cursor": index + 1}
	return {}

static func _replayed_tail_start(history: Array) -> int:
	var seen:= {}
	for index in history.size():
		var id:= str((history[index] as Dictionary).get("id", ""))
		if id.is_empty(): continue
		if seen.has(id):
			var all_replayed:= true
			var has_id:= false
			for suffix_index in range(index, history.size()):
				var suffix_id:= str((history[suffix_index] as Dictionary).get("id", ""))
				if suffix_id.is_empty(): continue
				has_id = true
				if not seen.has(suffix_id):
					all_replayed = false
					break
			if all_replayed and has_id: return index
		seen[id] = true
	return -1

static func _block_already_in_history(steps: Array, history: Array) -> bool:
	var ids:= {}
	for item in history:
		var id:= str((item as Dictionary).get("id", ""))
		if not id.is_empty(): ids[id] = true
	for step in steps:
		var authored: Dictionary = step
		if not str(authored.get("kind", "")) in [
				"message", "image", "link", "notice", "day_card", "day_end", "money_request"]:
			continue
		var id:= str(authored.get("id", ""))
		return not id.is_empty() and ids.has(id)
	return false

static func _tail_belongs_to_day(history: Array, start: int, day_number: int) -> bool:
	for index in range(start, history.size()):
		if int((history[index] as Dictionary).get("day", -1)) == day_number:
			return true
	return false

static func _park_thread(engine: StoryEngine, repository: StoryRepository, thread_id: String) -> void:
	var current: Dictionary = engine.thread_state.get(thread_id, {})
	var current_block:= str(current.get("block", ""))
	var current_steps:= repository.get_block(current_block)

	if not current_steps.is_empty():
		engine.thread_state[thread_id] = {
			"block": current_block,
			"cursor": current_steps.size(),
		}
		_clear_pending(engine, thread_id)
		return
	engine.thread_state[thread_id] = {
		"block": str(repository.get_thread(thread_id).get("initial_block", "")),
		"cursor": 0,
	}
	_clear_pending(engine, thread_id)

static func _clear_pending(engine: StoryEngine, thread_id: String) -> void:
	engine.pending_choices.erase(thread_id)
	engine.pending_monologues.erase(thread_id)
	engine.pending_scenes.erase(thread_id)
	engine.live_progress.erase(thread_id)
	engine.pending_payments.erase(thread_id)
	engine.pending_links.erase(thread_id)
	engine.pending_waits.erase(thread_id)
	engine.pending_delays.erase(thread_id)
