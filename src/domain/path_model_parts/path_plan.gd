extends RefCounted

const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const ContentAudienceScript = preload("res://src/services/content_audience.gd")
const UiPreferencesScript = preload("res://src/services/ui_preferences.gd")

const TRUNK:= "trunk"
const TIER_OF:= {"public": 0, "incoming": 2, "supporter": 3, "playtest": 4}
const PORTRAIT_PATTERN:= "res://assets/quests/chars/%s.png"
const DATA_PATTERN:= "res://content/stories/%s/path.json"

static func load_data(story_id: String) -> Dictionary:
	var path:= DATA_PATTERN % story_id
	if story_id.is_empty() or not FileAccess.file_exists(path): return {}
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if value is not Dictionary:
		push_warning("PathModel : %s illisible" % path)
		return {}
	return value

static func data_text(value: Variant, fallback: String) -> String:
	if value is String: return value if not str(value).is_empty() else fallback
	if value is not Dictionary: return fallback
	var language:= UiPreferencesScript.get_language_id()
	var text:= str((value as Dictionary).get(language, (value as Dictionary).get(TextCatalogScript.SOURCE_LANGUAGE, "")))
	return text if not text.is_empty() else fallback

static func _quest_rows(repository: StoryRepository) -> Array:
	var out: Array = []
	var seen_quests:= {}
	for raw in repository.quests:
		var quest: Dictionary = raw
		var quest_id:= str(quest.get("id", ""))
		if quest_id.is_empty() or seen_quests.has(quest_id): continue
		seen_quests[quest_id] = true
		out.append(_merge_rows(quest_id, str(quest.get("character", "")), quest.get("steps", []),
			ContentAudienceScript.catalogue(quest_id)))
	var catalogue: Dictionary = ContentAudienceScript.table().get("catalogue", {})
	for quest_id in catalogue:
		if seen_quests.has(str(quest_id)): continue
		seen_quests[str(quest_id)] = true
		out.append(_merge_rows(str(quest_id), "", [], ContentAudienceScript.catalogue(str(quest_id))))
	return out

static func _merge_rows(quest_id: String, character: String, owned_steps: Array, catalogue: Array) -> Dictionary:
	var owned:= {}
	for raw in owned_steps:
		owned[str((raw as Dictionary).get("id", ""))] = raw
	var rows: Array = []
	var placed:= {}
	for raw in catalogue:
		var row: Dictionary = raw
		var step_id:= str(row.get("id", ""))
		if step_id.is_empty() or placed.has(step_id): continue
		placed[step_id] = true
		if owned.has(step_id):
			rows.append({"id": step_id, "owned": true, "def": owned[step_id], "catalogue": row})
		else:
			rows.append({"id": step_id, "owned": false, "def": row, "catalogue": row})

	var previous:= ""
	for raw in owned_steps:
		var step_id:= str((raw as Dictionary).get("id", ""))
		if step_id.is_empty(): continue
		if not placed.has(step_id):
			placed[step_id] = true
			var at:= 0
			for index in rows.size():
				if str(rows[index].id) == previous: at = index + 1
			rows.insert(at, {"id": step_id, "owned": true, "def": raw, "catalogue": {}})
		previous = step_id
	return {"id": quest_id, "character": character, "rows": rows}

static func _entry_blocks(quests: Array) -> Dictionary:
	var out:= {}
	for quest in quests:
		for row in quest.rows:
			if not bool(row.owned): continue
			var block:= str((row.def as Dictionary).get("block", ""))
			if not block.is_empty() and not out.has(block): out[block] = str(row.id)
	return out

static func _route_flags(quests: Array) -> Dictionary:
	var out:= {}
	for fork in StoryEngine.ROUTE_FORKS:
		for flag in fork: out[str(flag)] = true
	for quest in quests:
		for row in quest.rows:
			for flag in _own_route_candidates(row): out[flag] = true
	return out

static func _own_route_candidates(row: Dictionary) -> Array:
	var out: Array = []
	var def: Dictionary = row.def
	for raw in def.get("requirements", []):
		var requirement: Dictionary = raw
		var flag:= str(requirement.get("flag", ""))
		if "_route_" in flag and bool(requirement.get("value", true)) and not out.has(flag):
			out.append(flag)
	for raw in (row.catalogue as Dictionary).get("routes", []):
		var flag:= str(raw)
		if not flag.is_empty() and not out.has(flag): out.append(flag)
	return out

static func _summaries(blocks: Dictionary, bits: Dictionary, data: Dictionary = {}) -> Dictionary:
	var out:= {}
	var app_flags: Dictionary = data.get("app_flags", {})
	for block_id in blocks:
		var next: Array = []
		var choice:= ""
		var options: Array = []
		var keys: Array = []
		var sets: Array = []
		var guards:= {}
		var mask:= 0
		var media: Array = []
		var open:= true
		for raw in blocks[block_id]:
			var step: Dictionary = raw
			var kind:= str(step.get("kind", ""))
			if kind == "message" or kind == "monologue" or kind == "delay": continue
			if kind == "image":
				media.append(str(step.get("media_id", "")))
				continue
			if kind == "call":
				for line in step.get("lines", []): media.append(str((line as Dictionary).get("image", "")))
				continue
			if kind == "live_scene":

				media.append_array(StoryEngine.live_media(step))
				continue
			if kind == "vn_scene":
				continue
			if not open: continue
			if kind == "effect":
				if str(step.get("effect", "")) == "set_flag":
					var args: Dictionary = step.get("args", {})
					var flag:= str(args.get("flag", ""))
					if bool(args.get("value", true)):
						if bits.has(flag): mask |= int(bits[flag])
						if not flag.is_empty() and not sets.has(flag): sets.append(flag)
				continue
			if kind == "link":
				var url:= str(step.get("url", ""))
				for flag in app_flags:
					var link:= str((app_flags[flag] as Dictionary).get("link", ""))
					if not link.is_empty() and url.begins_with(link) and not sets.has(flag): sets.append(str(flag))
				continue
			if kind == "choice":
				choice = str(step.get("id", ""))
				var index:= 0
				for option in step.get("options", []):
					options.append(str((option as Dictionary).get("next", "")))
					keys.append(option_key(option, index))
					index += 1
				open = false
				continue
			for key in ["block", "fallback"]:
				var target:= str(step.get(key, ""))
				if not target.is_empty(): next.append(target)
			for branch in step.get("branches", []):
				var target:= str((branch as Dictionary).get("next", ""))
				next.append(target)
				var needed: Array = []
				for condition in (branch as Dictionary).get("requirements", []):
					if (condition as Dictionary).has("flag") and bool((condition as Dictionary).get("value", true)):
						needed.append(str((condition as Dictionary).flag))
				if not needed.is_empty(): guards[target] = needed

		for target in next:
			if guards.has(target) and next.count(target) > 1: guards.erase(target)
		out[block_id] = {"next": next, "guards": guards, "choice": choice, "options": options, "keys": keys,
			"sets": sets, "mask": mask, "media": media}
	return out

static func option_key(option: Dictionary, index: int) -> String:
	return str(option.get("key", index))

static func _route_bits(route_flags: Dictionary) -> Dictionary:
	var bits:= {}
	for flag in route_flags: bits[flag] = 1 << (bits.size() % 62)
	if route_flags.size() > 62:
		push_warning("PathModel : plus de 62 drapeaux de route, des fourches peuvent se confondre")
	return bits

static func _flags_of(mask: int, bits: Dictionary) -> Array:
	var out: Array = []
	for flag in bits:
		if mask & int(bits[flag]): out.append(flag)
	out.sort()
	return out

static func _walk(summary: Dictionary, start: String, entries: Dictionary, stop_choices: Dictionary,
		met_choices: Array) -> Dictionary:
	var seen:= {}
	var todo: Array = [start]
	while not todo.is_empty():
		var block_id:= str(todo.pop_back())
		if block_id.is_empty() or seen.has(block_id) or not summary.has(block_id): continue
		if entries.has(block_id) and block_id != start: continue
		seen[block_id] = true
		var info: Dictionary = summary[block_id]
		todo.append_array(info.next)
		var choice:= str(info.choice)
		if choice.is_empty(): continue
		if stop_choices.has(choice):
			if not met_choices.has(choice): met_choices.append(choice)
		else:
			todo.append_array(info.options)
	return seen

static func _mask_of(summary: Dictionary, reached: Dictionary) -> int:
	var mask:= 0
	for block_id in reached: mask |= int(summary[block_id].mask)
	return mask

static func _reach_steps(summary: Dictionary, entries: Dictionary, quests: Array) -> void:
	for quest in quests:
		for row in quest.rows:
			if not bool(row.owned):
				row["blocks"] = {}
				continue
			var def: Dictionary = row.def
			var reached:= _walk(summary, str(def.get("block", "")), entries, {}, [])
			for extra in def.get("media_blocks", []):
				reached.merge(_walk(summary, str(extra), entries, {}, []))
			row["blocks"] = reached

static func _lifted_routes(summary: Dictionary, entries: Dictionary) -> Dictionary:
	var next:= {}
	for block_id in summary:
		var info: Dictionary = summary[block_id]
		var targets: Array = []

		for target in info.next + info.options:
			if summary.has(target) and not entries.has(target): targets.append(target)
		next[block_id] = targets

	var order: Array = []
	var visited:= {}
	for root in summary:
		if visited.has(root): continue
		var stack: Array = [[root, 0]]
		visited[root] = true
		while not stack.is_empty():
			var top: Array = stack[stack.size() - 1]
			var targets: Array = next[top[0]]
			if int(top[1]) < targets.size():
				var child:= str(targets[int(top[1])])
				top[1] = int(top[1]) + 1
				if not visited.has(child):
					visited[child] = true
					stack.append([child, 0])
			else:
				order.append(top[0])
				stack.pop_back()
	var lifted:= {}
	for block_id in summary: lifted[block_id] = int(summary[block_id].mask)
	var moved:= true
	var passes:= 0
	while moved and passes < 64:
		moved = false
		passes += 1
		for block_id in order:
			var mask:= int(lifted[block_id])
			for child in next[block_id]: mask |= int(lifted[child])
			if mask != int(lifted[block_id]):
				lifted[block_id] = mask
				moved = true
	return lifted

static func _find_forks(blocks: Dictionary, summary: Dictionary, entries: Dictionary, bits: Dictionary,
		quests: Array = [], owners: Dictionary = {}) -> Dictionary:
	var forks:= {}

	var lifted_by_block:= _lifted_routes(summary, entries)
	for block_id in summary:
		var choice:= str(summary[block_id].choice)
		if choice.is_empty(): continue
		var outcomes:= {}
		for target in summary[block_id].options:
			outcomes[int(lifted_by_block.get(str(target), 0))] = true
		if outcomes.size() < 2: continue
		var step:= {}
		for raw in blocks[block_id]:
			if str((raw as Dictionary).get("id", "")) == choice: step = raw
		forks[choice] = {"id": choice, "block": str(block_id), "step": step, "options": [], "kind": "route",
			"parent_fork": "", "parent_option": "", "owner_quest": "", "owner_step": "", "synthetic": false}

	for fork_id in forks:
		var fork: Dictionary = forks[fork_id]
		var index:= 0
		for raw in (fork.step as Dictionary).get("options", []):
			var option: Dictionary = raw
			var met: Array = []
			var reached:= _walk(summary, str(option.get("next", "")), entries, forks, met)
			met.erase(fork_id)
			(fork.options as Array).append({"key": option_key(option, index), "option": option,
				"routes": _flags_of(_mask_of(summary, reached), bits), "next_forks": met, "skips": [], "gates": []})
			index += 1
	_step_forks(blocks, summary, entries, bits, quests, owners, forks)
	for fork_id in forks:
		for option in forks[fork_id].options:
			for nested in option.next_forks:
				if forks.has(nested) and str(forks[nested].parent_fork).is_empty():
					forks[nested].parent_fork = fork_id
					forks[nested].parent_option = str(option.key)

	for pair in StoryEngine.ROUTE_FORKS:
		var covered:= false
		for flag in pair:
			if not _fork_of_route(forks, str(flag)).is_empty(): covered = true
		if covered: continue
		var fork_id:= "pair:" + "|".join(pair)
		var options: Array = []
		for flag in pair:
			options.append({"key": str(flag), "option": {}, "routes": [str(flag)], "next_forks": [], "skips": [], "gates": []})
		forks[fork_id] = {"id": fork_id, "block": "", "step": {}, "options": options, "kind": "route", "parent_fork": "",
			"parent_option": "", "owner_quest": "", "owner_step": "", "synthetic": true}
	return forks

static func _step_forks(blocks: Dictionary, summary: Dictionary, entries: Dictionary, bits: Dictionary,
		quests: Array, owners: Dictionary, forks: Dictionary) -> void:
	var done_of:= {}
	var required:= {}
	for quest in quests:
		for row in quest.rows:
			var def: Dictionary = row.def
			var done:= str(def.get("done_flag", ""))
			if not done.is_empty(): done_of[done] = str(row.id)
			for raw in def.get("requirements", []):
				if bool((raw as Dictionary).get("value", true)) and (raw as Dictionary).has("flag"):
					required[str((raw as Dictionary).flag)] = true
	for block_id in summary:
		var choice:= str(summary[block_id].choice)
		if choice.is_empty(): continue
		var owner_step:= ""
		for owner in owners.get(block_id, []):
			if owner_step.is_empty(): owner_step = str(owner[1])
		var per_option: Array = []
		var count:= {}
		for target in summary[block_id].options:
			var sets:= {}
			for reached in _walk(summary, str(target), entries, {}, []):
				for flag in summary[reached].sets: sets[flag] = true
			per_option.append(sets)
			for flag in sets: count[flag] = int(count.get(flag, 0)) + 1
		var options_total: int = per_option.size()
		var outcomes: Array = []
		var any:= false
		for sets in per_option:
			var skips: Array = []
			var gates: Array = []
			for flag in sets:
				if int(count[flag]) >= options_total or bits.has(flag): continue
				if done_of.has(flag):
					if str(done_of[flag]) != owner_step and not skips.has(done_of[flag]): skips.append(str(done_of[flag]))
				elif required.has(flag):
					gates.append(str(flag))
			skips.sort()
			gates.sort()
			if not skips.is_empty() or not gates.is_empty(): any = true
			outcomes.append({"skips": skips, "gates": gates})
		if not any: continue
		if forks.has(choice):
			for index in mini(outcomes.size(), (forks[choice].options as Array).size()):
				forks[choice].options[index].skips = outcomes[index].skips
				forks[choice].options[index].gates = outcomes[index].gates
			continue
		var step:= {}
		for raw in blocks[block_id]:
			if str((raw as Dictionary).get("id", "")) == choice: step = raw
		var options: Array = []
		var index:= 0
		for raw in step.get("options", []):
			options.append({"key": option_key(raw, index), "option": raw, "routes": [], "next_forks": [],
				"skips": outcomes[index].skips if index < outcomes.size() else [],
				"gates": outcomes[index].gates if index < outcomes.size() else []})
			index += 1
		forks[choice] = {"id": choice, "block": str(block_id), "step": step, "options": options, "kind": "step",
			"parent_fork": "", "parent_option": "", "owner_quest": "", "owner_step": "", "synthetic": false}

static func _block_owners(quests: Array) -> Dictionary:
	var out:= {}
	for quest in quests:
		for row in quest.rows:
			for block_id in row.get("blocks", {}):
				if not out.has(block_id): out[block_id] = []
				(out[block_id] as Array).append([str(quest.id), str(row.id)])
	return out

static func _step_entries(quests: Array) -> Dictionary:
	var out:= {}
	for quest in quests:
		for row in quest.rows:
			if not bool(row.owned): continue
			var def: Dictionary = row.def
			var starts: Array = [str(def.get("block", ""))]
			for extra in def.get("media_blocks", []): starts.append(str(extra))
			out[str(row.id)] = starts
	return out

static func _step_done(quests: Array) -> Dictionary:
	var out:= {}
	for quest in quests:
		for row in quest.rows:
			var done:= str((row.def as Dictionary).get("done_flag", ""))
			if not done.is_empty(): out[str(row.id)] = done
	return out

static func _prologue_roots(summary: Dictionary, entries: Dictionary, owners: Dictionary) -> Array:
	var targeted:= {}
	for block_id in summary:
		for target in summary[block_id].next + summary[block_id].options: targeted[str(target)] = true
	var out: Array = []
	for block_id in summary:
		if targeted.has(block_id) or entries.has(block_id) or owners.has(block_id): continue
		out.append(str(block_id))
	return out

static func _setters(summary: Dictionary, quests: Array) -> Dictionary:
	var wanted:= {}
	for quest in quests:
		for row in quest.rows:
			for raw in (row.def as Dictionary).get("requirements", []):
				if bool((raw as Dictionary).get("value", true)) and (raw as Dictionary).has("flag"):
					wanted[str((raw as Dictionary).flag)] = true
	var out:= {}
	for block_id in summary:
		for flag in summary[block_id].sets:
			if not wanted.has(flag): continue
			if not out.has(flag): out[flag] = []
			(out[flag] as Array).append(str(block_id))
	return out

static func _skips(forks: Dictionary) -> Dictionary:
	var out:= {}
	for fork_id in forks:
		for option in forks[fork_id].options:
			for step_id in option.get("skips", []):
				if not out.has(step_id): out[step_id] = []
				(out[step_id] as Array).append([str(fork_id), str(option.key)])
	return out

static func _route_info(quests: Array, parent: Dictionary, forks: Dictionary) -> Dictionary:
	var own:= {}
	for quest in quests:
		for row in quest.rows:
			var route:= str(row.get("route", ""))
			if not route.is_empty(): own[route] = int(own.get(route, 0)) + 1
	var out:= {}
	for flag in parent:
		var below:= 0
		for other in parent:
			if _chain(parent, str(other)).has(flag): below += int(own.get(other, 0))
		var leads:= false
		for fork_id in forks:
			for option in forks[fork_id].options:
				if (option.routes as Array).has(flag) and not (option.next_forks as Array).is_empty(): leads = true
		var mine:= int(own.get(flag, 0))
		out[flag] = {"own": mine, "written": below > 0, "passage": mine == 0 and leads}
	return out

static func _fork_of_route(forks: Dictionary, flag: String) -> String:
	for fork_id in forks:
		for option in forks[fork_id].options:
			if (option.routes as Array).has(flag): return str(fork_id)
	return ""

static func _find_owners(forks: Dictionary, quests: Array) -> void:
	var wanted:= {}
	for fork_id in forks:
		if not str(forks[fork_id].block).is_empty(): wanted[str(forks[fork_id].block)] = fork_id
	if wanted.is_empty(): return
	for quest in quests:
		for row in quest.rows:
			if not bool(row.owned): continue
			var reached: Dictionary = row.blocks
			for block_id in wanted:
				var fork: Dictionary = forks[wanted[block_id]]
				if reached.has(block_id) and str(fork.owner_step).is_empty():
					fork.owner_quest = str(quest.id)
					fork.owner_step = str(row.id)

static func _resolve_routes(forks: Dictionary, quests: Array, route_flags: Dictionary) -> Dictionary:
	var parent:= {}
	for flag in route_flags: parent[flag] = ""
	for round in 6:
		for quest in quests: _assign_step_routes(quest, parent)
		var next:= {}
		for flag in route_flags: next[flag] = ""
		var placed:= {}
		for fork_id in forks:
			var home:= _fork_home(forks, str(fork_id), quests, {})
			for option in forks[fork_id].options:
				for flag in option.routes:
					if next.has(flag) and not placed.has(flag) and flag != home:
						next[flag] = home
						placed[flag] = true

		for flag in next:
			if _chain(next, str(flag)).size() >= 16: next[flag] = ""
		var stable:= JSON.stringify(next) == JSON.stringify(parent)
		parent = next
		if stable: break
	for quest in quests: _assign_step_routes(quest, parent)
	return parent

static func _fork_home(forks: Dictionary, fork_id: String, quests: Array, guard: Dictionary) -> String:
	if guard.has(fork_id) or not forks.has(fork_id): return ""
	guard[fork_id] = true
	var fork: Dictionary = forks[fork_id]
	if not str(fork.parent_fork).is_empty():
		for option in forks[fork.parent_fork].options:
			if str(option.key) == str(fork.parent_option) and not (option.routes as Array).is_empty():
				return str(option.routes[0])
		return _fork_home(forks, str(fork.parent_fork), quests, guard)
	if not str(fork.owner_step).is_empty():
		for quest in quests:
			if str(quest.id) != str(fork.owner_quest): continue
			for row in quest.rows:
				if str(row.id) == str(fork.owner_step): return str(row.get("route", ""))
	return ""

static func _assign_step_routes(quest: Dictionary, parent: Dictionary) -> void:
	var by_done:= {}
	var previous:= ""
	for row in quest.rows:
		var own: Array = []
		for flag in _own_route_candidates(row):
			if parent.has(flag): own.append(flag)
		var route:= ""
		if not own.is_empty():
			route = str(own[0])
			for flag in own:
				if _depth(parent, str(flag)) > _depth(parent, route): route = str(flag)
		else:
			route = previous
			for raw in (row.def as Dictionary).get("requirements", []):
				var flag:= str((raw as Dictionary).get("flag", ""))
				if by_done.has(flag):
					route = str(by_done[flag])
					break
		row["route"] = route
		var done:= str((row.def as Dictionary).get("done_flag", ""))
		if not done.is_empty(): by_done[done] = route
		previous = route

static func _depth(parent: Dictionary, flag: String) -> int:
	var depth:= 0
	var cursor:= flag
	while not cursor.is_empty() and depth < 16:
		depth += 1
		cursor = str(parent.get(cursor, ""))
	return depth

static func _chain(parent: Dictionary, flag: String) -> Array:
	var out: Array = []
	var cursor:= flag
	while not cursor.is_empty() and out.size() < 16 and not out.has(cursor):
		out.push_front(cursor)
		cursor = str(parent.get(cursor, ""))
	return out

static func _plan_girl(repository: StoryRepository, quest: Dictionary, forks: Dictionary, parent: Dictionary,
		summary: Dictionary) -> Dictionary:
	var used:= {}
	var steps: Array = []
	for index in quest.rows.size():
		var row: Dictionary = quest.rows[index]
		for flag in _chain(parent, str(row.route)): used[flag] = true
		steps.append({
			"id": str(row.id), "quest": str(quest.id), "index": index, "owned": bool(row.owned), "def": row.def,
			"route": str(row.route), "audience": _audience_of(row),
			"media": _step_media(repository, row, summary),
		})

	var girl_forks: Array = []
	var routes:= {}
	for fork_id in forks:
		var reached:= _fork_routes(forks, str(fork_id), {})
		var concerns:= false
		for flag in reached:
			if used.has(flag): concerns = true

		if str(forks[fork_id].kind) == "step" and str(forks[fork_id].owner_quest) == str(quest.id): concerns = true
		if not concerns: continue
		girl_forks.append(str(fork_id))
		for option in forks[fork_id].options:
			for flag in option.routes:
				for link in _chain(parent, str(flag)): routes[link] = true
	for flag in used: routes[flag] = true

	var rank:= {}
	for fork_id in forks:
		for option in forks[fork_id].options:
			for flag in option.routes:
				if not rank.has(flag): rank[flag] = rank.size()
	var ordered: Array = [TRUNK]
	_order_routes(parent, routes, rank, "", ordered)

	var masks: Array = []
	for step in steps:
		var thread:= str((step.def as Dictionary).get("thread", ""))
		for participant in repository.get_thread(thread).get("participants", []):
			var flag:= str(repository.get_profile(str(participant)).get("unknown_until", ""))
			if not flag.is_empty() and not masks.has(flag): masks.append(flag)
	var profile: Dictionary = repository.get_profile(str(quest.character))
	var portrait:= PORTRAIT_PATTERN % str(quest.id)
	return {
		"id": str(quest.id),
		"profile": str(quest.character),
		"name_source": profile,
		"avatar": str(profile.get("avatar", "")),
		"portrait": portrait if ResourceLoader.exists(portrait) else str(profile.get("avatar", "")),
		"steps": steps,
		"routes": ordered,
		"forks": girl_forks,
		"masks": masks,
	}

static func _order_routes(parent: Dictionary, routes: Dictionary, rank: Dictionary, under: String, out: Array) -> void:
	var children: Array = []
	for flag in routes:
		if str(parent.get(flag, "")) == under and not out.has(flag): children.append(flag)
	children.sort_custom( func(a: String, b: String) -> bool:
		var left:= int(rank.get(a, 1 << 20))
		var right:= int(rank.get(b, 1 << 20))
		return left < right if left != right else a < b)
	for flag in children:
		out.append(flag)
		_order_routes(parent, routes, rank, str(flag), out)

static func _fork_routes(forks: Dictionary, fork_id: String, guard: Dictionary) -> Array:
	var out: Array = []
	if guard.has(fork_id) or not forks.has(fork_id): return out
	guard[fork_id] = true
	for option in forks[fork_id].options:
		out.append_array(option.routes)
		for nested in option.next_forks: out.append_array(_fork_routes(forks, str(nested), guard))
	return out

static func _audience_of(row: Dictionary) -> String:
	var shipped:= ContentAudienceScript.step_audience(str(row.id))
	if not shipped.is_empty(): return shipped
	var declared:= str((row.def as Dictionary).get("audience", ""))
	return declared if TIER_OF.has(declared) else "public"

static func _step_media(repository: StoryRepository, row: Dictionary, summary: Dictionary) -> Array:
	var ids: Array = []
	if not bool(row.owned):
		for raw in (row.catalogue as Dictionary).get("media", []):
			_keep_media(repository, str(raw), ids)
		return ids
	for block_id in row.blocks:
		for media_id in summary[block_id].media:
			_keep_media(repository, str(media_id), ids)
	return ids

static func _keep_media(repository: StoryRepository, media_id: String, ids: Array) -> void:
	if media_id.is_empty() or ids.has(media_id): return
	var entry: Dictionary = repository.get_media(media_id)
	if entry.is_empty() or bool(entry.get("scene", false)): return
	ids.append(media_id)
