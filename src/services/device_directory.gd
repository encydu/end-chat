extends Node

const UiPreferencesScript = preload("res://src/services/ui_preferences.gd")
const TextCatalogScript = preload("res://src/services/text_catalog.gd")

var _current_device_id:= "mc_main"
var _enabled_apps: Dictionary = {}

const RETIRED_APP_IDS:= ["chapters", "routes", "stats", "chaos"]
## Device app defaults. story_tree stays here but is hidden by OsAppCatalog.NEXT_UPDATE_APPS.
## Story opt-ins (ghostlink, keyhole, livestream, wallpaper) and desktop-only actions
## (OsAppCatalog.DESKTOP_ACTIONS, i.e. files) are never device defaults or state entries.
const DEFAULT_APP_IDS:= ["messages", "gallery", "quests", "wallet", "crypto", "browser", "mail", "wixel", "story_tree", "settings", "saves", "slutify", "credits", "discord", "achievements", "novashop", "novacasino", "twerch", "path", "playtest", "package_inspector"]

func current_device_id() -> String:
	return _current_device_id

func select_device(device_id: String) -> void:
	if not device_id.strip_edges().is_empty():
		_current_device_id = device_id.strip_edges()

func list_device_ids() -> Array:
	var engine:= _engine()
	if engine == null:
		return [_current_device_id]
	return engine.repository.profiles.keys()

func find_device(device_id: String) -> Dictionary:
	var profile:= _profile(device_id)
	if profile.is_empty():
		return {}
	var apps: Dictionary = _enabled_apps.get(device_id, _default_apps())
	return {
		"id": device_id,
		"holder_name": device_display_name(device_id),
		"device_name": TextCatalogScript.ui_text("device.name", "%s · phone") % device_display_name(device_id),
		"is_player": bool(profile.get("player", false)),
		"apps": apps.duplicate(true),
	}

func device_display_name(device_id: String) -> String:
	var profile:= _profile(device_id)
	if bool(profile.get("player", false)):
		var engine:= _engine()
		if engine != null:
			var chosen:= str(engine.get_profile_name(device_id)).strip_edges()
			if not chosen.is_empty():
				return chosen
	return TextCatalogScript.content_field(profile, "name", device_id)

func resolve_contact_name(_owner_device_id: String, other_device_id: String) -> String:
	return device_display_name(other_device_id)

func is_player_device(device_id: String) -> bool:
	return bool(_profile(device_id).get("player", false))

func set_application_enabled(device_id: String, app_id: String, enabled: bool) -> void:
	if RETIRED_APP_IDS.has(app_id) or OsAppCatalog.is_desktop_action(app_id): return
	for target: String in _lines_sharing(device_id):
		var apps: Dictionary = _enabled_apps.get(target, _default_apps())
		apps[app_id] = enabled
		_enabled_apps[target] = apps

func _lines_sharing(device_id: String) -> Array:
	if not is_player_device(device_id):
		return [device_id]
	var lines:= player_lines()
	return lines if not lines.is_empty() else [device_id]

func player_lines() -> Array:
	var lines: Array = []
	for id in list_device_ids():
		if is_player_device(str(id)): lines.append(str(id))
	return lines

func applications_for_current_device() -> Dictionary:
	return find_device(_current_device_id).get("apps", _default_apps())

func icon_overrides_for_current_device() -> Dictionary:
	return {}

func current_wallpaper_path() -> String:
	return UiPreferencesScript.get_wallpaper_path()

func has_unread_messages() -> bool:
	return false

func create_snapshot() -> Dictionary:
	return {"active_device_id": _current_device_id, "enabled_apps": _enabled_apps.duplicate(true)}

func restore_snapshot(data: Dictionary) -> void:
	_current_device_id = str(data.get("active_device_id", data.get("active_phone_id", "mc_main")))
	_enabled_apps = data.get("enabled_apps", {}).duplicate(true)
	_grant_new_defaults()
	_share_player_apps()

func _grant_new_defaults() -> void:
	for device_id in _enabled_apps:
		var apps: Dictionary = _enabled_apps[device_id]
		if not (apps is Dictionary): continue
		for retired in RETIRED_APP_IDS: apps.erase(retired)
		for desktop_action in OsAppCatalog.DESKTOP_ACTIONS: apps.erase(str(desktop_action))
		for app_id in DEFAULT_APP_IDS:
			if not apps.has(app_id): apps[app_id] = true

		_enabled_apps[device_id] = apps

func _share_player_apps() -> void:
	var lines:= player_lines()
	if lines.size() < 2: return
	var granted: Dictionary = {}
	for line: String in lines:
		var apps: Dictionary = _enabled_apps.get(line, {})
		for app_id in apps:
			if bool(apps[app_id]): granted[str(app_id)] = true
	if granted.is_empty(): return
	for line: String in lines:
		var apps: Dictionary = _enabled_apps.get(line, _default_apps())
		for app_id in granted: apps[str(app_id)] = true
		_enabled_apps[line] = apps

func _engine() -> StoryEngine:
	return Engine.get_meta("ec_story_engine") as StoryEngine if Engine.has_meta("ec_story_engine") else null

func _profile(device_id: String) -> Dictionary:
	var engine:= _engine()
	return engine.repository.get_profile(device_id) if engine != null else {}

func _default_apps() -> Dictionary:
	var result:= {}
	for app_id in DEFAULT_APP_IDS: result[app_id] = true
	return result