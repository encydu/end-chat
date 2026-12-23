class_name WallpaperCatalog
extends RefCounted

const UiPreferences = preload("res://src/services/ui_preferences.gd")

const CATALOG_PATH:= "res://assets/wallpapers/wallpapers.json"
const ROOT:= "res://assets/wallpapers"
const BUILTIN_CATEGORY:= "__builtin"
const PHOTOS_CATEGORY:= "__photos"

static var _cache: Array = []
static var _loaded:= false

static func entries() -> Array:
	if _loaded: return _cache
	_loaded = true
	_cache = []
	_cache.append({"id": "builtin/desktop", "title": "Desktop", "category": BUILTIN_CATEGORY, "path": UiPreferences.DEFAULT_WALLPAPER})
	if ResourceLoader.exists(UiPreferences.DEFAULT_PHONE_WALLPAPER):
		_cache.append({"id": "builtin/phone", "title": "Phone", "category": BUILTIN_CATEGORY, "path": UiPreferences.DEFAULT_PHONE_WALLPAPER})
	var listed:= _from_catalog()
	if listed.is_empty(): listed = _from_folder(ROOT, "Collection")
	for entry in listed:
		if ResourceLoader.exists(str(entry.get("path", ""))): _cache.append(entry)
	return _cache

static func reload() -> void:
	_loaded = false

static func categories() -> Array:
	var out: Array = []
	for entry in entries():
		var category:= str(entry.get("category", ""))
		if category == BUILTIN_CATEGORY or out.has(category): continue
		out.append(category)
	return out

static func in_category(category: String) -> Array:
	var out: Array = []
	for entry in entries():
		if str(entry.get("category", "")) == category: out.append(entry)
	return out

static func find(path: String) -> Dictionary:
	for entry in entries():
		if str(entry.get("path", "")) == path: return entry
	return {}

static func title_of(path: String) -> String:
	var entry:= find(path)
	if not entry.is_empty(): return str(entry.get("title", ""))
	return path.get_file().get_basename().replace("_", " ").capitalize()

# Suffix of the title_<lang> field on media records; fr uses the base title (legacy mapping).
static func media_title_suffix(language_id: String) -> String:
	return {"fr": "", "en": "_en", "es": "_es", "pt_br": "_pt_br", "id": "_id"}.get(language_id, "")

static func localized_media_title(record: Dictionary, language_id: String, fallback: String = "") -> String:
	var suffix:= media_title_suffix(language_id)
	return str(record.get("title" + suffix, record.get("title", fallback)))

static func _from_catalog() -> Array:
	if not FileAccess.file_exists(CATALOG_PATH): return []
	var file:= FileAccess.open(CATALOG_PATH, FileAccess.READ)
	if file == null: return []
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not (parsed is Dictionary): return []
	var out: Array = []
	for raw in (parsed as Dictionary).get("wallpapers", []):
		if not (raw is Dictionary): continue
		var entry: Dictionary = raw
		out.append({"id": str(entry.get("id", "")), "title": str(entry.get("title", "")),
			"category": str(entry.get("category", "Collection")), "path": str(entry.get("path", ""))})
	return out

static func _from_folder(root: String, category: String) -> Array:
	var out: Array = []
	var dir:= DirAccess.open(root)
	if dir == null: return out
	dir.list_dir_begin()
	var name:= dir.get_next()
	while name != "":
		if dir.current_is_dir():
			if not name.begins_with("."): out.append_array(_from_folder(root + "/" + name, name.capitalize()))
		elif name.get_extension().to_lower() in ["png", "jpg", "jpeg", "webp"]:
			out.append({"id": category.to_lower() + "/" + name.get_basename(), "title": name.get_basename().replace("_", " ").capitalize(),
				"category": category, "path": root + "/" + name})
		name = dir.get_next()
	dir.list_dir_end()
	return out
