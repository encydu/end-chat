class_name PhoneStatusBar
extends Control

signal notification_activated(entry: Dictionary)
signal notifications_opened

signal app_requested(app_id: String)

const StoryContext = preload("res://src/services/story_context.gd")
const MusicMiniPlayerScript = preload("res://src/ui/music_mini_player.gd")
const MusicPlayerScript = preload("res://src/services/music_player.gd")
const UiPreferencesScript = preload("res://src/services/ui_preferences.gd")
const PulseDotScript = preload("res://src/ui/pulse_dot.gd")

const HISTORY_LIMIT:= 24
const CLOCK_FONT:= 34
const DATE_FONT:= 26
const GLYPH_SIZE:= 40.0
const BELL_SIZE:= 64.0

const BANNER_MARGIN:= 24.0
const BANNER_HEIGHT:= 150.0
const BANNER_TITLE_FONT:= 30
const BANNER_BODY_FONT:= 25
const BANNER_HOLD_SECONDS:= 3.6

var flyout_host: Control

var _canvas: Control
var _bar: Panel
var _clock_label: Label
var _skip_button: Button
var _skip_shown:= ""
var _date_label: Label
var _status_slot: HBoxContainer
var _bell_button: Button
var _bell_badge: Panel

var _sheet: PanelContainer
var _sheet_list: VBoxContainer
var _sheet_empty: Label

var _banner: Button
var _banner_title: Label
var _banner_body: Label
var _banner_payload: Dictionary = {}
var _banner_tween: Tween
var _banner_token:= 0

var _extra_flyouts: Array[Control] = []
var _history: Array = []
var _clock_shown:= ""
var _unread:= 0
var _scale:= 1.0

var _control_center: PanelContainer

var _cc_scrim: ColorRect
var _cc_column: VBoxContainer
var _music_slider

var _cosmetic_toggles: Dictionary = {"wifi": true, "data": true}
var _bar_drag_from:= -1.0
var _cc_drag_from:= -1.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_build()
	_update_clock(true)
	_refresh_skip()
	set_process(true)

func _process(_delta: float) -> void:
	_update_clock(false)
	_refresh_skip()

func _build() -> void:
	_canvas = Control.new()
	_canvas.name = "Canvas"
	_canvas.mouse_filter = Control.MOUSE_FILTER_PASS
	_canvas.size = Vector2(PhoneTheme.DESIGN_WIDTH, PhoneTheme.STATUS_BAR_HEIGHT)
	add_child(_canvas)

	_bar = Panel.new()
	_bar.name = "Bar"
	_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bar.offset_left = 0.0
	_bar.offset_top = 0.0
	_bar.offset_right = 0.0
	_bar.offset_bottom = 0.0
	_bar.add_theme_stylebox_override("panel", PhoneTheme.flat(PhoneTheme.CHROME, 0.0))
	_canvas.add_child(_bar)

	var row:= HBoxContainer.new()
	row.name = "Row"
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_constant_override("separation", 18)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 40.0
	row.offset_top = 0.0
	row.offset_right = -40.0
	row.offset_bottom = 0.0
	_canvas.add_child(row)

	_clock_label = PhoneTheme.label("", CLOCK_FONT, PhoneTheme.TEXT)
	_clock_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_clock_label)

	_date_label = PhoneTheme.label("", DATE_FONT, PhoneTheme.TEXT_DIM)
	_date_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_date_label)

	_skip_button = Button.new()
	_skip_button.name = "SkipAhead"
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.visible = false
	_skip_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_skip_button.add_theme_font_size_override("font_size", DATE_FONT)
	_skip_button.add_theme_color_override("font_color", PhoneTheme.TEXT)
	_skip_button.add_theme_stylebox_override("normal", PhoneTheme.flat(PhoneTheme.ACCENT_SOFT, 16.0))
	_skip_button.add_theme_stylebox_override("hover", PhoneTheme.flat(PhoneTheme.SURFACE_HOVER, 16.0))
	_skip_button.add_theme_stylebox_override("pressed", PhoneTheme.flat(PhoneTheme.SURFACE_PRESSED, 16.0))
	_skip_button.pressed.connect(_on_skip_pressed)

	var skip_dot:= PulseDotScript.create(9.0)
	skip_dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip_dot.offset_left = -18.0
	skip_dot.offset_top = -12.0
	skip_dot.offset_right = 20.0
	skip_dot.offset_bottom = 26.0
	_skip_button.add_child(skip_dot)
	row.add_child(_skip_button)

	var spacer:= Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	HalloweenTheme.add_trim(spacer)

	_status_slot = HBoxContainer.new()
	_status_slot.name = "StatusSlot"
	_status_slot.mouse_filter = Control.MOUSE_FILTER_PASS
	_status_slot.alignment = BoxContainer.ALIGNMENT_END
	_status_slot.add_theme_constant_override("separation", 12)
	_status_slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_status_slot)

	_build_bell(row)

	var quick_button:= Button.new()
	quick_button.name = "ControlCenter"
	quick_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	quick_button.custom_minimum_size = Vector2(GLYPH_SIZE * 3.0 + 24.0, maxf(BELL_SIZE, PhoneTheme.TOUCH_MIN))
	PhoneTheme.style_touch_button(quick_button, BELL_SIZE * 0.5)
	quick_button.pressed.connect(toggle_control_center)
	row.add_child(quick_button)

	var glyph_row:= HBoxContainer.new()
	glyph_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph_row.alignment = BoxContainer.ALIGNMENT_CENTER
	glyph_row.add_theme_constant_override("separation", 12)
	glyph_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	glyph_row.offset_left = 0.0
	glyph_row.offset_top = 0.0
	glyph_row.offset_right = 0.0
	glyph_row.offset_bottom = 0.0
	quick_button.add_child(glyph_row)

	for glyph_kind in ["signal", "wifi", "battery"]:
		var glyph:= PhoneGlyph.new()
		glyph.kind = glyph_kind
		glyph.color = PhoneTheme.TEXT_DIM
		glyph.thickness = 0.09
		glyph.custom_minimum_size = Vector2(GLYPH_SIZE, GLYPH_SIZE)
		glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glyph_row.add_child(glyph)

	_bar.gui_input.connect(_on_bar_input)

func _build_bell(row: HBoxContainer) -> void:
	_bell_button = Button.new()
	_bell_button.name = "Notifications"
	_bell_button.text = ""
	_bell_button.custom_minimum_size = Vector2(maxf(BELL_SIZE, PhoneTheme.TOUCH_MIN), maxf(BELL_SIZE, PhoneTheme.TOUCH_MIN))
	_bell_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	PhoneTheme.style_touch_button(_bell_button, BELL_SIZE * 0.5)
	_bell_button.pressed.connect(toggle_notification_center)
	row.add_child(_bell_button)

	var dot:= Panel.new()
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.offset_left = -9.0
	dot.offset_top = -9.0
	dot.offset_right = 9.0
	dot.offset_bottom = 9.0
	dot.add_theme_stylebox_override("panel", PhoneTheme.flat(PhoneTheme.TEXT_DIM, 9.0))
	_bell_button.add_child(dot)

	_bell_badge = Panel.new()
	_bell_badge.name = "Badge"
	_bell_badge.visible = false
	_bell_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bell_badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_bell_badge.offset_left = -22.0
	_bell_badge.offset_top = 8.0
	_bell_badge.offset_right = -6.0
	_bell_badge.offset_bottom = 24.0
	_bell_badge.add_theme_stylebox_override("panel", PhoneTheme.flat(PhoneTheme.BADGE, 8.0))
	_bell_button.add_child(_bell_badge)

func _ensure_sheet() -> void:
	if _sheet != null or flyout_host == null:
		return

	_sheet = PanelContainer.new()
	_sheet.name = "NotificationSheet"
	_sheet.visible = false
	_sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	_sheet.add_theme_stylebox_override("panel", PhoneTheme.flat(PhoneTheme.CHROME_SOLID, 28.0, 1.0, PhoneTheme.STROKE))
	flyout_host.add_child(_sheet)

	var margin:= MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, 20)
	_sheet.add_child(margin)

	var column:= UiKit.column(margin, 12, false)

	column.add_child(MusicMiniPlayerScript.create({
		"ink": PhoneTheme.TEXT,
		"dim": PhoneTheme.TEXT_DIM,
		"faint": PhoneTheme.TEXT_FAINT,
		"accent": PhoneTheme.ACCENT,
		"title_size": int(round(26 * _scale)),
		"label_size": int(round(22 * _scale)),
		"touch": PhoneTheme.TOUCH_MIN * 0.62,
	}))
	column.add_child(_sheet_rule())

	var heading:= PhoneTheme.label(
		PhoneTheme.tr_phone("notifications", "Notifications"),
		int(round(26 * _scale)),
		PhoneTheme.TEXT_DIM
	)
	heading.name = "Heading"
	column.add_child(heading)

	_sheet_empty = PhoneTheme.label(
		PhoneTheme.tr_phone("notifications_empty", "Nothing new"),
		int(round(24 * _scale)),
		PhoneTheme.TEXT_FAINT
	)
	column.add_child(_sheet_empty)

	_sheet_list = VBoxContainer.new()
	_sheet_list.add_theme_constant_override("separation", 10)
	column.add_child(_sheet_list)

	register_flyout(_sheet)

func _on_bar_input(event: InputEvent) -> void:
	var button_event:= event as InputEventMouseButton
	if button_event != null:
		if button_event.button_index != MOUSE_BUTTON_LEFT:
			return
		_bar_drag_from = button_event.position.y if button_event.pressed else -1.0
		return
	var motion:= event as InputEventMouseMotion
	if motion == null or _bar_drag_from < 0.0:
		return
	if motion.position.y - _bar_drag_from > 34.0:
		_bar_drag_from = -1.0
		open_control_center()

func toggle_control_center() -> void:
	if _control_center != null and _control_center.visible:
		close_flyouts()
		return
	open_control_center()

func open_control_center() -> void:
	_ensure_control_center()
	if _control_center == null:
		return
	_sync_music_slider()
	close_flyouts()
	_cc_scrim.visible = true
	_cc_scrim.modulate = Color(1.0, 1.0, 1.0, 0.0)
	PhoneTheme.tween(_cc_scrim).tween_property(_cc_scrim, "modulate:a", 1.0, 0.22)
	_control_center.visible = true
	_layout_control_center()

	var resting:= _control_center.position
	_control_center.position = Vector2(resting.x, resting.y - _control_center.size.y - 40.0 * _scale)
	var tween:= PhoneTheme.tween(_control_center)
	tween.tween_property(_control_center, "position", resting, 0.3)
	var index:= 0
	for module in _cc_column.get_children():
		var control:= module as Control
		if control == null:
			continue
		control.modulate = Color(1.0, 1.0, 1.0, 0.0)
		PhoneTheme.tween(control).tween_property(control, "modulate:a", 1.0, 0.24).set_delay(0.08 + index * 0.05)
		index += 1

func _sync_music_slider() -> void:
	if _music_slider == null:
		return
	var player:= MusicPlayerScript.instance()
	if player == null:
		return
	_music_slider.set_value_silent(player.volume())

func _layout_control_center() -> void:
	if _control_center == null or flyout_host == null:
		return
	var margin:= 22.0 * _scale
	_control_center.custom_minimum_size.x = flyout_host.size.x - margin * 2.0
	_control_center.reset_size()
	_control_center.position = Vector2(margin, 12.0 * _scale)

func _ensure_control_center() -> void:
	if _control_center != null or flyout_host == null:
		return

	_cc_scrim = ColorRect.new()
	_cc_scrim.name = "ControlCenterScrim"
	_cc_scrim.visible = false
	_cc_scrim.color = Color(0.0, 0.0, 0.02, 0.5)
	_cc_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_cc_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cc_scrim.offset_left = 0.0
	_cc_scrim.offset_top = 0.0
	_cc_scrim.offset_right = 0.0
	_cc_scrim.offset_bottom = 0.0
	_cc_scrim.gui_input.connect( func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			close_flyouts()
	)
	flyout_host.add_child(_cc_scrim)
	register_flyout(_cc_scrim)

	_control_center = PanelContainer.new()
	_control_center.name = "ControlCenter"
	_control_center.visible = false
	_control_center.mouse_filter = Control.MOUSE_FILTER_STOP
	var face:= StyleBoxFlat.new()
	face.bg_color = Color(0.055, 0.048, 0.098, 0.97)
	face.set_corner_radius_all(int(round(40.0 * _scale)))
	face.set_border_width_all(1)
	face.border_color = Color(1.0, 1.0, 1.0, 0.12)
	face.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	face.shadow_size = int(round(30.0 * _scale))
	face.shadow_offset = Vector2(0.0, 10.0 * _scale)
	face.anti_aliasing = true
	_control_center.add_theme_stylebox_override("panel", face)
	flyout_host.add_child(_control_center)

	_control_center.gui_input.connect(_on_control_center_input)

	var margin:= MarginContainer.new()
	for side in ["left", "right", "top"]:
		margin.add_theme_constant_override("margin_%s" % side, int(round(26.0 * _scale)))
	margin.add_theme_constant_override("margin_bottom", int(round(16.0 * _scale)))
	_control_center.add_child(margin)

	_cc_column = UiKit.column(margin, int(round(18.0 * _scale)), false)

	var music_module:= _cc_module()
	music_module.add_child(MusicMiniPlayerScript.create({
		"ink": PhoneTheme.TEXT,
		"dim": PhoneTheme.TEXT_DIM,
		"faint": PhoneTheme.TEXT_FAINT,
		"accent": PhoneTheme.ACCENT,
		"title_size": int(round(27 * _scale)),
		"label_size": int(round(22 * _scale)),
		"touch": PhoneTheme.TOUCH_MIN * 0.66,
	}))
	_cc_column.add_child(music_module)

	var middle:= HBoxContainer.new()
	middle.add_theme_constant_override("separation", int(round(18.0 * _scale)))
	_cc_column.add_child(middle)

	var effects:= PillSlider.new()
	effects.scale_unit = _scale
	effects.glyph = "🔊"
	effects.caption = PhoneTheme.tr_phone("cc_effects", "Effects")
	effects.value = UiPreferencesScript.get_sfx_volume()
	effects.on_change = func(value: float) -> void: UiPreferencesScript.set_sfx_volume(value)
	middle.add_child(effects)

	var music:= PillSlider.new()
	music.scale_unit = _scale
	music.glyph = "🎵"
	music.caption = PhoneTheme.tr_phone("cc_music", "Music")
	var player:= MusicPlayerScript.instance()
	music.value = player.volume() if player != null else 0.7
	music.on_change = func(value: float) -> void:
		var live:= MusicPlayerScript.instance()
		if live != null: live.set_volume(value)
	_music_slider = music
	if player != null and not player.changed.is_connected(_sync_music_slider):
		player.changed.connect(_sync_music_slider)
	middle.add_child(music)

	var toggles_module:= _cc_module()
	toggles_module.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_child(toggles_module)
	var toggles:= GridContainer.new()
	toggles.columns = 2
	toggles.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	toggles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	toggles.add_theme_constant_override("h_separation", int(round(20.0 * _scale)))
	toggles.add_theme_constant_override("v_separation", int(round(20.0 * _scale)))
	toggles_module.add_child(toggles)
	toggles.add_child(_make_cosmetic_toggle("plane", "✈"))
	toggles.add_child(_make_cosmetic_toggle("wifi", ""))
	toggles.add_child(_make_cosmetic_toggle("data", ""))
	toggles.add_child(_make_cosmetic_toggle("night", "🌙"))

	var shortcuts:= HBoxContainer.new()
	shortcuts.add_theme_constant_override("separation", int(round(18.0 * _scale)))
	_cc_column.add_child(shortcuts)
	shortcuts.add_child(_make_cc_shortcut("settings"))
	shortcuts.add_child(_make_cc_shortcut("gallery"))
	shortcuts.add_child(_make_cc_shortcut("saves"))

	var grabber:= Panel.new()
	grabber.custom_minimum_size = Vector2(120.0 * _scale, 10.0 * _scale)
	grabber.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grabber.add_theme_stylebox_override("panel", PhoneTheme.flat(Color(1.0, 1.0, 1.0, 0.22), 5.0 * _scale))
	_cc_column.add_child(grabber)

	register_flyout(_control_center)

func _cc_module() -> PanelContainer:
	var module:= PanelContainer.new()
	var face:= StyleBoxFlat.new()
	face.bg_color = Color(1.0, 1.0, 1.0, 0.06)
	face.set_corner_radius_all(int(round(30.0 * _scale)))
	face.set_content_margin_all(18.0 * _scale)
	face.anti_aliasing = true
	module.add_theme_stylebox_override("panel", face)
	return module

func _make_cc_shortcut(app_id: String) -> Button:
	var tile:= Button.new()
	tile.focus_mode = Control.FOCUS_NONE
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.custom_minimum_size.y = 150.0 * _scale
	PhoneTheme.style_touch_button(tile, 30.0 * _scale, PhoneTheme.TEXT, Color(1.0, 1.0, 1.0, 0.06))
	tile.pressed.connect( func() -> void:
		close_flyouts()
		app_requested.emit(app_id)
	)

	var column:= VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", int(round(10.0 * _scale)))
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
	icon.custom_minimum_size = Vector2.ONE * 76.0 * _scale
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(icon)

	var label:= PhoneTheme.label(OsAppCatalog.title(app_id), int(round(21 * _scale)), PhoneTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(label)

	return tile

func _on_control_center_input(event: InputEvent) -> void:
	var button_event:= event as InputEventMouseButton
	if button_event != null:
		if button_event.button_index != MOUSE_BUTTON_LEFT:
			return
		_cc_drag_from = button_event.position.y if button_event.pressed else -1.0
		return
	var motion:= event as InputEventMouseMotion
	if motion == null or _cc_drag_from < 0.0:
		return
	if _cc_drag_from - motion.position.y > 40.0 * _scale:
		_cc_drag_from = -1.0
		close_flyouts()

func _make_cosmetic_toggle(id: String, glyph_text: String) -> Button:
	var diameter:= 96.0 * _scale
	var button:= Button.new()
	button.name = id.capitalize()
	button.toggle_mode = true
	button.button_pressed = bool(_cosmetic_toggles.get(id, false))
	button.custom_minimum_size = Vector2(diameter, diameter)
	button.focus_mode = Control.FOCUS_NONE
	if not glyph_text.is_empty():
		button.text = glyph_text
		button.add_theme_font_size_override("font_size", int(round(34 * _scale)))
	_style_cosmetic_toggle(button)
	button.toggled.connect( func(pressed: bool) -> void:
		_cosmetic_toggles[id] = pressed
		_style_cosmetic_toggle(button)
	)
	if glyph_text.is_empty():
		var glyph:= PhoneGlyph.new()
		glyph.kind = "wifi" if id == "wifi" else "signal"
		glyph.color = PhoneTheme.TEXT
		glyph.thickness = 0.09
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glyph.set_anchors_preset(Control.PRESET_CENTER)
		var half:= 22.0 * _scale
		glyph.offset_left = - half
		glyph.offset_top = - half
		glyph.offset_right = half
		glyph.offset_bottom = half
		button.add_child(glyph)
	return button

func _style_cosmetic_toggle(button: Button) -> void:
	var diameter:= 96.0 * _scale
	var on:= button.button_pressed

	var rest:= PhoneTheme.ACCENT if on else Color(1.0, 1.0, 1.0, 0.09)
	for state in ["normal", "hover"]:
		button.add_theme_stylebox_override(state, PhoneTheme.flat(rest, diameter * 0.5))
	for state in ["pressed", "hover_pressed"]:
		button.add_theme_stylebox_override(state, PhoneTheme.flat(
			Color(PhoneTheme.ACCENT, 0.75) if on else Color(1.0, 1.0, 1.0, 0.16), diameter * 0.5))
	button.add_theme_color_override("font_color", Color.WHITE if on else PhoneTheme.TEXT_DIM)
	button.modulate = Color.WHITE if on else Color(1.0, 1.0, 1.0, 0.8)

func _sheet_rule() -> ColorRect:
	var rule:= ColorRect.new()
	rule.color = PhoneTheme.STROKE
	rule.custom_minimum_size = Vector2(0.0, 1.0)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule

func layout(rect: Rect2, scale: float) -> void:
	_scale = scale
	position = rect.position
	size = rect.size
	if _canvas != null:
		_canvas.scale = Vector2(scale, scale)
		_canvas.size = Vector2(PhoneTheme.DESIGN_WIDTH, PhoneTheme.STATUS_BAR_HEIGHT)

func _update_clock(force: bool) -> void:
	var clock:= StoryContext.display_clock()
	if not force and clock == _clock_shown:
		return
	_clock_shown = clock
	_clock_label.text = clock
	_refresh_date()

func _refresh_skip() -> void:
	var target:= StoryContext.skip_target()
	var hint: Dictionary = {} if not target.is_empty() else StoryContext.skip_hint()
	var shown:= target if not target.is_empty() else ("~" + str(hint.get("time", "")) + "|" + str(hint.get("who", "")) if not hint.is_empty() else "")
	if shown == _skip_shown:
		return
	_skip_shown = shown
	_skip_button.visible = not shown.is_empty()
	if shown.is_empty():
		return
	if not target.is_empty():
		_skip_button.disabled = false
		_skip_button.text = "⏩ %s" % target
		_skip_button.tooltip_text = PhoneTheme.tr_phone("skip_ahead", "Skip ahead to %s") % target
		return

	_skip_button.disabled = true
	_skip_button.text = "⏳ %s" % str(hint.get("time", ""))
	_skip_button.tooltip_text = PhoneTheme.tr_phone("skip_blocked", "Read first: %s") % str(hint.get("who", ""))

func _on_skip_pressed() -> void:
	if not StoryContext.skip_ahead():
		return
	_update_clock(true)
	_refresh_skip()

func _refresh_date() -> void:
	var date: Dictionary = StoryContext.get_story_date()
	if date.is_empty():
		date = Time.get_datetime_dict_from_system()
	_date_label.text = "%02d/%02d" % [int(date.day), int(date.month)]

func add_status_widget(widget: Control) -> void:
	if widget == null:
		return

	if widget.get_parent() != null:
		widget.reparent(_status_slot, false)
	else:
		_status_slot.add_child(widget)

func get_status_slot() -> Control:
	return _status_slot

func set_focused_app(_app_id: String, _title: String) -> void:
	pass

func push_notification(entry: Dictionary) -> void:
	var record:= {
		"title": str(entry.get("title", PhoneTheme.tr_phone("notification", "Notification"))),
		"body": str(entry.get("body", "")),
		"app_id": str(entry.get("app_id", "messages")),
		"time": Time.get_time_string_from_system().substr(0, 5),
		"payload": entry,
	}
	_history.push_front(record)
	while _history.size() > HISTORY_LIMIT:
		_history.pop_back()

	_unread += 1
	_refresh_bell()
	_show_banner(record)
	if _sheet != null and _sheet.visible:
		_rebuild_sheet()

func _ensure_banner() -> void:
	if _banner != null or flyout_host == null:
		return

	_banner = Button.new()
	_banner.name = "Banner"
	_banner.visible = false
	PhoneTheme.style_touch_button(_banner, 28.0, PhoneTheme.TEXT, PhoneTheme.CHROME_SOLID)
	_banner.pressed.connect(_activate_banner)
	flyout_host.add_child(_banner)

	var margin:= MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.offset_left = 0.0
	margin.offset_top = 0.0
	margin.offset_right = 0.0
	margin.offset_bottom = 0.0
	_banner.add_child(margin)

	var column:= UiKit.column(margin, 6, false)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER

	_banner_title = PhoneTheme.label("", BANNER_TITLE_FONT, PhoneTheme.TEXT)
	_banner_title.clip_text = true
	_banner_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(_banner_title)

	_banner_body = PhoneTheme.label("", BANNER_BODY_FONT, PhoneTheme.TEXT_DIM)
	_banner_body.clip_text = true
	_banner_body.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(_banner_body)

func _show_banner(record: Dictionary) -> void:
	_ensure_banner()
	if _banner == null:
		return

	_banner_payload = record.get("payload", {})
	_banner_title.text = str(record.get("title", ""))
	_banner_body.text = str(record.get("body", ""))
	_banner_body.visible = not _banner_body.text.is_empty()

	_layout_banner()
	_apply_banner_fonts()
	_banner.visible = true

	var resting:= _banner.position
	_banner.position = Vector2(resting.x, resting.y - BANNER_HEIGHT * _scale)
	_banner.modulate = Color(1.0, 1.0, 1.0, 0.0)

	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_tween = PhoneTheme.tween(_banner)
	_banner_tween.tween_property(_banner, "position", resting, 0.24)
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.24)

	_banner_token += 1
	_hide_banner_after_delay(_banner_token)

func _layout_banner() -> void:
	if _banner == null or flyout_host == null:
		return

	var margin:= BANNER_MARGIN * _scale
	_banner.size = Vector2(
		maxf(flyout_host.size.x - margin * 2.0, 1.0),
		BANNER_HEIGHT * _scale
	)
	_banner.position = Vector2(margin, PhoneTheme.STATUS_BAR_HEIGHT * _scale + margin)

func _apply_banner_fonts() -> void:
	var pad:= int(round(BANNER_MARGIN * _scale))
	var margin: MarginContainer = _banner.get_child(0)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_%s" % side, pad)
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, int(round(pad * 0.5)))
	_banner_title.add_theme_font_size_override("font_size", int(round(BANNER_TITLE_FONT * _scale)))
	_banner_body.add_theme_font_size_override("font_size", int(round(BANNER_BODY_FONT * _scale)))

func _hide_banner_after_delay(token: int) -> void:
	await get_tree().create_timer(BANNER_HOLD_SECONDS).timeout
	if token != _banner_token or _banner == null or not _banner.visible:
		return

	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_tween = PhoneTheme.tween(_banner)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.2)
	await _banner_tween.finished
	if token == _banner_token and _banner != null:
		_banner.visible = false

func _activate_banner() -> void:
	_banner_token += 1
	if _banner != null:
		_banner.visible = false
	notification_activated.emit(_banner_payload)

func clear_notifications() -> void:
	_history.clear()
	_unread = 0
	_refresh_bell()
	if _sheet != null and _sheet.visible:
		_rebuild_sheet()

func toggle_notification_center() -> void:
	_ensure_sheet()
	if _sheet == null:
		return

	if _sheet.visible:
		close_flyouts()
		return

	close_flyouts()
	_unread = 0
	_refresh_bell()
	_rebuild_sheet()
	_sheet.visible = true
	notifications_opened.emit()

func close_flyouts() -> bool:
	var was_open:= false
	for panel in _all_flyouts():
		if panel != null and panel.visible:
			panel.visible = false
			was_open = true
	return was_open

func has_open_flyout() -> bool:
	for panel in _all_flyouts():
		if panel != null and panel.visible:
			return true
	return false

func register_flyout(panel: Control) -> void:
	if panel != null and not _extra_flyouts.has(panel):
		_extra_flyouts.append(panel)

func is_point_in_chrome(point: Vector2) -> bool:
	if get_global_rect().has_point(point):
		return true

	for panel in _all_flyouts():
		if panel != null and panel.visible and panel.get_global_rect().has_point(point):
			return true
	return false

func _all_flyouts() -> Array:
	var panels: Array = []
	if _sheet != null:
		panels.append(_sheet)
	if _control_center != null:
		panels.append(_control_center)
	for panel in _extra_flyouts:
		if is_instance_valid(panel) and panel != _sheet and panel != _control_center:
			panels.append(panel)
	return panels

func _refresh_bell() -> void:
	if _bell_badge != null:
		_bell_badge.visible = _unread > 0

func _rebuild_sheet() -> void:
	if _sheet_list == null:
		return

	UiKit.clear(_sheet_list)

	_sheet_empty.visible = _history.is_empty()
	for record in _history:
		_sheet_list.add_child(_make_notification_row(record))

func _make_notification_row(record: Dictionary) -> Control:
	var button:= Button.new()
	button.custom_minimum_size = Vector2(0.0, 74.0 * _scale)
	PhoneTheme.style_touch_button(button, 18.0 * _scale, PhoneTheme.TEXT, PhoneTheme.SURFACE)
	button.pressed.connect( func() -> void:
		close_flyouts()
		notification_activated.emit(record.get("payload", {}))
	)

	var margin:= MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.offset_left = 0.0
	margin.offset_top = 0.0
	margin.offset_right = 0.0
	margin.offset_bottom = 0.0
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_%s" % side, int(round(14 * _scale)))
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, int(round(8 * _scale)))
	button.add_child(margin)

	var column:= VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 2)
	margin.add_child(column)

	var title:= PhoneTheme.label(str(record.get("title", "")), int(round(24 * _scale)), PhoneTheme.TEXT)
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(title)

	var body_text:= str(record.get("body", "")).strip_edges()
	if not body_text.is_empty():
		var body:= PhoneTheme.label(body_text, int(round(21 * _scale)), PhoneTheme.TEXT_DIM)
		body.clip_text = true
		body.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		column.add_child(body)

	return button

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
