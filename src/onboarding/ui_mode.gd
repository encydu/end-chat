class_name UiMode

const DESKTOP: = "desktop"
const PHONE: = "phone"
const DESIGN_SIZE: = Vector2(1080.0, 1920.0)
const DEFAULT_DESKTOP_WINDOW: = Vector2i(1440, 900)
const SCREEN_MARGIN: = 48
const MIN_DESKTOP_WINDOW: = Vector2i(1024, 640)
static var _remembered_desktop_size: = Vector2i.ZERO

static func _preferences():
	return Engine.get_meta("ec_ui_preferences") if Engine.has_meta("ec_ui_preferences") else null

static func get_mode() -> String:
	var prefs = _preferences()
	return prefs.mode if prefs != null else DESKTOP

static func is_phone() -> bool: return get_mode() == PHONE
static func has_selected() -> bool: return bool(Engine.get_meta("ec_mode_selected", false))
static func set_mode(mode: String) -> void :
	var prefs = _preferences()
	if prefs != null: prefs.set_mode(mode)
	Engine.set_meta("ec_mode_selected", true)
	apply_display()

static func apply_display() -> void :
	apply_orientation()
	apply_window_mode()
	apply_window_shape()



static func apply_window_mode() -> void :
	if is_handheld(): return
	var prefs = _preferences()
	var wanted: = bool(prefs.fullscreen) if prefs != null else false
	var current: = DisplayServer.window_get_mode()
	var is_full: = current == DisplayServer.WINDOW_MODE_FULLSCREEN or current == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if wanted == is_full: return
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if wanted else DisplayServer.WINDOW_MODE_WINDOWED)




static func wanted_window_size() -> Vector2i:
	var prefs = _preferences()
	if prefs == null: return DEFAULT_DESKTOP_WINDOW
	return prefs.resolution

static func apply_orientation() -> void :
	if is_handheld():
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT if is_phone() else DisplayServer.SCREEN_LANDSCAPE)

static func apply_window_shape() -> void :
	if is_handheld() or DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED: return
	var usable: = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var target: Vector2i
	if is_phone():
		if _remembered_desktop_size == Vector2i.ZERO: _remembered_desktop_size = DisplayServer.window_get_size()
		target = phone_window_size(usable.size)
	else:



		target = fit_to_screen(wanted_window_size(), usable.size)
		_remembered_desktop_size = Vector2i.ZERO
	DisplayServer.window_set_size(target)
	DisplayServer.window_set_position(usable.position + (usable.size - target) / 2)

static func fit_to_screen(wanted: Vector2i, usable: Vector2i) -> Vector2i:
	var room: = Vector2i(usable.x - SCREEN_MARGIN, usable.y - SCREEN_MARGIN)
	if room.x <= 0 or room.y <= 0 or (wanted.x <= room.x and wanted.y <= room.y): return wanted
	var shrink: = minf(float(room.x) / wanted.x, float(room.y) / wanted.y)
	return Vector2i(maxi(int(wanted.x * shrink), mini(MIN_DESKTOP_WINDOW.x, room.x)), maxi(int(wanted.y * shrink), mini(MIN_DESKTOP_WINDOW.y, room.y)))

static func phone_window_size(usable: Vector2i) -> Vector2i:
	var aspect: = PhoneTheme.DEVICE_SIZE.x / PhoneTheme.DEVICE_SIZE.y
	var height: = clampf(float(usable.y) * 0.88, 480.0, 1600.0)
	var width: = height * aspect
	if width > float(usable.x) * 0.9: width = float(usable.x) * 0.9;height = width / aspect
	return Vector2i(roundi(width), roundi(height))

static func is_handheld() -> bool: return OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
static func recommended_mode() -> String: return DESKTOP
