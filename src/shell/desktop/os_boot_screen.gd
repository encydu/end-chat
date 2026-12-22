class_name OsBootScreen
extends Control









signal finished

const UiPreferences = preload("res://src/services/ui_preferences.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")

enum Phase{BOOT, LOGIN, WELCOME}

const BOOT_BG: = Color(0.016, 0.012, 0.035, 1.0)
const AVATAR_EDGE: = 112.0

var _phase: int = Phase.BOOT
var _first_name: = "Jhon"
var _last_name: = "Karson"

var _boot_layer: Control
var _emblem: TextureRect
var _boot_spinner: Control
var _login_layer: Control
var _login_wallpaper: TextureRect
var _login_backdrop: TextureRect
var _login_column: VBoxContainer
var _avatar: Control
var _name_label: Label
var _hint: Label
var _welcome_spinner: Control
var _hint_pulse: Tween

var _time: = 0.0


var _spin: = 0.0

func configure(first_name: String, last_name: String) -> void :
	if not first_name.strip_edges().is_empty():
		_first_name = first_name.strip_edges()
	if not last_name.strip_edges().is_empty():
		_last_name = last_name.strip_edges()

func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_STOP


	_boot_layer = Control.new()
	_boot_layer.name = "BootLayer"
	_boot_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	OsTheme.full_rect(_boot_layer)
	add_child(_boot_layer)

	var boot_bg: = ColorRect.new()
	boot_bg.color = BOOT_BG
	boot_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	OsTheme.full_rect(boot_bg)
	_boot_layer.add_child(boot_bg)
	_boot_layer.add_child(HalloweenBackdrop.new())

	var boot_center: = CenterContainer.new()
	OsTheme.full_rect(boot_center)
	_boot_layer.add_child(boot_center)
	var boot_column: = VBoxContainer.new()
	boot_column.add_theme_constant_override("separation", 72)
	boot_column.alignment = BoxContainer.ALIGNMENT_CENTER
	boot_center.add_child(boot_column)

	_emblem = TextureRect.new()
	_emblem.name = "Emblem"
	_emblem.custom_minimum_size = Vector2(132.0, 132.0)
	_emblem.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_emblem.draw.connect(_draw_emblem)
	_emblem.modulate.a = 0.0
	boot_column.add_child(_emblem)

	_boot_spinner = _make_spinner()
	boot_column.add_child(_boot_spinner)
	boot_column.add_child(OsTheme.label("END CHAT", 15, OsTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER))


	_login_layer = Control.new()
	_login_layer.name = "LoginLayer"
	_login_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_login_layer.modulate.a = 0.0
	_login_layer.visible = false
	OsTheme.full_rect(_login_layer)
	add_child(_login_layer)







	var login_bg: = ColorRect.new()
	login_bg.name = "LoginBackground"
	login_bg.color = BOOT_BG
	login_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	OsTheme.full_rect(login_bg)
	_login_layer.add_child(login_bg)

	_login_backdrop = TextureRect.new()
	_login_backdrop.name = "LoginBackdrop"
	_login_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_login_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_login_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_login_backdrop.modulate = Color(0.45, 0.42, 0.5, 1.0)
	OsTheme.full_rect(_login_backdrop)
	_login_layer.add_child(_login_backdrop)

	_login_wallpaper = TextureRect.new()
	_login_wallpaper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_login_wallpaper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_login_wallpaper.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	OsTheme.full_rect(_login_wallpaper)
	_login_layer.add_child(_login_wallpaper)


	var veil: = ColorRect.new()
	veil.color = Color(0.03, 0.022, 0.06, 0.68)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	OsTheme.full_rect(veil)
	_login_layer.add_child(veil)

	var vignette: = Control.new()
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	OsTheme.full_rect(vignette)
	vignette.draw.connect( func() -> void :
		var area: Vector2 = vignette.size
		vignette.draw_polygon(
			[Vector2.ZERO, Vector2(area.x, 0.0), Vector2(area.x, area.y * 0.3), Vector2(0.0, area.y * 0.3)], 
			[Color(0.0, 0.0, 0.0, 0.36), Color(0.0, 0.0, 0.0, 0.36), Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0)])
		vignette.draw_polygon(
			[Vector2(0.0, area.y * 0.66), Vector2(area.x, area.y * 0.66), area, Vector2(0.0, area.y)], 
			[Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.44), Color(0.0, 0.0, 0.0, 0.44)]))
	_login_layer.add_child(vignette)

	var login_center: = CenterContainer.new()
	OsTheme.full_rect(login_center)
	_login_layer.add_child(login_center)
	_login_column = VBoxContainer.new()
	_login_column.add_theme_constant_override("separation", 22)
	_login_column.alignment = BoxContainer.ALIGNMENT_CENTER
	var session_card: = PanelContainer.new()
	session_card.name = "SessionCard"
	session_card.custom_minimum_size.x = 420
	var card_style: = OsTheme.elevated(Color(0.12, 0.065, 0.19, 0.94), 24, 40)
	card_style.content_margin_left = 40
	card_style.content_margin_right = 40
	card_style.content_margin_top = 40
	card_style.content_margin_bottom = 36
	session_card.add_theme_stylebox_override("panel", card_style)
	session_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	login_center.add_child(session_card)
	session_card.add_child(_login_column)
	_login_column.add_child(OsTheme.label("END CHAT", 12, OsTheme.ACCENT_TEXT, HORIZONTAL_ALIGNMENT_CENTER))

	var avatar_row: = CenterContainer.new()
	_login_column.add_child(avatar_row)
	_avatar = Control.new()
	_avatar.name = "Avatar"
	_avatar.custom_minimum_size = Vector2(AVATAR_EDGE, AVATAR_EDGE)
	_avatar.mouse_filter = Control.MOUSE_FILTER_STOP
	_avatar.draw.connect(_draw_avatar)
	avatar_row.add_child(_avatar)

	_name_label = OsTheme.label("", 30, OsTheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_login_column.add_child(_name_label)

	_hint = OsTheme.label(
		OsTheme.tr_os("boot_hint", "Click to sign in"), 
		15, OsTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_login_column.add_child(_hint)

	_welcome_spinner = _make_spinner()
	_welcome_spinner.visible = false
	var spinner_row: = CenterContainer.new()
	spinner_row.add_child(_welcome_spinner)
	_login_column.add_child(spinner_row)



	var corner: = OsTheme.label(str(ProjectSettings.get_setting("application/config/version", "")), 13, Color(1.0, 1.0, 1.0, 0.45), HORIZONTAL_ALIGNMENT_RIGHT)
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corner.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	corner.offset_left = -180.0
	corner.offset_top = -64.0
	corner.offset_right = -36.0
	corner.offset_bottom = -28.0
	_login_layer.add_child(corner)

func _make_spinner() -> Control:
	var spinner: = Control.new()
	spinner.custom_minimum_size = Vector2(52.0, 52.0)
	spinner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	spinner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spinner.modulate.a = 0.0
	spinner.draw.connect(_draw_spinner.bind(spinner))
	return spinner

func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_refresh_emblem()
	DesktopAppearanceSettings.events.changed.connect(_refresh_emblem)
	_name_label.text = "%s %s" % [_first_name, _last_name]

	_login_wallpaper.stretch_mode = UiPreferences.wallpaper_stretch_mode()
	OsWallpaper.apply(_login_wallpaper, UiPreferences.get_wallpaper_path())
	OsWallpaper.apply(_login_backdrop, UiPreferences.get_wallpaper_path())
	gui_input.connect(_on_screen_input)
	_avatar.gui_input.connect(_on_screen_input)

	var tween: = OsTheme.tween(self)
	tween.tween_property(_emblem, "modulate:a", 1.0, 0.55)
	tween.tween_property(_boot_spinner, "modulate:a", 1.0, 0.4).set_delay(0.55)
	tween.tween_callback(_enter_login).set_delay(2.1)

func _process(delta: float) -> void :
	_time += delta

	_spin += delta * (3.4 + 2.2 * sin(_time * 1.7))
	if _boot_spinner.visible:
		_boot_spinner.queue_redraw()
	if _welcome_spinner.visible:
		_welcome_spinner.queue_redraw()
	if _phase != Phase.BOOT and _avatar.visible:
		_avatar.queue_redraw()


func _enter_login() -> void :
	if _phase != Phase.BOOT:
		return
	_phase = Phase.LOGIN
	_login_layer.visible = true
	_avatar.pivot_offset = _avatar.custom_minimum_size * 0.5
	_avatar.scale = Vector2(0.9, 0.9)
	_name_label.modulate.a = 0.0
	_hint.modulate.a = 0.0
	var tween: = OsTheme.tween(self)
	tween.tween_property(_boot_layer, "modulate:a", 0.0, 0.4)
	tween.tween_property(_login_layer, "modulate:a", 1.0, 0.5)
	tween.tween_property(_avatar, "scale", Vector2.ONE, 0.55).set_delay(0.15)
	tween.tween_property(_name_label, "modulate:a", 1.0, 0.4).set_delay(0.3)
	tween.tween_property(_hint, "modulate:a", 1.0, 0.4).set_delay(0.45)
	tween.tween_callback( func() -> void :
		_boot_layer.visible = false

		if _phase != Phase.LOGIN:
			return
		_hint_pulse = create_tween().set_loops()
		_hint_pulse.tween_property(_hint, "modulate:a", 0.45, 1.1)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_hint_pulse.tween_property(_hint, "modulate:a", 1.0, 1.1)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	).set_delay(0.55)

func _on_screen_input(event: InputEvent) -> void :
	var press: = event as InputEventMouseButton
	if press == null or not press.pressed or press.button_index != MOUSE_BUTTON_LEFT:
		return
	if _phase == Phase.LOGIN:
		_enter_welcome()

func _unhandled_key_input(event: InputEvent) -> void :
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		if _phase == Phase.LOGIN:
			_enter_welcome()
			get_viewport().set_input_as_handled()

func _enter_welcome() -> void :
	if _phase != Phase.LOGIN:
		return
	_phase = Phase.WELCOME
	if _hint_pulse != null and _hint_pulse.is_valid():
		_hint_pulse.kill()


	var tween: = OsTheme.tween(self)
	tween.tween_property(_hint, "modulate:a", 0.0, 0.18)
	tween.tween_property(_name_label, "modulate:a", 0.0, 0.18)
	tween.tween_callback( func() -> void :
		_hint.visible = false
		_name_label.text = OsTheme.tr_os("boot_welcome", "Welcome")
		_welcome_spinner.visible = true
	).set_delay(0.18)
	tween.tween_property(_name_label, "modulate:a", 1.0, 0.3).set_delay(0.24)
	tween.tween_property(_welcome_spinner, "modulate:a", 1.0, 0.3).set_delay(0.24)
	tween.tween_property(self, "modulate:a", 0.0, 0.5).set_delay(1.9)
	tween.tween_callback(_finish).set_delay(2.4)

var _finished: = false

func _finish() -> void :
	if _finished:
		return
	_finished = true
	finished.emit()
	queue_free()



func finish_now() -> void :
	_phase = Phase.WELCOME
	_finish()

func phase() -> int:
	return _phase

func initials() -> String:
	var letters: = ""
	for part in [_first_name, _last_name]:
		if not str(part).is_empty():
			letters += str(part).substr(0, 1).to_upper()
	return letters


func _refresh_emblem() -> void :



	_emblem.texture = load(HalloweenTheme.ROOT + "icons/endchat.svg") as Texture2D if HalloweenTheme.enabled() else null
	_emblem.queue_redraw()



func _draw_emblem() -> void :
	if _emblem.texture != null: return
	var area: = _emblem.size
	var pane: = (area.x - 12.0) * 0.5
	var style: = StyleBoxFlat.new()
	style.set_corner_radius_all(10)
	for index in 4:
		var column: = index % 2
		var row: = int(index / 2.0)
		style.bg_color = [
			OsTheme.ACCENT_HOVER, OsTheme.ACCENT, 
			OsTheme.ACCENT, OsTheme.ACCENT_PRESSED, 
		][index]
		style.draw(_emblem.get_canvas_item(), Rect2(
			Vector2(column * (pane + 12.0), row * (pane + 12.0)), 
			Vector2(pane, pane)))



func _draw_spinner(spinner: Control) -> void :
	var center: = spinner.size * 0.5
	var radius: = spinner.size.x * 0.5 - 7.0
	for index in 6:
		var angle: = _spin - float(index) * 0.42
		var fade: = 1.0 - float(index) / 6.0
		spinner.draw_circle(center + Vector2(cos(angle), sin(angle)) * radius, 
			4.0, Color(1.0, 1.0, 1.0, 0.9 * fade))



func _draw_avatar() -> void :
	var center: = _avatar.size * 0.5
	var radius: = AVATAR_EDGE * 0.5
	var accent: = DesktopAppearanceSettings.color(OsTheme.ACCENT)
	var hover: = DesktopAppearanceSettings.color(OsTheme.ACCENT_HOVER)
	var hovered: = _phase == Phase.LOGIN and _avatar.get_global_rect().has_point(_avatar.get_global_mouse_position())


	var glow: = 0.16 + (0.1 if hovered else 0.0) + 0.03 * sin(_time * 2.4)
	for step in 4:
		var t: = 1.0 - float(step) / 4.0
		_avatar.draw_circle(center, radius + 6.0 + (1.0 - t) * 22.0, 
			Color(accent, glow * t * 0.5))



	_avatar.draw_circle(center, radius, DesktopAppearanceSettings.color(Color(0.16, 0.11, 0.32, 1.0)))
	_avatar.draw_circle(center + Vector2(0.0, - radius * 0.22), radius * 0.9, Color(accent, 0.4))
	_avatar.draw_circle(center + Vector2(0.0, - radius * 0.4), radius * 0.62, Color(hover, 0.35))
	_avatar.draw_arc(center, radius, 0.0, TAU, 90, Color(1.0, 1.0, 1.0, 0.42 if hovered else 0.26), 3.0, true)


	var font: = ThemeDB.fallback_font
	var letters: = initials()
	var text_size: = font.get_string_size(letters, HORIZONTAL_ALIGNMENT_CENTER, -1, 58)
	_avatar.draw_string(font, center + Vector2( - text_size.x * 0.5, 58.0 * 0.36), 
		letters, HORIZONTAL_ALIGNMENT_CENTER, -1, 58, Color.WHITE)
