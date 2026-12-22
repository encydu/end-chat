class_name MusicLibrary






















const TextCatalog = preload("res://src/services/text_catalog.gd")

const FOLDER: = "res://assets/audio/music"
const MANIFEST: = "res://content/music/library.json"
const EXTENSIONS: = ["mp3", "ogg", "wav"]

const IMPORT_SUFFIXES: = [".remap", ".import"]

static var _tracks: Array = []
static var _scanned: = false


static func tracks() -> Array:
	if not _scanned: rescan()
	return _tracks

static func size() -> int:
	return tracks().size()

static func is_empty() -> bool:
	return tracks().is_empty()

static func rescan() -> void :
	_scanned = true
	var overrides: = _manifest()
	var found: Array = []
	for file_name: String in _audio_files():
		var id: = file_name.get_basename()
		var entry: = describe(file_name, FOLDER.path_join(file_name))
		var custom: Dictionary = overrides.get(id, {})
		if not custom.is_empty():
			var title: = TextCatalog.content_field(custom, "title", str(entry["title"]))
			if not title.is_empty(): entry["title"] = title
			if custom.has("artist"): entry["artist"] = str(custom["artist"])
			entry["order"] = int(custom.get("order", 9999))
		found.append(entry)



	found.sort_custom( func(a: Dictionary, b: Dictionary) -> bool:
		var left: = int(a.get("order", 9999))
		var right: = int(b.get("order", 9999))
		if left != right: return left < right
		return str(a["title"]).naturalnocasecmp_to(str(b["title"])) < 0)
	_tracks = found

static func find(track_id: String) -> Dictionary:
	for track in tracks():
		if str(track["id"]) == track_id: return track
	return {}

static func index_of(track_id: String) -> int:
	var list: = tracks()
	for index in range(list.size()):
		if str(list[index]["id"]) == track_id: return index
	return -1

static func at(index: int) -> Dictionary:
	var list: = tracks()
	return list[index] if index >= 0 and index < list.size() else {}




static func stream(track_id: String) -> AudioStream:
	var track: = find(track_id)
	if track.is_empty(): return null
	var path: = str(track["path"])
	if not ResourceLoader.exists(path): return null
	return load(path) as AudioStream



static func _audio_files() -> Array:
	var handle: = DirAccess.open(FOLDER)
	if handle == null: return []
	var names: Dictionary = {}
	handle.list_dir_begin()
	var entry: = handle.get_next()
	while not entry.is_empty():
		if not handle.current_is_dir():
			var real: = strip_import_suffix(entry)
			if EXTENSIONS.has(real.get_extension().to_lower()):
				names[real] = true
		entry = handle.get_next()
	handle.list_dir_end()
	var found: = names.keys()
	found.sort()
	return found





static func strip_import_suffix(file_name: String) -> String:
	var result: = file_name
	for suffix in IMPORT_SUFFIXES:
		if result.ends_with(suffix): result = result.substr(0, result.length() - suffix.length())
	return result




static func describe(file_name: String, path: String = "") -> Dictionary:
	var id: = strip_import_suffix(file_name).get_basename()
	var label: = id
	var artist: = ""
	var separator: = label.find(" - ")
	if separator > 0:
		artist = label.substr(0, separator).strip_edges()
		label = label.substr(separator + 3).strip_edges()
	return {"id": id, "title": _prettify(label), "artist": artist, "path": path, "order": 9999}

static func _prettify(value: String) -> String:
	var text: = value.replace("_", " ").strip_edges()
	while text.contains("  "): text = text.replace("  ", " ")
	if text.is_empty(): return value
	return text.substr(0, 1).to_upper() + text.substr(1)

static func _manifest() -> Dictionary:
	if not ResourceLoader.exists(MANIFEST) and not FileAccess.file_exists(MANIFEST): return {}
	var data: Variant = JsonDocument.read(MANIFEST)
	if not (data is Dictionary): return {}
	var overrides: Dictionary = {}
	for entry in (data as Dictionary).get("tracks", []):
		if not (entry is Dictionary): continue
		var id: = str((entry as Dictionary).get("id", "")).strip_edges()
		if not id.is_empty(): overrides[id] = entry
	return overrides
