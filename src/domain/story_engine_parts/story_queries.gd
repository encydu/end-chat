extends RefCounted

const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const UiPreferencesScript = preload("res://src/services/ui_preferences.gd")

const DAY_SECONDS:= 86400

const MONTHS:= {
	"fr": ["janvier", "février", "mars", "avril", "mai", "juin",
		"juillet", "août", "septembre", "octobre", "novembre", "décembre"],
	"en": ["January", "February", "March", "April", "May", "June",
		"July", "August", "September", "October", "November", "December"],
	"es": ["enero", "febrero", "marzo", "abril", "mayo", "junio",
		"julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"],
	"pt_br": ["janeiro", "fevereiro", "março", "abril", "maio", "junho",
		"julho", "agosto", "setembro", "outubro", "novembro", "dezembro"],
	"id": ["Januari", "Februari", "Maret", "April", "Mei", "Juni",
		"Juli", "Agustus", "September", "Oktober", "November", "Desember"],
}

const ROUTE_FORKS:= [
	["route_catfish", "route_catfish_refused"],
	["route_ntr", "route_nts"],
	["lina_route_ntr", "lina_route_nts"],

	["laura_route_slow_romance", "laura_route_domination"],
	["lnr_route_verite", "lnr_route_silence"],
]

const PROLOGUE_DONE_FLAG:= "prologue_done"
const PROLOGUE_ENDS:= ["catfish_hello", "prologue_ntr_done"]

static func get_history(engine, thread_id: String) -> Array:
	return engine.histories.get(thread_id, [])

static func get_pending_choice(engine, thread_id: String) -> Dictionary:
	return engine.pending_choices.get(thread_id, {})

static func get_pending_monologue(engine, thread_id: String) -> Dictionary:
	return engine.pending_monologues.get(thread_id, {})

static func get_pending_payment(engine, thread_id: String) -> Dictionary:
	return engine.pending_payments.get(thread_id, {})

static func get_pending_link(engine, thread_id: String) -> Dictionary:
	return engine.pending_links.get(thread_id, {})

static func get_pending_input(engine, thread_id: String) -> Dictionary:
	return engine.pending_inputs.get(thread_id, {})

static func get_pending_wait(engine, thread_id: String) -> Dictionary:
	return engine.pending_waits.get(thread_id, {})

static func thread_waiting_for_link(engine, url: String) -> String:
	var wanted:= url.strip_edges().to_lower()
	for thread_id in engine.pending_links:
		if str(engine.pending_links[thread_id].get("url", "")).strip_edges().to_lower() == wanted:
			return str(thread_id)
	return ""

static func get_pending_scene(engine, thread_id: String) -> Dictionary:
	return engine.pending_scenes.get(thread_id, {})

static func get_pending_call(engine, thread_id: String) -> Dictionary:
	var step: Dictionary = engine.pending_scenes.get(thread_id, {})
	return step if str(step.get("kind", "")) == "call" else {}

static func call_media(step: Dictionary) -> Array:
	var out: Array = []
	for line in step.get("lines", []):
		var media_id:= str((line as Dictionary).get("image", ""))
		if not media_id.is_empty() and not out.has(media_id): out.append(media_id)
	return out

static func get_pending_live(engine, thread_id: String) -> Dictionary:
	var step: Dictionary = engine.pending_scenes.get(thread_id, {})
	return step if str(step.get("kind", "")) == "live_scene" else {}

static func get_pending_live_choice(engine, thread_id: String) -> Dictionary:
	var choice: Dictionary = engine.pending_choices.get(thread_id, {})
	return choice if not str(choice.get("live", "")).is_empty() else {}

static func get_pending_vn(engine, thread_id: String) -> Dictionary:
	var step: Dictionary = engine.pending_scenes.get(thread_id, {})
	return step if str(step.get("kind", "")) == "vn_scene" else {}

static func vn_resume(engine, thread_id: String) -> Dictionary:
	var step: Dictionary = engine.get_pending_vn(thread_id)
	var progress: Dictionary = engine.vn_progress.get(thread_id, {})
	var cursor:= 0
	if not step.is_empty() and str(progress.get("id", "")) == str(step.get("id", "")):
		cursor = clampi(int(progress.get("cursor", 0)), 0, (step.get("lines", []) as Array).size())
	return {"step": step, "cursor": cursor, "resume": cursor > 0}

static func live_media(step: Dictionary) -> Array:
	var used:= {}
	for line in step.get("lines", []):
		used[int((line as Dictionary).get("slide", 0))] = true
	var out: Array = []
	for slide in step.get("slides", []):
		var media_id:= str((slide as Dictionary).get("media_id", ""))
		if used.has(int((slide as Dictionary).get("n", 0))) and not media_id.is_empty() and not out.has(media_id):
			out.append(media_id)
	return out

static func live_resume(engine, thread_id: String) -> Dictionary:
	var step: Dictionary = engine.get_pending_live(thread_id)
	var live_id:= str(step.get("id", ""))
	if live_id.is_empty():
		live_id = str(engine.get_pending_live_choice(thread_id).get("live", ""))
	var progress: Dictionary = engine.live_progress.get(thread_id, {})
	var out:= {"step": step, "cursor": 0, "clock_s": 0, "earlier": [], "resume": false}
	if live_id.is_empty() or str(progress.get("id", "")) != live_id:
		return out
	out["clock_s"] = maxi(int(progress.get("clock_s", 0)), 0)
	var refs: Array = (progress.get("trail", []) as Array).duplicate()
	if step.is_empty():

		var last: Dictionary = engine._live_part_at(progress.get("at", []), live_id)
		if last.is_empty(): return out
		out["step"] = last
		out["cursor"] = (last.get("lines", []) as Array).size()

	elif int(progress.get("part", -1)) == int(step.get("part", 0)):
		out["cursor"] = clampi(int(progress.get("cursor", 0)), 0, (step.get("lines", []) as Array).size())
	else:
		refs = []
		out["clock_s"] = 0
	var earlier: Array = []
	for ref in refs:
		var part: Dictionary = engine._live_part_at(ref, live_id)
		if not part.is_empty(): earlier.append_array(part.get("lines", []))
	out["earlier"] = earlier
	out["resume"] = int(out["cursor"]) > 0 or not earlier.is_empty()
	return out

static func _live_part_at(engine, ref: Variant, live_id: String) -> Dictionary:
	if not ref is Array or (ref as Array).size() != 2: return {}
	var steps: Array = engine.repository.get_block(str(ref[0]))
	var index:= int(ref[1])
	if index < 0 or index >= steps.size(): return {}
	var part: Dictionary = steps[index]
	if str(part.get("kind", "")) != "live_scene" or str(part.get("id", "")) != live_id: return {}
	return part

static func is_profile_masked(engine, profile_id: String) -> bool:
	var flag:= str(engine.repository.get_profile(profile_id).get("unknown_until", ""))
	return not flag.is_empty() and not bool(engine.flags.get(flag, false))

static func get_profile_name(engine, profile_id: String) -> String:
	if bool(engine.repository.get_profile(profile_id).get("player", false)):
		return (engine.player_first_name + " " + engine.player_last_name).strip_edges()
	if engine.is_profile_masked(profile_id):
		return TextCatalogScript.content_field(engine.repository.get_profile(profile_id), "unknown_name", "?")

	return TextCatalogScript.content_field(engine.repository.get_profile(profile_id), "name", profile_id)

static func get_profile_avatar(engine, profile_id: String) -> String:
	if engine.is_profile_masked(profile_id): return ""
	return str(engine.repository.get_profile(profile_id).get("avatar", ""))

static func get_thread_title(engine, thread_id: String) -> String:
	var names: Array[String] = []
	for participant in engine.repository.get_thread(thread_id).get("participants", []):
		var profile: Dictionary = engine.repository.get_profile(str(participant))
		if not bool(profile.get("player", false)):
			names.append(engine.get_profile_name(str(participant)))
	return ", ".join(names) if not names.is_empty() else "Conversation"

static func thread_block(engine, thread_id: String) -> String:
	return str(engine.thread_state.get(thread_id, {}).get("block", ""))

static func peek_next(engine, thread_id: String) -> Dictionary:
	var state: Dictionary = engine.thread_state.get(thread_id, {})
	var steps: Array = engine.repository.get_block(str(state.get("block", "")))
	var cursor:= int(state.get("cursor", 0))
	return engine._with_variant(steps[cursor]) if cursor >= 0 and cursor < steps.size() else {}

static func _with_variant(engine, step: Dictionary) -> Dictionary:
	if not step.has("variant"): return step
	var variant: Variant = step.get("variant")
	var out:= step.duplicate()
	out.erase("variant")
	if variant is Dictionary and engine.flag_on(str((variant as Dictionary).get("flag", ""))):
		for key in variant:
			if str(key) != "flag": out[key] = variant[key]
	return out

static func is_player_sender(engine, sender_id: String) -> bool:
	return bool(engine.repository.get_profile(sender_id).get("player", false))

static func _any_delay_pending(engine) -> bool:
	var now:= Time.get_unix_time_from_system()
	for thread in engine.pending_delays.keys():
		if now < float(engine.pending_delays[thread]):
			return true
	return false

static func day_id_for(engine, number: int) -> String:
	var days: Array = engine.repository.get_days()
	var index:= number - 1
	return str(days[index].get("id", "")) if index >= 0 and index < days.size() else ""

static func day_number_for(engine, id: String) -> int:
	return engine.repository.day_index(id) + 1

static func has_reached_day(engine, id: String) -> bool:
	return engine.reached_days.has(id)

static func thread_clock(engine, thread_id: String) -> String:
	return str(engine.thread_clocks.get(thread_id, engine.clock))

static func is_free_thread(engine, thread_id: String) -> bool:
	if not engine.repository.free_threads().has(thread_id):
		return false

	var gates: Array[String] = engine.repository.free_after_flags()
	if gates.is_empty(): return true
	for gate in gates:
		if bool(engine.flags.get(gate, false)): return true
	return false

static func _time_of_minutes(total: int) -> String:
	var wrapped:= posmod(total, 1440)
	return "%02d:%02d" % [int(wrapped / 60), wrapped % 60]

static func can_disarm_quest(engine, quest_id: String) -> bool:
	return not engine.started_quests.has(quest_id)

static func is_quest_started(engine, quest_id: String) -> bool:
	return engine.started_quests.has(quest_id)

static func is_step_started(engine, step_id: String) -> bool:
	return engine.started_steps.has(step_id)

static func is_quest_armed(engine, quest_id: String) -> bool:
	return engine.armed_quests.has(quest_id)

static func armed_quest_time(engine, quest_id: String) -> String:
	return str(engine.armed_quests.get(quest_id, {}).get("time", ""))

static func next_stop_step(engine, thread_id: String) -> Dictionary:
	var state: Dictionary = engine.thread_state.get(thread_id, {})
	var steps: Array = engine.repository.get_block(str(state.get("block", "")))
	var cursor:= int(state.get("cursor", 0))
	while cursor >= 0 and cursor < steps.size():
		var step: Dictionary = steps[cursor]
		match str(step.get("kind", "")):
			"activate", "clock_sync", "clock", "effect":
				cursor += 1
			"await_flag":

				if bool(engine.flags.get(str(step.get("flag", "")), false)):
					cursor += 1
				else:
					return step
			"delay":
				if float(step.get("seconds", 1.0)) <= 0.0:
					cursor += 1
				else:
					return step
			_:
				return step
	return {}

static func dead_route_flags(engine) -> Dictionary:
	return engine.dead_route_flags_in(engine.flags)

static func dead_flags(engine) -> Dictionary:
	return engine.dead_flags_in(engine.repository.quests if engine.repository != null else [], engine.flags)

static func dead_steps(engine, quest: Dictionary) -> Dictionary:
	return engine.dead_steps_in(quest, engine.dead_flags(), engine.flags)

static func dead_route_flags_in(taken: Dictionary) -> Dictionary:
	var dead:= {}
	for fork in ROUTE_FORKS:
		var chosen:= false
		for flag in fork:
			if bool(taken.get(flag, false)): chosen = true
		if not chosen: continue
		for flag in fork:
			if not bool(taken.get(flag, false)): dead[flag] = true
	return dead

static func dead_flags_in(quests: Array, taken: Dictionary) -> Dictionary:
	var dead:= dead_route_flags_in(taken)
	if dead.is_empty(): return dead
	var grew:= true
	while grew:
		grew = false
		for quest in quests:
			for step_id in _dead_walk(quest, dead, taken):
				var done:= _done_flag_of(quest, str(step_id))
				if done.is_empty() or dead.has(done) or bool(taken.get(done, false)): continue
				dead[done] = true
				grew = true
	return dead

static func _done_flag_of(quest: Dictionary, step_id: String) -> String:
	for raw in quest.get("steps", []):
		if str((raw as Dictionary).get("id", "")) == step_id: return str((raw as Dictionary).get("done_flag", ""))
	return ""

static func step_killed(step: Dictionary, dead: Dictionary) -> bool:
	for requirement in step.get("requirements", []):
		var flag:= str((requirement as Dictionary).get("flag", ""))
		if bool((requirement as Dictionary).get("value", true)) and dead.has(flag): return true
	return false

static func _route_alive(step: Dictionary, taken: Dictionary) -> bool:
	for requirement in step.get("requirements", []):
		var flag:= str((requirement as Dictionary).get("flag", ""))
		if not bool((requirement as Dictionary).get("value", true)) or not bool(taken.get(flag, false)): continue
		for fork in ROUTE_FORKS:
			if (fork as Array).has(flag): return true
	return false

static func _dead_walk(quest: Dictionary, dead: Dictionary, taken: Dictionary) -> Dictionary:
	var out:= {}
	if dead.is_empty(): return out
	var cascading:= false
	for raw in quest.get("steps", []):
		var step: Dictionary = raw
		if step_killed(step, dead):
			out[str(step.get("id", ""))] = true
			cascading = true
		elif _route_alive(step, taken):
			cascading = false
		elif cascading:
			out[str(step.get("id", ""))] = true
	return out

static func dead_steps_in(quest: Dictionary, dead: Dictionary, taken: Dictionary) -> Dictionary:
	return _dead_walk(quest, dead, taken)

static func is_step_dead(engine, quest: Dictionary, step: Dictionary) -> bool:
	return engine.dead_steps(quest).has(str(step.get("id", "")))

static func next_quest_step(engine, quest: Dictionary) -> Dictionary:
	var dead: Dictionary = engine.dead_steps(quest)
	for step in quest.get("steps", []):
		if dead.has(str((step as Dictionary).get("id", ""))): continue
		var done:= str(step.get("done_flag", ""))
		if done.is_empty() or not bool(engine.flags.get(done, false)):
			return step
	return {}

static func next_appointment_time(engine) -> String:
	var today: String = engine._next_today_time()
	if not today.is_empty(): return today
	var best:= ""
	for entry in engine.armed_quests.values():
		var at:= str(entry.get("time", ""))
		if at.is_empty() or int(entry.get("day", engine.day)) <= engine.day: continue
		if best.is_empty() or engine.minutes_of(at) < engine.minutes_of(best): best = at
	return best

static func _next_today_time(engine) -> String:
	var best:= ""
	for entry in engine.armed_quests.values():
		var at:= str(entry.get("time", ""))
		if at.is_empty() or engine.minutes_of(at) <= engine.minutes_of(engine.clock): continue
		if int(entry.get("day", engine.day)) > engine.day: continue
		if best.is_empty() or engine.minutes_of(at) < engine.minutes_of(best): best = at
	return best

static func minutes_of(value: String) -> int:
	var parts:= value.split(":")
	return (int(parts[0]) * 60 + int(parts[1])) if parts.size() >= 2 else 0

static func date_dict(engine, index:= 0) -> Dictionary:
	var start:= str(engine.repository.story.get("start_date", ""))
	if start.is_empty(): return {}
	var base:= int(Time.get_unix_time_from_datetime_string(start + "T00:00:00"))
	var wanted:= maxi(index if index > 0 else engine.day, 1)
	return Time.get_datetime_dict_from_unix_time(base + (wanted - 1) * DAY_SECONDS)

static func date_label(engine, index:= 0) -> String:
	var parts: Dictionary = engine.date_dict(index)
	if parts.is_empty(): return ""
	var months: Array = MONTHS.get(UiPreferencesScript.get_language_id(), MONTHS["en"])
	var day_number:= int(parts.get("day", 1))
	var month_name: String = months[int(parts.get("month", 1)) - 1]
	var year:= int(parts.get("year", 2026))

	if UiPreferencesScript.get_language_id() in ["es", "pt_br"]:
		return "%d de %s de %d" % [day_number, month_name, year]
	return "%d %s %d" % [day_number, month_name, year]

static func date_short(engine, index:= 0) -> String:
	var parts: Dictionary = engine.date_dict(index)
	if parts.is_empty(): return ""
	return "%02d/%02d/%04d" % [int(parts.get("day", 1)), int(parts.get("month", 1)), int(parts.get("year", 2026))]

static func _thread_player_id(engine, thread_id: String) -> String:
	for participant in engine.repository.get_thread(thread_id).get("participants", []):
		if bool(engine.repository.get_profile(str(participant)).get("player", false)):
			return str(participant)
	return str(engine.repository.story.get("player_profile", "mc_main"))

static func get_activity_rank(engine, thread_id: String) -> int:
	return int(engine.activity_order.get(thread_id, 0))

static func requirements_met(engine, requirements: Array) -> bool:
	return engine._requirements_match(requirements)

static func flag_on(engine, flag: String) -> bool:
	if bool(engine.flags.get(flag, false)): return true
	if flag == PROLOGUE_DONE_FLAG:
		for end in PROLOGUE_ENDS:
			if bool(engine.flags.get(end, false)): return true
	return false

static func _requirements_match(engine, requirements: Array) -> bool:
	for requirement in requirements:
		if requirement.has("flag") and engine.flag_on(str(requirement.flag)) != bool(requirement.get("value", true)):
			return false

		if requirement.has("var"):
			var value:= int(engine.variables.get(str(requirement.get("var", "")), 0))
			if requirement.has("min") and value < int(requirement.get("min", 0)): return false
			if requirement.has("max") and value > int(requirement.get("max", 0)): return false
	return true

static func snapshot(engine) -> Dictionary:
	return {
		"schema": 1,
		"thread_state": engine.thread_state,
		"histories": engine.histories,
		"unlocked_threads": engine.unlocked_threads,
		"unlocked_media": engine.unlocked_media,
		"favorite_media": engine.favorite_media,
		"viewed_media": engine.viewed_media,
		"flags": engine.flags,
		"choices": engine.choices,
		"pending_choices": engine.pending_choices,
		"pending_monologues": engine.pending_monologues,
		"pending_scenes": engine.pending_scenes,
		"live_progress": engine.live_progress,
		"vn_progress": engine.vn_progress,
		"pending_payments": engine.pending_payments,
		"pending_links": engine.pending_links,
		"pending_waits": engine.pending_waits,
		"pending_inputs": engine.pending_inputs,
		"pending_delays": engine.pending_delays.duplicate(true),
		"variables": engine.variables,
		"clock": engine.clock,
		"thread_clocks": engine.thread_clocks,
		"day": engine.day,
		"day_id": engine.day_id,
		"reached_days": engine.reached_days,
		"armed_quests": engine.armed_quests,
		"started_quests": engine.started_quests,
		"started_steps": engine.started_steps,
		"view_seen_counts": engine.view_seen_counts.duplicate(true),
		"view_released_upto": engine.view_released_upto.duplicate(true),
		"activity_order": engine.activity_order,
		"age_confirmed": engine.age_confirmed,
		"ending_seen_version": engine.ending_seen_version,
		"player_first_name": engine.player_first_name,
		"player_last_name": engine.player_last_name,
	}

static func _restore_view_counts(engine, target: Dictionary, raw: Variant) -> void:
	target.clear()
	var sizes: Dictionary = {}
	for thread in engine.histories.keys():
		sizes[str(thread)] = (engine.histories[thread] as Array).size()
	var source: Dictionary = raw if raw is Dictionary else {}
	if source.is_empty():
		for key in sizes.keys():
			target[key] = int(sizes[key])
		return
	for thread in source.keys():
		var key:= str(thread)
		if not sizes.has(key): continue
		target[key] = clampi(int(source[thread]), 0, int(sizes[key]))

static func _unique_strings(engine, values: Array) -> Array[String]:
	var result: Array[String] = []
	for value in values:
		var text:= str(value)
		if not text.is_empty() and not result.has(text): result.append(text)
	return result
