extends RefCounted

const TextCatalogScript = preload("res://src/services/text_catalog.gd")

const FIELDS: = [
	{"id": "display_name", "key": "second_line.display_name", "label": "Display name"}, 
	{"id": "birth_date", "key": "second_line.birth_date", "label": "Date de naissance"}, 
]

static var _state_by_device: Dictionary = {}

static func get_revision() -> int: return RevisionBus.revision(RevisionBus.SECOND_LINE)

static func install(device_id: String) -> Dictionary:
	var state: = _state(device_id)
	state["installed"] = true
	_store(device_id, state)
	return {"ok": true}

static func configure(device_id: String, values: Dictionary) -> Dictionary:
	var state: = _state(device_id)
	if not bool(state.get("installed", false)):
		return {"ok": false, "error": TextCatalogScript.ui_text("second_line.install_first", "Install DoubleLine before setting it up.")}
	state["configured"] = true
	for field in FIELDS:
		var key: = str(field.get("id", ""))
		state[key] = str(values.get(key, "")).strip_edges()




	state["number"] = str(values.get("number", "555-549-6767"))
	_store(device_id, state)

	open_marc_line(_engine())
	return {"ok": true}


const MARC_THREAD: = "second_marc"
const MARC_HELLO_BLOCK: = "CH1_SECOND_HELLO"





static func open_marc_line(engine: StoryEngine) -> void :
	if engine == null: return
	engine.route_thread(MARC_THREAD, MARC_HELLO_BLOCK)
	engine.unlock_thread(MARC_THREAD)
	engine.changed.emit()

static func is_installed(device_id: String) -> bool: return bool(_state(device_id).get("installed", false))
static func is_configured(device_id: String) -> bool: return bool(_state(device_id).get("configured", false))
static func get_number(device_id: String) -> String: return str(_state(device_id).get("number", ""))
static func get_display_name(device_id: String) -> String: return str(_state(device_id).get("display_name", ""))
static func get_field(device_id: String, field: String) -> String: return str(_state(device_id).get(field, ""))
static func get_save_data() -> Dictionary: return DeviceStateStore.export_table(_state_by_device)
static func load_save_data(data: Dictionary) -> void : _state_by_device = DeviceStateStore.import_table(data);RevisionBus.bump(RevisionBus.SECOND_LINE)

static func _state(device_id: String) -> Dictionary:
	return _state_by_device.get(device_id, {"installed": false, "configured": false, "number": "", "display_name": "", "birth_date": ""}).duplicate(true)

static func _store(device_id: String, state: Dictionary) -> void :
	_state_by_device[device_id] = state
	RevisionBus.bump(RevisionBus.SECOND_LINE)

static func _engine() -> StoryEngine:
	return Engine.get_meta("ec_story_engine") as StoryEngine if Engine.has_meta("ec_story_engine") else null
