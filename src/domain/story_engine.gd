class_name StoryEngine
extends RefCounted

const JournalScript = preload("res://src/services/game_journal.gd")
const StoryQueriesScript = preload("res://src/domain/story_engine_parts/story_queries.gd")
const StoryGatingScript = preload("res://src/domain/story_engine_parts/story_gating.gd")

const CLIENT_GHOSTLINK_LIVE_FLAG:= "client_ghostlink_live"

const CLIENT_KITTY_WEEK_FLAG:= "client_kitty_week"
const CLIENT_J29_FLAG:= "client_j29"
const CLIENT_J30_FLAG:= "client_j30"
const CLIENT_J31_FLAG:= "client_j31"
const CLIENT_LINA_LIVE_FLAG:= "client_lina_live"
const CLIENT_J32_FLAG:= "client_j32"
const CLIENT_J32N_FLAG:= "client_j32n"
const CLIENT_071_FLAG:= "client_071"
const CLIENT_0710_FLAG:= "client_0710"
const CLIENT_081_FLAG:= "client_081"
const CLIENT_087_FLAG:= "client_087"
const CLIENT_091_FLAG:= "client_091"
const CLIENT_095_FLAG:= "client_095"
const CLIENT_096_FLAG:= "client_096"
const CLIENT_0101_FLAG:= "client_0101"

signal changed

signal continuity_broken
signal thread_unlocked(thread_id: String)

signal quest_due(quest_id: String, thread_id: String)

signal app_enabled(app_id: String)

signal time_jumped(from_time: String, to_time: String)

signal day_completed(day_id: String)

signal day_started(day_id: String, day_number: int)

signal day_advanced(day_number: int)

var repository: StoryRepository
var thread_state: Dictionary = {}
var histories: Dictionary = {}
var unlocked_threads: Array[String] = []
var unlocked_media: Array[String] = []
var favorite_media: Array[String] = []
var viewed_media: Array[String] = []
var flags: Dictionary = {}
var choices: Dictionary = {}
var pending_choices: Dictionary = {}

var pending_monologues: Dictionary = {}

var pending_scenes: Dictionary = {}

var live_progress: Dictionary = {}

var vn_progress: Dictionary = {}

var pending_payments: Dictionary = {}

var pending_links: Dictionary = {}

var pending_waits: Dictionary = {}

var pending_inputs: Dictionary = {}

var variables: Dictionary = {}

var pending_delays: Dictionary = {}
var clock:= "05:21"

var thread_clocks: Dictionary = {}

var day:= 1
var day_id:= ""

var reached_days: Array[String] = []

var armed_quests: Dictionary = {}

var started_quests: Array[String] = []

var started_steps: Array[String] = []
var activity_order: Dictionary = {}
var view_seen_counts: Dictionary = {}
var view_released_upto: Dictionary = {}
var _activity_counter:= 0

var _pumping:= false
var age_confirmed:= false

var ending_seen_version:= ""

var player_first_name:= "Jhon"
var player_last_name:= "Karson"

func _init(source: StoryRepository) -> void:
	repository = source
	reset()

func reset() -> void:
	thread_state.clear()
	histories.clear()
	unlocked_threads.clear()
	unlocked_media.clear()
	favorite_media.clear()
	viewed_media.clear()
	flags.clear()
	flags[CLIENT_GHOSTLINK_LIVE_FLAG] = true
	flags[CLIENT_KITTY_WEEK_FLAG] = true
	flags[CLIENT_J29_FLAG] = true
	flags[CLIENT_J30_FLAG] = true
	flags[CLIENT_J31_FLAG] = true
	flags[CLIENT_LINA_LIVE_FLAG] = true
	flags[CLIENT_J32_FLAG] = true
	flags[CLIENT_J32N_FLAG] = true
	flags[CLIENT_071_FLAG] = true
	flags[CLIENT_0710_FLAG] = true
	flags[CLIENT_081_FLAG] = true
	flags[CLIENT_087_FLAG] = true
	flags[CLIENT_091_FLAG] = true
	flags[CLIENT_095_FLAG] = true
	flags[CLIENT_096_FLAG] = true
	flags[CLIENT_0101_FLAG] = true
	choices.clear()
	pending_choices.clear()
	pending_monologues.clear()
	pending_links.clear()
	pending_waits.clear()
	pending_inputs.clear()
	variables.clear()
	pending_scenes.clear()
	live_progress.clear()
	vn_progress.clear()
	pending_payments.clear()
	pending_delays.clear()
	armed_quests.clear()
	started_quests.clear()
	started_steps.clear()
	activity_order.clear()
	view_seen_counts.clear()
	view_released_upto.clear()
	_activity_counter = 0
	clock = str(repository.story.get("start_time", "05:21"))
	ending_seen_version = ""
	day = 1
	day_id = repository.first_day_id()
	reached_days.clear()
	if not day_id.is_empty(): reached_days.append(day_id)
	for thread in repository.threads:
		var id:= str(thread.get("id", ""))
		thread_state[id] = {"block": str(thread.get("initial_block", "")), "cursor": 0}
		histories[id] = []
	unlock_thread(str(repository.flow.get("start_thread", "")))
	continuity_broken.emit()
	changed.emit()

func unlock_thread(thread_id: String) -> void:
	if thread_id.is_empty() or unlocked_threads.has(thread_id):
		return
	unlocked_threads.append(thread_id)
	_touch_thread(thread_id)
	thread_unlocked.emit(thread_id)

func get_history(thread_id: String) -> Array: return StoryQueriesScript.get_history(self, thread_id)

func get_pending_choice(thread_id: String) -> Dictionary: return StoryQueriesScript.get_pending_choice(self, thread_id)

func get_pending_monologue(thread_id: String) -> Dictionary: return StoryQueriesScript.get_pending_monologue(self, thread_id)

func acknowledge_monologue(thread_id: String) -> void:
	if not pending_monologues.has(thread_id): return
	pending_monologues.erase(thread_id)
	changed.emit()

func get_pending_payment(thread_id: String) -> Dictionary: return StoryQueriesScript.get_pending_payment(self, thread_id)

func settle_payment(thread_id: String, paid: bool) -> void:
	if not pending_payments.has(thread_id): return
	var request: Dictionary = pending_payments[thread_id]
	pending_payments.erase(thread_id)
	var history: Array = histories.get(thread_id, [])
	for index in range(history.size() - 1, -1, -1):
		var item: Dictionary = history[index]
		if str(item.get("id", "")) == str(request.get("id", "")):
			item["settled"] = true
			item["paid"] = paid
			break
	changed.emit()

func get_pending_link(thread_id: String) -> Dictionary: return StoryQueriesScript.get_pending_link(self, thread_id)

func get_pending_input(thread_id: String) -> Dictionary: return StoryQueriesScript.get_pending_input(self, thread_id)

func answer_input(thread_id: String, text: String) -> void:
	var ask: Dictionary = pending_inputs.get(thread_id, {})
	if ask.is_empty(): return
	var name:= str(ask.get("var", "")).strip_edges()
	var limit:= int(ask.get("max_length", 60))
	var clean:= text.strip_edges()
	if clean.is_empty(): clean = str(ask.get("default", "")).strip_edges()
	if clean.is_empty(): return
	if limit > 0 and clean.length() > limit: clean = clean.substr(0, limit)
	if not name.is_empty(): variables[name] = clean
	JournalScript.write("saisie", str(ask.get("id", "")), {
		"thread": thread_id, "variable": name, "day": day, "time": clock})
	pending_inputs.erase(thread_id)

	if not bool(ask.get("silent", false)):
		_append_visible(thread_id, {
			"id": "%s_reply" % str(ask.get("id", "input")),
			"kind": "message",
			"sender": _thread_player_id(thread_id),
			"chosen_reply": true,
			"body": clean,
		})
	changed.emit()

func raise_flag(flag: String, value: bool = true) -> void:
	if flag.is_empty(): return
	JournalScript.write("drapeau", flag, {"valeur": value, "day": day, "time": clock, "source": "app"})
	flags[flag] = value
	_release_waits()
	changed.emit()

func get_pending_wait(thread_id: String) -> Dictionary: return StoryQueriesScript.get_pending_wait(self, thread_id)

func _release_waits() -> void:
	var freed: Array[String] = []
	for thread_id in pending_waits:
		var wait: Dictionary = pending_waits[thread_id]
		if bool(flags.get(str(wait.get("flag", "")), false)):
			freed.append(str(thread_id))
	for thread_id in freed:
		pending_waits.erase(thread_id)
	if not freed.is_empty():
		changed.emit()

func acknowledge_link(thread_id: String) -> void:
	if not pending_links.has(thread_id): return
	pending_links.erase(thread_id)
	changed.emit()

func thread_waiting_for_link(url: String) -> String: return StoryQueriesScript.thread_waiting_for_link(self, url)

func get_pending_scene(thread_id: String) -> Dictionary: return StoryQueriesScript.get_pending_scene(self, thread_id)

func get_pending_call(thread_id: String) -> Dictionary: return StoryQueriesScript.get_pending_call(self, thread_id)

static func call_media(step: Dictionary) -> Array: return StoryQueriesScript.call_media(step)

func acknowledge_scene(thread_id: String) -> void:
	if not pending_scenes.has(thread_id): return
	var step: Dictionary = pending_scenes[thread_id]
	pending_scenes.erase(thread_id)
	if str(step.get("kind", "")) == "live_scene":

		for media_id in live_media(step):
			if not unlocked_media.has(str(media_id)): unlocked_media.append(str(media_id))
		_keep_live_messages(thread_id, step)
		if bool(step.get("last", false)): live_progress.erase(thread_id)
	if str(step.get("kind", "")) == "call":
		for media_id in call_media(step):
			if not unlocked_media.has(str(media_id)): unlocked_media.append(str(media_id))

		_append_visible(thread_id, {"id": str(step.get("id", "")) + "_log", "kind": "call_log",
			"sender": str(step.get("caller", "")), "with": str(step.get("with", "")),
			"minutes": int(step.get("minutes", 0))})
	if str(step.get("kind", "")) == "vn_scene":
		vn_progress.erase(thread_id)
	changed.emit()

func get_pending_live(thread_id: String) -> Dictionary: return StoryQueriesScript.get_pending_live(self, thread_id)

func get_pending_live_choice(thread_id: String) -> Dictionary: return StoryQueriesScript.get_pending_live_choice(self, thread_id)

func get_pending_vn(thread_id: String) -> Dictionary: return StoryQueriesScript.get_pending_vn(self, thread_id)

func vn_resume(thread_id: String) -> Dictionary: return StoryQueriesScript.vn_resume(self, thread_id)

func vn_progressed(thread_id: String, cursor: int) -> void:
	var step:= get_pending_vn(thread_id)
	if step.is_empty(): return
	var clamped:= clampi(cursor, 0, (step.get("lines", []) as Array).size())
	var existing: Dictionary = vn_progress.get(thread_id, {})
	if str(existing.get("id", "")) == str(step.get("id", "")) and int(existing.get("cursor", 0)) == clamped:
		return
	vn_progress[thread_id] = {"id": str(step.get("id", "")), "cursor": clamped}
	changed.emit()

func finish_vn(thread_id: String) -> void:
	vn_progress.erase(thread_id)

static func live_media(step: Dictionary) -> Array: return StoryQueriesScript.live_media(step)

func _enter_live(thread_id: String, step: Dictionary, block_id: String, index: int) -> void:
	var progress: Dictionary = live_progress.get(thread_id, {})
	var at:= [block_id, index]
	if str(progress.get("id", "")) == str(step.get("id", "")):

		var was: Array = progress.get("at", [])
		if was.size() == 2 and str(was[0]) == block_id and int(was[1]) == index: return
		var trail: Array = progress.get("trail", [])
		if not (progress.get("at", []) as Array).is_empty(): trail.append(progress["at"])
		progress["trail"] = trail
		progress["part"] = step.get("part", 0)
		progress["cursor"] = 0
		progress["at"] = at
	else:
		progress = {"id": str(step.get("id", "")), "part": step.get("part", 0), "cursor": 0, "clock_s": 0,
			"at": at, "trail": []}
	live_progress[thread_id] = progress

func live_progressed(thread_id: String, cursor: int, clock_s: int) -> void:
	var step:= get_pending_live(thread_id)
	if step.is_empty() or not live_progress.has(thread_id): return
	var progress: Dictionary = live_progress[thread_id]
	if str(progress.get("id", "")) != str(step.get("id", "")) or int(progress.get("part", -1)) != int(step.get("part", 0)): return
	progress["cursor"] = clampi(cursor, 0, (step.get("lines", []) as Array).size())
	progress["clock_s"] = maxi(clock_s, 0)
	changed.emit()

func _keep_live_messages(thread_id: String, step: Dictionary) -> void: return StoryGatingScript._keep_live_messages(self, thread_id, step)

func live_resume(thread_id: String) -> Dictionary: return StoryQueriesScript.live_resume(self, thread_id)

func _live_part_at(ref: Variant, live_id: String) -> Dictionary: return StoryQueriesScript._live_part_at(self, ref, live_id)

func finish_live(thread_id: String) -> void:
	if not get_pending_live(thread_id).is_empty() or not get_pending_live_choice(thread_id).is_empty(): return
	live_progress.erase(thread_id)

func toggle_media_favorite(media_id: String) -> void:
	if not unlocked_media.has(media_id):
		return
	if favorite_media.has(media_id):
		favorite_media.erase(media_id)
	else:
		favorite_media.append(media_id)
	changed.emit()

func mark_media_viewed(media_id: String) -> void:
	if unlocked_media.has(media_id) and not viewed_media.has(media_id):
		viewed_media.append(media_id)
		changed.emit()

func is_profile_masked(profile_id: String) -> bool: return StoryQueriesScript.is_profile_masked(self, profile_id)

func get_profile_name(profile_id: String) -> String: return StoryQueriesScript.get_profile_name(self, profile_id)

func get_profile_avatar(profile_id: String) -> String: return StoryQueriesScript.get_profile_avatar(self, profile_id)

func get_thread_title(thread_id: String) -> String: return StoryQueriesScript.get_thread_title(self, thread_id)

func advance(thread_id: String) -> void:
	if not unlocked_threads.has(thread_id) or pending_choices.has(thread_id):
		return
	if pending_monologues.has(thread_id) or pending_scenes.has(thread_id):
		return
	if pending_payments.has(thread_id) or pending_links.has(thread_id) or pending_inputs.has(thread_id):
		return
	if pending_waits.has(thread_id):
		return
	if is_pausing(thread_id):
		return
	var safety:= 0
	while safety < 100:
		safety += 1
		var state: Dictionary = thread_state.get(thread_id, {})
		var block_id:= str(state.get("block", ""))
		var steps:= repository.get_block(block_id)
		var cursor:= int(state.get("cursor", 0))
		if cursor >= steps.size():
			changed.emit()
			return
		var step: Dictionary = _with_variant(steps[cursor])
		state["cursor"] = cursor + 1
		thread_state[thread_id] = state
		var kind:= str(step.get("kind", ""))
		match kind:
			"message", "image", "link", "notice", "day_card", "day_end":

				if kind == "day_card":
					day_id = str(step.get("day_id", day_id))
				_append_visible(thread_id, step)
				changed.emit()

				if kind == "day_end":
					day_completed.emit(day_id)

				if kind == "link" and bool(step.get("blocking", false)):
					pending_links[thread_id] = step
					return
				return
			"money_request":

				_append_visible(thread_id, step)
				pending_payments[thread_id] = step
				changed.emit()
				return
			"ask_text":

				pending_inputs[thread_id] = step
				changed.emit()
				return
			"await_flag":

				if bool(flags.get(str(step.get("flag", "")), false)):
					continue
				pending_waits[thread_id] = step
				changed.emit()
				return
			"choice":
				pending_choices[thread_id] = step
				changed.emit()
				return
			"monologue":

				pending_monologues[thread_id] = step
				changed.emit()
				return
			"scene", "scene_end", "call", "live_scene", "vn_scene":

				pending_scenes[thread_id] = step
				if kind == "live_scene": _enter_live(thread_id, step, block_id, cursor)
				changed.emit()
				return
			"route":
				_route(str(step.get("thread", thread_id)), str(step.get("block", "")))
				if str(step.get("thread", thread_id)) != thread_id:
					changed.emit()
					return
			"activate":
				var target:= str(step.get("thread", ""))
				_route(target, str(step.get("block", "")))
				unlock_thread(target)
			"clock_sync":
				var synced:= str(step.get("time", thread_clock(thread_id)))

				if not is_free_thread(thread_id) and not synced.is_empty()\
				and minutes_of(synced) < minutes_of(clock):
					day += 1
					_enter_day(day)
				_set_thread_clock(thread_id, synced)
			"clock":

				var origin:= str(step.get("from", thread_clock(thread_id)))
				var target:= str(step.get("to", thread_clock(thread_id)))

				if minutes_of(target) <= minutes_of(origin) and not is_free_thread(thread_id):
					day += 1
					_enter_day(day)
				_set_thread_clock(thread_id, target)
				if origin != target:
					time_jumped.emit(origin, target)
			"delay":
				var seconds:= float(step.get("seconds", 1.0))
				if seconds <= 0.0:
					continue
				pending_delays[thread_id] = Time.get_unix_time_from_system() + seconds
				changed.emit()
				return
			"effect":
				_apply_effect(step)
			"branch":
				_apply_branch(step)
				if str(step.get("thread", thread_id)) != thread_id:
					changed.emit()
					return
			_:
				push_warning("StoryEngine: unknown step kind '%s' in %s (%s)" % [kind, block_id, thread_id])
	push_error("Story flow exceeded its automatic-step safety limit in %s" % thread_id)

func choose(thread_id: String, option_index: int) -> void:
	var choice: Dictionary = pending_choices.get(thread_id, {})
	var options: Array = choice.get("options", [])
	if option_index < 0 or option_index >= options.size():
		return
	var option: Dictionary = options[option_index]
	choices[str(choice.get("id", ""))] = str(option.get("key", option_index))
	JournalScript.write("choix", str(choice.get("id", "")), {
		"thread": thread_id, "option": str(option.get("key", option_index)),
		"texte": str(option.get("label", "")), "vers": str(option.get("next", "")),
		"day": day, "time": clock})
	pending_choices.erase(thread_id)
	var player_id:= _thread_player_id(thread_id)

	if not bool(option.get("silent", false)):

		var reply:= {
			"id": "%s_reply" % str(choice.get("id", "choice")),
			"kind": "message",
			"sender": player_id,
			"chosen_reply": true,
		}
		for key in option:
			var name:= str(key)
			if name == "label" or name.begins_with("label_"):
				reply["body" + name.substr("label".length())] = str(option[key])
		_append_visible(thread_id, reply)
	_route(thread_id, str(option.get("next", "")))
	changed.emit()

func thread_block(thread_id: String) -> String: return StoryQueriesScript.thread_block(self, thread_id)

func peek_next(thread_id: String) -> Dictionary: return StoryQueriesScript.peek_next(self, thread_id)

func _with_variant(step: Dictionary) -> Dictionary: return StoryQueriesScript._with_variant(self, step)

func is_player_sender(sender_id: String) -> bool: return StoryQueriesScript.is_player_sender(self, sender_id)

func unsend_message(thread_id: String, message_id: String) -> bool:
	if thread_id.is_empty() or message_id.is_empty(): return false
	var history: Array = histories.get(thread_id, [])
	for index in range(history.size() - 1, -1, -1):
		var item: Variant = history[index]
		if not (item is Dictionary): continue
		var entry: Dictionary = item
		if str(entry.get("id", "")) != message_id: continue
		if not (str(entry.get("kind", "")) in ["message", "image"]): return false
		if not is_player_sender(str(entry.get("sender", ""))): return false
		if bool(entry.get("unsent", false)): return false
		entry["unsent"] = true
		changed.emit()
		return true
	return false

func can_advance(thread_id: String) -> bool: return StoryGatingScript.can_advance(self, thread_id)

func is_pausing(thread_id: String) -> bool: return StoryGatingScript.is_pausing(self, thread_id)

func _any_delay_pending() -> bool: return StoryQueriesScript._any_delay_pending(self)

func _enter_day(number: int) -> void:
	day_advanced.emit(number)
	var id:= day_id_for(number)
	if id.is_empty():
		return
	day_id = id
	if not reached_days.has(id):
		reached_days.append(id)
	JournalScript.write("day", "jour %d (%s)" % [number, id], {"time": clock})
	day_started.emit(id, number)

func day_id_for(number: int) -> String: return StoryQueriesScript.day_id_for(self, number)

func day_number_for(id: String) -> int: return StoryQueriesScript.day_number_for(self, id)

func has_reached_day(id: String) -> bool: return StoryQueriesScript.has_reached_day(self, id)

func start_day(id: String) -> bool:

	if repository.get_day(id).is_empty() or not reached_days.has(id):
		return false
	var start:= repository.day_start(id)
	var thread:= str(start.get("thread", ""))
	var block:= str(start.get("block", ""))
	if thread.is_empty() or block.is_empty() or repository.get_block(block).is_empty():
		return false
	var reached:= reached_days.duplicate()
	reset()

	reached_days.assign(reached)
	day_id = id
	if not reached_days.has(id): reached_days.append(id)
	_route(thread, block)
	unlock_thread(thread)
	changed.emit()
	return true

func thread_clock(thread_id: String) -> String: return StoryQueriesScript.thread_clock(self, thread_id)

func is_free_thread(thread_id: String) -> bool: return StoryQueriesScript.is_free_thread(self, thread_id)

func _set_thread_clock(thread_id: String, value: String) -> void:
	thread_clocks[thread_id] = value
	if not is_free_thread(thread_id):
		clock = value
	elif not value.is_empty() and minutes_of(value) > minutes_of(clock):

		var target:= value
		var ceiling:= _next_today_time()
		if not ceiling.is_empty() and minutes_of(value) >= minutes_of(ceiling):
			target = _time_of_minutes(minutes_of(ceiling) - 1)
		if minutes_of(target) > minutes_of(clock):
			clock = target

static func _time_of_minutes(total: int) -> String: return StoryQueriesScript._time_of_minutes(total)

func busy_quest() -> String: return StoryGatingScript.busy_quest(self)

func _step_is_spent(step: Dictionary) -> bool: return StoryGatingScript._step_is_spent(self, step)

func release_spent_steps() -> int:
	if repository == null: return 0
	var freed:= 0
	for quest in repository.quests:
		var step: Dictionary = next_quest_step(quest)
		if step.is_empty(): continue
		var step_id:= str(step.get("id", ""))
		if not started_steps.has(step_id): continue
		if not _step_is_spent(step): continue
		started_steps.erase(step_id)
		freed += 1
		JournalScript.write("quest", "exhausted step released: %s" % step_id, {
			"quest": str((quest as Dictionary).get("id", "")),
			"thread": str(step.get("thread", "")), "day": day, "time": clock})
	if freed > 0: changed.emit()
	return freed

func can_take_quest(quest_id: String) -> bool: return StoryGatingScript.can_take_quest(self, quest_id)

func arm_quest(quest_id: String, step: Dictionary) -> void:
	if quest_id.is_empty() or step.is_empty(): return
	if not can_take_quest(quest_id):

		JournalScript.write_problem("quest", "%s refused: the line is held by %s" % [quest_id, busy_quest()],
			{"step": str(step.get("id", "")), "day": day, "time": clock})
		return
	JournalScript.write("quest", "%s armed" % quest_id, {
		"step": str(step.get("id", "")), "at": str(step.get("start_time", "")),
		"demain": bool(step.get("next_day", false)), "day": day, "time": clock})
	armed_quests[quest_id] = {
		"step": str(step.get("id", "")),
		"thread": str(step.get("thread", "")),
		"block": str(step.get("block", "")),
		"time": str(step.get("start_time", "")),
	}

	if bool(step.get("next_day", false)):
		armed_quests[quest_id]["day"] = day + 1
	changed.emit()
	pump_quests()

func start_quest_step(quest_id: String, step: Dictionary) -> void:
	var thread:= str(step.get("thread", ""))
	var block:= str(step.get("block", ""))
	if thread.is_empty() or block.is_empty(): return
	if not can_take_quest(quest_id):
		JournalScript.write_problem("quest", "%s not opened: the line is held by %s" % [quest_id, busy_quest()],
			{"step": str(step.get("id", "")), "day": day, "time": clock})
		return
	JournalScript.write("quest", "%s opened" % quest_id, {
		"step": str(step.get("id", "")), "thread": thread, "block": block, "day": day, "time": clock})
	if not unlocked_threads.has(thread):
		_route(thread, block)
	unlock_thread(thread)
	if not quest_id.is_empty() and not started_quests.has(quest_id):
		started_quests.append(quest_id)
	var step_id:= str(step.get("id", ""))
	if not step_id.is_empty() and not started_steps.has(step_id):
		started_steps.append(step_id)
	changed.emit()

func disarm_quest(quest_id: String) -> void:
	if not armed_quests.has(quest_id) or not can_disarm_quest(quest_id): return
	JournalScript.write("quest", "%s cancelled" % quest_id, {"day": day, "time": clock})
	armed_quests.erase(quest_id)
	changed.emit()

func can_disarm_quest(quest_id: String) -> bool: return StoryQueriesScript.can_disarm_quest(self, quest_id)

func is_quest_started(quest_id: String) -> bool: return StoryQueriesScript.is_quest_started(self, quest_id)

func is_step_started(step_id: String) -> bool: return StoryQueriesScript.is_step_started(self, step_id)

func is_quest_armed(quest_id: String) -> bool: return StoryQueriesScript.is_quest_armed(self, quest_id)

func armed_quest_time(quest_id: String) -> String: return StoryQueriesScript.armed_quest_time(self, quest_id)

func next_stop_step(thread_id: String) -> Dictionary: return StoryQueriesScript.next_stop_step(self, thread_id)

func can_background_advance(thread_id: String, reading: String = "") -> bool: return StoryGatingScript.can_background_advance(self, thread_id, reading)

func story_is_idle() -> bool: return StoryGatingScript.story_is_idle(self)

func nothing_can_move() -> bool: return StoryGatingScript.nothing_can_move(self)

func is_story_exhausted() -> bool: return StoryGatingScript.is_story_exhausted(self)

const ROUTE_FORKS:= StoryQueriesScript.ROUTE_FORKS

func dead_route_flags() -> Dictionary: return StoryQueriesScript.dead_route_flags(self)

func dead_flags() -> Dictionary: return StoryQueriesScript.dead_flags(self)

func dead_steps(quest: Dictionary) -> Dictionary: return StoryQueriesScript.dead_steps(self, quest)

static func dead_route_flags_in(taken: Dictionary) -> Dictionary: return StoryQueriesScript.dead_route_flags_in(taken)

static func dead_flags_in(quests: Array, taken: Dictionary) -> Dictionary: return StoryQueriesScript.dead_flags_in(quests, taken)

static func _done_flag_of(quest: Dictionary, step_id: String) -> String: return StoryQueriesScript._done_flag_of(quest, step_id)

static func step_killed(step: Dictionary, dead: Dictionary) -> bool: return StoryQueriesScript.step_killed(step, dead)

static func _route_alive(step: Dictionary, taken: Dictionary) -> bool: return StoryQueriesScript._route_alive(step, taken)

static func _dead_walk(quest: Dictionary, dead: Dictionary, taken: Dictionary) -> Dictionary: return StoryQueriesScript._dead_walk(quest, dead, taken)

static func dead_steps_in(quest: Dictionary, dead: Dictionary, taken: Dictionary) -> Dictionary: return StoryQueriesScript.dead_steps_in(quest, dead, taken)

func is_step_dead(quest: Dictionary, step: Dictionary) -> bool: return StoryQueriesScript.is_step_dead(self, quest, step)

func next_quest_step(quest: Dictionary) -> Dictionary: return StoryQueriesScript.next_quest_step(self, quest)

func pending_side_quests() -> int: return StoryGatingScript.pending_side_quests(self)

func pump_quests() -> bool:
	if _pumping: return false
	_pumping = true

	var fired:= _fire_due_quests()
	_pumping = false
	if fired: changed.emit()
	return fired

func next_appointment_time() -> String: return StoryQueriesScript.next_appointment_time(self)

func _next_today_time() -> String: return StoryQueriesScript._next_today_time(self)

func can_skip_ahead() -> bool: return StoryGatingScript.can_skip_ahead(self)

func skip_blockers() -> Array[String]: return StoryGatingScript.skip_blockers(self)

func skip_ahead() -> bool:
	if not can_skip_ahead(): return false
	var target:= next_appointment_time()
	var origin:= clock

	if _next_today_time().is_empty():
		if day < repository.get_days().size():
			day += 1
			_enter_day(day)
	clock = target
	JournalScript.write("time", "saut %s → %s" % [origin, target], {"day": day})
	time_jumped.emit(origin, target)

	if not pump_quests(): changed.emit()
	return true

func _fire_due_quests() -> bool:
	var fired:= false
	for quest_id in armed_quests.keys():
		var entry: Dictionary = armed_quests[quest_id]
		var at:= str(entry.get("time", ""))
		if not at.is_empty() and minutes_of(at) > minutes_of(clock): continue

		if int(entry.get("day", day)) > day: continue
		var thread:= str(entry.get("thread", ""))
		var block:= str(entry.get("block", ""))
		var step_id:= str(entry.get("step", ""))
		if not step_id.is_empty() and started_steps.has(step_id):
			armed_quests.erase(quest_id)
			JournalScript.write("quest", "%s reminder dropped: step already started" % quest_id, {
				"step": step_id, "day": day, "time": clock, "thread": thread, "block": block})
			continue
		if not thread.is_empty() and thread_block(thread) == block\
		and int((thread_state.get(thread, {}) as Dictionary).get("cursor", 0)) > 0:
			armed_quests.erase(quest_id)
			continue
		if not at.is_empty() and minutes_of(at) < minutes_of(clock):
			var next_day_num:= int(entry.get("day", day)) + 1
			if next_day_num <= repository.get_days().size():
				entry["day"] = maxi(next_day_num, day + 1)
				armed_quests[quest_id] = entry
				JournalScript.write("quest", "%s missed, re-armed for day %d" % [quest_id, int(entry["day"])], {
					"due": at, "day": day, "time": clock, "thread": thread, "block": block})
			else:
				armed_quests.erase(quest_id)
			continue
		JournalScript.write("quest", "%s rings" % quest_id, {
			"due": at, "day": day, "time": clock, "thread": thread, "block": block})
		armed_quests.erase(quest_id)
		if thread.is_empty() or block.is_empty(): continue
		_route(thread, block)
		thread_clocks[thread] = clock
		unlock_thread(thread)
		if not started_quests.has(str(quest_id)): started_quests.append(str(quest_id))
		if not step_id.is_empty() and not started_steps.has(step_id): started_steps.append(step_id)
		fired = true
		quest_due.emit(str(quest_id), thread)
	return fired

static func minutes_of(value: String) -> int: return StoryQueriesScript.minutes_of(value)

func date_dict(index:= 0) -> Dictionary: return StoryQueriesScript.date_dict(self, index)

func date_label(index:= 0) -> String: return StoryQueriesScript.date_label(self, index)

func date_short(index:= 0) -> String: return StoryQueriesScript.date_short(self, index)

func _thread_player_id(thread_id: String) -> String: return StoryQueriesScript._thread_player_id(self, thread_id)

func _append_visible(thread_id: String, step: Dictionary) -> void:
	var item:= step.duplicate(true)
	item["time"] = thread_clock(thread_id)
	item["day"] = day

	if str(step.get("kind", "")) in ["day_card", "day_end"]:
		item["day_id"] = day_id
	var history: Array = histories.get(thread_id, [])
	history.append(item)
	histories[thread_id] = history
	_touch_thread(thread_id)
	if str(step.get("kind", "")) == "image":
		var media_id:= str(step.get("media_id", ""))
		if not media_id.is_empty() and not unlocked_media.has(media_id):
			unlocked_media.append(media_id)

func unlock_media(media_id: String) -> void:
	if media_id.is_empty() or unlocked_media.has(media_id): return
	unlocked_media.append(media_id)
	changed.emit()

func share_link(thread_id: String, url: String, title: String = "") -> void:
	if thread_id.is_empty() or url.is_empty(): return
	var label:= title if not title.is_empty() else url
	_append_visible(thread_id, {
		"id": "share_%s_%d" % [url.replace(".", "_"), (histories.get(thread_id, []) as Array).size()],
		"kind": "link", "sender": _thread_player_id(thread_id), "url": url,
		"body": label, "body_en": label, "body_es": label, "body_pt_br": label,
	})
	JournalScript.write("partage", url, {"thread": thread_id, "day": day, "time": clock})
	changed.emit()

func _touch_thread(thread_id: String) -> void:
	_activity_counter += 1
	activity_order[thread_id] = _activity_counter

func get_activity_rank(thread_id: String) -> int: return StoryQueriesScript.get_activity_rank(self, thread_id)

func route_thread(thread_id: String, block_id: String) -> void: return StoryGatingScript.route_thread(self, thread_id, block_id)

func _route(thread_id: String, block_id: String) -> void:
	if thread_id.is_empty() or block_id.is_empty():
		return
	JournalScript.write("story", "block %s" % block_id, {"thread": thread_id, "day": day, "time": clock})
	thread_state[thread_id] = {"block": block_id, "cursor": 0}
	_mark_quest_steps_for(block_id)

func _mark_quest_steps_for(block_id: String) -> void:
	if repository == null: return
	for quest in repository.quests:
		var quest_id:= str((quest as Dictionary).get("id", ""))
		for raw in (quest as Dictionary).get("steps", []):
			var step: Dictionary = raw
			if str(step.get("block", "")) != block_id: continue
			var step_id:= str(step.get("id", ""))
			if step_id.is_empty() or started_steps.has(step_id): continue
			started_steps.append(step_id)
			if not quest_id.is_empty() and not started_quests.has(quest_id):
				started_quests.append(quest_id)
			if not quest_id.is_empty():
				armed_quests.erase(quest_id)

func _apply_effect(step: Dictionary) -> void:
	var effect:= str(step.get("effect", ""))
	var args: Dictionary = step.get("args", {})
	match effect:
		"set_flag":

			JournalScript.write("drapeau", str(args.get("flag", "")), {
				"valeur": bool(args.get("value", true)), "day": day, "time": clock})
			flags[str(args.get("flag", ""))] = bool(args.get("value", true))
			_release_waits()
		"notify":
			unlock_thread(str(args.get("thread", "")))
		"enable_app":
			_enable_app(str(args.get("app", "")))
		"set_clock":
			_set_story_clock(str(args.get("time", "")))
		"set_var", "add_var":

			var name:= str(args.get("var", ""))
			if name.is_empty(): return
			var amount:= int(args.get("amount", 0))
			var value:= amount if effect == "add_var" else 0
			if effect == "add_var":
				value += int(variables.get(name, 0))
			else:
				value = int(args.get("value", 0))
			variables[name] = value
			JournalScript.write("compteur", name, {"valeur": value, "day": day, "time": clock})
		"arm_quest":
			_arm_quest_from_effect(str(args.get("quest", "")))
		_:
			pass

func _arm_quest_from_effect(quest_id: String) -> void:
	if quest_id.is_empty() or repository == null: return
	if not can_take_quest(quest_id): return
	for raw in repository.quests:
		if str((raw as Dictionary).get("id", "")) != quest_id: continue
		var step:= next_quest_step(raw)
		if step.is_empty(): return
		var entry:= {
			"step": str(step.get("id", "")),
			"thread": str(step.get("thread", "")),
			"block": str(step.get("block", "")),
			"time": str(step.get("start_time", "")),
		}
		if bool(step.get("next_day", false)):
			entry["day"] = mini(day + 1, maxi(repository.get_days().size(), 1))
		armed_quests[quest_id] = entry
		JournalScript.write("quest", "%s armed (story)" % quest_id, {
			"step": str(step.get("id", "")), "at": str(step.get("start_time", "")),
			"demain": bool(step.get("next_day", false)), "day": day, "time": clock})
		return

func _set_story_clock(value: String) -> void:
	if value.is_empty() or minutes_of(value) <= minutes_of(clock): return
	var origin:= clock
	clock = value
	time_jumped.emit(origin, value)

func _enable_app(app_id: String) -> void:
	if app_id.is_empty(): return
	var loop:= Engine.get_main_loop()
	var directory: Node = (loop as SceneTree).root.get_node_or_null("DeviceDirectory") if loop is SceneTree else null
	if directory == null or not directory.has_method("set_application_enabled"): return
	directory.set_application_enabled(str(directory.current_device_id()), app_id, true)
	app_enabled.emit(app_id)

func _apply_branch(step: Dictionary) -> void: return StoryGatingScript._apply_branch(self, step)

func requirements_met(requirements: Array) -> bool: return StoryQueriesScript.requirements_met(self, requirements)

const PROLOGUE_DONE_FLAG:= "prologue_done"
const PROLOGUE_ENDS:= ["catfish_hello", "prologue_ntr_done"]

func flag_on(flag: String) -> bool: return StoryQueriesScript.flag_on(self, flag)

func _requirements_match(requirements: Array) -> bool: return StoryQueriesScript._requirements_match(self, requirements)

func _backfill_legacy_flags() -> void:
	var filled: Array[String] = []
	var second_line:= false
	for raw in unlocked_threads:
		if str(raw).begins_with("second_"): second_line = true
	if second_line and not bool(flags.get("second_line_ready", false)):
		flags["second_line_ready"] = true
		filled.append("second_line_ready")
	if unlocked_threads.has("second_lina") and not bool(flags.get("route_catfish_refused", false))\
	and not bool(flags.get("route_catfish", false)):
		flags["route_catfish"] = true
		filled.append("route_catfish")
	if repository != null:
		for quest in repository.quests:
			var dead:= dead_steps(quest)
			var steps: Array = (quest as Dictionary).get("steps", [])
			var last:= -1
			for i in steps.size():
				var step: Dictionary = steps[i]
				if dead.has(str(step.get("id", ""))): continue
				var done:= str(step.get("done_flag", ""))
				if not done.is_empty() and bool(flags.get(done, false)): last = i
			for i in maxi(last, 0):
				var step: Dictionary = steps[i]
				if dead.has(str(step.get("id", ""))): continue
				var done:= str(step.get("done_flag", ""))
				if done.is_empty() or bool(flags.get(done, false)): continue
				flags[done] = true
				filled.append(done)
	if not filled.is_empty():
		JournalScript.write("save", "old-save flags caught up", {"flags": str(filled), "day": day, "time": clock})

func snapshot() -> Dictionary: return StoryQueriesScript.snapshot(self)

func restore(data: Dictionary) -> bool:
	if int(data.get("schema", 0)) != 1:
		return false
	thread_state = data.get("thread_state", {}).duplicate(true)
	histories = data.get("histories", {}).duplicate(true)
	unlocked_threads.assign(_unique_strings(data.get("unlocked_threads", [])))
	unlocked_media.assign(_unique_strings(data.get("unlocked_media", [])))
	favorite_media.assign(_unique_strings(data.get("favorite_media", [])))
	viewed_media.assign(_unique_strings(data.get("viewed_media", [])))
	flags = data.get("flags", {}).duplicate(true)
	_backfill_legacy_flags()

	if bool(flags.get("catfish_hello", false)) or bool(flags.get("prologue_ntr_done", false)):
		flags["prologue_done"] = true
	flags[CLIENT_GHOSTLINK_LIVE_FLAG] = true
	flags[CLIENT_KITTY_WEEK_FLAG] = true
	flags[CLIENT_J29_FLAG] = true
	flags[CLIENT_J30_FLAG] = true
	flags[CLIENT_J31_FLAG] = true
	flags[CLIENT_LINA_LIVE_FLAG] = true
	flags[CLIENT_J32_FLAG] = true
	flags[CLIENT_J32N_FLAG] = true
	flags[CLIENT_071_FLAG] = true
	flags[CLIENT_0710_FLAG] = true
	flags[CLIENT_081_FLAG] = true
	flags[CLIENT_087_FLAG] = true
	flags[CLIENT_091_FLAG] = true
	flags[CLIENT_095_FLAG] = true
	flags[CLIENT_096_FLAG] = true
	flags[CLIENT_0101_FLAG] = true
	choices = data.get("choices", {}).duplicate(true)
	pending_choices = data.get("pending_choices", {}).duplicate(true)
	pending_monologues = data.get("pending_monologues", {}).duplicate(true)

	pending_scenes = data.get("pending_scenes", {}).duplicate(true)

	live_progress = data.get("live_progress", {}).duplicate(true)
	for thread in live_progress.keys():
		if not live_progress[thread] is Dictionary: live_progress.erase(thread)

	vn_progress = data.get("vn_progress", {}).duplicate(true)
	for thread in vn_progress.keys():
		if not vn_progress[thread] is Dictionary: vn_progress.erase(thread)

	pending_payments = data.get("pending_payments", {}).duplicate(true)

	pending_links = data.get("pending_links", {}).duplicate(true)

	pending_waits = data.get("pending_waits", {}).duplicate(true)

	pending_inputs = data.get("pending_inputs", {}).duplicate(true)
	pending_delays.clear()
	var raw_delays: Variant = data.get("pending_delays", {})
	if raw_delays is Dictionary:
		var now:= Time.get_unix_time_from_system()
		for thread in (raw_delays as Dictionary).keys():
			var until: Variant = (raw_delays as Dictionary)[thread]
			if not (until is float or until is int): continue
			if float(until) > now:
				pending_delays[str(thread)] = float(until)
	variables = data.get("variables", {}).duplicate(true)
	clock = str(data.get("clock", clock))

	thread_clocks = data.get("thread_clocks", {}).duplicate(true)

	day = maxi(int(data.get("day", 1)), 1)

	day_id = str(data.get("day_id", repository.first_day_id()))
	reached_days.assign(_unique_strings(data.get("reached_days", [day_id])))

	armed_quests = data.get("armed_quests", {}).duplicate(true)
	started_quests.assign(_unique_strings(data.get("started_quests", [])))
	started_steps.assign(_unique_strings(data.get("started_steps", [])))
	activity_order = data.get("activity_order", {}).duplicate(true)
	_activity_counter = 0
	for rank in activity_order.values(): _activity_counter = maxi(_activity_counter, int(rank))

	if activity_order.is_empty():
		for index in range(unlocked_threads.size()):
			activity_order[unlocked_threads[index]] = index + 1
		_activity_counter = unlocked_threads.size()
	_restore_view_counts(view_seen_counts, data.get("view_seen_counts", {}))
	_restore_view_counts(view_released_upto, data.get("view_released_upto", {}))
	age_confirmed = bool(data.get("age_confirmed", false))

	ending_seen_version = str(data.get("ending_seen_version", ""))
	player_first_name = str(data.get("player_first_name", player_first_name))
	player_last_name = str(data.get("player_last_name", player_last_name))
	changed.emit()
	return true

func _restore_view_counts(target: Dictionary, raw: Variant) -> void: return StoryQueriesScript._restore_view_counts(self, target, raw)

func _unique_strings(values: Array) -> Array[String]: return StoryQueriesScript._unique_strings(self, values)
