class_name UiMode

const DESKTOP:= "desktop"
const PHONE:= "phone"
const DESIGN_SIZE:= Vector2(1080.0, 1920.0)
const DEFAULT_DESKTOP_WINDOW:= Vector2i(1440, 900)
const SCREEN_MARGIN:= 48
const MIN_DESKTOP_WINDOW:= Vector2i(1024, 640)
const ROOT_STRETCH_FALLBACK_SIZE:= Vector2i(1600, 1000)
static var _remembered_desktop_size:= Vector2i.ZERO

static func _preferences():
	return Engine.get_meta("ec_ui_preferences") if Engine.has_meta("ec_ui_preferences") else null

static func get_mode() -> String:
	var prefs = _preferences()
	return prefs.mode if prefs != null else DESKTOP

static func is_phone() -> bool: return get_mode() == PHONE
static func has_selected() -> bool: return bool(Engine.get_meta("ec_mode_selected", false))
static func set_mode(mode: String) -> void:
	var prefs = _preferences()
	if prefs != null: prefs.set_mode(mode)
	Engine.set_meta("ec_mode_selected", true)
	apply_display()

static func apply_display() -> void:
	apply_root_stretch()
	apply_orientation()
	apply_window_mode()
	apply_window_shape()

# Root (window) stretch policy, option A of the root-stretch decision:
# - Desktop mode on a non-handheld build: no root stretch at all, so 1 design px =
#   1 physical px for the shell and every screen (they already lay out in pixels).
# - Phone mode and handheld/mobile builds: identical to the project defaults
#   (project.godot: window/stretch/mode="canvas_items", aspect="expand",
#   viewport 1600x1000).
static func uses_native_desktop_pixels() -> bool:
	return get_mode() != PHONE and not is_handheld()

static func project_stretch_size() -> Vector2i:
	return Vector2i(
		maxi(1, int(ProjectSettings.get_setting("display/window/size/viewport_width", ROOT_STRETCH_FALLBACK_SIZE.x))),
		maxi(1, int(ProjectSettings.get_setting("display/window/size/viewport_height", ROOT_STRETCH_FALLBACK_SIZE.y))))

static func project_stretch_mode() -> Window.ContentScaleMode:
	match str(ProjectSettings.get_setting("display/window/stretch/mode", "canvas_items")):
		"viewport": return Window.CONTENT_SCALE_MODE_VIEWPORT
		"disabled": return Window.CONTENT_SCALE_MODE_DISABLED
		_: return Window.CONTENT_SCALE_MODE_CANVAS_ITEMS

static func project_stretch_aspect() -> Window.ContentScaleAspect:
	match str(ProjectSettings.get_setting("display/window/stretch/aspect", "expand")):
		"ignore": return Window.CONTENT_SCALE_ASPECT_IGNORE
		"keep": return Window.CONTENT_SCALE_ASPECT_KEEP
		"keep_width": return Window.CONTENT_SCALE_ASPECT_KEEP_WIDTH
		"keep_height": return Window.CONTENT_SCALE_ASPECT_KEEP_HEIGHT
		_: return Window.CONTENT_SCALE_ASPECT_EXPAND

static func apply_root_stretch() -> void:
	var loop:= Engine.get_main_loop()
	if not (loop is SceneTree): return
	var root:= (loop as SceneTree).root
	if root == null: return
	if uses_native_desktop_pixels():
		if root.content_scale_mode != Window.CONTENT_SCALE_MODE_DISABLED:
			root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		return
	# Phone / handheld: restore the project defaults. Only write values that differ
	# so a phone boot keeps the untouched project viewport (pixel-identical baseline).
	var wanted_mode:= project_stretch_mode()
	if root.content_scale_mode != wanted_mode: root.content_scale_mode = wanted_mode
	var wanted_size:= project_stretch_size()
	if root.content_scale_size != wanted_size: root.content_scale_size = wanted_size
	var wanted_aspect:= project_stretch_aspect()
	if root.content_scale_aspect != wanted_aspect: root.content_scale_aspect = wanted_aspect
	var wanted_stretch:= Window.CONTENT_SCALE_STRETCH_INTEGER if str(ProjectSettings.get_setting("display/window/stretch/scale_mode", "fractional")) == "integer" else Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	if root.content_scale_stretch != wanted_stretch: root.content_scale_stretch = wanted_stretch
	var wanted_factor:= float(ProjectSettings.get_setting("display/window/stretch/scale", 1.0))
	if not is_equal_approx(root.content_scale_factor, wanted_factor): root.content_scale_factor = wanted_factor

static func apply_window_mode() -> void:
	if is_handheld(): return
	var prefs = _preferences()
	var wanted:= bool(prefs.fullscreen) if prefs != null else false
	var current:= DisplayServer.window_get_mode()
	var is_full:= current == DisplayServer.WINDOW_MODE_FULLSCREEN or current == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if wanted == is_full: return
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if wanted else DisplayServer.WINDOW_MODE_WINDOWED)

static func wanted_window_size() -> Vector2i:
	var prefs = _preferences()
	if prefs == null: return DEFAULT_DESKTOP_WINDOW
	return prefs.resolution

static func apply_orientation() -> void:
	if is_handheld():
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT if is_phone() else DisplayServer.SCREEN_LANDSCAPE)

static func apply_window_shape() -> void:
	if is_handheld() or DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED: return
	var usable:= DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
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
	var room:= Vector2i(usable.x - SCREEN_MARGIN, usable.y - SCREEN_MARGIN)
	if room.x <= 0 or room.y <= 0 or (wanted.x <= room.x and wanted.y <= room.y): return wanted
	var shrink:= minf(float(room.x) / wanted.x, float(room.y) / wanted.y)
	return Vector2i(maxi(int(wanted.x * shrink), mini(MIN_DESKTOP_WINDOW.x, room.x)), maxi(int(wanted.y * shrink), mini(MIN_DESKTOP_WINDOW.y, room.y)))

static func phone_window_size(usable: Vector2i) -> Vector2i:
	var aspect:= PhoneTheme.DEVICE_SIZE.x / PhoneTheme.DEVICE_SIZE.y
	var height:= clampf(float(usable.y) * 0.88, 480.0, 1600.0)
	var width:= height * aspect
	if width > float(usable.x) * 0.9: width = float(usable.x) * 0.9;height = width / aspect
	return Vector2i(roundi(width), roundi(height))

static func is_handheld() -> bool: return OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
static func recommended_mode() -> String: return DESKTOP
