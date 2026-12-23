class_name ContentAudience

const TextCatalogScript = preload("res://src/services/text_catalog.gd")

const PATH:= "res://content/stories/lucia_pilihan_sendiri/audience.json"

const AUDIENCES:= ["public", "incoming", "supporter", "playtest"]

static var _table: Dictionary = {}
static var _read:= false

static func table() -> Dictionary:
	if _read: return _table
	_read = true
	if FileAccess.file_exists(PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary: _table = parsed
	for section in ["steps", "photos", "catalogue"]:
		if not (_table.get(section, {}) is Dictionary): _table[section] = {}
	return _table

static func reset() -> void:
	_read = false
	_table = {}

static func step_audience(step_id: String) -> String:
	var value:= str((table().get("steps", {}) as Dictionary).get(step_id, ""))
	return value if AUDIENCES.has(value) else ""

static func photo_audience(media_id: String) -> String:
	var value:= str((table().get("photos", {}) as Dictionary).get(media_id, ""))
	return value if AUDIENCES.has(value) else ""

static func catalogue(quest_id: String) -> Array:
	var rows: Variant = (table().get("catalogue", {}) as Dictionary).get(quest_id, [])
	return rows if rows is Array else []

static func label(audience: String) -> String:
	match audience:
		"public": return TextCatalogScript.ui_text("playtest.aud_public", "Public")
		"incoming": return TextCatalogScript.ui_text("playtest.aud_incoming", "Tier 2")
		"supporter": return TextCatalogScript.ui_text("playtest.aud_supporter", "Tier 3")
		_: return TextCatalogScript.ui_text("playtest.aud_playtest", "Testers")
