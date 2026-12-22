class_name GalleryCollection
extends RefCounted















const FILE_NAME: = "gallery-collection-v1.json"
static var path_override: = ""

static func path() -> String:
	return path_override if not path_override.is_empty() else UserPaths.file(FILE_NAME)





static func synchronize(engine: StoryEngine, saves: Variant = null) -> void :
	if engine == null:
		return
	var state: = _read()
	var before: = JSON.stringify(state)
	_merge_story(state, engine.snapshot())
	if saves != null and saves.has_method("list"):
		for payload in saves.list():
			if payload is not Dictionary:
				continue
			var sections: Variant = payload.get("sections", {})
			if sections is Dictionary:
				var story: Variant = sections.get("story", {})
				if story is Dictionary:
					_merge_story(state, story)
	_normalize(state)
	_apply(engine, state)



	if not FileAccess.file_exists(path()) or JSON.stringify(state) != before:
		_write(state)
	_captured_signature = _signature(engine)









static var _captured_signature: = ""

static func capture(engine: StoryEngine) -> void :
	if engine == null:
		return
	var signature: = _signature(engine)
	if signature == _captured_signature:
		return
	synchronize(engine)
	_captured_signature = _signature(engine)




static func record_favorite_choice(media_id: String, favorite: bool) -> void :
	media_id = media_id.strip_edges()
	if media_id.is_empty():
		return
	var state: = _read()
	var removed: Array = state.get("favorite_removed", [])
	var favorites: Array = state.get("favorite_media", [])
	if favorite:
		removed.erase(media_id)
		if not favorites.has(media_id):
			favorites.append(media_id)
	else:
		if not removed.has(media_id):
			removed.append(media_id)
		favorites.erase(media_id)
	state["favorite_removed"] = removed
	state["favorite_media"] = favorites
	_write(state)

	_captured_signature = ""

static func _signature(engine: StoryEngine) -> String:
	return "%d|%s|%s" % [engine.unlocked_media.size(), 
		",".join(engine.favorite_media), ",".join(engine.viewed_media)]

static func _empty() -> Dictionary:
	return {
		"schema": 1, 
		"unlocked_media": [], 
		"favorite_media": [], 
		"viewed_media": [], 
		"favorite_removed": [], 
	}

static func _read() -> Dictionary:
	if not FileAccess.file_exists(path()):
		return _empty()
	var file: = FileAccess.open(path(), FileAccess.READ)
	if file == null:
		return _empty()
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is not Dictionary:
		return _empty()
	var state: = _empty()
	_merge_story(state, parsed)
	var removed: Array = []
	for raw in parsed.get("favorite_removed", []):
		var media_id: = str(raw).strip_edges()
		if not media_id.is_empty() and not removed.has(media_id):
			removed.append(media_id)
	state["favorite_removed"] = removed
	return state

static func _merge_story(state: Dictionary, story: Dictionary) -> void :
	for key in ["unlocked_media", "favorite_media", "viewed_media"]:
		var target: Array = state.get(key, [])
		for raw in story.get(key, []):
			var media_id: = str(raw).strip_edges()
			if not media_id.is_empty() and not target.has(media_id):
				target.append(media_id)
		state[key] = target

static func _normalize(state: Dictionary) -> void :
	var unlocked: Array = state.get("unlocked_media", [])
	var removed: Array = state.get("favorite_removed", [])
	for key in ["favorite_media", "viewed_media"]:
		var kept: Array = []
		for media_id in state.get(key, []):
			if key == "favorite_media" and removed.has(media_id):
				continue
			if unlocked.has(media_id) and not kept.has(media_id):
				kept.append(media_id)
		state[key] = kept

static func _apply(engine: StoryEngine, state: Dictionary) -> void :
	engine.unlocked_media.assign(state.get("unlocked_media", []))
	engine.favorite_media.assign(state.get("favorite_media", []))
	engine.viewed_media.assign(state.get("viewed_media", []))

static func _write(state: Dictionary) -> void :
	var temporary: = path() + ".tmp"
	var file: = FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(state, "\t"))
	file.close()
	var absolute_temp: = ProjectSettings.globalize_path(temporary)
	var absolute_path: = ProjectSettings.globalize_path(path())
	if FileAccess.file_exists(path()):
		DirAccess.remove_absolute(absolute_path)
	DirAccess.rename_absolute(absolute_temp, absolute_path)
