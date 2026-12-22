extends Node
class_name StoryLanguage
































const DIR: = "user://story_languages"
const ACTIVE_FILE: = DIR + "/active.json"
const LAYERS: = ["base", "palier2", "palier3"]

const LAYER_PACK: = {"palier2": "palier2.pck", "palier3": "palier3.pck"}
const SEP: = ""


const STORE_PASS: = "endchat-story-language-v1:9f3c2a7e5b1d"

signal catalog_ready(languages: Array)
signal catalog_failed(reason: String)
signal progress(code: String, layer: String, index: int, count: int)


signal bytes_progress(code: String, fraction: float)
signal installed(code: String, layers: Array)
signal failed(code: String, reason: String)

signal updated(code: String, layers: Array)

static var _loaded: = false
static var _active: = ""
static var _entries: Dictionary = {}

var _progress_code: = ""
var _progress_index: = 0
var _progress_count: = 0





static func layer_names(value: Variant) -> Array:
	var names: Array = []
	if value is Array:
		for name in value: names.append(str(name))
	elif value is Dictionary:
		for name in (value as Dictionary).keys(): names.append(str(name))
	return names



static func active() -> String:
	_ensure_loaded()
	return _active

static func lookup(sender: String, source: String) -> String:
	_ensure_loaded()
	if _entries.is_empty() or source.is_empty():
		return ""
	return str(_entries.get(sender + SEP + source, ""))

static func _ensure_loaded() -> void :
	if _loaded:
		return
	_loaded = true
	_active = _read_active()
	_entries.clear()
	if _active.is_empty():
		return
	apply_font()
	for layer in LAYERS:
		var entries: = _read_layer(_active, layer)
		for key in entries:
			_entries[key] = entries[key]




static var _font_applied: = ""

static func font_path(code: String) -> String:
	return "%s/%s/font.otf" % [DIR, code]

static func apply_font() -> void :
	var code: = _read_active() if _active.is_empty() else _active
	if code.is_empty() or _font_applied == code or not FileAccess.file_exists(font_path(code)):
		return
	var base: Font = ThemeDB.fallback_font
	if base == null:
		return
	var font: = FontFile.new()
	font.data = FileAccess.get_file_as_bytes(font_path(code))
	var chain: Array[Font] = base.fallbacks.duplicate()
	chain.append(font)
	base.fallbacks = chain
	_font_applied = code


static func reload() -> void :
	_loaded = false

static func _read_active() -> String:
	if not FileAccess.file_exists(ACTIVE_FILE):
		return ""
	var file: = FileAccess.open(ACTIVE_FILE, FileAccess.READ)
	if file == null:
		return ""
	var value: Variant = JSON.parse_string(file.get_as_text())
	return str(value.get("lang", "")) if value is Dictionary else ""

static func set_active(code: String) -> void :
	DirAccess.make_dir_recursive_absolute(DIR)
	var file: = FileAccess.open(ACTIVE_FILE, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"lang": code}))
	reload()

static func clear_active() -> void :
	set_active("")

static func _layer_path(code: String, layer: String) -> String:
	return "%s/%s/%s.dat" % [DIR, code, layer]

static func _read_layer(code: String, layer: String) -> Dictionary:
	var path: = _layer_path(code, layer)
	if not FileAccess.file_exists(path):
		return {}
	var file: = FileAccess.open_encrypted_with_pass(path, FileAccess.READ, STORE_PASS)
	if file == null:
		return {}
	var value: Variant = JSON.parse_string(file.get_as_text())
	if not (value is Dictionary):
		return {}
	var entries: Variant = value.get("entries", {})
	return entries if entries is Dictionary else {}

static func _write_layer(code: String, layer: String, text: String) -> bool:
	DirAccess.make_dir_recursive_absolute("%s/%s" % [DIR, code])

	var path: = _layer_path(code, layer)
	var part: = path + ".part"
	var file: = FileAccess.open_encrypted_with_pass(part, FileAccess.WRITE, STORE_PASS)
	if file == null:
		return false
	file.store_string(text)
	file.close()
	return DirAccess.rename_absolute(part, path) == OK

static func _write_font(code: String, data: PackedByteArray) -> bool:
	DirAccess.make_dir_recursive_absolute("%s/%s" % [DIR, code])
	var part: = font_path(code) + ".part"
	var file: = FileAccess.open(part, FileAccess.WRITE)
	if file == null:
		return false
	file.store_buffer(data)
	file.close()
	return DirAccess.rename_absolute(part, font_path(code)) == OK

static func installed_codes() -> Array[String]:
	var out: Array[String] = []
	var dir: = DirAccess.open(DIR)
	if dir == null:
		return out
	for code in dir.get_directories():
		if FileAccess.file_exists(_layer_path(code, "base")):
			out.append(code)
	return out

static func remove(code: String) -> void :
	for layer in LAYERS:
		var path: = _layer_path(code, layer)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	if FileAccess.file_exists(font_path(code)):
		DirAccess.remove_absolute(font_path(code))
	if _read_active() == code:
		clear_active()



func fetch_catalog() -> void :
	# Tidak ada server: tidak ada katalog bahasa tambahan.
	catalog_ready.emit([])




func download(code: String, layers: Array) -> void :
	failed.emit(code, "offline")


static func _sha256(data: PackedByteArray) -> String:
	var context: = HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(data)
	return context.finish().hex_encode()



static func local_version(code: String, layer: String) -> String:
	if layer == "font":
		return _sha256(FileAccess.get_file_as_bytes(font_path(code))) if FileAccess.file_exists(font_path(code)) else ""
	var path: = _layer_path(code, layer)
	if not FileAccess.file_exists(path):
		return ""
	var file: = FileAccess.open_encrypted_with_pass(path, FileAccess.READ, STORE_PASS)
	return _sha256(file.get_as_text().to_utf8_buffer()) if file != null else ""



static func layers_to_update(code: String, versions: Dictionary, licensed: bool, granted: Array) -> Array:
	var out: Array = []
	for layer in LAYERS + ["font"]:
		var wanted: = str(versions.get(layer, ""))
		if wanted.is_empty() or local_version(code, layer) == wanted:
			continue
		if LAYER_PACK.has(layer) and not (licensed and granted.has(LAYER_PACK[layer])):
			continue
		out.append(layer)
	return out




func update_installed() -> void :
	return


func _update_language(code: String, versions: Dictionary) -> void :
	return


func _store_update(code: String, layer: String, reply: Dictionary, wanted: String) -> bool:
	var data: PackedByteArray = reply.get("bytes", PackedByteArray())
	if _sha256(data) != wanted:
		return false
	if layer == "font":
		return _write_font(code, data)
	var text: = str(reply.get("text", ""))
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary) or not (parsed.get("entries") is Dictionary):
		return false
	return _write_layer(code, layer, text)

func _stop_progress() -> void :
	_progress_count = 0

func _journal(message: String, data: Dictionary) -> void :
	var journal: = get_node_or_null("/root/GameJournal") if is_inside_tree() else null
	if journal != null and journal.has_method("note"):
		journal.call("note", "LANGUE", message, data)


