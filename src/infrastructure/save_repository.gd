class_name SaveRepository
extends RefCounted

const DIRECTORY:= "user://saves"

const LEGACY_PATH:= "user://session-v1.json"

const AUTO_SLOT:= "auto"
const QUICK_SLOT:= "quick"
const MANUAL_SLOT_COUNT:= 10
const MANUAL_PREFIX:= "slot_"

var root:= DIRECTORY
var legacy_path:= LEGACY_PATH

var _kept:= {}

func _init(directory: String = "", legacy: String = "") -> void:
	root = directory if not directory.is_empty() else default_directory()
	legacy_path = legacy if not legacy.is_empty() else default_legacy_path()
	_ensure_directory()

static func default_directory() -> String:
	return UserPaths.directory("saves")

static func default_legacy_path() -> String:
	return UserPaths.file("session-v1.json")

static func manual_slot_ids() -> Array[String]:
	var ids: Array[String] = []
	for index in range(1, MANUAL_SLOT_COUNT + 1):
		ids.append("%s%d" % [MANUAL_PREFIX, index])
	return ids

static func all_slot_ids() -> Array[String]:
	var ids: Array[String] = [AUTO_SLOT, QUICK_SLOT]
	ids.append_array(manual_slot_ids())
	return ids

static func is_manual_slot(slot_id: String) -> bool:
	return manual_slot_ids().has(slot_id)

static func is_valid_slot(slot_id: String) -> bool:
	return all_slot_ids().has(slot_id)

func slot_path(slot_id: String) -> String:
	return "%s/%s.json" % [root, slot_id]

func has_slot(slot_id: String) -> bool:
	return FileAccess.file_exists(slot_path(slot_id))

func read(slot_id: String) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {}
	var value: Variant = JsonDocument.read_optional(slot_path(slot_id))
	if value is not Dictionary:
		return {}
	if SaveMigrations.is_from_the_future(value):
		return {}
	return SaveMigrations.upgrade(value, slot_id)

func peek(slot_id: String) -> Dictionary:
	## Raw envelope for display only (e.g. the "newer version" pill). Never used to restore state.
	if not is_valid_slot(slot_id):
		return {}
	var value: Variant = JsonDocument.read_optional(slot_path(slot_id))
	if value is not Dictionary:
		return {}
	var entry: Dictionary = value
	if not entry.has("save_schema"):
		return {}
	var meta: Variant = entry.get("meta", {})
	if not (meta is Dictionary) or (meta as Dictionary).is_empty():
		var sections: Variant = entry.get("sections", {})
		entry["meta"] = GameSnapshot.describe(sections if sections is Dictionary else {})
	return entry

func list() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for slot_id in all_slot_ids():
		var entry:= read(slot_id)
		if not entry.is_empty():
			entries.append(entry)
	entries.sort_custom( func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("updated_at", 0)) > int(b.get("updated_at", 0)))
	return entries

func latest_slot_id() -> String:
	var entries:= list()
	return str(entries[0].get("slot", "")) if not entries.is_empty() else ""

func write(slot_id: String, sections: Dictionary, playtime: float = 0.0, label: String = "", repository: StoryRepository = null) -> bool:
	if not is_valid_slot(slot_id):
		return false
	_ensure_directory()

	var kept: Dictionary = _kept.get(slot_id, {})
	if kept.is_empty():
		var previous:= read(slot_id)
		kept = {"created_at": int(previous.get("created_at", 0)), "label": str(previous.get("label", ""))}
	var created:= int(kept.get("created_at", 0))
	var kept_label:= label if not label.is_empty() else str(kept.get("label", ""))

	var story_id:= ""
	if repository != null:
		story_id = str(repository.story.get("id", ""))
	var meta:= GameSnapshot.describe(sections, repository)
	var payload:= SaveMigrations.envelope(sections, meta, slot_id, kept_label, playtime, created, story_id)
	return _write_atomic(slot_path(slot_id), payload)

func set_label(slot_id: String, label: String) -> bool:
	var entry:= read(slot_id)
	if entry.is_empty():
		return false
	entry["label"] = label.strip_edges()
	return _write_atomic(slot_path(slot_id), entry)

func erase(slot_id: String) -> void:
	if not is_valid_slot(slot_id):
		return
	_kept.erase(slot_id)
	var path:= slot_path(slot_id)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func clear_all() -> void:
	for slot_id in all_slot_ids():
		erase(slot_id)

func adopt_legacy() -> bool:
	if has_slot(AUTO_SLOT) or not FileAccess.file_exists(legacy_path):
		return false
	var value: Variant = JsonDocument.read_optional(legacy_path)
	if value is not Dictionary:
		return false
	var upgraded:= SaveMigrations.upgrade(value, AUTO_SLOT)
	if upgraded.is_empty():
		return false
	upgraded["label"] = ""
	_ensure_directory()
	if not _write_atomic(slot_path(AUTO_SLOT), upgraded):
		return false

	var renamed:= DirAccess.rename_absolute(
		ProjectSettings.globalize_path(legacy_path),
		ProjectSettings.globalize_path(legacy_path.replace(".json", ".imported.json")))
	if renamed != OK:
		push_warning("Legacy save kept at %s: rename to .imported.json failed (%d)" % [legacy_path, renamed])
	return true

func _ensure_directory() -> void:
	if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(root)):
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root))

func _write_atomic(path: String, payload: Dictionary) -> bool:
	var temporary:= path + ".tmp"
	var backup:= path + ".bak"
	var file:= FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload))
	var write_error:= file.get_error()
	file.close()
	var absolute_temp:= ProjectSettings.globalize_path(temporary)
	if write_error != OK:
		DirAccess.remove_absolute(absolute_temp)
		return false

	var absolute_path:= ProjectSettings.globalize_path(path)
	var absolute_backup:= ProjectSettings.globalize_path(backup)
	var had_previous:= FileAccess.file_exists(path)
	# A stale .bak can only be a leftover from an interrupted write; the current save is authoritative.
	if had_previous and FileAccess.file_exists(backup):
		DirAccess.remove_absolute(absolute_backup)

	if had_previous and DirAccess.rename_absolute(absolute_path, absolute_backup) != OK:
		DirAccess.remove_absolute(absolute_temp)
		return false

	if DirAccess.rename_absolute(absolute_temp, absolute_path) != OK:
		if had_previous:
			DirAccess.rename_absolute(absolute_backup, absolute_path)
		DirAccess.remove_absolute(absolute_temp)
		return false

	if had_previous:
		DirAccess.remove_absolute(absolute_backup)
	var slot_id:= path.get_file().get_basename()
	_kept[slot_id] = {"created_at": int(payload.get("created_at", 0)), "label": str(payload.get("label", ""))}
	return true
