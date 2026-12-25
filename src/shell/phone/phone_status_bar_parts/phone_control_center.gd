extends RefCounted
## Control-center builder, its module/shortcut/toggle factories and the
## PillSlider inner control split out of phone_status_bar.gd. Static functions
## take the bar as `host` and mirror the original bodies one-to-one (same
## nodes, names, offsets, styles, texts, signal wiring). Open/close animation,
## drag input and flyout bookkeeping stay on the bar.

const MusicMiniPlayerScript = preload("res://src/ui/music_mini_player.gd")
const MusicPlayerScript = preload("res://src/services/music_player.gd")
const UiPreferencesScript = preload("res://src/services/ui_preferences.gd")

static func ensure_control_center(host) -> void:
	if host._control_center != null or host.flyout_host == null:
		return

	host._cc_scrim = ColorRect.new()
	host._cc_scrim.name = "ControlCenterScrim"
	host._cc_scrim.visible = false
	host._cc_scrim.color = Color(0.0, 0.0, 0.02, 0.5)
	host._cc_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	host._cc_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	host._cc_scrim.offset_left = 0.0
	host._cc_scrim.offset_top = 0.0
	host._cc_scrim.offset_right = 0.0
	host._cc_scrim.offset_bottom = 0.0
	host._cc_scrim.gui_input.connect( func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			host.close_flyouts()
	)
	host.flyout_host.add_child(host._cc_scrim)
	host.register_flyout(host._cc_scrim)

	host._control_center = PanelContainer.new()
	host._control_center.name = "ControlCenter"
	host._control_center.visible = false
	host._control_center.mouse_filter = Control.MOUSE_FILTER_STOP
	var face:= StyleBoxFlat.new()
	face.bg_color = Color(0.055, 0.048, 0.098, 0.97)
	face.set_corner_radius_all(int(round(40.0 * host._scale)))
	face.set_border_width_all(1)
	face.border_color = Color(1.0, 1.0, 1.0, 0.12)
	face.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	face.shadow_size = int(round(30.0 * host._scale))
	face.shadow_offset = Vector2(0.0, 10.0 * host._scale)
	face.anti_aliasing = true
	host._control_center.add_theme_stylebox_override("panel", face)
	host.flyout_host.add_child(host._control_center)

	host._control_center.gui_input.connect(host._on_control_center_input)

	var margin:= MarginContainer.new()
	for side in ["left", "right", "top"]:
		margin.add_theme_constant_override("margin_%s" % side, int(round(26.0 * host._scale)))
	margin.add_theme_constant_override("margin_bottom", int(round(16.0 * host._scale)))
	host._control_center.add_child(margin)

	host._cc_column = UiKit.column(margin, int(round(18.0 * host._scale)), false)

	var music_module: PanelContainer = host._cc_module()
	music_module.add_child(MusicMiniPlayerScript.create({
		"ink": PhoneTheme.TEXT,
		"dim": PhoneTheme.TEXT_DIM,
		"faint": PhoneTheme.TEXT_FAINT,
		"accent": PhoneTheme.ACCENT,
		"title_size": int(round(27 * host._scale)),
		"label_size": int(round(22 * host._scale)),
		"touch": PhoneTheme.TOUCH_MIN * 0.66,
	}))
	host._cc_column.add_child(music_module)

	var middle:= HBoxContainer.new()
	middle.add_theme_constant_override("separation", int(round(18.0 * host._scale)))
	host._cc_column.add_child(middle)

	var effects:= PillSlider.new()
	effects.scale_unit = host._scale
	effects.glyph = "🔊"
	effects.caption = PhoneTheme.tr_phone("cc_effects", "Effects")
	effects.value = UiPreferencesScript.get_sfx_volume()
	effects.on_change = func(value: float) -> void: UiPreferencesScript.set_sfx_volume(value)
	middle.add_child(effects)

	var music:= PillSlider.new()
	music.scale_unit = host._scale
	music.glyph = "🎵"
	music.caption = PhoneTheme.tr_phone("cc_music", "Music")
	var player:= MusicPlayerScript.instance()
	music.value = player.volume() if player != null else 0.7
	music.on_change = func(value: float) -> void:
		var live:= MusicPlayerScript.instance()
		if live != null: live.set_volume(value)
	host._music_slider = music
	if player != null and not player.changed.is_connected(host._sync_music_slider):
		player.changed.connect(host._sync_music_slider)
	middle.add_child(music)

	var toggles_module: PanelContainer = host._cc_module()
	toggles_module.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_child(toggles_module)
	var toggles:= GridContainer.new()
	toggles.columns = 2
	toggles.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	toggles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	toggles.add_theme_constant_override("h_separation", int(round(20.0 * host._scale)))
	toggles.add_theme_constant_override("v_separation", int(round(20.0 * host._scale)))
	toggles_module.add_child(toggles)
	toggles.add_child(host._make_cosmetic_toggle("plane", "✈"))
	toggles.add_child(host._make_cosmetic_toggle("wifi", ""))
	toggles.add_child(host._make_cosmetic_toggle("data", ""))
	toggles.add_child(host._make_cosmetic_toggle("night", "🌙"))

	var shortcuts:= HBoxContainer.new()
	shortcuts.add_theme_constant_override("separation", int(round(18.0 * host._scale)))
	host._cc_column.add_child(shortcuts)
	shortcuts.add_child(host._make_cc_shortcut("settings"))
	shortcuts.add_child(host._make_cc_shortcut("gallery"))
	shortcuts.add_child(host._make_cc_shortcut("saves"))

	var grabber:= Panel.new()
	grabber.custom_minimum_size = Vector2(120.0 * host._scale, 10.0 * host._scale)
	grabber.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grabber.add_theme_stylebox_override("panel", PhoneTheme.flat(Color(1.0, 1.0, 1.0, 0.22), 5.0 * host._scale))
	host._cc_column.add_child(grabber)

	host.register_flyout(host._control_center)

static func cc_module(host) -> PanelContainer:
	var module:= PanelContainer.new()
	var face:= StyleBoxFlat.new()
	face.bg_color = Color(1.0, 1.0, 1.0, 0.06)
	face.set_corner_radius_all(int(round(30.0 * host._scale)))
	face.set_content_margin_all(18.0 * host._scale)
	face.anti_aliasing = true
	module.add_theme_stylebox_override("panel", face)
	return module

static func make_cc_shortcut(host, app_id: String) -> Button:
	var tile:= Button.new()
	tile.focus_mode = Control.FOCUS_NONE
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.custom_minimum_size.y = 150.0 * host._scale
	PhoneTheme.style_touch_button(tile, 30.0 * host._scale, PhoneTheme.TEXT, Color(1.0, 1.0, 1.0, 0.06))
	tile.pressed.connect( func() -> void:
		host.close_flyouts()
		host.app_requested.emit(app_id)
	)

	var column:= VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", int(round(10.0 * host._scale)))
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 0.0
	column.offset_top = 0.0
	column.offset_right = 0.0
	column.offset_bottom = 0.0
	tile.add_child(column)

	var icon:= TextureRect.new()
	icon.texture = OsAppCatalog.icon(app_id)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2.ONE * 76.0 * host._scale
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(icon)

	var label:= PhoneTheme.label(OsAppCatalog.title(app_id), int(round(21 * host._scale)), PhoneTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(label)

	return tile

static func make_cosmetic_toggle(host, id: String, glyph_text: String) -> Button:
	var diameter: float = 96.0 * host._scale
	var button:= Button.new()
	button.name = id.capitalize()
	button.toggle_mode = true
	button.button_pressed = bool(host._cosmetic_toggles.get(id, false))
	button.custom_minimum_size = Vector2(diameter, diameter)
	button.focus_mode = Control.FOCUS_NONE
	if not glyph_text.is_empty():
		button.text = glyph_text
		button.add_theme_font_size_override("font_size", int(round(34 * host._scale)))
	host._style_cosmetic_toggle(button)
	button.toggled.connect( func(pressed: bool) -> void:
		host._cosmetic_toggles[id] = pressed
		host._style_cosmetic_toggle(button)
	)
	if glyph_text.is_empty():
		var glyph:= PhoneGlyph.new()
		glyph.kind = "wifi" if id == "wifi" else "signal"
		glyph.color = PhoneTheme.TEXT
		glyph.thickness = 0.09
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glyph.set_anchors_preset(Control.PRESET_CENTER)
		var half: float = 22.0 * host._scale
		glyph.offset_left = - half
		glyph.offset_top = - half
		glyph.offset_right = half
		glyph.offset_bottom = half
		button.add_child(glyph)
	return button

static func style_cosmetic_toggle(host, button: Button) -> void:
	var diameter: float = 96.0 * host._scale
	var on:= button.button_pressed

	var rest:= PhoneTheme.ACCENT if on else Color(1.0, 1.0, 1.0, 0.09)
	for state in ["normal", "hover"]:
		button.add_theme_stylebox_override(state, PhoneTheme.flat(rest, diameter * 0.5))
	for state in ["pressed", "hover_pressed"]:
		button.add_theme_stylebox_override(state, PhoneTheme.flat(
			Color(PhoneTheme.ACCENT, 0.75) if on else Color(1.0, 1.0, 1.0, 0.16), diameter * 0.5))
	button.add_theme_color_override("font_color", Color.WHITE if on else PhoneTheme.TEXT_DIM)
	button.modulate = Color.WHITE if on else Color(1.0, 1.0, 1.0, 0.8)

class PillSlider extends Control:
	var value:= 0.8
	var on_change: Callable = Callable()
	var glyph:= "🔊"
	var caption:= ""
	var scale_unit:= 1.0
	var _held:= false

	func _ready() -> void:
		custom_minimum_size = Vector2(170.0, 420.0) * scale_unit
		mouse_filter = Control.MOUSE_FILTER_STOP

		set_meta("ec_owns_drag", true)

	func _gui_input(event: InputEvent) -> void:
		var button_event:= event as InputEventMouseButton
		if button_event != null and button_event.button_index == MOUSE_BUTTON_LEFT:
			_held = button_event.pressed
			if _held:
				_apply(button_event.position.y)
			accept_event()
			return
		var motion:= event as InputEventMouseMotion
		if motion != null and _held:
			_apply(motion.position.y)
			accept_event()

	func _apply(y: float) -> void:
		var pill_height:= _pill_height()
		value = clampf(1.0 - y / maxf(pill_height, 1.0), 0.0, 1.0)
		if on_change.is_valid():
			on_change.call(value)
		queue_redraw()

	func set_value_silent(new_value: float) -> void:
		value = clampf(new_value, 0.0, 1.0)
		queue_redraw()

	func _pill_height() -> float:
		return size.y - 56.0 * scale_unit

	func _draw() -> void:
		var pill:= Rect2(Vector2.ZERO, Vector2(size.x, _pill_height()))
		var radius:= size.x * 0.5
		draw_style_box(PhoneTheme.flat(Color(1.0, 1.0, 1.0, 0.08), radius), pill)
		var filled:= maxf(pill.size.y * value, radius * 0.6)

		var level:= StyleBoxFlat.new()
		level.bg_color = Color(0.92, 0.9, 1.0, 0.92)
		level.corner_radius_bottom_left = int(round(radius))
		level.corner_radius_bottom_right = int(round(radius))
		var top_radius:= radius if filled >= pill.size.y - 1.0 else minf(10.0 * scale_unit, radius)
		level.corner_radius_top_left = int(round(top_radius))
		level.corner_radius_top_right = int(round(top_radius))
		level.anti_aliasing = true
		draw_style_box(level, Rect2(Vector2(0.0, pill.size.y - filled), Vector2(pill.size.x, filled)))
		var font:= ThemeDB.fallback_font
		var glyph_size:= int(round(40.0 * scale_unit))
		draw_string(font, Vector2(0.0, pill.size.y - 26.0 * scale_unit), glyph,
			HORIZONTAL_ALIGNMENT_CENTER, size.x, glyph_size, Color(0.1, 0.08, 0.18, 0.9))
		if not caption.is_empty():
			draw_string(font, Vector2(0.0, size.y - 12.0 * scale_unit), caption,
				HORIZONTAL_ALIGNMENT_CENTER, size.x, int(round(22.0 * scale_unit)), PhoneTheme.TEXT_DIM)
