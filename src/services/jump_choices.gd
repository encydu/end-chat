class_name JumpChoices
extends RefCounted



static func targets(engine: StoryEngine, positions: Dictionary, routes: Dictionary) -> Dictionary:
	var reads: = {}
	var starts: = {}
	for quest in engine.repository.quests:
		for step in quest.get("steps", []): starts[str(step.get("block", ""))] = true
	var dead_flags: = StoryEngine.dead_flags_in(engine.repository.quests, routes)
	for quest in engine.repository.quests:
		var steps: Array = quest.get("steps", [])
		var dead: = StoryEngine.dead_steps_in(quest, dead_flags, routes)
		for i in range(int(positions.get(str(quest.id), 0)), steps.size()):
			var step: Dictionary = steps[i]
			if dead.has(str(step.get("id", ""))): continue
			_read_conditions(step.get("requirements", []), reads)
			var first: = str(step.get("block", ""))
			var boundaries: = starts.duplicate()
			boundaries.erase(first)
			var roots: Array = [first]
			roots.append_array(step.get("media_blocks", []))
			for block in reachable(engine.repository, roots, boundaries):
				for item in engine.repository.get_block(str(block)):
					_read_conditions(item, reads)
	return {"reads": reads, "starts": starts, "cache": {}}

static func _read_conditions(value: Variant, reads: Dictionary) -> void :
	if value is Dictionary:
		if str(value.get("kind", "")) == "effect": return
		if value.has("flag"):
			var flag: = str(value.flag)

			if not flag.contains("_route_"): reads["flag:" + flag] = true
		if value.has("var"): reads["var:" + str(value. var )] = true
		for child in value.values(): _read_conditions(child, reads)
	elif value is Array:
		for child in value: _read_conditions(child, reads)

static func reachable(repository: StoryRepository, roots: Array, boundaries: Dictionary) -> Dictionary:
	var pending: = roots.duplicate()
	var visited: = {}
	while not pending.is_empty():
		var block: = str(pending.pop_back())
		if block.is_empty() or visited.has(block) or boundaries.has(block): continue
		visited[block] = true
		for step in repository.get_block(block):
			match str(step.get("kind", "")):
				"route", "activate": pending.append(str(step.get("block", "")))
				"choice":
					for option in step.get("options", []): pending.append(str(option.get("next", "")))
				"branch":
					pending.append(str(step.get("fallback", "")))
					for branch in step.get("branches", []): pending.append(str(branch.get("next", "")))
	return visited

static func matters(repository: StoryRepository, choice: Dictionary, analysis: Dictionary) -> bool:
	var id: = str(choice.get("id", ""))
	var cache: Dictionary = analysis.get("cache", {})
	if cache.has(id): return bool(cache[id])
	var options: Array = choice.get("options", [])
	if options.size() < 2: return false
	var branches: Array = []
	var common: = {}
	for option in options:
		var blocks: = reachable(repository, [str(option.get("next", ""))], analysis.get("starts", {}))
		if branches.is_empty(): common = blocks.duplicate()
		else:
			for block in common.keys():
				if not blocks.has(block): common.erase(block)
		branches.append(blocks)


	var signatures: Array = []
	var reads: Dictionary = analysis.get("reads", {})
	for blocks in branches:
		var signature: = {}
		for block in blocks:
			if common.has(block): continue
			for step in repository.get_block(str(block)):
				if str(step.get("kind", "")) != "effect": continue
				var effect: = str(step.get("effect", ""))
				var args: Dictionary = step.get("args", {})
				var token: = ""
				if effect == "set_flag": token = "flag:" + str(args.get("flag", ""))
				elif effect in ["set_var", "add_var"]: token = "var:" + str(args.get("var", ""))
				if reads.has(token): signature[token + ":" + effect + ":" + str(args.get("value", args.get("amount", true)))] = true
		var keys: Array = signature.keys()
		keys.sort()
		signatures.append(keys)
	var result: = false
	for signature in signatures:
		if signature != signatures[0]: result = true
	cache[id] = result
	return result
