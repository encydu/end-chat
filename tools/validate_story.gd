extends SceneTree
## Story content validator.
##
## Reads every story under content/stories/ and checks the data contract
## described in docs/STORY_GUIDE.md. No autoloads, no engine state: pure JSON.
##
## Run:
##   Godot --headless --path . --script tools/validate_story.gd
##   Godot --headless --path . --script tools/validate_story.gd -- --story=lucia_nier_ruth
##
## Exit code 0 = no errors (warnings allowed), 1 = at least one error.

const STORY_ROOT:= "res://content/stories"

# Step kinds handled by StoryEngine.advance().
const KINDS:= [
	"message", "image", "link", "notice", "day_card", "day_end",
	"money_request", "ask_text", "await_flag", "choice", "monologue",
	"scene", "scene_end", "call", "live_scene", "vn_scene",
	"route", "activate", "clock_sync", "clock", "delay", "effect", "branch",
]

# Step kinds handled by GhostlinkFeed.render().
const GHOST_KINDS:= ["ghost_day", "ghost_gap", "ghost_seen", "ghost_live", "ghost_thought"]

# Ghost feed blocks name the hacked contact as sender; that contact is not a
# profile, so unknown senders are allowed inside these blocks.
const GHOST_BLOCK_PREFIX:= "CH_GHOST"

var _errors: Array[String] = []
var _warnings: Array[String] = []
var _code_strings: Dictionary = {}

func _init() -> void:
	_code_strings = _collect_code_strings()
	var only:= ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--story="):
			only = arg.substr("--story=".length())

	var dirs: Array = []
	var dir:= DirAccess.open(STORY_ROOT)
	if dir == null:
		print("cannot open %s" % STORY_ROOT)
		quit(1)
		return
	for name in dir.get_directories():
		if only.is_empty() or name == only:
			dirs.append(name)
	dirs.sort()

	if dirs.is_empty():
		print("no story found under %s" % STORY_ROOT)
		quit(1)
		return

	var total_errors:= 0
	for story_id in dirs:
		_errors.clear()
		_warnings.clear()
		_validate(str(story_id))
		total_errors += _errors.size()
		_report(str(story_id))

	quit(1 if total_errors > 0 else 0)

func _report(story_id: String) -> void:
	print("")
	print("=== %s ===" % story_id)
	for e in _errors:
		print("  ERROR   %s" % e)
	for w in _warnings:
		print("  WARN    %s" % w)
	if _errors.is_empty() and _warnings.is_empty():
		print("  clean")
	else:
		print("  %d error(s), %d warning(s)" % [_errors.size(), _warnings.size()])

func _err(message: String) -> void:
	_errors.append(message)

func _warn(message: String) -> void:
	_warnings.append(message)

# Every string literal that appears in src/**.gd. Used to tell a flag the story
# never sets from one that an app or the engine sets in code.
func _collect_code_strings() -> Dictionary:
	var out:= {}
	var stack: Array = ["res://src"]
	while not stack.is_empty():
		var dir_path:= str(stack.pop_back())
		var dir:= DirAccess.open(dir_path)
		if dir == null:
			continue
		for name in dir.get_files():
			if not name.ends_with(".gd"):
				continue
			var file:= FileAccess.open(dir_path + "/" + name, FileAccess.READ)
			if file == null:
				continue
			var text:= file.get_as_text()
			var start:= text.find("\"")
			while start >= 0:
				var end:= text.find("\"", start + 1)
				if end < 0:
					break
				var literal:= text.substr(start + 1, end - start - 1)
				if literal.length() >= 8:
					out[literal] = true
				start = text.find("\"", end + 1)
		for sub in dir.get_directories():
			stack.append(dir_path + "/" + sub)
	return out

func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file:= FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return parsed

func _validate_genre(story: Dictionary, blocks: Dictionary, profiles: Variant) -> void:
	# The genre contract from docs/STORY_GUIDE.md section 0. Every story in this
	# project is an adult romantic/sexual drama told through a chat app.
	if not bool(story.get("all_characters_are_adults", false)):
		_err("story.json must set all_characters_are_adults: true (adults-only genre)")
	var min_age:= int(story.get("minimum_character_age", 0))
	if min_age < 21:
		_err("story.json minimum_character_age must be at least 21, got %d" % min_age)

	var profiles_map: Dictionary = profiles.get("profiles", {}) if profiles is Dictionary else {}
	var player_profile:= str(story.get("player_profile", ""))
	if player_profile.is_empty():
		_err("story.json has no player_profile")
	elif not profiles_map.is_empty():
		if not profiles_map.has(player_profile):
			_err("story.json player_profile not in profiles.json: %s" % player_profile)
		elif not bool((profiles_map[player_profile] as Dictionary).get("player", false)):
			_err("story.json player_profile is not marked player: true: %s" % player_profile)

	for key in ["title", "subtitle", "description"]:
		if str(story.get(key, "")).strip_edges().is_empty():
			_err("story.json has no %s" % key)

	if (story.get("days", []) as Array).is_empty():
		_err("story.json has no days")

	# A chat story: it must actually be told in messages, and it must branch.
	var messages:= 0
	var choices:= 0
	var images:= 0
	for block_id in blocks:
		var steps: Variant = blocks[block_id]
		if not steps is Array:
			continue
		for raw in steps:
			if not raw is Dictionary:
				continue
			match str((raw as Dictionary).get("kind", "")):
				"message": messages += 1
				"choice": choices += 1
				"image": images += 1
	if messages == 0:
		_err("story has no message steps (the genre is a chat story)")
	if choices == 0:
		_warn("story has no choice steps (the genre is branching)")
	if images == 0:
		_warn("story has no image steps (the genre includes photos)")

func _validate(story_id: String) -> void:
	var base:= "%s/%s" % [STORY_ROOT, story_id]

	var story: Variant = _read_json(base + "/story.json")
	var flow: Variant = _read_json(base + "/flow.json")
	var threads: Variant = _read_json(base + "/threads.json")
	var profiles: Variant = _read_json(base + "/profiles.json")
	var media: Variant = _read_json(base + "/media.json")
	var quests: Variant = _read_json(base + "/quests.json")
	var path_data: Variant = _read_json(base + "/path.json")

	if not story is Dictionary:
		_err("story.json missing or unreadable")
		return
	if not flow is Dictionary:
		_err("flow.json missing or unreadable")
		return

	var blocks: Dictionary = flow.get("blocks", {})
	if blocks.is_empty():
		_err("flow.json has no blocks")
		return

	var profile_ids:= {}
	if profiles is Dictionary:
		for id in (profiles.get("profiles", {}) as Dictionary):
			profile_ids[str(id)] = true
	else:
		_err("profiles.json missing or unreadable")

	var media_ids:= {}
	if media is Dictionary:
		for id in (media.get("media", {}) as Dictionary):
			media_ids[str(id)] = true
	else:
		_err("media.json missing or unreadable")

	var thread_ids:= {}
	if threads is Dictionary:
		for entry in threads.get("threads", []):
			if entry is Dictionary:
				thread_ids[str(entry.get("id", ""))] = true
	else:
		_err("threads.json missing or unreadable")

	_validate_genre(story, blocks, profiles)

	# ---------------------------------------------------------------- days
	var day_starts: Array = []
	for raw in story.get("days", []):
		if not raw is Dictionary:
			continue
		var day: Dictionary = raw
		var day_id:= str(day.get("id", ""))
		var start_block:= str(day.get("start_block", ""))
		if start_block.is_empty():
			_warn("day %s has no start_block" % day_id)
			continue
		if not blocks.has(start_block):
			_err("day %s start_block not in flow: %s" % [day_id, start_block])
			continue
		day_starts.append(start_block)
		var start_thread:= str(day.get("start_thread", ""))
		if not start_thread.is_empty() and not thread_ids.has(start_thread):
			_err("day %s start_thread unknown: %s" % [day_id, start_thread])

	var flow_start:= str(flow.get("start_block", ""))
	if not flow_start.is_empty() and not blocks.has(flow_start):
		_err("flow.start_block not in flow: %s" % flow_start)

	# ---------------------------------------------------------------- steps
	var step_ids:= {}
	var set_flags:= {}
	var requirement_flags:= {}
	var used_media:= {}
	var arm_quest_refs:= {}

	for block_id in blocks:
		var steps: Variant = blocks[block_id]
		if not steps is Array:
			_err("block %s is not an array" % block_id)
			continue
		var ghost_block:= str(block_id).begins_with(GHOST_BLOCK_PREFIX)
		for raw in steps:
			if not raw is Dictionary:
				_err("block %s has a non-object step" % block_id)
				continue
			var step: Dictionary = raw
			var step_id:= str(step.get("id", ""))
			var kind:= str(step.get("kind", ""))

			if step_id.is_empty():
				_err("block %s has a step without id" % block_id)
			elif step_ids.has(step_id):
				_err("duplicate step id %s (in %s and %s)" % [step_id, step_ids[step_id], block_id])
			else:
				step_ids[step_id] = block_id

			if kind.is_empty():
				_err("step %s has no kind" % step_id)
			elif not KINDS.has(kind) and not GHOST_KINDS.has(kind):
				_err("step %s has unknown kind: %s" % [step_id, kind])

			# sender
			var sender:= str(step.get("sender", ""))
			if not sender.is_empty() and not profile_ids.is_empty() and not profile_ids.has(sender):
				if not ghost_block:
					_err("step %s sender not in profiles: %s" % [step_id, sender])

			# vn_scene
			if kind == "vn_scene":
				_check_vn_scene(step, step_id, profile_ids)

			# media
			var media_id:= str(step.get("media_id", ""))
			if not media_id.is_empty():
				used_media[media_id] = true
				if not media_ids.is_empty() and not media_ids.has(media_id):
					_err("step %s media_id not in media.json: %s" % [step_id, media_id])

			# thread references
			for key in ["thread"]:
				var thread_ref:= str(step.get(key, ""))
				if not thread_ref.is_empty() and not thread_ids.is_empty() and not thread_ids.has(thread_ref):
					_err("step %s thread unknown: %s" % [step_id, thread_ref])

			# effects
			if kind == "effect":
				var effect:= str(step.get("effect", ""))
				var args: Dictionary = step.get("args", {}) if step.get("args", {}) is Dictionary else {}
				if effect == "set_flag":
					var flag:= str(args.get("flag", ""))
					if flag.is_empty():
						_err("step %s set_flag without flag" % step_id)
					else:
						set_flags[flag] = true
				elif effect == "enable_app":
					var app:= str(args.get("app", ""))
					if app.is_empty():
						_err("step %s enable_app without app" % step_id)
				elif effect == "arm_quest":
					var quest_ref:= str(args.get("quest", ""))
					if quest_ref.is_empty():
						_err("step %s arm_quest without quest" % step_id)
					else:
						arm_quest_refs[quest_ref] = true
				elif not ["notify", "set_clock", "set_var", "add_var"].has(effect):
					_warn("step %s has an effect the engine ignores: %s" % [step_id, effect])

			# targets
			for target in _targets_of(step):
				if not blocks.has(target):
					_err("step %s points at a missing block: %s" % [step_id, target])

			# requirements
			for flag in _requirement_flags_of(step):
				requirement_flags[flag] = true

	# ---------------------------------------------------------------- media files
	if media is Dictionary:
		for media_id in (media.get("media", {}) as Dictionary):
			var record: Dictionary = (media.get("media", {}) as Dictionary)[media_id]
			var path:= str(record.get("path", ""))
			if path.is_empty():
				_err("media %s has no path" % media_id)
				continue
			if path.begins_with("res://"):
				if not FileAccess.file_exists(path):
					_err("media %s file missing: %s" % [media_id, path])

	# ---------------------------------------------------------------- quests
	if not quests is Dictionary:
		_err("quests.json missing or unreadable")
	else:
		var quest_list: Array = quests.get("quests", [])
		if quest_list.is_empty():
			_err("quests.json has no quests (Quests and Path apps will render empty)")
		for raw in quest_list:
			if not raw is Dictionary:
				continue
			var quest: Dictionary = raw
			var quest_id:= str(quest.get("id", ""))
			var steps: Array = quest.get("steps", [])
			if steps.is_empty():
				_err("quest %s has no steps" % quest_id)
			for raw_step in steps:
				if not raw_step is Dictionary:
					continue
				var step: Dictionary = raw_step
				var step_id:= str(step.get("id", ""))
				var block:= str(step.get("block", ""))
				if block.is_empty():
					_err("quest step %s has no block" % step_id)
				elif not blocks.has(block):
					_err("quest step %s block not in flow: %s" % [step_id, block])
				var done_flag:= str(step.get("done_flag", ""))
				if done_flag.is_empty():
					_warn("quest step %s has no done_flag" % step_id)
				elif not set_flags.has(done_flag):
					_err("quest step %s done_flag is never set: %s" % [step_id, done_flag])
				for flag in _requirement_flags_of(step):
					requirement_flags[flag] = true
		for quest_ref in arm_quest_refs:
			var known_quest:= false
			for raw in quest_list:
				if raw is Dictionary and str((raw as Dictionary).get("id", "")) == str(quest_ref):
					known_quest = true
					break
			if not known_quest:
				_err("arm_quest effect references unknown quest: %s" % str(quest_ref))

	# ---------------------------------------------------------------- path
	if not path_data is Dictionary:
		_err("path.json missing or unreadable")
	else:
		var path_dict: Dictionary = path_data
		var empty:= true
		for key in ["routes", "trunk", "titles", "app_flags"]:
			var value: Variant = path_dict.get(key, null)
			if value is Dictionary and not (value as Dictionary).is_empty():
				empty = false
			elif value is Array and not (value as Array).is_empty():
				empty = false
		if empty:
			_err("path.json is empty (the Path screen will say there is no story)")

	# ---------------------------------------------------------------- flags
	for flag in requirement_flags:
		if not set_flags.has(flag) and not _code_strings.has(flag):
			_warn("requirement flag is never set by the story or by code: %s" % flag)

	# ---------------------------------------------------------------- reachability
	var roots: Array = day_starts.duplicate()
	if not flow_start.is_empty():
		roots.append(flow_start)
	if quests is Dictionary:
		for raw in quests.get("quests", []):
			if raw is Dictionary:
				for raw_step in (raw as Dictionary).get("steps", []):
					if raw_step is Dictionary:
						var block:= str((raw_step as Dictionary).get("block", ""))
						if not block.is_empty():
							roots.append(block)

	var seen:= {}
	var stack: Array = roots.duplicate()
	while not stack.is_empty():
		var block_id:= str(stack.pop_back())
		if block_id.is_empty() or seen.has(block_id) or not blocks.has(block_id):
			continue
		seen[block_id] = true
		for raw in blocks[block_id]:
			if raw is Dictionary:
				for target in _targets_of(raw):
					stack.append(target)

	var unreached: Array = []
	for block_id in blocks:
		if not seen.has(block_id):
			unreached.append(str(block_id))
	unreached.sort()
	if not unreached.is_empty():
		# A block whose name ends in _IDLE is a parking block: it is reached by a
		# route the story writes at runtime, never by a static edge.
		var idle: Array = []
		var real: Array = []
		for block_id in unreached:
			if str(block_id).ends_with("_IDLE"):
				idle.append(str(block_id))
			elif _code_strings.has(str(block_id)):
				# Reached from code (GhostLink TARGETS, live packs), not from a flow edge.
				continue
			else:
				real.append(str(block_id))
		if not real.is_empty():
			_warn("%d block(s) unreachable from any entry point: %s" % [real.size(), ", ".join(real.slice(0, 6))])
		if not idle.is_empty():
			_warn("%d parking block(s) not statically reachable (expected for _IDLE): %s" % [idle.size(), ", ".join(idle.slice(0, 4))])

	_validate_cross_file(story_id, blocks, profile_ids, quests, set_flags)

# ---------------------------------------------------------------- cross-file checks
# The Quests screen and the GhostLink screen keep their own hardcoded lists.
# These checks make sure a story and those lists agree. They only run for the
# story the game actually loads (src/main.gd), because the lists are global.

const MAIN_GD:= "res://src/main.gd"
const QUESTS_SCREEN_GD:= "res://src/apps/quests_screen.gd"
const GHOSTLINK_SCREEN_GD:= "res://src/apps/ghostlink_screen.gd"

func _read_text(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var file:= FileAccess.open(path, FileAccess.READ)
	return file.get_as_text() if file != null else ""

func _active_story() -> String:
	var text:= _read_text(MAIN_GD)
	var re:= RegEx.new()
	re.compile('load_story\\("([a-z_]+)"\\)')
	var m:= re.search(text)
	return m.get_string(1) if m != null else ""

func _const_strings(text: String) -> Dictionary:
	var out:= {}
	var re:= RegEx.new()
	re.compile('const\\s+([A-Za-z_][A-Za-z0-9_]*)\\s*:?=\\s*"([^"]*)"')
	for m in re.search_all(text):
		out[m.get_string(1)] = m.get_string(2)
	return out

func _resolve(token: String, consts: Dictionary) -> String:
	var t:= token.strip_edges()
	if t.length() >= 2 and t.begins_with("\"") and t.ends_with("\""):
		return t.substr(1, t.length() - 2)
	return str(consts.get(t, ""))

func _block_after(text: String, marker: String) -> String:
	var start:= text.find(marker)
	if start < 0:
		return ""
	var end:= text.find("\n]", start)
	if end < 0:
		return ""
	return text.substr(start, end - start)

# Entries of `const CHARS` in quests_screen.gd.
func _quest_chars() -> Array:
	var text:= _read_text(QUESTS_SCREEN_GD)
	var block:= _block_after(text, "const CHARS")
	var out:= []
	if block.is_empty():
		return out
	var re:= RegEx.new()
	re.compile('(?s)\\{"id": "([a-z_]+)".*?"quest": "([a-z_]+)".*?"character": "([a-z_]+)".*?"portrait": "([^"]+)"')
	for m in re.search_all(block):
		out.append({
			"id": m.get_string(1), "quest": m.get_string(2),
			"character": m.get_string(3), "portrait": m.get_string(4),
		})
	return out

# Entries of `const TARGETS` in ghostlink_screen.gd, with their segment blocks.
func _ghost_targets() -> Array:
	var text:= _read_text(GHOSTLINK_SCREEN_GD)
	var consts:= _const_strings(text)
	var block:= _block_after(text, "const TARGETS")
	var out:= []
	if block.is_empty():
		return out
	var re_target:= RegEx.new()
	re_target.compile('"target": ("[^"]+"|[A-Za-z_][A-Za-z0-9_]*)')
	var re_profile:= RegEx.new()
	re_profile.compile('"profile": "([a-z_]+)"')
	var re_block:= RegEx.new()
	re_block.compile('"block": ("[^"]+"|[A-Za-z_][A-Za-z0-9_]*)')
	var re_segments:= RegEx.new()
	re_segments.compile('"segments": ([A-Za-z_][A-Za-z0-9_]*)')

	for chunk in block.split("{\"id\": \""):
		if chunk.begins_with("const") or chunk.strip_edges().is_empty():
			continue
		var target_id:= chunk.substr(0, chunk.find("\""))
		var profile_match:= re_profile.search(chunk)
		var target_match:= re_target.search(chunk)
		if target_match == null:
			continue
		var flag:= _resolve(target_match.get_string(1), consts)
		var blocks: Array = []
		for m in re_block.search_all(chunk):
			var value:= _resolve(m.get_string(1), consts)
			if not value.is_empty():
				blocks.append(value)
		# segments may be a const array defined elsewhere in the file
		var seg_match:= re_segments.search(chunk)
		if seg_match != null:
			var seg_block:= _block_after(text, "const %s" % seg_match.get_string(1))
			for m in re_block.search_all(seg_block):
				var value:= _resolve(m.get_string(1), consts)
				if not value.is_empty() and not blocks.has(value):
					blocks.append(value)
		out.append({
			"id": target_id, "flag": flag, "blocks": blocks,
			"profile": profile_match.get_string(1) if profile_match != null else "",
		})
	return out

func _validate_cross_file(story_id: String, blocks: Dictionary, profile_ids: Dictionary,
		quests: Variant, set_flags: Dictionary) -> void:
	var active:= _active_story()
	if active.is_empty():
		_warn("cannot read the active story id from src/main.gd")
		return
	if active != story_id:
		return

	# ---- Quests app: quests.json vs const CHARS
	var chars:= _quest_chars()
	if chars.is_empty():
		_warn("const CHARS not found in quests_screen.gd")
	else:
		var quest_ids:= {}
		if quests is Dictionary:
			for raw in quests.get("quests", []):
				if raw is Dictionary:
					quest_ids[str((raw as Dictionary).get("id", ""))] = true
		var char_quests:= {}
		for entry in chars:
			var char_quest:= str(entry.quest)
			char_quests[char_quest] = true
			# Quests screen filters CHARS to quests in the loaded story, so an
			# entry for another story is fine; only check it when present here.
			if quest_ids.has(char_quest) and not profile_ids.is_empty() and not profile_ids.has(str(entry.character)):
				_err("CHARS entry %s character not in profiles: %s" % [entry.id, entry.character])
			if not FileAccess.file_exists(str(entry.portrait)):
				_err("CHARS entry %s portrait file missing: %s" % [entry.id, entry.portrait])
		for quest_id in quest_ids:
			if not char_quests.has(quest_id):
				_err("quest %s has no CHARS entry in quests_screen.gd (invisible in the Quests app)" % quest_id)

	# ---- GhostLink: targets whose flag this story sets must point at real blocks
	var targets:= _ghost_targets()
	if targets.is_empty():
		_warn("const TARGETS not found in ghostlink_screen.gd")
	else:
		var known_flags:= {}
		for target in targets:
			var flag:= str(target.flag)
			if flag.is_empty():
				continue
			known_flags[flag] = true
			if not set_flags.has(flag):
				continue
			if not profile_ids.is_empty() and not profile_ids.has(str(target.profile)):
				_err("GhostLink target %s profile not in profiles: %s" % [target.id, target.profile])
			for block_id in target.blocks:
				if not blocks.has(str(block_id)):
					_err("GhostLink target %s segment block missing: %s" % [target.id, block_id])
		for flag in set_flags:
			if str(flag).ends_with("_ghostlink_target") and not known_flags.has(str(flag)):
				_warn("flag %s is set but no GhostLink target reads it" % flag)

func _check_vn_scene(step: Dictionary, step_id: String, profile_ids: Dictionary) -> void:
	var bg:= str(step.get("bg", ""))
	if bg.is_empty():
		_err("step %s vn_scene has no bg" % step_id)
	elif bg.begins_with("res://") and not FileAccess.file_exists(bg):
		_err("step %s vn_scene bg missing: %s" % [step_id, bg])

	var cast: Dictionary = {}
	if step.has("cast"):
		if not step.get("cast") is Dictionary:
			_err("step %s vn_scene cast must be an object" % step_id)
		else:
			cast = step.get("cast")
	for who in cast:
		var who_id:= str(who)
		if not profile_ids.is_empty() and not profile_ids.has(who_id):
			_err("step %s vn_scene cast profile not in profiles: %s" % [step_id, who_id])
		if not cast[who] is Dictionary:
			_err("step %s vn_scene cast %s must be an object" % [step_id, who_id])
			continue
		var entry: Dictionary = cast[who]
		var side:= str(entry.get("side", "left"))
		if not ["left", "right"].has(side):
			_warn("step %s vn_scene cast %s unknown side: %s" % [step_id, who_id, side])
		var sprites: Variant = entry.get("sprites", {})
		if not sprites is Dictionary or (sprites as Dictionary).is_empty():
			_err("step %s vn_scene cast %s has no sprites" % [step_id, who_id])
		else:
			for expr in (sprites as Dictionary):
				var sprite_path:= str((sprites as Dictionary)[expr])
				if sprite_path.is_empty():
					_err("step %s vn_scene cast %s expr %s has empty path" % [step_id, who_id, str(expr)])
				elif sprite_path.begins_with("res://") and not FileAccess.file_exists(sprite_path):
					_err("step %s vn_scene cast %s sprite missing: %s" % [step_id, who_id, sprite_path])

	var raw_lines: Variant = step.get("lines", [])
	if not raw_lines is Array or (raw_lines as Array).is_empty():
		_err("step %s vn_scene has no lines" % step_id)
	else:
		for raw_line in (raw_lines as Array):
			if not raw_line is Dictionary:
				_err("step %s vn_scene has a non-object line" % step_id)
				continue
			var line: Dictionary = raw_line
			var who:= str(line.get("who", ""))
			if who.is_empty():
				_err("step %s vn_scene line has no who" % step_id)
			elif who != "mc" and who != "narrator" and not profile_ids.is_empty() and not profile_ids.has(who):
				_err("step %s vn_scene line who not in profiles: %s" % [step_id, who])
			elif who != "mc" and who != "narrator" and not cast.has(who):
				_warn("step %s vn_scene line who has no cast entry: %s" % [step_id, who])
			if str(line.get("body", "")).strip_edges().is_empty():
				_err("step %s vn_scene line has empty body" % step_id)
			var expr_name:= str(line.get("expr", ""))
			if not expr_name.is_empty():
				if not cast.has(who):
					_warn("step %s vn_scene expr on %s without cast entry" % [step_id, who])
				elif cast[who] is Dictionary:
					var sprites_map: Variant = (cast[who] as Dictionary).get("sprites", {})
					if sprites_map is Dictionary and not (sprites_map as Dictionary).has(expr_name):
						_err("step %s vn_scene expr not in cast sprites: %s/%s" % [step_id, who, expr_name])
			for key in line:
				if not ["who", "expr", "body"].has(str(key)):
					_warn("step %s vn_scene line has unknown key: %s" % [step_id, str(key)])
	if step.has("caption") and not step.get("caption") is String:
		_err("step %s vn_scene caption must be a string" % step_id)
	for key in step:
		if not ["id", "kind", "bg", "cast", "lines", "caption", "variant", "part"].has(str(key)):
			_warn("step %s vn_scene has unknown key: %s" % [step_id, str(key)])

func _targets_of(step: Dictionary) -> Array:
	var out: Array = []
	var kind:= str(step.get("kind", ""))
	if (kind == "route" or kind == "activate") and not str(step.get("block", "")).is_empty():
		out.append(str(step.get("block", "")))
	for raw in step.get("options", []):
		if raw is Dictionary and not str((raw as Dictionary).get("next", "")).is_empty():
			out.append(str((raw as Dictionary).get("next", "")))
	for raw in step.get("branches", []):
		if raw is Dictionary and not str((raw as Dictionary).get("next", "")).is_empty():
			out.append(str((raw as Dictionary).get("next", "")))
	if not str(step.get("fallback", "")).is_empty():
		out.append(str(step.get("fallback", "")))
	return out

func _requirement_flags_of(step: Dictionary) -> Array:
	var out: Array = []
	for raw in step.get("requirements", []):
		if raw is Dictionary and not str((raw as Dictionary).get("flag", "")).is_empty():
			out.append(str((raw as Dictionary).get("flag", "")))
	for raw in step.get("branches", []):
		if not raw is Dictionary:
			continue
		for req in (raw as Dictionary).get("requirements", []):
			if req is Dictionary and not str((req as Dictionary).get("flag", "")).is_empty():
				out.append(str((req as Dictionary).get("flag", "")))
	return out
