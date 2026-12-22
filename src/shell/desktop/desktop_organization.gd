class_name DesktopOrganization
extends RefCounted



const LIMIT: = 64
const DOCUMENTS: = "documents"
const NOTE_LIMIT: = 128
static var _loaded: = false
static var _writable: = true
static var _state: Dictionary = {}
static var revision: = 0

static func path() -> String:
	return UserPaths.file("desktop-organization-v2.json")

static func _empty() -> Dictionary:
	return {"version": 2, "folders": {}, "names": {}, "documents": {}, "app_roots": {}, "views": {}, "slots": {}}

static func reload() -> void :
	_loaded = false
	_load()
	revision += 1

static func _load() -> void :
	if _loaded: return
	_loaded = true
	_writable = true
	_state = _empty()
	var source: = path() if FileAccess.file_exists(path()) else UserPaths.file("desktop-organization-v1.json")
	if not FileAccess.file_exists(source): return
	var value: Variant = _read(source)
	if value is Dictionary and int(value.get("version", 0)) > 2:
		_writable = false
		return
	if not _valid(value): value = _read(source + ".bak")
	if not _valid(value):
		_writable = false
		return
	var used: = {}
	for id in value.folders:
		var folder: Variant = value.folders[id]
		if not str(id).begins_with("folder:") or not folder is Dictionary: continue
		if not folder.get("apps", []) is Array: continue
		var apps: Array = []
		for app in folder.get("apps", []):
			if app is String and OsAppCatalog.has_app(app) and not used.has(app):
				apps.append(app)
				used[app] = true
		var name: = clean_name(str(folder.get("name", "")))
		if name.is_empty(): name = OsTheme.tr_os("folder", "Folder")
		_state.folders[str(id)] = {"name": name, "apps": apps, "parent": str(folder.get("parent", "")), "modified": int(folder.get("modified", 0))}
		if _state.folders.size() >= LIMIT: break
	for id in _state.folders:
		var parent: String = _state.folders[id].parent
		var seen: = {id: true}
		while _state.folders.has(parent) and not seen.has(parent):
			seen[parent] = true
			parent = str(_state.folders[parent].parent)
		if seen.has(parent) or not parent in ["", DOCUMENTS]: _state.folders[id].parent = ""
	for id in value.names:
		if OsAppCatalog.has_app(str(id)):
			var name: = clean_name(str(value.names[id]))
			if not name.is_empty(): _state.names[str(id)] = name
	var documents: Variant = value.get("documents", {})
	if documents is Dictionary:
		for id in documents:
			var doc: Variant = documents[id]
			if not str(id).begins_with("document:") or not doc is Dictionary: continue
			var parent: = str(doc.get("parent", DOCUMENTS))
			if not parent in ["", DOCUMENTS] and not _state.folders.has(parent): parent = DOCUMENTS
			_state.documents[id] = {"name": clean_name(str(doc.get("name", "Note"))), "body": str(doc.get("body", "")).substr(0, 100000), "parent": parent, "modified": int(doc.get("modified", 0))}
			if _state.documents.size() >= NOTE_LIMIT: break
	var roots: Variant = value.get("app_roots", {})
	if roots is Dictionary:
		for id in roots:
			if OsAppCatalog.has_app(id) and not used.has(id) and roots[id] == DOCUMENTS: _state.app_roots[id] = DOCUMENTS
	for field in ["views", "slots"]:
		if value.get(field) is Dictionary: _state[field] = value[field].duplicate(true)

static func _read(file_path: String) -> Variant:
	var file: = FileAccess.open(file_path, FileAccess.READ)
	if file == null or file.get_length() > 16777216: return null
	var parser: = JSON.new()
	return parser.data if parser.parse(file.get_as_text()) == OK else null

static func _valid(value: Variant) -> bool:
	return value is Dictionary and int(value.get("version", 0)) in [1, 2]\
	and value.get("folders") is Dictionary and value.get("names") is Dictionary

static func clean_name(value: String) -> String:
	var clean: = ""
	for character in value:
		var code: = character.unicode_at(0)
		if code >= 32 and code != 127 and not (code >= 8234 and code <= 8238): clean += character
	return clean.strip_edges().substr(0, 60)

static func folders() -> Dictionary:
	_load()
	return _state.folders.duplicate(true)

static func is_folder(id: String) -> bool:
	_load()
	return _state.folders.has(id)

static func is_document(id: String) -> bool:
	_load()
	return _state.documents.has(id)

static func is_location(id: String) -> bool:
	return id in ["", DOCUMENTS] or is_folder(id)

static func label(id: String, fallback: String = "") -> String:
	_load()
	if id == DOCUMENTS: return OsTheme.tr_os("files_documents", "Documents")
	if is_folder(id): return str(_state.folders[id].name)
	if is_document(id): return str(_state.documents[id].name)
	return str(_state.names.get(id, fallback))

static func folder_for(app_id: String) -> String:
	_load()
	for id in _state.folders:
		if _state.folders[id].apps.has(app_id): return id
	return str(_state.app_roots.get(app_id, ""))

static func parent_of(id: String) -> String:
	_load()
	if is_folder(id): return str(_state.folders[id].parent)
	if is_document(id): return str(_state.documents[id].parent)
	return folder_for(id)

static func visible_items(available: Array) -> Array:
	return contents("", available)

static func contents(id: String, available: Array) -> Array:
	_load()
	var items: Array = []
	for app in available:
		if folder_for(str(app)) == id: items.append(app)
	for folder in _state.folders:
		if parent_of(folder) == id: items.append(folder)
	for doc in _state.documents:
		if parent_of(doc) == id: items.append(doc)
	return items

static func app_contents(id: String, available: Array) -> Array:
	var result: Array = []
	for child in contents(id, available):
		if is_folder(child): result.append_array(app_contents(child, available))
		elif OsAppCatalog.has_app(child): result.append(child)
	return result

static func create_folder(name: String, parent: String = "") -> String:
	_load()
	name = clean_name(name)
	if name.is_empty() or _state.folders.size() >= LIMIT or not is_location(parent): return ""
	var next: = _state.duplicate(true)
	var id: = "folder:" + Crypto.new().generate_random_bytes(8).hex_encode()
	next.folders[id] = {"name": name, "apps": [], "parent": parent, "modified": int(Time.get_unix_time_from_system())}
	return id if _commit(next) else ""

static func create_document(name: String, parent: String = DOCUMENTS) -> String:
	_load()
	if _state.documents.size() >= NOTE_LIMIT or not is_location(parent): return ""
	name = clean_name(name)
	if name.is_empty(): return ""
	var next: = _state.duplicate(true)
	var id: = "document:" + Crypto.new().generate_random_bytes(8).hex_encode()
	next.documents[id] = {"name": name, "body": "", "parent": parent, "modified": int(Time.get_unix_time_from_system())}
	return id if _commit(next) else ""

static func document(id: String) -> Dictionary:
	_load()
	return _state.documents.get(id, {}).duplicate(true)

static func write_document(id: String, text: String) -> bool:
	if not is_document(id) or text.length() > 100000: return false
	var next: = _state.duplicate(true)
	next.documents[id].body = text
	next.documents[id].modified = int(Time.get_unix_time_from_system())
	return _commit(next, false)

static func modified(id: String) -> int:
	_load()
	return int(_state.folders.get(id, _state.documents.get(id, {})).get("modified", 0))

static func rename(id: String, name: String) -> bool:
	_load()
	name = clean_name(name)
	var next: = _state.duplicate(true)
	if is_folder(id) or is_document(id):
		if name.is_empty(): return false
		var section: = "folders" if is_folder(id) else "documents"
		next[section][id].name = name
		next[section][id].modified = int(Time.get_unix_time_from_system())
	elif OsAppCatalog.has_app(id):
		if name.is_empty(): next.names.erase(id)
		else: next.names[id] = name
	else: return false
	return _commit(next)

static func can_move(id: String, target: String) -> bool:
	if not is_location(target) or id == target: return false
	if not is_folder(id) and not is_document(id) and not OsAppCatalog.has_app(id): return false
	var cursor: = target
	while is_folder(cursor):
		if cursor == id: return false
		cursor = parent_of(cursor)
	return true

static func move_app(app_id: String, folder_id: String) -> bool:
	return move_item(app_id, folder_id) if OsAppCatalog.has_app(app_id) else false

static func move_item(id: String, target: String) -> bool:
	if not can_move(id, target): return false
	var next: = _state.duplicate(true)
	if is_folder(id): next.folders[id].parent = target
	elif is_document(id): next.documents[id].parent = target
	else:
		for folder in next.folders.values(): folder.apps.erase(id)
		next.app_roots.erase(id)
		if is_folder(target): next.folders[target].apps.append(id)
		elif target == DOCUMENTS: next.app_roots[id] = DOCUMENTS
	return _commit(next)

static func dissolve(id: String) -> bool:
	if not is_folder(id): return false
	var next: = _state.duplicate(true)
	var parent: = parent_of(id)
	for app in next.folders[id].apps:
		if is_folder(parent): next.folders[parent].apps.append(app)
		elif parent == DOCUMENTS: next.app_roots[app] = DOCUMENTS
	for folder in next.folders.values():
		if folder.parent == id: folder.parent = parent
	for doc in next.documents.values():
		if doc.parent == id: doc.parent = parent
	next.folders.erase(id)
	return _commit(next)

static func remove_document(id: String) -> bool:
	if not is_document(id): return false
	var next: = _state.duplicate(true)
	next.documents.erase(id)
	return _commit(next)

static func preference(key: String, fallback: Variant = null) -> Variant:
	_load()
	return _state.views.get(key, fallback)

static func set_preference(key: String, value: Variant) -> bool:
	_load()
	var next: = _state.duplicate(true)
	next.views[key] = value
	return _commit(next, false)

static func icon_slots(fallback: Dictionary) -> Dictionary:
	_load()
	var result: = fallback.duplicate()
	for id in _state.slots:
		var slot: Variant = _state.slots[id]
		if slot is Array and slot.size() == 2: result[id] = Vector2i(int(slot[0]), int(slot[1]))
	return result

static func save_icon_slots(slots: Dictionary) -> bool:
	_load()
	var next: = _state.duplicate(true)
	for id in slots:
		var slot: Vector2i = slots[id]
		next.slots[id] = [slot.x, slot.y]
	return _commit(next, false)

static func _commit(next: Dictionary, announce: bool = true) -> bool:
	if not _writable: return false
	var pending: = path() + ".pending"
	var file: = FileAccess.open(pending, FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(next))
	file.flush()
	var ok: = file.get_error() == OK
	file.close()
	if not ok: return false
	if _valid(_read(path())):
		if DirAccess.copy_absolute(path(), path() + ".bak") != OK: return false
	if DirAccess.rename_absolute(pending, path()) != OK: return false
	_state = next
	if announce: revision += 1
	return true
