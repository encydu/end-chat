class_name PathModel
extends RefCounted



















































const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const ContentAudienceScript = preload("res://src/services/content_audience.gd")
const UiPreferencesScript = preload("res://src/services/ui_preferences.gd")

const SCHEMA: = 1
const TRUNK: = "trunk"

const TIER_OF: = {"public": 0, "incoming": 2, "supporter": 3, "playtest": 4}



const PORTRAIT_PATTERN: = "res://assets/quests/chars/%s.png"
const DATA_PATTERN: = "res://content/stories/%s/path.json"








const UNREACHED_KEYS: = ["id", "index", "title", "status", "reached", "here", "audience", 
	"tier", "tier_label", "locked", "photos_total", "photos_unlocked", "photos", 
	"waits", "closed_by", "only_on", "subpaths", "zoom"]




const UNREACHED_OPTION_KEYS: = ["key", "taken", "reached", "empty", "photos_total", "label", "rejoins"]



const ZOOM_MAX_DEPTH: = 6




static func analyse(repository: StoryRepository) -> Dictionary:
	var started: = Time.get_ticks_usec()
	var data: = load_data(str(repository.story.get("id", "")))
	var blocks: Dictionary = repository.flow.get("blocks", {})
	var quests: = _quest_rows(repository)
	var entries: = _entry_blocks(quests)
	var route_flags: = _route_flags(quests)
	var bits: = _route_bits(route_flags)
	var summary: = _summaries(blocks, bits, data)
	_reach_steps(summary, entries, quests)
	var owners: = _block_owners(quests)
	var forks: = _find_forks(blocks, summary, entries, bits, quests, owners)
	_find_owners(forks, quests)
	var routes: = _resolve_routes(forks, quests, route_flags)
	var girls: Array = []
	for quest in quests:
		girls.append(_plan_girl(repository, quest, forks, routes, summary))

	var public: = {}
	for fork_id in forks: public[fork_id] = "f%d" % (public.size() + 1)

	var zoom_started: = Time.get_ticks_usec()
	var interiors: = _interiors(summary, quests)
	var step_index: = {}
	for plan_girl in girls:
		var inner: = {}
		for step in plan_girl.steps:
			step["interior"] = interiors.get(str(step.id), {"known": false, "subpaths": 0, "choices": []})
			for choice_id in step.interior.choices: inner[choice_id] = true
			if not step_index.has(str(step.id)): step_index[str(step.id)] = step
		plan_girl["inner_choices"] = inner
	var zoom_ms: = float(Time.get_ticks_usec() - zoom_started) / 1000.0
	return {
		"schema": SCHEMA, 
		"girls": girls, 
		"forks": forks, 
		"fork_public": public, 
		"route_parent": routes, 
		"route_flags": route_flags.keys(), 
		"route_info": _route_info(quests, routes, forks), 
		"skips": _skips(forks), 
		"setters": _setters(summary, quests), 
		"block_owners": owners, 
		"step_entries": _step_entries(quests), 
		"step_done": _step_done(quests), 
		"prologue_roots": _prologue_roots(summary, entries, owners), 
		"summary": summary, 
		"entries": entries, 
		"data": data, 
		"step_index": step_index, 
		"zoom_ms": zoom_ms, 
		"analyse_ms": float(Time.get_ticks_usec() - started) / 1000.0, 
	}



static func load_data(story_id: String) -> Dictionary:
	var path: = DATA_PATTERN % story_id
	if story_id.is_empty() or not FileAccess.file_exists(path): return {}
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if value is not Dictionary:
		push_warning("PathModel : %s illisible" % path)
		return {}
	return value



static func data_text(value: Variant, fallback: String) -> String:
	if value is String: return value if not str(value).is_empty() else fallback
	if value is not Dictionary: return fallback
	var language: = UiPreferencesScript.get_language_id()
	var text: = str((value as Dictionary).get(language, (value as Dictionary).get(TextCatalogScript.SOURCE_LANGUAGE, "")))
	return text if not text.is_empty() else fallback







static func _quest_rows(repository: StoryRepository) -> Array:
	var out: Array = []
	var seen_quests: = {}
	for raw in repository.quests:
		var quest: Dictionary = raw
		var quest_id: = str(quest.get("id", ""))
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
	var owned: = {}
	for raw in owned_steps:
		owned[str((raw as Dictionary).get("id", ""))] = raw
	var rows: Array = []
	var placed: = {}
	for raw in catalogue:
		var row: Dictionary = raw
		var step_id: = str(row.get("id", ""))
		if step_id.is_empty() or placed.has(step_id): continue
		placed[step_id] = true
		if owned.has(step_id):
			rows.append({"id": step_id, "owned": true, "def": owned[step_id], "catalogue": row})
		else:
			rows.append({"id": step_id, "owned": false, "def": row, "catalogue": row})

	var previous: = ""
	for raw in owned_steps:
		var step_id: = str((raw as Dictionary).get("id", ""))
		if step_id.is_empty(): continue
		if not placed.has(step_id):
			placed[step_id] = true
			var at: = 0
			for index in rows.size():
				if str(rows[index].id) == previous: at = index + 1
			rows.insert(at, {"id": step_id, "owned": true, "def": raw, "catalogue": {}})
		previous = step_id
	return {"id": quest_id, "character": character, "rows": rows}



static func _entry_blocks(quests: Array) -> Dictionary:
	var out: = {}
	for quest in quests:
		for row in quest.rows:
			if not bool(row.owned): continue
			var block: = str((row.def as Dictionary).get("block", ""))
			if not block.is_empty() and not out.has(block): out[block] = str(row.id)
	return out



static func _route_flags(quests: Array) -> Dictionary:
	var out: = {}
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
		var flag: = str(requirement.get("flag", ""))
		if "_route_" in flag and bool(requirement.get("value", true)) and not out.has(flag):
			out.append(flag)
	for raw in (row.catalogue as Dictionary).get("routes", []):
		var flag: = str(raw)
		if not flag.is_empty() and not out.has(flag): out.append(flag)
	return out











static func _summaries(blocks: Dictionary, bits: Dictionary, data: Dictionary = {}) -> Dictionary:
	var out: = {}
	var app_flags: Dictionary = data.get("app_flags", {})
	for block_id in blocks:
		var next: Array = []
		var choice: = ""
		var options: Array = []
		var keys: Array = []
		var sets: Array = []
		var guards: = {}
		var mask: = 0
		var media: Array = []
		var open: = true
		for raw in blocks[block_id]:
			var step: Dictionary = raw
			var kind: = str(step.get("kind", ""))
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
			if not open: continue
			if kind == "effect":
				if str(step.get("effect", "")) == "set_flag":
					var args: Dictionary = step.get("args", {})
					var flag: = str(args.get("flag", ""))
					if bool(args.get("value", true)):
						if bits.has(flag): mask |= int(bits[flag])
						if not flag.is_empty() and not sets.has(flag): sets.append(flag)
				continue
			if kind == "link":
				var url: = str(step.get("url", ""))
				for flag in app_flags:
					var link: = str((app_flags[flag] as Dictionary).get("link", ""))
					if not link.is_empty() and url.begins_with(link) and not sets.has(flag): sets.append(str(flag))
				continue
			if kind == "choice":
				choice = str(step.get("id", ""))
				var index: = 0
				for option in step.get("options", []):
					options.append(str((option as Dictionary).get("next", "")))
					keys.append(option_key(option, index))
					index += 1
				open = false
				continue
			for key in ["block", "fallback"]:
				var target: = str(step.get(key, ""))
				if not target.is_empty(): next.append(target)
			for branch in step.get("branches", []):
				var target: = str((branch as Dictionary).get("next", ""))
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
	var bits: = {}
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
	var seen: = {}
	var todo: Array = [start]
	while not todo.is_empty():
		var block_id: = str(todo.pop_back())
		if block_id.is_empty() or seen.has(block_id) or not summary.has(block_id): continue
		if entries.has(block_id) and block_id != start: continue
		seen[block_id] = true
		var info: Dictionary = summary[block_id]
		todo.append_array(info.next)
		var choice: = str(info.choice)
		if choice.is_empty(): continue
		if stop_choices.has(choice):
			if not met_choices.has(choice): met_choices.append(choice)
		else:
			todo.append_array(info.options)
	return seen

static func _mask_of(summary: Dictionary, reached: Dictionary) -> int:
	var mask: = 0
	for block_id in reached: mask |= int(summary[block_id].mask)
	return mask



static func _reach_steps(summary: Dictionary, entries: Dictionary, quests: Array) -> void :
	for quest in quests:
		for row in quest.rows:
			if not bool(row.owned):
				row["blocks"] = {}
				continue
			var def: Dictionary = row.def
			var reached: = _walk(summary, str(def.get("block", "")), entries, {}, [])
			for extra in def.get("media_blocks", []):
				reached.merge(_walk(summary, str(extra), entries, {}, []))
			row["blocks"] = reached





static func _lifted_routes(summary: Dictionary, entries: Dictionary) -> Dictionary:
	var next: = {}
	for block_id in summary:
		var info: Dictionary = summary[block_id]
		var targets: Array = []

		for target in info.next + info.options:
			if summary.has(target) and not entries.has(target): targets.append(target)
		next[block_id] = targets

	var order: Array = []
	var visited: = {}
	for root in summary:
		if visited.has(root): continue
		var stack: Array = [[root, 0]]
		visited[root] = true
		while not stack.is_empty():
			var top: Array = stack[stack.size() - 1]
			var targets: Array = next[top[0]]
			if int(top[1]) < targets.size():
				var child: = str(targets[int(top[1])])
				top[1] = int(top[1]) + 1
				if not visited.has(child):
					visited[child] = true
					stack.append([child, 0])
			else:
				order.append(top[0])
				stack.pop_back()
	var lifted: = {}
	for block_id in summary: lifted[block_id] = int(summary[block_id].mask)
	var moved: = true
	var passes: = 0
	while moved and passes < 64:
		moved = false
		passes += 1
		for block_id in order:
			var mask: = int(lifted[block_id])
			for child in next[block_id]: mask |= int(lifted[child])
			if mask != int(lifted[block_id]):
				lifted[block_id] = mask
				moved = true
	return lifted













static func _find_forks(blocks: Dictionary, summary: Dictionary, entries: Dictionary, bits: Dictionary, 
		quests: Array = [], owners: Dictionary = {}) -> Dictionary:
	var forks: = {}


	var lifted_by_block: = _lifted_routes(summary, entries)
	for block_id in summary:
		var choice: = str(summary[block_id].choice)
		if choice.is_empty(): continue
		var outcomes: = {}
		for target in summary[block_id].options:
			outcomes[int(lifted_by_block.get(str(target), 0))] = true
		if outcomes.size() < 2: continue
		var step: = {}
		for raw in blocks[block_id]:
			if str((raw as Dictionary).get("id", "")) == choice: step = raw
		forks[choice] = {"id": choice, "block": str(block_id), "step": step, "options": [], "kind": "route", 
			"parent_fork": "", "parent_option": "", "owner_quest": "", "owner_step": "", "synthetic": false}

	for fork_id in forks:
		var fork: Dictionary = forks[fork_id]
		var index: = 0
		for raw in (fork.step as Dictionary).get("options", []):
			var option: Dictionary = raw
			var met: Array = []
			var reached: = _walk(summary, str(option.get("next", "")), entries, forks, met)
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
		var covered: = false
		for flag in pair:
			if not _fork_of_route(forks, str(flag)).is_empty(): covered = true
		if covered: continue
		var fork_id: = "pair:" + "|".join(pair)
		var options: Array = []
		for flag in pair:
			options.append({"key": str(flag), "option": {}, "routes": [str(flag)], "next_forks": [], "skips": [], "gates": []})
		forks[fork_id] = {"id": fork_id, "block": "", "step": {}, "options": options, "kind": "route", "parent_fork": "", 
			"parent_option": "", "owner_quest": "", "owner_step": "", "synthetic": true}
	return forks



static func _step_forks(blocks: Dictionary, summary: Dictionary, entries: Dictionary, bits: Dictionary, 
		quests: Array, owners: Dictionary, forks: Dictionary) -> void :
	var done_of: = {}
	var required: = {}
	for quest in quests:
		for row in quest.rows:
			var def: Dictionary = row.def
			var done: = str(def.get("done_flag", ""))
			if not done.is_empty(): done_of[done] = str(row.id)
			for raw in def.get("requirements", []):
				if bool((raw as Dictionary).get("value", true)) and (raw as Dictionary).has("flag"):
					required[str((raw as Dictionary).flag)] = true
	for block_id in summary:
		var choice: = str(summary[block_id].choice)
		if choice.is_empty(): continue
		var owner_step: = ""
		for owner in owners.get(block_id, []):
			if owner_step.is_empty(): owner_step = str(owner[1])
		var per_option: Array = []
		var count: = {}
		for target in summary[block_id].options:
			var sets: = {}
			for reached in _walk(summary, str(target), entries, {}, []):
				for flag in summary[reached].sets: sets[flag] = true
			per_option.append(sets)
			for flag in sets: count[flag] = int(count.get(flag, 0)) + 1
		var options_total: int = per_option.size()
		var outcomes: Array = []
		var any: = false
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
		var step: = {}
		for raw in blocks[block_id]:
			if str((raw as Dictionary).get("id", "")) == choice: step = raw
		var options: Array = []
		var index: = 0
		for raw in step.get("options", []):
			options.append({"key": option_key(raw, index), "option": raw, "routes": [], "next_forks": [], 
				"skips": outcomes[index].skips if index < outcomes.size() else [], 
				"gates": outcomes[index].gates if index < outcomes.size() else []})
			index += 1
		forks[choice] = {"id": choice, "block": str(block_id), "step": step, "options": options, "kind": "step", 
			"parent_fork": "", "parent_option": "", "owner_quest": "", "owner_step": "", "synthetic": false}



static func _block_owners(quests: Array) -> Dictionary:
	var out: = {}
	for quest in quests:
		for row in quest.rows:
			for block_id in row.get("blocks", {}):
				if not out.has(block_id): out[block_id] = []
				(out[block_id] as Array).append([str(quest.id), str(row.id)])
	return out



static func _step_entries(quests: Array) -> Dictionary:
	var out: = {}
	for quest in quests:
		for row in quest.rows:
			if not bool(row.owned): continue
			var def: Dictionary = row.def
			var starts: Array = [str(def.get("block", ""))]
			for extra in def.get("media_blocks", []): starts.append(str(extra))
			out[str(row.id)] = starts
	return out

static func _step_done(quests: Array) -> Dictionary:
	var out: = {}
	for quest in quests:
		for row in quest.rows:
			var done: = str((row.def as Dictionary).get("done_flag", ""))
			if not done.is_empty(): out[str(row.id)] = done
	return out




static func _prologue_roots(summary: Dictionary, entries: Dictionary, owners: Dictionary) -> Array:
	var targeted: = {}
	for block_id in summary:
		for target in summary[block_id].next + summary[block_id].options: targeted[str(target)] = true
	var out: Array = []
	for block_id in summary:
		if targeted.has(block_id) or entries.has(block_id) or owners.has(block_id): continue
		out.append(str(block_id))
	return out




static func _setters(summary: Dictionary, quests: Array) -> Dictionary:
	var wanted: = {}
	for quest in quests:
		for row in quest.rows:
			for raw in (row.def as Dictionary).get("requirements", []):
				if bool((raw as Dictionary).get("value", true)) and (raw as Dictionary).has("flag"):
					wanted[str((raw as Dictionary).flag)] = true
	var out: = {}
	for block_id in summary:
		for flag in summary[block_id].sets:
			if not wanted.has(flag): continue
			if not out.has(flag): out[flag] = []
			(out[flag] as Array).append(str(block_id))
	return out


static func _skips(forks: Dictionary) -> Dictionary:
	var out: = {}
	for fork_id in forks:
		for option in forks[fork_id].options:
			for step_id in option.get("skips", []):
				if not out.has(step_id): out[step_id] = []
				(out[step_id] as Array).append([str(fork_id), str(option.key)])
	return out





static func _route_info(quests: Array, parent: Dictionary, forks: Dictionary) -> Dictionary:
	var own: = {}
	for quest in quests:
		for row in quest.rows:
			var route: = str(row.get("route", ""))
			if not route.is_empty(): own[route] = int(own.get(route, 0)) + 1
	var out: = {}
	for flag in parent:
		var below: = 0
		for other in parent:
			if _chain(parent, str(other)).has(flag): below += int(own.get(other, 0))
		var leads: = false
		for fork_id in forks:
			for option in forks[fork_id].options:
				if (option.routes as Array).has(flag) and not (option.next_forks as Array).is_empty(): leads = true
		var mine: = int(own.get(flag, 0))
		out[flag] = {"own": mine, "written": below > 0, "passage": mine == 0 and leads}
	return out

static func _fork_of_route(forks: Dictionary, flag: String) -> String:
	for fork_id in forks:
		for option in forks[fork_id].options:
			if (option.routes as Array).has(flag): return str(fork_id)
	return ""




static func _find_owners(forks: Dictionary, quests: Array) -> void :
	var wanted: = {}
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
	var parent: = {}
	for flag in route_flags: parent[flag] = ""
	for round in 6:
		for quest in quests: _assign_step_routes(quest, parent)
		var next: = {}
		for flag in route_flags: next[flag] = ""
		var placed: = {}
		for fork_id in forks:
			var home: = _fork_home(forks, str(fork_id), quests, {})
			for option in forks[fork_id].options:
				for flag in option.routes:
					if next.has(flag) and not placed.has(flag) and flag != home:
						next[flag] = home
						placed[flag] = true


		for flag in next:
			if _chain(next, str(flag)).size() >= 16: next[flag] = ""
		var stable: = JSON.stringify(next) == JSON.stringify(parent)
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




static func _assign_step_routes(quest: Dictionary, parent: Dictionary) -> void :
	var by_done: = {}
	var previous: = ""
	for row in quest.rows:
		var own: Array = []
		for flag in _own_route_candidates(row):
			if parent.has(flag): own.append(flag)
		var route: = ""
		if not own.is_empty():
			route = str(own[0])
			for flag in own:
				if _depth(parent, str(flag)) > _depth(parent, route): route = str(flag)
		else:
			route = previous
			for raw in (row.def as Dictionary).get("requirements", []):
				var flag: = str((raw as Dictionary).get("flag", ""))
				if by_done.has(flag):
					route = str(by_done[flag])
					break
		row["route"] = route
		var done: = str((row.def as Dictionary).get("done_flag", ""))
		if not done.is_empty(): by_done[done] = route
		previous = route

static func _depth(parent: Dictionary, flag: String) -> int:
	var depth: = 0
	var cursor: = flag
	while not cursor.is_empty() and depth < 16:
		depth += 1
		cursor = str(parent.get(cursor, ""))
	return depth

static func _chain(parent: Dictionary, flag: String) -> Array:
	var out: Array = []
	var cursor: = flag
	while not cursor.is_empty() and out.size() < 16 and not out.has(cursor):
		out.push_front(cursor)
		cursor = str(parent.get(cursor, ""))
	return out


static func _plan_girl(repository: StoryRepository, quest: Dictionary, forks: Dictionary, parent: Dictionary, 
		summary: Dictionary) -> Dictionary:
	var used: = {}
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
	var routes: = {}
	for fork_id in forks:
		var reached: = _fork_routes(forks, str(fork_id), {})
		var concerns: = false
		for flag in reached:
			if used.has(flag): concerns = true

		if str(forks[fork_id].kind) == "step" and str(forks[fork_id].owner_quest) == str(quest.id): concerns = true
		if not concerns: continue
		girl_forks.append(str(fork_id))
		for option in forks[fork_id].options:
			for flag in option.routes:
				for link in _chain(parent, str(flag)): routes[link] = true
	for flag in used: routes[flag] = true


	var rank: = {}
	for fork_id in forks:
		for option in forks[fork_id].options:
			for flag in option.routes:
				if not rank.has(flag): rank[flag] = rank.size()
	var ordered: Array = [TRUNK]
	_order_routes(parent, routes, rank, "", ordered)


	var masks: Array = []
	for step in steps:
		var thread: = str((step.def as Dictionary).get("thread", ""))
		for participant in repository.get_thread(thread).get("participants", []):
			var flag: = str(repository.get_profile(str(participant)).get("unknown_until", ""))
			if not flag.is_empty() and not masks.has(flag): masks.append(flag)
	var profile: Dictionary = repository.get_profile(str(quest.character))
	var portrait: = PORTRAIT_PATTERN % str(quest.id)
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


static func _order_routes(parent: Dictionary, routes: Dictionary, rank: Dictionary, under: String, out: Array) -> void :
	var children: Array = []
	for flag in routes:
		if str(parent.get(flag, "")) == under and not out.has(flag): children.append(flag)
	children.sort_custom( func(a: String, b: String) -> bool:
		var left: = int(rank.get(a, 1 << 20))
		var right: = int(rank.get(b, 1 << 20))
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
	var shipped: = ContentAudienceScript.step_audience(str(row.id))
	if not shipped.is_empty(): return shipped
	var declared: = str((row.def as Dictionary).get("audience", ""))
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

static func _keep_media(repository: StoryRepository, media_id: String, ids: Array) -> void :
	if media_id.is_empty() or ids.has(media_id): return
	var entry: Dictionary = repository.get_media(media_id)
	if entry.is_empty() or bool(entry.get("scene", false)): return
	ids.append(media_id)














static func girl_signature(plan: Dictionary, plan_girl: Dictionary, engine: StoryEngine, unlocked: Dictionary) -> String:
	var parts: PackedStringArray = []
	var quest_id: = str(plan_girl.id)
	parts.append(str(engine.armed_quests.get(quest_id, {}).get("step", "")))
	for flag in plan.get("route_flags", []):
		parts.append(str(int(bool(engine.flags.get(str(flag), false)))))
	for flag in plan_girl.get("masks", []):
		parts.append(str(int(bool(engine.flags.get(str(flag), false)))))
	for step in plan_girl.steps:
		var def: Dictionary = step.def
		parts.append("%d%d" % [int(bool(engine.flags.get(str(def.get("done_flag", "")), false))), 
			int(engine.started_steps.has(str(step.id)))])
		for raw in def.get("requirements", []):
			var requirement: Dictionary = raw
			if requirement.has("flag"): parts.append(str(int(engine.flag_on(str(requirement.flag)))))
			if requirement.has("var"): parts.append(str(engine.variables.get(str(requirement.get("var", "")), 0)))
		var opened: = 0
		for media_id in step.media:
			if unlocked.has(media_id): opened += str(media_id).hash()
		parts.append(str(opened))
	for flag in plan_girl.routes:
		parts.append(str(int(bool(engine.flags.get(str(flag), false)))))
	for fork_id in plan.get("forks", {}):
		parts.append(str(engine.choices.get(str(fork_id), "")))



	var inner: Dictionary = plan_girl.get("inner_choices", {})
	for choice_id in inner:
		parts.append(str(engine.choices.get(str(choice_id), "")))
	for thread in engine.pending_choices:
		var pending: = str((engine.pending_choices[thread] as Dictionary).get("id", ""))
		if (plan_girl.forks as Array).has(pending) or inner.has(pending): parts.append(pending)
	return "|".join(parts)









static func lost_flags(plan: Dictionary, engine: StoryEngine) -> Dictionary:
	var dead: Dictionary = engine.dead_flags().duplicate()
	var setters: Dictionary = plan.get("setters", {})
	if setters.is_empty() or engine.repository == null: return dead
	var quests: Array = engine.repository.quests
	var rounds: = 0
	var grew: = true
	while grew and rounds < 8:
		grew = false
		rounds += 1

		var prologue: = _reach_now(plan, engine, plan.get("prologue_roots", []), dead)
		var reach: = {}
		var dead_steps: = {}
		for quest in quests:
			for step_id in StoryEngine.dead_steps_in(quest, dead, engine.flags):
				dead_steps[step_id] = true
				var done: = str(plan.get("step_done", {}).get(step_id, ""))
				if not done.is_empty() and not dead.has(done) and not bool(engine.flags.get(done, false)):
					dead[done] = true
					grew = true
		for flag in setters:
			if dead.has(flag) or engine.flag_on(str(flag)): continue
			if _still_settable(plan, engine, setters[flag], prologue, dead_steps, reach, dead): continue
			dead[flag] = true
			grew = true
	return dead

static func _still_settable(plan: Dictionary, engine: StoryEngine, blocks: Array, prologue: Dictionary, 
		dead_steps: Dictionary, reach: Dictionary, dead: Dictionary) -> bool:
	var owners: Dictionary = plan.get("block_owners", {})
	for block_id in blocks:
		if prologue.has(block_id): return true
		for owner in owners.get(block_id, []):
			var step_id: = str(owner[1])
			if dead_steps.has(step_id): continue
			if not reach.has(step_id):
				reach[step_id] = _reach_now(plan, engine, plan.get("step_entries", {}).get(step_id, []), dead)
			if (reach[step_id] as Dictionary).has(block_id): return true
	return false






static func _reach_now(plan: Dictionary, engine: StoryEngine, starts: Array, dead: Dictionary = {}) -> Dictionary:
	var summary: Dictionary = plan.get("summary", {})
	var entries: Dictionary = plan.get("entries", {})
	var first: = {}
	for start in starts: first[str(start)] = true
	var seen: = {}
	var todo: Array = starts.duplicate()
	while not todo.is_empty():
		var block_id: = str(todo.pop_back())
		if block_id.is_empty() or seen.has(block_id) or not summary.has(block_id): continue
		if entries.has(block_id) and not first.has(block_id): continue
		seen[block_id] = true
		var info: Dictionary = summary[block_id]
		var guards: Dictionary = info.get("guards", {})
		for target in info.next:
			var open: = true
			for flag in guards.get(target, []):
				if dead.has(flag) and not engine.flag_on(str(flag)): open = false
			if open: todo.append(target)
		var choice: = str(info.choice)
		if choice.is_empty(): continue
		var index: = (info.keys as Array).find(str(engine.choices[choice])) if engine.choices.has(choice) else -1
		if index >= 0: todo.append(info.options[index])
		else: todo.append_array(info.options)
	return seen





static func girl_view(plan: Dictionary, plan_girl: Dictionary, engine: StoryEngine, unlocked: Dictionary, 
		lost: Variant = null) -> Dictionary:
	var forks: Dictionary = plan.forks
	var parent: Dictionary = plan.route_parent
	var data: Dictionary = plan.get("data", {})
	var quest_id: = str(plan_girl.id)
	var quest: = _engine_quest(engine, quest_id)
	var all_dead: Dictionary = lost if lost is Dictionary else lost_flags(plan, engine)
	var dead: Dictionary = StoryEngine.dead_steps_in(quest, all_dead, engine.flags) if not quest.is_empty() else {}


	var current: = ""
	for raw in quest.get("steps", []):
		var step: Dictionary = raw
		if dead.has(str(step.get("id", ""))): continue
		var done: = str(step.get("done_flag", ""))
		if done.is_empty() or not bool(engine.flags.get(done, false)):
			current = str(step.get("id", ""))
			break
	var presented: = {}
	for thread in engine.pending_choices:
		presented[str((engine.pending_choices[thread] as Dictionary).get("id", ""))] = true
	var ctx: = {"plan": plan, "engine": engine, "unlocked": unlocked, "dead": dead, "all_dead": all_dead, 
		"current": current, "quest": quest_id, "dead_by_quest": {quest_id: dead}}



	var state: = {TRUNK: "taken"}
	for flag in plan_girl.routes:
		if flag == TRUNK: continue
		state[flag] = _route_state(str(flag), forks, parent, engine, all_dead, state)


	var by_route: = {}
	for flag in plan_girl.routes: by_route[flag] = []
	for step in plan_girl.steps:
		var route: = str(step.route) if not str(step.route).is_empty() else TRUNK
		if not by_route.has(route): by_route[route] = []
		(by_route[route] as Array).append(step)

	var info: Dictionary = plan.get("route_info", {})
	var girl_media: = {}
	var girl_unlocked: = 0
	var routes_out: Array = []
	var real_fork: = {}
	var position: = {}
	for flag in plan_girl.routes:
		var route_steps: Array = []
		var route_media: = {}
		var route_unlocked: = 0
		var here: = -1
		var finished: = true
		var closed_seen: = false
		for step in by_route.get(flag, []):
			var view: = _step_view(step, ctx, str(state.get(flag, "open")))


			if closed_seen: view.erase("closed_by")
			if str(view.status) == "closed": closed_seen = true
			if here < 0 and str(state.get(flag, "")) == "taken" and not ["done", "closed", "skipped"].has(str(view.status)):
				here = route_steps.size()
				view.here = true
			if not ["done", "closed", "skipped"].has(str(view.status)): finished = false
			route_steps.append(view)
			for media_id in step.media:
				if route_media.has(media_id): continue
				route_media[media_id] = true
				if unlocked.has(media_id): route_unlocked += 1
				if not girl_media.has(media_id):
					girl_media[media_id] = true
					if unlocked.has(media_id): girl_unlocked += 1
		var fork_id: = "" if flag == TRUNK else _fork_of_route(forks, str(flag))
		real_fork[flag] = fork_id
		var route_info: Dictionary = info.get(flag, {})
		var name: = route_name(str(flag), data)
		if flag == TRUNK:
			var trunk: Dictionary = data.get("trunk", {})
			name = data_text(trunk.get("prologue" if route_steps.is_empty() else "common"), name)
		routes_out.append({
			"id": str(flag), 
			"kind": route_kind(str(flag), data), 
			"name": name, 
			"parent": "" if flag == TRUNK else (str(parent.get(flag, "")) if not str(parent.get(flag, "")).is_empty() else TRUNK), 
			"depth": 0 if flag == TRUNK else _depth(parent, str(flag)), 
			"fork": _public_fork(plan, fork_id), 
			"state": str(state.get(flag, "open")), 


			"passage": bool(route_info.get("passage", false)), 

			"written": flag == TRUNK or bool(route_info.get("written", true)), 
			"steps": route_steps, 
			"steps_total": route_steps.size(), 
			"steps_done": route_steps.filter( func(s: Dictionary) -> bool: return str(s.status) == "done").size(), 
			"photos_total": route_media.size(), 
			"photos_unlocked": route_unlocked, 
			"position": here, 
			"finished": finished and not route_steps.is_empty() and str(state.get(flag, "")) == "taken", 
		})



	var cursor: = TRUNK
	var last_taken: = TRUNK
	var guard: = 0
	while position.is_empty() and guard < 16:
		guard += 1
		var route_view: Dictionary = {}
		for candidate in routes_out:
			if str(candidate.id) == cursor: route_view = candidate
		if route_view.is_empty(): break
		last_taken = cursor
		if int(route_view.position) >= 0:
			var step_view: Dictionary = route_view.steps[int(route_view.position)]
			position = {"route": cursor, "step": str(step_view.id), "index": int(route_view.position), "fork": ""}
			break
		var next: = ""
		var waiting: = ""
		for candidate in routes_out:
			if str(candidate.parent) != cursor or str(candidate.id) == TRUNK: continue
			if str(candidate.state) == "taken": next = str(candidate.id)
			elif str(candidate.state) == "open" and waiting.is_empty(): waiting = str(real_fork.get(candidate.id, ""))
		if next.is_empty():
			if not waiting.is_empty():
				var at: = _root_fork(forks, waiting, engine)
				var fork: Dictionary = forks.get(at, {})



				var owner_done: = not str(fork.get("owner_step", "")).is_empty()\
				and bool(engine.flags.get(str(plan.get("step_done", {}).get(str(fork.owner_step), "")), false))
				position = {"route": cursor, "step": "", "index": -1, "fork": _public_fork(plan, at), 
					"missed": owner_done and not engine.choices.has(at) and not presented.has(at)}
			break
		cursor = next

	var forks_out: Array = []
	for fork_id in plan_girl.forks:
		forks_out.append(_fork_view(str(fork_id), ctx, presented, plan_girl))

	var steps_total: = 0
	var steps_done: = 0
	var steps_closed: = 0
	for route_view in routes_out:
		steps_total += int(route_view.steps_total)
		steps_done += int(route_view.steps_done)
		for step_view in route_view.steps:
			if str(step_view.status) == "closed" or str(step_view.status) == "skipped": steps_closed += 1





	var ending: = ""
	if position.is_empty():
		ending = "written"
		for route_view in routes_out:
			if str(route_view.id) != last_taken: continue
			if not bool(route_view.written): ending = "unwritten"
			for step_view in route_view.steps:
				if step_view.has("closed_by") and ending == "written": ending = "blocked"
		for fork_view in forks_out:
			for option in fork_view.options:
				if bool(option.taken) and bool(option.ends) and ending == "written": ending = "dead_end"
	var profile: Dictionary = plan_girl.name_source
	return {
		"id": quest_id, 
		"profile": str(plan_girl.profile), 
		"name": display_name(profile, quest_id), 
		"portrait": str(plan_girl.portrait), 
		"avatar": str(plan_girl.avatar), 
		"routes": routes_out, 
		"forks": forks_out, 
		"position": position, 

		"finished": position.is_empty() and steps_closed < steps_total, 
		"ending": ending, 




		"closed": steps_total > 0 and steps_closed == steps_total and ending != "unwritten", 
		"steps_total": steps_total, 
		"steps_done": steps_done, 
		"photos_total": girl_media.size(), 
		"photos_unlocked": girl_unlocked, 
	}



static func _root_fork(forks: Dictionary, fork_id: String, engine: StoryEngine) -> String:
	var cursor: = fork_id
	var guard: = 0
	while forks.has(cursor) and not str(forks[cursor].parent_fork).is_empty() and guard < 16:
		guard += 1
		var up: = str(forks[cursor].parent_fork)

		if engine.choices.has(up): break
		cursor = up
	return cursor

static func _engine_quest(engine: StoryEngine, quest_id: String) -> Dictionary:
	for raw in engine.repository.quests:
		if str((raw as Dictionary).get("id", "")) == quest_id: return raw
	return {}

static func _route_state(flag: String, forks: Dictionary, parent: Dictionary, engine: StoryEngine, 
		dead_routes: Dictionary, known: Dictionary) -> String:
	var up: = str(parent.get(flag, ""))
	var up_state: = "taken" if up.is_empty() else str(known.get(up, _route_state(up, forks, parent, engine, dead_routes, known)))
	if bool(engine.flags.get(flag, false)):
		return "closed" if up_state == "closed" else "taken"
	if up_state == "closed" or dead_routes.has(flag): return "closed"

	var fork_id: = _fork_of_route(forks, flag)
	if not fork_id.is_empty() and engine.choices.has(fork_id):
		var taken: = str(engine.choices[fork_id])
		for option in forks[fork_id].options:
			if str(option.key) != taken: continue
			if (option.routes as Array).has(flag): return "taken"
			var further: = {}
			for nested in option.next_forks:
				for reachable in _fork_routes(forks, str(nested), {}): further[reachable] = true
			return "open" if further.has(flag) else "closed"
	return "open"











static func _step_view(step: Dictionary, ctx: Dictionary, route_state: String) -> Dictionary:
	var plan: Dictionary = ctx.plan
	var engine: StoryEngine = ctx.engine
	var unlocked: Dictionary = ctx.unlocked
	var def: Dictionary = step.def
	var step_id: = str(step.id)
	var audience: = str(step.audience)
	var locked: = not bool(step.owned) and audience != "public"
	var skipped: = _skipped_by(plan, step_id, engine)
	var done: = bool(step.owned) and bool(engine.flags.get(str(def.get("done_flag", "")), false))
	var started: = engine.started_steps.has(step_id)
	var status: = "upcoming"
	if skipped: status = "skipped"
	elif done: status = "done"
	elif route_state == "closed" or (ctx.dead as Dictionary).has(step_id): status = "closed"
	elif locked: status = "locked"
	elif step_id == str(ctx.current) and route_state == "taken":
		status = "current" if started or engine.requirements_met(def.get("requirements", [])) else "waiting"
	var reached: = (done and not skipped) or (started and status != "closed" and status != "skipped")
	var photos: Array = []
	var opened: = 0
	for media_id in step.media:
		if unlocked.has(media_id):
			opened += 1
			photos.append(_open_photo(engine.repository, str(media_id)))
		else:
			photos.append(_closed_photo(str(media_id), audience, locked))
	var view: = {
		"id": step_id, 
		"index": int(step.index), 
		"title": step_title(plan, step_id, def), 
		"status": status, 
		"reached": reached, 
		"here": false, 
		"audience": audience, 
		"tier": int(TIER_OF.get(audience, 0)), 
		"tier_label": ContentAudienceScript.label(audience) if audience != "public" else "", 
		"locked": locked, 
		"photos_total": photos.size(), 
		"photos_unlocked": opened, 
		"photos": photos, 
		"subpaths": has_subpaths(step), 
		"zoom": "branches" if has_subpaths(step) else "photos", 
	}
	if status == "waiting":
		var missing: Array = []
		for raw in def.get("requirements", []):
			var requirement: Dictionary = raw
			if requirement.has("flag") and engine.flag_on(str(requirement.flag)) != bool(requirement.get("value", true)):
				missing.append(str(requirement.flag))
		view["waits"] = _reasons(ctx, missing, def, true)
		if (view.waits as Array).is_empty(): view["waits"] = [{"kind": "story"}]
	elif status == "closed" and route_state != "closed":


		var killers: Array = []
		for raw in def.get("requirements", []):
			var flag: = str((raw as Dictionary).get("flag", ""))
			if bool((raw as Dictionary).get("value", true)) and (ctx.all_dead as Dictionary).has(flag)\
			and not (plan.get("route_flags", []) as Array).has(flag):
				killers.append(flag)
		var reasons: = _reasons(ctx, killers, def, false)
		reasons = reasons.filter( func(reason: Dictionary) -> bool: return str(reason.kind) != "story")
		if not reasons.is_empty(): view["closed_by"] = reasons
	var only: = _only_on(plan, step_id)
	if not only.is_empty(): view["only_on"] = only
	if reached:
		view["thread"] = str(def.get("thread", ""))
		view["contact"] = engine.get_thread_title(str(def.get("thread", "")))
		view["started"] = started
		view["armed"] = str(engine.armed_quests.get(str(step.get("quest", "")), {}).get("step", "")) == step_id
		view["time"] = str(def.get("start_time", ""))
	return view


static func _skipped_by(plan: Dictionary, step_id: String, engine: StoryEngine) -> bool:
	for pair in plan.get("skips", {}).get(step_id, []):
		if engine.choices.has(str(pair[0])) and str(engine.choices[str(pair[0])]) == str(pair[1]): return true
	return false



static func _only_on(plan: Dictionary, step_id: String) -> Dictionary:
	var pairs: Array = plan.get("skips", {}).get(step_id, [])
	if pairs.is_empty(): return {}
	var fork_id: = str(pairs[0][0])
	var fork: Dictionary = plan.forks.get(fork_id, {})
	var keep: Array = []
	var index: = 0
	for option in fork.get("options", []):
		index += 1
		if not (option.get("skips", []) as Array).has(step_id): keep.append(str(index))
	return {"fork": _public_fork(plan, fork_id), "options": keep}






static func _reasons(ctx: Dictionary, flags: Array, def: Dictionary, alive: bool) -> Array:
	var plan: Dictionary = ctx.plan
	var quest_id: = str(ctx.quest)
	var setters: Dictionary = plan.get("setters", {})
	var owners: Dictionary = plan.get("block_owners", {})
	var apps: Dictionary = plan.get("data", {}).get("app_flags", {})
	var out: Array = []
	var girls: = {}
	var order: Array = []
	var prologue: = false
	var story: = false
	for raw_flag in flags:
		var flag: = str(raw_flag)
		if flag == StoryEngine.PROLOGUE_DONE_FLAG:
			prologue = true
			continue
		var found: = {}
		var outside: = false
		var own: = false
		for block_id in setters.get(flag, []):
			var block_owners: Array = owners.get(block_id, [])
			if block_owners.is_empty(): outside = true
			for owner in block_owners:
				if str(owner[0]) == quest_id:
					own = true
					continue
				if not found.has(owner[0]): found[owner[0]] = []
				if not (found[owner[0]] as Array).has(owner[1]): (found[owner[0]] as Array).append(str(owner[1]))
		if found.is_empty() and not outside and not own:
			for need in _needs_list(def):
				var other: = str(need.get("quest", ""))
				if other.is_empty() or other == quest_id: continue
				if not found.has(other): found[other] = []
				(found[other] as Array).append(str(need.get("step", "")))
		if found.is_empty():
			if outside: prologue = true
			else: story = true
			continue
		for other in found:
			var steps: Array = found[other]
			if alive:
				var dead: = _dead_of(ctx, str(other))
				var living: Array = steps.filter( func(id: String) -> bool: return not dead.has(id))
				if not living.is_empty(): steps = living
			if not girls.has(other):
				girls[other] = {"kind": "girl", "girl": str(other), "name": _girl_name(plan, str(other)), "steps": []}
				order.append(other)
			for step_id in steps:
				var known: = false
				for entry in girls[other].steps:
					if str(entry.id) == step_id: known = true
				if not known:
					girls[other].steps.append({"id": step_id, "title": step_title(plan, step_id, _plan_step_def(plan, step_id))})
			if apps.has(flag): girls[other]["app"] = str((apps[flag] as Dictionary).get("app", ""))
	if prologue: out.append({"kind": "prologue"})
	for other in order: out.append(girls[other])
	if story and out.is_empty(): out.append({"kind": "story"})
	return out


static func _needs_list(def: Dictionary) -> Array:
	var needs: Variant = def.get("needs_step", {})
	if needs is not Dictionary or (needs as Dictionary).is_empty(): return []
	var out: Array = [needs]
	for raw in (needs as Dictionary).get("or", []):
		if raw is Dictionary: out.append(raw)
	return out

static func _dead_of(ctx: Dictionary, quest_id: String) -> Dictionary:
	var cache: Dictionary = ctx.dead_by_quest
	if not cache.has(quest_id):
		var engine: StoryEngine = ctx.engine
		var quest: = _engine_quest(engine, quest_id)
		cache[quest_id] = StoryEngine.dead_steps_in(quest, ctx.all_dead, engine.flags) if not quest.is_empty() else {}
	return cache[quest_id]

static func _girl_name(plan: Dictionary, quest_id: String) -> String:
	for plan_girl in plan.get("girls", []):
		if str(plan_girl.id) == quest_id: return display_name(plan_girl.name_source, quest_id)
	return quest_id.capitalize()

static func _plan_step_def(plan: Dictionary, step_id: String) -> Dictionary:
	for plan_girl in plan.get("girls", []):
		for step in plan_girl.steps:
			if str(step.id) == step_id: return step.def
	return {}



static func step_title(plan: Dictionary, step_id: String, def: Dictionary) -> String:
	var shown: = TextCatalogScript.content_field(def, "title", step_id)
	var titles: Dictionary = plan.get("data", {}).get("titles", {})
	return data_text(titles[step_id], shown) if titles.has(step_id) else shown

static func _public_fork(plan: Dictionary, fork_id: String) -> String:
	return str(plan.get("fork_public", {}).get(fork_id, "")) if not fork_id.is_empty() else ""

static func _public_option(fork: Dictionary, key: String) -> String:
	var index: = 0
	for option in fork.get("options", []):
		index += 1
		if str(option.key) == key: return str(index)
	return ""

static func _open_photo(repository: StoryRepository, media_id: String) -> Dictionary:
	var entry: Dictionary = repository.get_media(media_id)
	var audience: = ContentAudienceScript.photo_audience(media_id)
	return {"state": "unlocked", "media_id": media_id, "path": str(entry.get("path", "")), 
		"title": TextCatalogScript.content_field(entry, "title", media_id), 
		"tier": int(TIER_OF.get(audience, 0))}



static func _closed_photo(media_id: String, step_audience: String, step_locked: bool) -> Dictionary:
	var audience: = ContentAudienceScript.photo_audience(media_id)
	if audience.is_empty(): audience = step_audience if step_locked else "public"
	var tier: = int(TIER_OF.get(audience, 0))
	if step_locked:
		return {"state": "locked", "tier": maxi(tier, int(TIER_OF.get(step_audience, 0)))}
	return {"state": "blurred", "tier": tier}






static func _fork_view(fork_id: String, ctx: Dictionary, presented: Dictionary, plan_girl: Dictionary) -> Dictionary:
	var plan: Dictionary = ctx.plan
	var engine: StoryEngine = ctx.engine
	var forks: Dictionary = plan.forks
	var parent: Dictionary = plan.route_parent
	var girl_routes: Array = plan_girl.routes
	var fork: Dictionary = forks[fork_id]
	var taken: = str(engine.choices.get(fork_id, ""))
	var reached: = engine.choices.has(fork_id) or presented.has(fork_id)
	var girl_steps: = {}
	var girl_required: = {}
	for step in plan_girl.steps:
		girl_steps[str(step.id)] = step
		for raw in (step.def as Dictionary).get("requirements", []):
			if not (raw as Dictionary).has("flag"): continue
			var flag: = str((raw as Dictionary).flag)
			if not girl_required.has(flag): girl_required[flag] = []
			(girl_required[flag] as Array).append(str(step.id))


	var her_gates: = {}
	for option in fork.options:
		for flag in option.get("gates", []):
			if girl_required.has(flag): her_gates[flag] = true
	var options: Array = []
	var taken_route: = ""
	var taken_public: = ""
	var index: = 0
	for option in fork.options:
		index += 1
		var route: = ""
		for flag in option.routes:
			if girl_routes.has(flag): route = str(flag)
		var next_fork: = ""
		for nested in option.next_forks:
			if next_fork.is_empty(): next_fork = str(nested)
		var is_taken: = not taken.is_empty() and str(option.key) == taken
		if bool(fork.synthetic): is_taken = bool(engine.flags.get(route, false))
		if is_taken:
			taken_route = route
			taken_public = str(index)
		var skips: Array = (option.get("skips", []) as Array).filter( func(id: String) -> bool: return girl_steps.has(id))
		var ends: = route.is_empty() and next_fork.is_empty()
		if str(fork.kind) == "step":
			ends = false
			for flag in her_gates:
				if (option.get("gates", []) as Array).has(flag): continue



				var needed: = false
				for step_id in girl_required[flag]:
					if not (option.get("skips", []) as Array).has(step_id): needed = true
				if needed: ends = true
		var out: = {
			"key": str(index), 
			"route": route, 
			"next_fork": _public_fork(plan, next_fork), 
			"skips": skips, 
			"ends": ends, 
			"taken": is_taken, 
		}
		if reached and not (option.option as Dictionary).is_empty():
			out["label"] = TextCatalogScript.content_field(option.option, "label", str(option.key))
		options.append(out)
	var home: = ""
	for option in fork.options:
		for flag in option.routes:
			if home.is_empty() and girl_routes.has(flag): home = str(parent.get(flag, ""))
	if str(fork.kind) == "step" and girl_steps.has(str(fork.owner_step)):
		home = str(girl_steps[str(fork.owner_step)].route)
	var parent_fork: Dictionary = forks.get(str(fork.parent_fork), {})
	return {
		"id": _public_fork(plan, fork_id), 
		"kind": str(fork.kind), 
		"route": home if not home.is_empty() else TRUNK, 
		"after_step": str(fork.owner_step), 
		"parent_fork": _public_fork(plan, str(fork.parent_fork)), 
		"parent_option": _public_option(parent_fork, str(fork.parent_option)) if not parent_fork.is_empty() else "", 
		"reached": reached or bool(fork.synthetic) and not taken_route.is_empty(), 
		"taken": taken_public, 
		"taken_route": taken_route, 
		"options": options, 
	}








































static func _interiors(summary: Dictionary, quests: Array) -> Dictionary:
	var out: = {}
	for quest in quests:
		for row in quest.rows:
			if not bool(row.owned): continue
			var def: Dictionary = row.def
			var starts: Array = [str(def.get("block", ""))]
			for extra in def.get("media_blocks", []):
				if not starts.has(str(extra)): starts.append(str(extra))
			var choices: Array = []
			var opening: = 0
			for block_id in row.blocks:
				var info: Dictionary = summary[block_id]
				if str(info.choice).is_empty(): continue
				choices.append(str(info.choice))
				var targets: = {}
				for target in info.options:
					if str(target) != str(block_id): targets[str(target)] = true
				if targets.size() >= 2: opening += 1
			out[str(row.id)] = {"known": true, "choices": choices, "subpaths": opening, "starts": starts, 
				"blocks": row.blocks}
	return out



static func interior_region(plan: Dictionary, step: Dictionary, repository: StoryRepository) -> Dictionary:
	var interior: Dictionary = step.get("interior", {})
	if not bool(interior.get("known", false)): return {}
	if not interior.has("region"):
		var ctx: = {"blocks": repository.flow.get("blocks", {}), "summary": plan.summary, "forks": plan.forks, 
			"repository": repository, "count": 0, "subpaths": 0, "ids": [], "claims": {}, "numbers": {}}
		var region: = _zoom_region(ctx, interior.starts, interior.blocks, "", 0)
		_resolve_rejoins(region, ctx.numbers)
		interior["region"] = region
		interior["drawn_choices"] = ctx.ids
		interior["drawn_subpaths"] = int(ctx.subpaths)
	return interior.region


static func _resolve_rejoins(region: Dictionary, numbers: Dictionary) -> void :
	for segment in region.get("segments", []):
		if str(segment.kind) != "choice": continue
		for option in segment.choice.options:
			var ref: Array = option.get("rejoins_ref", [])
			if ref.size() == 2 and numbers.has(ref[0]):
				option["rejoins"] = {"choice": str(numbers[ref[0]]), "option": str(int(ref[1]) + 1)}
			_resolve_rejoins(option.region, numbers)


static func has_subpaths(step: Dictionary) -> bool:
	return int((step.get("interior", {}) as Dictionary).get("subpaths", 0)) > 0






static func _zoom_distances(summary: Dictionary, starts: Array, allowed: Dictionary, stops: Dictionary, 
		exit: String = "", hit: Dictionary = {}, sibling: Dictionary = {}, outer: Dictionary = {}) -> Dictionary:
	var dist: = {}
	var queue: Array = []
	for start in starts:
		if _zoom_enter(str(start), 0, dist, queue, allowed, stops, exit, hit, sibling, outer): pass


	var nested: = {}
	var at: = 0
	while at < queue.size():
		var block_id: String = queue[at]
		at += 1
		var info: Dictionary = summary[block_id]
		var step: = int(dist[block_id]) + 1
		for target in info.next:
			_zoom_enter(str(target), step, dist, queue, allowed, stops, exit, hit, sibling, outer)
		for target in info.options:
			_zoom_enter(str(target), step, dist, queue, allowed, stops, exit, nested, sibling, outer)
	if nested.has("exit"): hit["exit"] = true
	return dist

static func _zoom_enter(id: String, step: int, dist: Dictionary, queue: Array, allowed: Dictionary, stops: Dictionary, 
		exit: String, hit: Dictionary, sibling: Dictionary, outer: Dictionary) -> bool:
	if not exit.is_empty() and id == exit: hit["exit"] = true
	if dist.has(id) or stops.has(id): return false
	if sibling.has(id):
		if not hit.has("rejoins"): hit["rejoins"] = sibling[id]
		return false
	if not allowed.has(id):
		if outer.has(id) and not hit.has("rejoins"): hit["rejoins"] = outer[id]
		return false
	dist[id] = step
	queue.append(id)
	return true

static func _by_distance(dist: Dictionary) -> Array:
	var order: Array = dist.keys()
	order.sort_custom( func(a: String, b: String) -> bool:
		return int(dist[a]) < int(dist[b]) if int(dist[a]) != int(dist[b]) else a < b)
	return order




static func _zoom_region(ctx: Dictionary, starts: Array, allowed: Dictionary, exit: String, depth: int) -> Dictionary:
	var summary: Dictionary = ctx.summary
	var dist: = _zoom_distances(summary, starts, allowed, {})
	var order: = _by_distance(dist)
	var media: Array = []
	for block_id in order:
		for media_id in summary[block_id].media: _keep_media(ctx.repository, str(media_id), media)
	if depth > ZOOM_MAX_DEPTH:
		return {"segments": [{"kind": "photos", "media": media}] if not media.is_empty() else [], "media": media, "blocks": dist}




	var top: Array = []
	var splits: = {}
	var covered: = {}
	for block_id in order:
		if str(summary[block_id].choice).is_empty() or covered.has(block_id): continue
		var split: = _zoom_split(ctx, str(block_id), dist, exit)
		splits[block_id] = split
		top.append(block_id)
		for sub in split.subs: covered.merge(sub)

	var buckets: Array = []
	for index in top.size() + 1: buckets.append([])
	var placed: = {}
	for block_id in order:
		if covered.has(block_id): continue
		var slot: = 0
		for choice_block in top:
			if int(dist[choice_block]) < int(dist[block_id]): slot += 1
		for media_id in summary[block_id].media:
			if placed.has(str(media_id)): continue
			var kept: Array = buckets[slot]
			var before: = kept.size()
			_keep_media(ctx.repository, str(media_id), kept)
			if kept.size() > before: placed[str(media_id)] = true
	var segments: Array = []
	for index in top.size():
		if not (buckets[index] as Array).is_empty(): segments.append({"kind": "photos", "media": buckets[index]})
		segments.append({"kind": "choice", "choice": _zoom_choice(ctx, str(top[index]), splits[top[index]], exit, depth)})
	if not (buckets[top.size()] as Array).is_empty(): segments.append({"kind": "photos", "media": buckets[top.size()]})
	return {"segments": segments, "media": media, "blocks": dist}





static func _zoom_split(ctx: Dictionary, block_id: String, allowed: Dictionary, exit: String) -> Dictionary:
	var summary: Dictionary = ctx.summary
	var targets: Array = summary[block_id].options
	var stops: = {block_id: true}
	var reach: Array = []
	for target in targets: reach.append(_zoom_distances(summary, [target], allowed, stops))
	var junction: = ""
	var best_far: = 0
	var best_sum: = 0
	if not reach.is_empty():
		for candidate in reach[0]:
			var far: = 0
			var sum: = 0
			var everywhere: = true
			for dist in reach:
				if not (dist as Dictionary).has(candidate):
					everywhere = false
					break
				far = maxi(far, int(dist[candidate]))
				sum += int(dist[candidate])
			if not everywhere: continue
			if junction.is_empty() or far < best_far or (far == best_far and (sum < best_sum or (sum == best_sum and candidate < junction))):
				junction = str(candidate)
				best_far = far
				best_sum = sum
	if not junction.is_empty(): stops[junction] = true
	var subs: Array = []
	var rejoins: Array = []
	var leaving: = 0
	var claimed: = {}
	for index in targets.size():
		var hit: = {}
		var sub: = _zoom_distances(summary, [targets[index]], allowed, stops, exit, hit, claimed, ctx.claims)
		subs.append(sub)
		var ref: Array = hit.get("rejoins", [])
		rejoins.append(ref)

		if hit.has("exit") or (ref.size() == 2 and str(ref[0]) != block_id): leaving += 1
		for reached in sub:
			claimed[reached] = [block_id, index]
			ctx.claims[reached] = [block_id, index]



	var joins: = "here"
	if junction.is_empty():
		joins = "parent" if not exit.is_empty() and leaving == targets.size() else "end"
	return {"junction": junction, "subs": subs, "joins": joins, "rejoins": rejoins}

static func _zoom_choice(ctx: Dictionary, block_id: String, split: Dictionary, exit: String, depth: int) -> Dictionary:
	var summary: Dictionary = ctx.summary
	var info: Dictionary = summary[block_id]
	var choice_id: = str(info.choice)
	ctx.count = int(ctx.count) + 1
	var number: = str(ctx.count)
	(ctx.ids as Array).append(choice_id)
	ctx.numbers[block_id] = number
	var step: = {}
	for raw in (ctx.blocks as Dictionary).get(block_id, []):
		if str((raw as Dictionary).get("id", "")) == choice_id: step = raw
	var raw_options: Array = step.get("options", [])

	var inner_exit: = str(split.junction) if not str(split.junction).is_empty() else exit
	var options: Array = []
	var any_path: = false
	var places: = {}
	for index in (info.options as Array).size():
		var sub: Dictionary = split.subs[index]
		var region: = {"segments": [], "media": [], "blocks": {}}


		places[str(split.rejoins[index])] = true
		if not sub.is_empty():
			any_path = true
			region = _zoom_region(ctx, [info.options[index]], sub, inner_exit, depth + 1)
		options.append({"key": str(info["keys"][index]), "option": raw_options[index] if index < raw_options.size() else {}, 
			"region": region, "empty": sub.is_empty(), "own": [], "rejoins_ref": split.rejoins[index]})


	for index in options.size():
		for media_id in options[index].region.media:
			var alone: = true
			for other in options.size():
				if other != index and (options[other].region.media as Array).has(media_id): alone = false
			if alone: (options[index].own as Array).append(media_id)

	var merged: = not any_path and places.size() <= 1
	if not merged: ctx.subpaths = int(ctx.subpaths) + 1

	var differ: = false
	for option in options:
		if not (option.own as Array).is_empty(): differ = true


	var fork: Dictionary = (ctx.forks as Dictionary).get(choice_id, {})
	var joins: = str(split.joins)
	if joins == "end" and str(fork.get("kind", "")) == "route": joins = "split"
	return {"number": number, "id": choice_id, "block": block_id, "junction": str(split.junction), "step": step, 
		"options": options, "joins": joins, "photos_differ": differ, 
		"merged": merged, "fork": choice_id if (ctx.forks as Dictionary).has(choice_id) else ""}



static func zoom_signature(step: Dictionary, engine: StoryEngine, unlocked: Dictionary) -> String:
	var parts: PackedStringArray = [UiPreferencesScript.get_language_id()]
	var interior: Dictionary = step.get("interior", {})
	for choice_id in interior.get("choices", []):
		parts.append(str(engine.choices.get(str(choice_id), "")))
	for thread in engine.pending_choices:
		var pending: = str((engine.pending_choices[thread] as Dictionary).get("id", ""))
		if (interior.get("choices", []) as Array).has(pending): parts.append("?" + pending)
	var opened: = 0
	for media_id in step.get("media", []):
		if unlocked.has(media_id): opened += str(media_id).hash()
	parts.append(str(opened))
	var def: Dictionary = step.get("def", {})
	parts.append("%d%d" % [int(bool(engine.flags.get(str(def.get("done_flag", "")), false))), 
		int(engine.started_steps.has(str(step.get("id", ""))))])
	return "|".join(parts)



















static func step_zoom(plan: Dictionary, step: Dictionary, engine: StoryEngine, unlocked: Dictionary) -> Dictionary:
	var interior: Dictionary = step.get("interior", {})
	var audience: = str(step.get("audience", "public"))
	var locked: = not bool(step.get("owned", false)) and audience != "public"
	var presented: = {}
	for thread in engine.pending_choices:
		presented[str((engine.pending_choices[thread] as Dictionary).get("id", ""))] = true
	var done: = bool(step.get("owned", false)) and bool(engine.flags.get(str((step.get("def", {}) as Dictionary).get("done_flag", "")), false))
	var ctx: = {"plan": plan, "engine": engine, "unlocked": unlocked, "presented": presented, 
		"audience": audience, "locked": locked, "done": done}
	var opened: = 0
	for media_id in step.get("media", []):
		if unlocked.has(media_id): opened += 1
	var known: = bool(interior.get("known", false))
	var segments: Array = []
	if known:
		segments = _zoom_segments_view(ctx, interior_region(plan, step, engine.repository))
	elif not (step.get("media", []) as Array).is_empty():
		segments = [_zoom_photos_view(ctx, step.media)]
	return {
		"step": str(step.get("id", "")), 
		"known": known, 
		"subpaths": has_subpaths(step), 
		"zoom": "branches" if has_subpaths(step) else "photos", 
		"choices_total": (interior.get("choices", []) as Array).size(), 
		"photos_total": (step.get("media", []) as Array).size(), 
		"photos_unlocked": opened, 
		"segments": segments, 
	}

static func _zoom_segments_view(ctx: Dictionary, region: Dictionary) -> Array:
	var out: Array = []
	for segment in region.get("segments", []):
		if str(segment.kind) == "photos": out.append(_zoom_photos_view(ctx, segment.media))
		else: out.append(_zoom_choice_view(ctx, segment.choice))
	return out

static func _zoom_photos_view(ctx: Dictionary, media: Array) -> Dictionary:
	var engine: StoryEngine = ctx.engine
	var unlocked: Dictionary = ctx.unlocked
	var photos: Array = []
	var opened: = 0
	for media_id in media:
		if unlocked.has(media_id):
			opened += 1
			photos.append(_open_photo(engine.repository, str(media_id)))
		else:
			photos.append(_closed_photo(str(media_id), str(ctx.audience), bool(ctx.locked)))
	return {"kind": "photos", "photos": photos, "photos_total": photos.size(), "photos_unlocked": opened}

static func _zoom_choice_view(ctx: Dictionary, choice: Dictionary) -> Dictionary:
	var engine: StoryEngine = ctx.engine
	var unlocked: Dictionary = ctx.unlocked
	var choice_id: = str(choice.id)
	var made: = engine.choices.has(choice_id)
	var taken_key: = str(engine.choices.get(choice_id, ""))
	var reached: Array = []
	var any_reached: = false
	for option in choice.options:
		var is_reached: = made and str(option.key) == taken_key
		for media_id in option.own:
			if unlocked.has(media_id): is_reached = true
		reached.append(is_reached)
		if is_reached: any_reached = true
	var seen: = made or (ctx.presented as Dictionary).has(choice_id) or any_reached
	var options: Array = []
	var taken: = ""
	for index in (choice.options as Array).size():
		var option: Dictionary = choice.options[index]
		var is_taken: = made and str(option.key) == taken_key
		if is_taken: taken = str(index + 1)
		var out: = {"key": str(index + 1), "taken": is_taken, "reached": bool(reached[index]), 
			"empty": bool(option.empty), "photos_total": (option.region.media as Array).size()}
		if option.has("rejoins"): out["rejoins"] = option.rejoins
		if seen and not (option.option as Dictionary).is_empty():
			var label: = TextCatalogScript.content_field(option.option, "label", "")
			if not label.is_empty(): out["label"] = label
		if bool(reached[index]):
			var opened: = 0
			for media_id in option.region.media:
				if unlocked.has(media_id): opened += 1
			out["photos_unlocked"] = opened
			out["segments"] = _zoom_segments_view(ctx, option.region)
		options.append(out)
	var view: = {
		"kind": "choice", 
		"id": str(choice.number), 
		"seen": seen, 
		"waiting": (ctx.presented as Dictionary).has(choice_id) and not made, 



		"missed": bool(ctx.done) and not seen and not (ctx.presented as Dictionary).has(choice_id), 
		"taken": taken, 
		"joins": str(choice.joins), 
		"merged": bool(choice.merged), 
		"photos_differ": bool(choice.photos_differ), 
		"fork": _public_fork(ctx.plan, str(choice.fork)), 
		"options": options, 
	}
	if seen:
		var prompt: = TextCatalogScript.content_field(choice.step, "prompt", "")
		if not prompt.is_empty(): view["prompt"] = prompt
	return view





static func route_kind(flag: String, data: Dictionary = {}) -> String:
	if flag == TRUNK or flag.is_empty(): return TRUNK
	var declared: = str((data.get("routes", {}) as Dictionary).get(flag, {}).get("kind", ""))
	if not declared.is_empty(): return declared
	var at: = flag.find("_route_")
	return flag.substr(at + "_route_".length()) if at >= 0 else flag




static func route_name(flag: String, data: Dictionary = {}) -> String:
	var kind: = route_kind(flag, data)
	var fallback: = kind.replace("_", " ").capitalize()
	if kind.length() <= 3: fallback = kind.to_upper()
	fallback = TextCatalogScript.ui_text("path.route.%s" % kind, fallback)
	var declared: Variant = (data.get("routes", {}) as Dictionary).get(flag, {}).get("name", null)
	return data_text(declared, fallback) if declared != null else fallback


static var _letters: RegEx = null

static func display_name(profile: Dictionary, quest_id: String) -> String:
	var name: = TextCatalogScript.content_field(profile, "name", "")
	if _letters == null: _letters = RegEx.create_from_string("\\p{L}")
	var kept: PackedStringArray = []
	for word in name.split(" ", false):
		if _letters.search(word) != null: kept.append(word)
	var clean: = " ".join(kept).strip_edges()
	return clean if not clean.is_empty() else quest_id.capitalize()
