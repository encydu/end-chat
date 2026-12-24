extends SceneTree

## F2 probe: one visibility contract for desktop and phone.
## Compares OsAppCatalog (catalog visibility) with DeviceDirectory (enabled state).
## Runs with real DeviceDirectory autoload plus a minimal StoryEngine/repository
## so controlled enabled_apps snapshots are honoured.

const Catalog = preload("res://src/shell/desktop/os_app_catalog.gd")
const DirectoryScript = preload("res://src/services/device_directory.gd")
const StoryRepositoryScript = preload("res://src/domain/story_repository.gd")
const StoryEngineScript = preload("res://src/domain/story_engine.gd")

# Documented intent (feature list is NOT changed by this probe/refactor).
const HIDDEN_NEXT_UPDATE := ["story_tree"]
const DESKTOP_ONLY := ["files"]
const OPT_IN := ["ghostlink", "keyhole", "livestream", "wallpaper"]

var _checks := 0
var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	await process_frame
	var directory: Node = root.get_node_or_null("DeviceDirectory")
	if directory == null:
		print("ERROR: DeviceDirectory missing")
		quit(1)
		return

	var repository := StoryRepositoryScript.new()
	repository.profiles = {
		"mc_main": {"id": "mc_main", "name": "Me", "player": true},
	}
	var engine := StoryEngineScript.new(repository)
	Engine.set_meta("ec_story_engine", engine)
	var original: Dictionary = directory.create_snapshot()

	print("== DOCUMENTED RULES ==")
	print("hidden_next_update=", JSON.stringify(HIDDEN_NEXT_UPDATE))
	print("desktop_only=", JSON.stringify(DESKTOP_ONLY))
	print("opt_in=", JSON.stringify(OPT_IN))
	print("DEFAULT_APP_IDS=", JSON.stringify(DirectoryScript.DEFAULT_APP_IDS))
	print("APPS=", JSON.stringify(Catalog.ordered_ids(true)))
	print("ordered_ids(false)=", JSON.stringify(Catalog.ordered_ids()))

	var all_catalog: Array = Catalog.ordered_ids(true)
	for app_id in all_catalog:
		_check(Catalog.has_app(app_id), "catalog entry exists: %s" % app_id)
	print("is_app_visible desktop=", JSON.stringify(all_catalog.filter(func(id): return Catalog.is_app_visible(id, false))))
	print("is_app_visible phone=", JSON.stringify(all_catalog.filter(func(id): return Catalog.is_app_visible(id, true))))

	# Catalog / device directory set contract: no accidental divergence.
	var visible_catalog: Array = Catalog.ordered_ids()
	var expected_visible_non_default: Array = []
	expected_visible_non_default.append_array(OPT_IN)
	expected_visible_non_default.append_array(DESKTOP_ONLY)
	var actual_non_default: Array = visible_catalog.filter(func(id): return not DirectoryScript.DEFAULT_APP_IDS.has(id))
	actual_non_default.sort()
	var wanted_non_default: Array = expected_visible_non_default.duplicate()
	wanted_non_default.sort()
	_check(actual_non_default == wanted_non_default,
		"catalog visible minus device defaults is exactly opt-in + desktop-only: got %s expected %s" % [JSON.stringify(actual_non_default), JSON.stringify(wanted_non_default)])
	var default_visible: Array = DirectoryScript.DEFAULT_APP_IDS.filter(func(id): return Catalog.ordered_ids().has(id))
	default_visible.sort()
	var catalog_default: Array = visible_catalog.filter(func(id): return DirectoryScript.DEFAULT_APP_IDS.has(id))
	catalog_default.sort()
	_check(default_visible == catalog_default, "device defaults and catalog visible defaults match")
	var default_hidden: Array = DirectoryScript.DEFAULT_APP_IDS.filter(func(id): return not Catalog.is_app_visible(id, false))
	default_hidden.sort()
	var wanted_hidden: Array = HIDDEN_NEXT_UPDATE.filter(func(id): return DirectoryScript.DEFAULT_APP_IDS.has(id))
	wanted_hidden.sort()
	_check(default_hidden == wanted_hidden,
		"device defaults hidden from catalog are exactly next-update apps: got %s expected %s" % [JSON.stringify(default_hidden), JSON.stringify(wanted_hidden)])
	for app_id in DirectoryScript.DEFAULT_APP_IDS:
		_check(Catalog.has_app(app_id), "device default is in catalog: %s" % app_id)
	for app_id in all_catalog:
		if Catalog.is_app_visible(app_id):
			var decision:= "default" if DirectoryScript.DEFAULT_APP_IDS.has(app_id) else "opt-in-or-action"
			if decision == "opt-in-or-action":
				_check(OPT_IN.has(app_id) or DESKTOP_ONLY.has(app_id), "visible catalog app without default is documented opt-in/action: %s" % app_id)

	# Catalog visibility of special apps (ignoring device state).
	_check(Catalog.has_app("files"), "files is in catalog")
	_check(Catalog.is_app_visible("files", false), "files visible on desktop surface")
	_check(not Catalog.is_app_visible("files", true), "files hidden on phone surface (desktop action)")
	_check(Catalog.has_app("wallpaper") and Catalog.is_app_visible("wallpaper", false) and Catalog.is_app_visible("wallpaper", true),
		"wallpaper is catalog-visible on both surfaces when opened from settings/context menu")
	_check(not DirectoryScript.DEFAULT_APP_IDS.has("wallpaper"), "wallpaper stays opt-in (not a device default)")
	for app_id in HIDDEN_NEXT_UPDATE:
		_check(not Catalog.is_app_visible(app_id, false) and not Catalog.is_app_visible(app_id, true),
			"next-update app hidden on both surfaces: %s" % app_id)
	for app_id in OPT_IN:
		if app_id == "wallpaper":
			continue
		_check(Catalog.is_app_visible(app_id, false) and Catalog.is_app_visible(app_id, true),
			"opt-in story app is visible when enabled: %s" % app_id)
		_check(not DirectoryScript.DEFAULT_APP_IDS.has(app_id), "story opt-in app is not enabled by default: %s" % app_id)

	print("== STATE MATRICES ==")
	_run_state(directory, "default", {})
	_run_state(directory, "all_catalog_on", _all_on(all_catalog))
	_run_state(directory, "specials_only", _with_defaults([], {"files": true, "wallpaper": true, "story_tree": true, "ghostlink": true, "keyhole": true, "livestream": true}))
	_run_state(directory, "story_keyhole_ghostlink", _with_defaults([], {"keyhole": true, "ghostlink": true}))
	_run_state(directory, "files_enabled_attempt", _with_defaults([], {"files": true}))
	_run_state(directory, "wallpaper_enabled", _with_defaults([], {"wallpaper": true}))
	_run_state(directory, "all_defaults_off", _defaults_off({"files": true, "wallpaper": true, "story_tree": true}))

	# Explicit runtime enable of desktop action must be refused like retired apps.
	directory.restore_snapshot({"active_device_id": "mc_main", "enabled_apps": {"mc_main": {}}})
	directory.set_application_enabled("mc_main", "files", true)
	_check(not bool(directory.applications_for_current_device().get("files", false)),
		"set_application_enabled refuses desktop-only action files")
	directory.set_application_enabled("mc_main", "ghostlink", true)
	_check(bool(directory.applications_for_current_device().get("ghostlink", false)),
		"set_application_enabled still accepts story opt-in app ghostlink")

	directory.restore_snapshot(original)
	Engine.remove_meta("ec_story_engine")
	print("== RESULT ==")
	print("checks=%d failures=%d" % [_checks, _failures.size()])
	for failure in _failures:
		print("FAIL: " + failure)
	print("APP GATING PROBE: " + ("PASS" if _failures.is_empty() else "FAIL"))
	quit(0 if _failures.is_empty() else 1)

func _all_on(ids: Array) -> Dictionary:
	var apps := {}
	for app_id in ids:
		apps[app_id] = true
	return apps

func _with_defaults(_visible_catalog: Array, overrides: Dictionary) -> Dictionary:
	var apps := {}
	for app_id in DirectoryScript.DEFAULT_APP_IDS:
		apps[app_id] = true
	for app_id in overrides:
		apps[app_id] = overrides[app_id]
	return apps

func _defaults_off(overrides: Dictionary) -> Dictionary:
	var apps := {}
	for app_id in DirectoryScript.DEFAULT_APP_IDS:
		apps[app_id] = false
	for app_id in overrides:
		apps[app_id] = overrides[app_id]
	return apps

func _run_state(directory: Node, label: String, apps: Dictionary) -> void:
	directory.restore_snapshot({"active_device_id": "mc_main", "enabled_apps": {"mc_main": apps}})
	var active: Dictionary = directory.applications_for_current_device()
	var active_ids: Array = active.keys().filter(func(key): return bool(active[key]))
	active_ids.sort()

	var desktop: Array = Catalog.desktop_window_ids()
	var available: Array = Catalog.available_window_ids()
	var visible_desktop: Array = Catalog.visible_window_ids(false)
	var visible_phone: Array = Catalog.visible_window_ids(true)
	# Mirrors PhoneHome._visible_app_ids() (src/shell/phone/phone_home.gd).
	var phone_formula: Array = Catalog.ordered_ids().filter(func(id): return bool(active.get(id, false)))

	var expected_phone: Array = Catalog.ordered_ids().filter(func(id): return bool(active.get(id, false)) and not DESKTOP_ONLY.has(id))
	var expected_available: Array = Catalog.ordered_ids().filter(func(id): return bool(active.get(id, false)) and Catalog.is_app_visible(id, false) and not DESKTOP_ONLY.has(id))
	var expected_desktop: Array = expected_available.duplicate()
	for app_id in DESKTOP_ONLY:
		if Catalog.has_app(app_id) and Catalog.is_app_visible(app_id, false) and not expected_desktop.has(app_id):
			expected_desktop.append(app_id)

	print("-- %s --" % label)
	print("active=", JSON.stringify(active_ids))
	print("desktop_window_ids=", JSON.stringify(desktop))
	print("available_window_ids=", JSON.stringify(available))
	print("visible_window_ids(false)=", JSON.stringify(visible_desktop))
	print("visible_window_ids(true)=", JSON.stringify(visible_phone))
	print("phone_home_formula=", JSON.stringify(phone_formula))
	print("desktop_only=", JSON.stringify(desktop.filter(func(id): return not phone_formula.has(id))))
	print("phone_only=", JSON.stringify(phone_formula.filter(func(id): return not desktop.has(id))))
	for app_id in ["ghostlink", "story_tree", "wallpaper", "files", "keyhole", "livestream"]:
		print("%s: active=%s ordered=%s visible(d)=%s visible(p)=%s desktop_list=%s phone_list=%s" % [
			app_id, bool(active.get(app_id, false)), Catalog.ordered_ids().has(app_id),
			Catalog.is_app_visible(app_id, false), Catalog.is_app_visible(app_id, true),
			desktop.has(app_id), phone_formula.has(app_id)])

	_check(desktop == expected_desktop, "%s: desktop_window_ids == enabled visible catalog + desktop actions at end (got %s expected %s)" % [label, JSON.stringify(desktop), JSON.stringify(expected_desktop)])
	_check(available == expected_available, "%s: available_window_ids == enabled visible catalog without desktop actions (got %s expected %s)" % [label, JSON.stringify(available), JSON.stringify(expected_available)])
	_check(visible_desktop == expected_available, "%s: visible_window_ids(false) excludes desktop actions (got %s expected %s)" % [label, JSON.stringify(visible_desktop), JSON.stringify(expected_available)])
	_check(visible_phone == expected_phone, "%s: visible_window_ids(true) == phone list (got %s expected %s)" % [label, JSON.stringify(visible_phone), JSON.stringify(expected_phone)])
	_check(phone_formula == visible_phone, "%s: PhoneHome formula matches visible_window_ids(true) (phone formula %s vs helper %s)" % [label, JSON.stringify(phone_formula), JSON.stringify(visible_phone)])
	_check(desktop.filter(func(id): return not phone_formula.has(id)) == DESKTOP_ONLY, "%s: desktop apps missing from phone are exactly desktop actions" % label)
	_check(phone_formula.filter(func(id): return not desktop.has(id)).is_empty(), "%s: no phone app missing on desktop" % label)
	_check(not phone_formula.has("files") and not visible_phone.has("files"), "%s: files never listed on phone" % label)
	_check(not bool(active.get("files", false)), "%s: files never stored in device enabled_apps" % label)
	for app_id in HIDDEN_NEXT_UPDATE:
		_check(not desktop.has(app_id) and not phone_formula.has(app_id), "%s: hidden next-update app %s absent from both surfaces" % [label, app_id])
	for app_id in active_ids:
		if Catalog.is_app_visible(app_id, false):
			_check(desktop.has(app_id), "%s: active visible desktop app listed: %s" % [label, app_id])
		if Catalog.is_app_visible(app_id, true) and not DESKTOP_ONLY.has(app_id):
			_check(phone_formula.has(app_id), "%s: active visible phone app listed: %s" % [label, app_id])
	for app_id in desktop:
		_check(Catalog.has_app(app_id), "%s: desktop id in catalog: %s" % [label, app_id])
	for app_id in phone_formula:
		_check(Catalog.has_app(app_id), "%s: phone id in catalog: %s" % [label, app_id])
	_check(_no_duplicates(desktop), "%s: desktop list has no duplicates" % label)
	_check(_no_duplicates(phone_formula), "%s: phone list has no duplicates" % label)

func _no_duplicates(ids: Array) -> bool:
	var seen := {}
	for app_id in ids:
		if seen.has(app_id):
			return false
		seen[app_id] = true
	return true

func _check(condition: bool, description: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(description)
