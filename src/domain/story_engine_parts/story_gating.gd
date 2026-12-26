extends RefCounted

static func _keep_live_messages(engine, thread_id: String, step: Dictionary) -> void:
	var column:= str(step.get("column", ""))
	if not column.is_empty() and not column.begins_with("ghost_") and not engine.repository.get_thread(column).is_empty():
		if not engine.unlocked_threads.has(column): engine.unlock_thread(column)
		var history: Array = engine.histories.get(column, [])
		var lines: Array = step.get("lines", [])
		for index in lines.size():
			var line: Dictionary = lines[index]
			if str(line.get("gl", "")) != "msg": continue
			var id:= "%s_p%d_%d" % [str(step.get("id", "")), int(step.get("part", 0)), index]
			if history.any( func(item: Dictionary) -> bool: return str(item.get("id", "")) == id): continue
			var item:= {"id": id, "kind": "message", "sender": str(line.get("sender", ""))}
			for key in line:
				if str(key).begins_with("body"): item[key] = line[key]
			engine._append_visible(column, item)
			history = engine.histories[column]
			(history[history.size() - 1] as Dictionary)["time"] = str(line.get("time", engine.thread_clock(thread_id)))
	var call: Dictionary = step.get("call_log", {}) if step.get("call_log") is Dictionary else {}
	if bool(step.get("last", false)) and not call.is_empty():
		engine._append_visible(thread_id, {"id": str(step.get("id", "")) + "_log", "kind": "call_log",
			"sender": str(call.get("caller", "")), "with": str(call.get("with", "")), "minutes": int(call.get("minutes", 0))})

static func can_advance(engine, thread_id: String) -> bool:
	if not engine.unlocked_threads.has(thread_id) or engine.pending_choices.has(thread_id): return false
	if engine.pending_monologues.has(thread_id) or engine.pending_scenes.has(thread_id): return false
	if engine.pending_payments.has(thread_id) or engine.pending_links.has(thread_id) or engine.pending_inputs.has(thread_id): return false
	if engine.pending_waits.has(thread_id): return false
	if engine.is_pausing(thread_id): return false
	var state: Dictionary = engine.thread_state.get(thread_id, {})
	return int(state.get("cursor", 0)) < engine.repository.get_block(str(state.get("block", ""))).size()

static func is_pausing(engine, thread_id: String) -> bool:
	if not engine.pending_delays.has(thread_id):
		return false
	if Time.get_unix_time_from_system() < float(engine.pending_delays[thread_id]):
		return true
	engine.pending_delays.erase(thread_id)
	return false

static func busy_quest(engine) -> String:
	if engine.repository == null: return ""
	for quest in engine.repository.quests:
		var quest_id:= str((quest as Dictionary).get("id", ""))
		if engine.armed_quests.has(quest_id): return quest_id
		var step: Dictionary = engine.next_quest_step(quest)
		if step.is_empty(): continue
		if not engine.started_steps.has(str(step.get("id", ""))): continue
		if engine._step_is_spent(step): continue
		return quest_id
	return ""

static func _step_is_spent(engine, step: Dictionary) -> bool:
	var thread:= str(step.get("thread", ""))

	if thread.is_empty() or not engine.unlocked_threads.has(thread): return true
	if engine.pending_choices.has(thread) or engine.pending_monologues.has(thread): return false
	if engine.pending_scenes.has(thread) or engine.pending_payments.has(thread): return false
	if engine.pending_links.has(thread) or engine.pending_inputs.has(thread) or engine.pending_waits.has(thread): return false
	if engine.is_pausing(thread): return false
	return not engine.can_advance(thread)

static func can_take_quest(engine, quest_id: String) -> bool:
	var busy: String = engine.busy_quest()
	return busy.is_empty() or busy == quest_id

static func can_background_advance(engine, thread_id: String, reading: String = "") -> bool:
	if thread_id == reading or not engine.can_advance(thread_id): return false
	var step: Dictionary = engine.next_stop_step(thread_id)
	var kind:= str(step.get("kind", ""))
	var from_player: bool = kind in ["message", "image"]\
	and engine.is_player_sender(str(step.get("sender", "")))
	if not from_player: return true
	var automatic: Array = engine.repository.get_thread(thread_id).get("auto_advance_closed_blocks", [])
	return automatic.has(engine.thread_block(thread_id))

static func story_is_idle(engine) -> bool:
	if engine._any_delay_pending(): return false
	for id in engine.unlocked_threads:
		var thread:= str(id)
		if engine.is_free_thread(thread): continue
		if engine.pending_choices.has(thread) or engine.pending_monologues.has(thread): return false
		if engine.pending_scenes.has(thread): return false
		if engine.pending_links.has(thread) or engine.pending_inputs.has(thread) or engine.pending_waits.has(thread): return false
		if engine.can_advance(thread): return false
	return true

static func nothing_can_move(engine) -> bool:
	if not engine.armed_quests.is_empty(): return false
	if engine._any_delay_pending(): return false
	for id in engine.unlocked_threads:
		var thread:= str(id)
		if engine.pending_choices.has(thread) or engine.pending_monologues.has(thread): return false
		if engine.pending_scenes.has(thread) or engine.pending_payments.has(thread): return false
		if engine.pending_links.has(thread) or engine.pending_inputs.has(thread) or engine.pending_waits.has(thread): return false
		if engine.can_advance(thread): return false
	return true

static func is_story_exhausted(engine) -> bool:
	if engine.repository == null: return false
	if engine._any_delay_pending(): return false

	var read:= false
	for thread_id in engine.histories:
		if not (engine.histories[thread_id] as Array).is_empty():
			read = true
			break
	if not read: return false

	if not engine.armed_quests.is_empty(): return false

	for id in engine.unlocked_threads:
		var thread:= str(id)
		if engine.pending_choices.has(thread) or engine.pending_monologues.has(thread): return false
		if engine.pending_scenes.has(thread) or engine.pending_payments.has(thread): return false
		if engine.pending_links.has(thread) or engine.pending_inputs.has(thread) or engine.pending_waits.has(thread): return false
		if engine.can_advance(thread): return false

	for quest in engine.repository.quests:
		var step: Dictionary = engine.next_quest_step(quest)
		if step.is_empty(): continue

		if engine.started_steps.has(str(step.get("id", ""))) and engine._step_is_spent(step): continue
		if engine._requirements_match(step.get("requirements", [])): return false
	return true

static func pending_side_quests(engine) -> int:
	if engine.repository == null: return 0

	if not engine.busy_quest().is_empty(): return 0
	var waiting:= 0
	for quest in engine.repository.quests:
		if engine.armed_quests.has(str(quest.get("id", ""))): continue
		var step: Dictionary = engine.next_quest_step(quest)
		if step.is_empty(): continue
		if engine.started_steps.has(str(step.get("id", ""))): continue
		if not engine._requirements_match(step.get("requirements", [])): continue
		waiting += 1
	return waiting

static func can_skip_ahead(engine) -> bool:
	if engine.next_appointment_time().is_empty(): return false
	for id in engine.unlocked_threads:
		var thread:= str(id)
		if engine.pending_choices.has(thread) or engine.pending_monologues.has(thread): return false
		if engine.pending_scenes.has(thread): return false
		if engine.pending_links.has(thread) or engine.pending_inputs.has(thread) or engine.pending_waits.has(thread): return false
		if engine.is_pausing(thread): return false
		if engine.can_advance(thread): return false
	return true

static func skip_blockers(engine) -> Array[String]:
	var out: Array[String] = []
	for id in engine.unlocked_threads:
		var thread:= str(id)
		if engine.pending_choices.has(thread) or engine.pending_monologues.has(thread) or engine.pending_scenes.has(thread)\
		or engine.pending_links.has(thread) or engine.pending_inputs.has(thread) or engine.pending_waits.has(thread)\
		or engine.is_pausing(thread) or engine.can_advance(thread):
			out.append(thread)
	return out

static func route_thread(engine, thread_id: String, block_id: String) -> void:
	engine._route(thread_id, block_id)

static func _apply_branch(engine, step: Dictionary) -> void:
	var target:= str(step.get("fallback", ""))
	for branch in step.get("branches", []):
		if engine._requirements_match(branch.get("requirements", [])):
			target = str(branch.get("next", target))
			break
	engine._route(str(step.get("thread", "")), target)
