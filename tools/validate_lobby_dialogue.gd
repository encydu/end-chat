extends SceneTree

const DATA_PATH:= "res://content/minigames/lobby_dialogue.json"
const RUNTIME_ENTRIES:= ["LOBBY_JOB_OFFER", "LOBBY_PAID_PERFECT", "LOBBY_PAID_REVIEW"]
const ALLOWED_KINDS:= ["message", "choice", "link", "branch", "effect", "route", "activate"]
const REQUIRED_BLOCKS:= ["LOBBY_JOB_OFFER", "LOBBY_ACCEPT", "LOBBY_LATER", "LOBBY_PAID_PERFECT", "LOBBY_PAID_REVIEW"]
const PackageState = preload("res://src/domain/package_shift_state.gd")

var failures: Array[String] = []
var action_count:= 0

func _init() -> void:
	if not FileAccess.file_exists(DATA_PATH):
		_report(["required content missing: " + DATA_PATH])
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if not (parsed is Dictionary):
		_report(["lobby_dialogue.json must be an object"])
		return
	var data: Dictionary = parsed
	if int(data.get("schema", 0)) != 1: failures.append("schema must be 1")
	for record in [_optional_dict(data, "profile"), _optional_dict(data, "thread")]:
		if record.is_empty(): failures.append("profile and thread are required objects")
	var profile: Dictionary = data.get("profile", {})
	for field in ["id", "name", "avatar", "bio"]:
		if not profile.has(field): failures.append("profile requires " + field)
	for code in ["id", "es", "fr", "pt_br"]:
		if str(profile.get("name_" + code, "")).strip_edges().is_empty(): failures.append("missing profile.name_" + code)
	if not bool(profile.get("adult", false)) or int(profile.get("age", 0)) < 21:
		failures.append("satpam must be explicitly an adult aged 21 or older")
	if bool(profile.get("player", true)): failures.append("satpam cannot be the player")
	var thread: Dictionary = data.get("thread", {})
	if str(thread.get("id", "")).is_empty(): failures.append("thread.id is required")
	var participants: Variant = thread.get("participants", [])
	if not (participants is Array) or participants.size() != 2:
		failures.append("satpam thread must contain exactly two participants")
	else:
		if not participants.has("mc_main"): failures.append("satpam thread is missing mc_main")
		if not participants.has(profile.get("id", "")): failures.append("satpam thread is missing the declared profile")
	var blocks: Dictionary = data.get("blocks", {})
	for key in REQUIRED_BLOCKS:
		if not (blocks.get(key, null) is Array): failures.append("missing block " + key)
	var step_ids:= {}
	for block_id in blocks:
		var rows: Variant = blocks[block_id]
		if not (rows is Array): failures.append("block must be an array: " + block_id); continue
		for step in rows:
			action_count += 1
			if not (step is Dictionary): failures.append("each step must be an object: " + block_id); continue
			var step_id:= str(step.get("id", ""))
			if step_id.is_empty() or step_ids.has(step_id): failures.append("empty or duplicate step id: " + block_id)
			step_ids[step_id] = true
			var kind:= str(step.get("kind", ""))
			if not ALLOWED_KINDS.has(kind): failures.append("unsupported step kind: '%s' in %s" % [kind, block_id])
			if step.has("sender") and str(step.sender) != str(profile.get("id", "")):
				failures.append("NPC steps must use profile.id as sender: " + step_id)
			match kind:
				"message":
					_check_translations(step, step_id)
				"choice":
					for option in step.get("options", []) if step.get("options", null) is Array else []:
						if str(option.get("key", "")).is_empty(): failures.append("choice option without key: " + step_id)
						if str(option.get("next", "")).is_empty(): failures.append("choice option without next block: " + step_id)
						if not blocks.has(str(option.get("next", ""))): failures.append("choice target does not exist: " + str(option.get("next", "")))
						_check_translations(option, step_id + "/" + str(option.get("key", "")), "label")
					if (step.options as Array).size() < 2: failures.append("player needs both accept and defer options")
				"link":
					_check_translations(step, step_id)
					if not bool(step.get("blocking", false)): failures.append("job link must be blocking")
					var url:= str(step.get("url", ""))
					if not url.begins_with("package://shift/"):
						failures.append("job URL must use package://shift/<shift_id>")
					else:
						var wanted:= url.trim_prefix("package://shift/")
						if PackageState.shift(wanted).is_empty(): failures.append("unknown shift in job URL: " + wanted)
				"branch":
					for raw in step.get("branches", []) if step.get("branches", null) is Array else []:
						if not (raw is Dictionary): failures.append("branch must be an object: " + step_id); continue
						for req in raw.get("requirements", []) if raw.get("requirements", null) is Array else []:
							if str(req.get("flag", "")).is_empty(): failures.append("branch condition needs a flag: " + step_id)
						if not blocks.has(str(raw.get("next", ""))): failures.append("unknown branch next: " + str(raw.get("next", "")))
					if not blocks.has(str(step.get("fallback", ""))): failures.append("unknown branch fallback: " + step_id)
				"effect":
					if str(step.get("effect", "")) != "set_flag": failures.append("only set_flag is supported: " + step_id)
					if str(step.get("args", {}).get("flag", "")).is_empty(): failures.append("effect missing flag: " + step_id)
				"route", "activate":
					if not blocks.has(str(step.get("block", ""))): failures.append("route block does not exist: " + step_id)
	var reachable:= {}
	for entry in RUNTIME_ENTRIES: reachable.merge(_reachable(blocks, entry), true)
	for block_id in REQUIRED_BLOCKS:
		if not reachable.has(block_id): failures.append("unreachable block from an engine entry: " + block_id)
	_report(failures)

func _check_translations(step: Dictionary, context: String, field: String = "body") -> void:
	var pattern = "label" if field == "label" else "body"
	for suffix in ["", "_id", "_es", "_fr", "_pt_br"]:
		if str(step.get(field + suffix, "")).strip_edges().is_empty():
			failures.append("missing translation %s%s in %s" % [field, suffix, context])

func _optional_dict(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key, {})
	return value if value is Dictionary else {}

func _reachable(blocks: Dictionary, start: String) -> Dictionary:
	var seen:= {}
	var pending:= [start]
	while not pending.is_empty():
		var block_id:= str(pending.pop_front())
		if seen.has(block_id) or not blocks.has(block_id): continue
		seen[block_id] = true
		for step in blocks[block_id]:
			if step is not Dictionary: continue
			match str(step.get("kind", "")):
				"message", "effect":
					continue
				"choice":
					for option in step.get("options", []): pending.append(str(option.get("next", "")))
				"route", "activate": pending.append(str(step.get("block", "")))
				"branch":
					for raw in step.get("branches", []):
						if raw is Dictionary: pending.append(str(raw.get("next", "")))
					pending.append(str(step.get("fallback", "")))
	return seen

func _report(problems: Array[String]) -> void:
	for problem in problems: print("ERROR: ", problem)
	if problems.is_empty(): print("Lobby dialogue: clean (satpam, choices, linked shift, 5 languages, %d steps)." % action_count)
	else: print("Lobby dialogue: %d error(s)." % problems.size())
	quit(0 if problems.is_empty() else 1)
