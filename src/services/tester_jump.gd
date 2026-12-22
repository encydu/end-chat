class_name TesterJump
































const PrologueSkipScript = preload("res://src/services/prologue_skip.gd")
const JumpChoicesScript = preload("res://src/services/jump_choices.gd")
const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const ContentAudienceScript = preload("res://src/services/content_audience.gd")
const JournalScript = preload("res://src/services/game_journal.gd")
const LivestreamStore = preload("res://src/domain/livestream_state.gd")

const MIRA_LIVE_WATCHED: = "mira_live_watched"
const MIRA_LIVE_HEART: = "mira_live_coeur"












const MAX_PASSES: = 200000



static func is_available() -> bool:
	return OS.has_feature("debug") or OS.has_feature("editor")















const AUDIENCES: = ["public", "incoming", "supporter", "playtest"]

static func audience_of(step: Dictionary) -> String:






	var shipped: = ContentAudienceScript.step_audience(str(step.get("id", "")))
	if not shipped.is_empty(): return shipped
	var declared: = str(step.get("audience", ""))
	return declared if AUDIENCES.has(declared) else ""





const RANKS: = {"public": 0, "incoming": 1, "supporter": 2, "playtest": 3}

static func scope_rank(scope: String) -> int:
	if scope == "premium": return 1
	return int(RANKS.get(scope, 0))



static func player_scope() -> String:
	return "public"












static func catalogue_of(engine: StoryEngine, quest_id: String) -> Array:
	var mounted: = steps_of(engine, quest_id)
	var shipped: Array = ContentAudienceScript.catalogue(quest_id)
	var place: = {}
	for i in shipped.size():
		place[str((shipped[i] as Dictionary).get("id", ""))] = i
	var rows: Array = []
	var listed: = {}
	var cursor: = 0
	var dead: = dead_of(engine, quest_id)
	var dead_flags: Dictionary = engine.dead_route_flags() if engine != null else {}
	for index in mounted.size():
		var step: Dictionary = mounted[index]
		var id: = str(step.get("id", ""))
		if place.has(id):
			while cursor < int(place[id]):
				_list_missing(rows, listed, shipped[cursor], dead_flags)
				cursor += 1
			cursor = maxi(cursor, int(place[id]) + 1)
		listed[id] = true
		rows.append({"id": id, "step": step, "audience": audience_of(step), "mounted": true, "index": index, "dead": dead.has(id)})
	while cursor < shipped.size():
		_list_missing(rows, listed, shipped[cursor], dead_flags)
		cursor += 1
	return rows




static func _list_missing(rows: Array, listed: Dictionary, raw: Variant, dead_flags: Dictionary = {}) -> void :
	if not (raw is Dictionary): return
	var entry: Dictionary = raw
	var id: = str(entry.get("id", ""))
	if id.is_empty() or listed.has(id): return
	listed[id] = true
	var dead: = false
	for flag in entry.get("routes", []):
		if dead_flags.has(str(flag)): dead = true
	rows.append({"id": id, "step": entry, "audience": audience_of(entry), "mounted": false, "index": -1, "dead": dead})






static func access_of(row: Dictionary, scope: String) -> String:
	if bool(row.get("dead", false)): return "route"
	if bool(row.get("mounted", false)): return "open"
	var needed: = str(row.get("audience", ""))
	if needed.is_empty(): needed = "incoming"
	return "pending" if scope_rank(scope) >= scope_rank(needed) else "locked"




static func steps_of(engine: StoryEngine, quest_id: String) -> Array:
	if engine == null or engine.repository == null: return []
	for quest in engine.repository.quests:
		if str((quest as Dictionary).get("id", "")) == quest_id:
			return (quest as Dictionary).get("steps", [])
	return []


static func quest_of(engine: StoryEngine, quest_id: String) -> Dictionary:
	if engine == null or engine.repository == null: return {}
	for quest in engine.repository.quests:
		if str((quest as Dictionary).get("id", "")) == quest_id:
			return quest
	return {}




static func dead_of(engine: StoryEngine, quest_id: String) -> Dictionary:
	var quest: = quest_of(engine, quest_id)
	return engine.dead_steps(quest) if not quest.is_empty() else {}





static func position(engine: StoryEngine, quest_id: String) -> int:
	var steps: = steps_of(engine, quest_id)
	var dead: = dead_of(engine, quest_id)
	for index in steps.size():
		var step: Dictionary = steps[index]
		if dead.has(str(step.get("id", ""))): continue
		var flag: = str(step.get("done_flag", ""))
		if flag.is_empty() or not bool(engine.flags.get(flag, false)):
			return index
	return steps.size()


static func played_count(engine: StoryEngine, quest_id: String) -> int:
	var steps: = steps_of(engine, quest_id)
	var dead: = dead_of(engine, quest_id)
	var count: = 0
	for index in mini(position(engine, quest_id), steps.size()):
		if not dead.has(str((steps[index] as Dictionary).get("id", ""))): count += 1
	return count


static func step_title(step: Dictionary) -> String:
	return TextCatalogScript.content_field(step, "title", str(step.get("id", "")))










const ROUTE_TAGS: = {
	"route_catfish": "Catfish", "lina_route_ntr": "Catfish", 
	"lina_route_nts": "Catfish · NTR", "route_ntr": "NTR", "route_nts": "NTS", 

	"catfish_hello": "Catfish", "lina_jour4_done": "Catfish", 

	"laura_route_slow_romance": "Romance", "laura_route_domination": "Domination", 
}

static func route_tag(steps: Array, step: Dictionary) -> String:
	var by_done: = {}
	for raw in steps:
		var done: = str((raw as Dictionary).get("done_flag", ""))
		if not done.is_empty(): by_done[done] = raw
	var current: = step
	for _hop in steps.size() + 1:
		var needs: Array = current.get("requirements", [])
		var parent: Dictionary = {}
		for requirement in needs:
			var flag: = str((requirement as Dictionary).get("flag", ""))
			if ROUTE_TAGS.has(flag) and bool((requirement as Dictionary).get("value", true)): return str(ROUTE_TAGS[flag])
			if parent.is_empty() and by_done.has(flag): parent = by_done[flag]
		if parent.is_empty(): return ""
		current = parent
	return ""


static func step_title_with_route(steps: Array, step: Dictionary) -> String:
	var tag: = route_tag(steps, step)
	return step_title(step) if tag.is_empty() else "%s (%s)" % [step_title(step), tag]

















static func jump_to(engine: StoryEngine, device_id: String, quest_id: String, step_index: int) -> Dictionary:
	var plan: = begin_jump(engine, device_id, quest_id, step_index)
	while step_jump(plan, MAX_PASSES):
		pass
	return finish_jump(plan)








static func begin_jump(engine: StoryEngine, device_id: String, quest_id: String, step_index: int, interactive: bool = false) -> Dictionary:
	var plan: = {
		"engine": engine, "device": device_id, "quest": quest_id, "wanted": 0, 
		"queue": [], "current": {}, "current_passes": 0, "done_count": 0, "total": 0, 
		"report": {"ok": false, "passes": 0, "played": {}, "played_steps": [], "manquees": []}, 
		"aborted": false, "finished": false, 
		"interactive": interactive, "pending_choice": {}, "answered_choices": {}, 
	}
	if engine == null or engine.repository == null:
		plan["aborted"] = true
		return plan
	var wanted: = clampi(step_index, 0, steps_of(engine, quest_id).size())
	plan["wanted"] = wanted



	var targets: = {}
	for quest in engine.repository.quests:
		var id: = str((quest as Dictionary).get("id", ""))
		targets[id] = wanted if id == quest_id else position(engine, id)

	JournalScript.write("tester", "jump to %s step %d" % [quest_id, wanted], {
		"depuis": position(engine, quest_id), "day": engine.day, "time": engine.clock})






	var taken: = _route_state(engine, quest_id, wanted)
	var dead_flags: Dictionary = StoryEngine.dead_flags_in(engine.repository.quests, taken)




	var pulled: = {}
	_raise_needed_targets(engine, targets, quest_id, wanted, dead_flags, taken, pulled)
	(plan["report"] as Dictionary)["pulled_back"] = pulled
	for id in pulled:
		var entry: Dictionary = pulled[id]
		JournalScript.write("tester", "recule aussi %s" % id, {
			"de": entry["from"], "at": entry["to"], "devant": entry["step"], 
			"parce qu'il attend": "%s/%s" % [entry["needs_quest"], entry["needs"]]})
	var queue: Array = []
	for quest in engine.repository.quests:
		var id: = str((quest as Dictionary).get("id", ""))
		var steps: = steps_of(engine, id)
		var dead: Dictionary = StoryEngine.dead_steps_in(quest, dead_flags, taken)
		(plan["report"]["played"] as Dictionary)[id] = 0
		for index in mini(int(targets.get(id, 0)), steps.size()):
			var step: Dictionary = steps[index]
			if dead.has(str(step.get("id", ""))): continue
			queue.append({"quest": id, "step": step})


			for requirement in step.get("requirements", []):
				var flag: = str((requirement as Dictionary).get("flag", ""))
				if flag.contains("_route_") and bool((requirement as Dictionary).get("value", true)): taken[flag] = true
	queue = _ordered_by_needs(queue)
	var route_flags: Array = taken.keys()
	plan["replay_choices"] = engine.choices.duplicate(true)
	plan["choice_analysis"] = JumpChoicesScript.targets(engine, targets, taken) if interactive else {}
	plan["queue"] = queue
	plan["total"] = queue.size()
	plan["route_flags"] = route_flags

	engine.reset()



	LivestreamStore.load_save_data({})
	if interactive:
		plan["prologue"] = true
		return plan
	var prologue: Dictionary = PrologueSkipScript.skip(engine, device_id, {}, route_flags, plan["replay_choices"])
	(plan["report"] as Dictionary)["passes"] = int(prologue.get("passes", 0))
	if not bool(prologue.get("ok", false)):
		JournalScript.write_problem("tester", "jump aborted: the prologue could not play")
		plan["aborted"] = true
		return plan
	plan["queue"] = queue
	plan["total"] = queue.size()
	plan["route_flags"] = route_flags
	return plan










static func _route_state(engine: StoryEngine, quest_id: String, wanted: int) -> Dictionary:
	var wanted_flags: = route_flags_of(engine, quest_id, wanted)
	var taken: = {}
	var named: = {}
	for i in StoryEngine.ROUTE_FORKS.size():
		var fork: Array = StoryEngine.ROUTE_FORKS[i]
		for flag in fork:
			if wanted_flags.has(str(flag)): named[i] = true
		for flag in fork:
			var on: = wanted_flags.has(str(flag)) if named.has(i) else bool(engine.flags.get(str(flag), false))
			if on: taken[str(flag)] = true
	for flag in wanted_flags:
		taken[str(flag)] = true
	var steps: = steps_of(engine, quest_id)
	if steps.is_empty(): return taken
	var target: Dictionary = steps[mini(wanted, steps.size() - 1)]
	var quests: Array = engine.repository.quests
	var quest: = quest_of(engine, quest_id)
	var target_id: = str(target.get("id", ""))
	if not StoryEngine.dead_steps_in(quest, StoryEngine.dead_flags_in(quests, taken), taken).has(target_id): return taken
	for i in StoryEngine.ROUTE_FORKS.size():
		if named.has(i): continue
		var fork: Array = StoryEngine.ROUTE_FORKS[i]
		for flag in fork:
			var candidate: = taken.duplicate()
			for other in fork: candidate.erase(str(other))
			candidate[str(flag)] = true
			if not StoryEngine.dead_steps_in(quest, StoryEngine.dead_flags_in(quests, candidate), candidate).has(target_id): return candidate
	return taken


















static func _raise_needed_targets(engine: StoryEngine, targets: Dictionary, quest_id: String, wanted: int, dead_flags: Dictionary = {}, taken: Dictionary = {}, pulled: Dictionary = {}) -> void :
	var original: = targets.duplicate()
	var capped: = {}
	for _pass in 6:
		var changed: = false
		for quest in engine.repository.quests:
			var id: = str((quest as Dictionary).get("id", ""))
			var steps: = steps_of(engine, id)
			var dead: Dictionary = StoryEngine.dead_steps_in(quest, dead_flags, taken)
			var upto: = mini(int(targets.get(id, 0)), steps.size())
			if id == quest_id: upto = mini(wanted + 1, steps.size())
			for index in upto:
				var step: Dictionary = steps[index]
				if dead.has(str(step.get("id", ""))): continue
				var needs: Dictionary = needs_of(step, engine, dead_flags, taken)
				if needs.is_empty(): continue
				var other: = str(needs.get("quest", ""))
				var other_steps: = steps_of(engine, other)
				var j: = -1
				for k in other_steps.size():
					if str((other_steps[k] as Dictionary).get("id", "")) == str(needs.get("step", "")): j = k
				if j < 0: continue


				var held: = other == quest_id or capped.has(other)
				if id != quest_id and held and j >= int(targets.get(other, 0)):
					if index < int(targets.get(id, 0)):
						targets[id] = index
						capped[id] = true
						changed = true
						if index < int(original.get(id, 0)):
							pulled[id] = {"from": int(original.get(id, 0)), "to": index, "step": str(step.get("id", "")), 
								"needs_quest": other, "needs": str(needs.get("step", ""))}
					break

				if other == quest_id: continue
				if j + 1 > int(targets.get(other, 0)) and not capped.has(other):
					targets[other] = j + 1
					changed = true
		if not changed: break




static func pulled_back_by(engine: StoryEngine, quest_id: String, step_index: int) -> Dictionary:
	if engine == null or engine.repository == null: return {}
	var wanted: = clampi(step_index, 0, steps_of(engine, quest_id).size())
	var targets: = {}
	for quest in engine.repository.quests:
		var id: = str((quest as Dictionary).get("id", ""))
		targets[id] = wanted if id == quest_id else position(engine, id)
	var taken: = _route_state(engine, quest_id, wanted)
	var dead_flags: Dictionary = StoryEngine.dead_flags_in(engine.repository.quests, taken)
	var pulled: = {}
	_raise_needed_targets(engine, targets, quest_id, wanted, dead_flags, taken, pulled)
	return pulled





static func _ordered_by_needs(queue: Array) -> Array:
	var out: Array = queue.duplicate()
	var guard: = 0
	while guard < 64:
		guard += 1
		var moved: = false
		for i in out.size():
			var at: = -1
			var other: = ""



			for needs_raw in needs_list(((out[i] as Dictionary)["step"] as Dictionary)):
				var needs: Dictionary = needs_raw
				for j in out.size():
					var entry: Dictionary = out[j]
					if str(entry["quest"]) == str(needs.get("quest", "")) and str((entry["step"] as Dictionary).get("id", "")) == str(needs.get("step", "")):
						at = j;other = str(needs.get("quest", ""))
				if at >= 0: break
			if at < 0: continue
			if at <= i: continue
			var block: Array = []
			var rest: Array = []
			for j in out.size():
				var entry: Dictionary = out[j]
				if j > i and j <= at and str(entry["quest"]) == other: block.append(entry)
				elif j >= i: rest.append(entry)
			out = out.slice(0, i) + block + rest
			moved = true
			break
		if not moved: break
	return out




static func needs_list(step: Dictionary) -> Array:
	var raw: Variant = step.get("needs_step", {})
	if raw is Array: return raw
	if raw is Dictionary and not (raw as Dictionary).is_empty():


		var main: Dictionary = (raw as Dictionary).duplicate()
		var others: Array = main.get("or", [])
		main.erase("or")
		return [main] + others
	return []



static func needs_of(step: Dictionary, engine: StoryEngine, dead_flags: Dictionary = {}, taken: Dictionary = {}) -> Dictionary:
	var candidates: = needs_list(step)
	if candidates.is_empty(): return {}
	for raw in candidates:
		var needs: Dictionary = raw
		var other: = quest_of(engine, str(needs.get("quest", "")))
		if other.is_empty(): continue
		var dead: Dictionary = StoryEngine.dead_steps_in(other, dead_flags, taken)
		if not dead.has(str(needs.get("step", ""))): return needs
	return candidates[0]




static func route_flags_of(engine: StoryEngine, quest_id: String, wanted: int) -> Array:
	var steps: = steps_of(engine, quest_id)
	if steps.is_empty(): return []
	var target_index: = mini(wanted, steps.size() - 1)


	if wanted >= steps.size():
		var dead: = dead_of(engine, quest_id)
		while target_index > 0 and dead.has(str((steps[target_index] as Dictionary).get("id", ""))):
			target_index -= 1
	var by_done: = {}
	for raw in steps:
		var done: = str((raw as Dictionary).get("done_flag", ""))
		if not done.is_empty(): by_done[done] = raw
	var pending: Array = [steps[target_index]]
	var visited: = {}
	var out: = []
	while not pending.is_empty():
		var target: Dictionary = pending.pop_front()
		var id: = str(target.get("id", ""))
		if visited.has(id): continue
		visited[id] = true
		for raw in target.get("requirements", []):
			var requirement: Dictionary = raw
			if not bool(requirement.get("value", true)): continue
			var flag: = str(requirement.get("flag", ""))
			if flag.contains("_route_") and not out.has(flag): out.append(flag)
			if by_done.has(flag): pending.append(by_done[flag])
	return out


static func step_jump(plan: Dictionary, budget: int = 400) -> bool:
	if bool(plan.get("aborted", false)) or bool(plan.get("finished", false)): return false
	if not (plan.get("pending_choice", {}) as Dictionary).is_empty(): return true
	var engine: StoryEngine = plan["engine"]
	var device_id: = str(plan["device"])
	var queue: Array = plan["queue"]
	var report: Dictionary = plan["report"]
	var spent: = 0
	while bool(plan.get("prologue", false)) and spent < budget:
		if PrologueSkipScript.is_done(engine):
			plan["prologue"] = false
			break
		PrologueSkipScript.prepare_second_line(engine, device_id)
		var moved: = _one_pass(engine, device_id, plan.get("route_flags", []), plan)
		if not (plan.get("pending_choice", {}) as Dictionary).is_empty(): return true
		spent += 1
		report["passes"] = int(report.get("passes", 0)) + 1
		if not moved or int(report["passes"]) >= MAX_PASSES:
			plan["aborted"] = true
			return false
	if bool(plan.get("prologue", false)): return true
	while spent < budget:
		var current: Dictionary = plan["current"]
		if current.is_empty():
			if queue.is_empty(): return false
			current = queue.pop_front()
			plan["current"] = current
			plan["current_passes"] = 0
			var step: Dictionary = current["step"]
			var done: = str(step.get("done_flag", ""))


			if done.is_empty() or bool(engine.flags.get(done, false)):
				_step_done(plan, true)
				continue
			engine.arm_quest(str(current["quest"]), step)
		var done_flag: = str((current["step"] as Dictionary).get("done_flag", ""))
		var finished: = bool(engine.flags.get(done_flag, false))
		var stuck: = false
		while spent < budget and not finished:
			if int(plan["current_passes"]) >= MAX_PASSES:
				stuck = true
				break
			spent += 1
			plan["current_passes"] = int(plan["current_passes"]) + 1
			report["passes"] = int(report["passes"]) + 1


			var moved: = _one_pass(engine, device_id, plan.get("route_flags", []), plan)
			if not (plan.get("pending_choice", {}) as Dictionary).is_empty(): return true
			if moved: pass
			elif engine.pump_quests(): pass
			elif engine.skip_ahead(): pass
			else:
				stuck = true
			finished = bool(engine.flags.get(done_flag, false))
			if stuck and not finished: break
		if finished:
			_step_done(plan, true)
		elif stuck:


			_step_done(plan, false)
			var quest_id: = str(current["quest"])
			var kept: Array = []
			for entry in queue:
				if str((entry as Dictionary).get("quest", "")) != quest_id: kept.append(entry)
			plan["queue"] = kept
			queue = kept
	return not queue.is_empty() or not (plan["current"] as Dictionary).is_empty()

static func _step_done(plan: Dictionary, ok: bool) -> void :
	var current: Dictionary = plan["current"]
	var report: Dictionary = plan["report"]
	var quest_id: = str(current["quest"])
	if ok:
		(report["played"] as Dictionary)[quest_id] = int((report["played"] as Dictionary).get(quest_id, 0)) + 1
		(report["played_steps"] as Array).append(str((current["step"] as Dictionary).get("id", "")))
	else:
		(report["manquees"] as Array).append(str((current["step"] as Dictionary).get("id", "")))
	plan["done_count"] = int(plan["done_count"]) + 1
	plan["current"] = {}
	plan["current_passes"] = 0


static func finish_jump(plan: Dictionary) -> Dictionary:
	var report: Dictionary = plan["report"]
	if bool(plan.get("aborted", false)) or bool(plan.get("finished", false)): return report
	plan["finished"] = true
	var engine: StoryEngine = plan["engine"]
	var quest_id: = str(plan["quest"])
	var wanted: = int(plan["wanted"])



	var photos: = 0
	var played_ids: = {}
	for step_id in report.get("played_steps", []):
		played_ids[str(step_id)] = true
	for quest in engine.repository.quests:
		for step in steps_of(engine, str((quest as Dictionary).get("id", ""))):
			if played_ids.has(str((step as Dictionary).get("id", ""))):
				photos += _unlock_step_media(engine, step)
	if photos > 0:
		JournalScript.write("tester", "photos of past appointments", {"unlocked": photos})
		engine.changed.emit()




	var at: = position(engine, quest_id)
	var landed: = at == wanted
	if at > wanted:
		landed = true
		var dead: = dead_of(engine, quest_id)
		var steps: = steps_of(engine, quest_id)
		for index in range(wanted, mini(at, steps.size())):
			if not dead.has(str((steps[index] as Dictionary).get("id", ""))): landed = false
	report["ok"] = (report["manquees"] as Array).is_empty() and landed
	JournalScript.write("tester", "saut %s" % ("ok" if report["ok"] else "incomplete"), {
		"quest": quest_id, "step": wanted, "passes": int(report["passes"]), 
		"missed": str(report["manquees"]), "day": engine.day, "time": engine.clock})
	return report



static func progress_of(plan: Dictionary) -> Dictionary:
	var current: Dictionary = plan.get("current", {})
	var label: = ""
	var quest: = ""
	if not current.is_empty():
		label = step_title(current["step"])
		quest = str(current["quest"])
	return {"done": int(plan.get("done_count", 0)), "total": int(plan.get("total", 0)), "step": label, "quest": quest}







static func step_media(engine: StoryEngine, step: Dictionary) -> Array:
	var found: Array = []
	if engine == null or engine.repository == null: return found
	var own: = str(step.get("block", ""))
	var starts: = {}
	for quest in engine.repository.quests:
		for other in (quest as Dictionary).get("steps", []):
			var block: = str((other as Dictionary).get("block", ""))
			if not block.is_empty() and block != own: starts[block] = true
	var pending: Array = [own]
	for extra in step.get("media_blocks", []):
		pending.append(str(extra))
	var visited: = {}
	while not pending.is_empty():
		var block_id: = str(pending.pop_back())
		if block_id.is_empty() or visited.has(block_id) or starts.has(block_id): continue
		visited[block_id] = true
		for raw in engine.repository.get_block(block_id):
			var entry: Dictionary = raw
			match str(entry.get("kind", "")):
				"image":
					var media_id: = str(entry.get("media_id", ""))
					if not media_id.is_empty() and not found.has(media_id): found.append(media_id)
				"call":


					for media_id in StoryEngine.call_media(entry):
						if not found.has(str(media_id)): found.append(str(media_id))
				"live_scene":

					for media_id in StoryEngine.live_media(entry):
						if not found.has(str(media_id)): found.append(str(media_id))
				"route", "activate":
					pending.append(str(entry.get("block", "")))
				"choice":
					for option in entry.get("options", []):
						pending.append(str((option as Dictionary).get("next", "")))
				"branch":
					pending.append(str(entry.get("fallback", "")))
					for branch in entry.get("branches", []):
						pending.append(str((branch as Dictionary).get("next", "")))
	return found


static func _unlock_step_media(engine: StoryEngine, step: Dictionary) -> int:
	var added: = 0
	for media_id in step_media(engine, step):
		if not engine.unlocked_media.has(media_id):
			engine.unlocked_media.append(media_id)
			added += 1
	return added




static func _one_pass(engine: StoryEngine, device_id: String, route_flags: Array = [], plan: Dictionary = {}) -> bool:
	var moved: = false
	for raw in engine.unlocked_threads.duplicate():
		var thread: = str(raw)
		var choice: = engine.get_pending_choice(thread)
		if bool(plan.get("interactive", false)) and not choice.is_empty():
			var id: = str(choice.get("id", ""))
			var forced: = false
			for option in choice.get("options", []):
				if PrologueSkipScript._route_flag_distance(engine.repository, str(option.get("next", "")), route_flags) <= PrologueSkipScript.MAX_ROUTE_DEPTH:
					forced = true
			if not forced and not (plan.get("answered_choices", {}) as Dictionary).has(id) and JumpChoicesScript.matters(engine.repository, choice, plan.get("choice_analysis", {})):
				plan["pending_choice"] = {"choice": choice.duplicate(true), "thread": thread, 
					"previous": str((plan.get("replay_choices", {}) as Dictionary).get(id, "")), 
					"context": _choice_context(engine, thread), 
					"step": step_title((plan.get("current", {}) as Dictionary).get("step", {}))}
				return false




		if _install_ghostlink(engine, thread):
			moved = true
			continue





		if _use_ghostlink(engine, thread):
			moved = true
			continue
		if PrologueSkipScript.play_one_gesture(engine, thread, device_id, route_flags, plan.get("replay_choices", {})):
			moved = true
	return moved

static func _choice_context(engine: StoryEngine, thread: String) -> String:
	var lines: Array[String] = []
	var history: Array = engine.histories.get(thread, [])
	for i in range(history.size() - 1, -1, -1):
		var item: Dictionary = history[i]
		if str(item.get("kind", "")) != "message": continue
		var body: = TextCatalogScript.content_field(item, "body", str(item.get("body", "")))
		if not body.is_empty(): lines.push_front(body)
		if lines.size() >= 2: break
	return "\n".join(lines)

static func answer_choice(plan: Dictionary, index: int) -> bool:
	var pending: Dictionary = plan.get("pending_choice", {})
	if pending.is_empty(): return false
	var engine: StoryEngine = plan["engine"]
	var thread: = str(pending.get("thread", ""))
	var choice: = engine.get_pending_choice(thread)
	if str(choice.get("id", "")) != str((pending.get("choice", {}) as Dictionary).get("id", "")): return false
	var options: Array = choice.get("options", [])
	if index < 0 or index >= options.size(): return false
	var id: = str(choice.get("id", ""))
	(plan["replay_choices"] as Dictionary)[id] = str((options[index] as Dictionary).get("key", index))
	(plan["answered_choices"] as Dictionary)[id] = true
	engine.choose(thread, index)
	plan["pending_choice"] = {}
	return true



static func _use_ghostlink(engine: StoryEngine, thread: String) -> bool:
	var wait: Dictionary = engine.get_pending_wait(thread)
	if wait.is_empty(): return false
	var flag: = str(wait.get("flag", ""))


	if flag.is_empty() or not (flag.contains("ghostlink") or flag == MIRA_LIVE_WATCHED): return false
	if bool(engine.flags.get(flag, false)): return false


	if flag == MIRA_LIVE_WATCHED: engine.raise_flag(MIRA_LIVE_HEART)
	engine.raise_flag(flag)
	return true


const GHOSTLINK_SITE: = "ghostlink.app"

const GHOSTLINK_AFTER: = "CH3_LAURA_SOFTWARE_INSTALLED"
const GHOSTLINK_AFTER_DOMINATION: = "CH7D_INSTALLED"
const LAURA_DOMINATION: = "laura_route_domination"
const GHOSTLINK_FLAG: = "ghostlink_installed"












static func _install_ghostlink(engine: StoryEngine, thread: String) -> bool:
	var link: Dictionary = engine.get_pending_link(thread)
	if link.is_empty() or not str(link.get("url", "")).to_lower().contains(GHOSTLINK_SITE):
		return false
	engine.acknowledge_link(thread)



	if not bool(engine.flags.get(GHOSTLINK_FLAG, false)):
		engine.flags[GHOSTLINK_FLAG] = true
		engine._apply_effect({"effect": "enable_app", "args": {"app": "ghostlink"}})


	var after: = GHOSTLINK_AFTER_DOMINATION if bool(engine.flags.get(LAURA_DOMINATION, false)) else GHOSTLINK_AFTER

	if not engine.repository.get_block(after).is_empty():
		engine.route_thread(thread, after)
	return true
