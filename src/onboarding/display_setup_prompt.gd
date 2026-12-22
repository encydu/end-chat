class_name DisplaySetupPrompt
extends Control
















signal confirmed(resolution: Vector2i, fullscreen: bool)

const DisplayPreferencesScript = preload("res://src/infrastructure/display_preferences.gd")

const DESIGN: = Vector2(1500.0, 1000.0)
const FIT_MARGIN: = 0.9

const TITLE_FONT: = 58
const SUBTITLE_FONT: = 28
const OPTION_FONT: = 34
const NOTE_FONT: = 22
const ACTION_FONT: = 32

var _backdrop: ColorRect
var _glow: Panel
var _canvas: Control
var _column: VBoxContainer
var _title: Label
var _subtitle: Label
var _grid: GridContainer
var _fullscreen_button: Button
var _confirm_button: Button
var _note: Label

var _tiles: Dictionary = {}
var _resolution: Vector2i = DisplayPreferencesScript.DEFAULT_RESOLUTION
var _fullscreen: = false
var _answered: = false

func _ready() -> void :
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 4010
	_build()
	_relayout()
	get_viewport().size_changed.connect(_relayout)



func _build() -> void :
	_backdrop = ColorRect.new()
	_backdrop.color = PhoneTheme.BACKDROP_BOTTOM
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_fill(_backdrop)
	add_child(_backdrop)
	add_child(HalloweenBackdrop.new())

	_glow = Panel.new()
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glow_style: = PhoneTheme.flat(Color(PhoneTheme.ACCENT, 0.0), 400.0)
	glow_style.shadow_color = Color(PhoneTheme.ACCENT, 0.15)
	glow_style.shadow_size = 220
	_glow.add_theme_stylebox_override("panel", glow_style)
	add_child(_glow)

	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_canvas)

	_column = VBoxContainer.new()
	_column.alignment = BoxContainer.ALIGNMENT_CENTER
	_column.mouse_filter = Control.MOUSE_FILTER_PASS
	_column.add_theme_constant_override("separation", 20)
	_fill(_column)
	_canvas.add_child(_column)

	_title = PhoneTheme.label("", TITLE_FONT, PhoneTheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_column.add_child(_title)

	_subtitle = PhoneTheme.label("", SUBTITLE_FONT, PhoneTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_subtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_column.add_child(_subtitle)

	_column.add_child(_gap(34.0))



	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	_grid.add_theme_constant_override("h_separation", 20)
	_grid.add_theme_constant_override("v_separation", 20)
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_column.add_child(_grid)

	for entry in DisplayPreferencesScript.RESOLUTIONS:
		var value: Vector2i = entry
		var tile: = _make_tile(value)
		_tiles[value] = tile
		_grid.add_child(tile)

	_column.add_child(_gap(30.0))

	_fullscreen_button = Button.new()
	_fullscreen_button.focus_mode = Control.FOCUS_NONE
	_fullscreen_button.custom_minimum_size = Vector2(560.0, 96.0)
	_fullscreen_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_fullscreen_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_fullscreen_button.add_theme_font_size_override("font_size", OPTION_FONT)
	_fullscreen_button.pressed.connect( func() -> void :
		_fullscreen = not _fullscreen
		_refresh_state()
	)
	_column.add_child(_fullscreen_button)

	_note = PhoneTheme.label("", NOTE_FONT, PhoneTheme.TEXT_FAINT, HORIZONTAL_ALIGNMENT_CENTER)
	_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_column.add_child(_note)

	_column.add_child(_gap(30.0))

	_confirm_button = Button.new()
	_confirm_button.focus_mode = Control.FOCUS_NONE
	_confirm_button.custom_minimum_size = Vector2(460.0, 108.0)
	_confirm_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_confirm_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_confirm_button.add_theme_font_size_override("font_size", ACTION_FONT)
	_confirm_button.add_theme_color_override("font_color", Color.WHITE)
	_confirm_button.add_theme_color_override("font_hover_color", Color.WHITE)
	_confirm_button.add_theme_color_override("font_pressed_color", Color.WHITE)
	_confirm_button.add_theme_stylebox_override("normal", PhoneTheme.flat(PhoneTheme.ACCENT, 30.0))
	_confirm_button.add_theme_stylebox_override("hover", PhoneTheme.flat(PhoneTheme.ACCENT.lightened(0.12), 30.0))
	_confirm_button.add_theme_stylebox_override("pressed", PhoneTheme.flat(PhoneTheme.ACCENT.darkened(0.12), 30.0))
	_confirm_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_confirm_button.pressed.connect(_accept)
	_column.add_child(_confirm_button)

func _make_tile(value: Vector2i) -> Button:
	var tile: = Button.new()
	tile.focus_mode = Control.FOCUS_NONE
	tile.custom_minimum_size = Vector2(330.0, 140.0)
	tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tile.text = "%d x %d" % [value.x, value.y]
	tile.add_theme_font_size_override("font_size", OPTION_FONT)
	tile.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	tile.pressed.connect( func() -> void :
		_resolution = value
		_refresh_state()
	)
	return tile

func _gap(height: float) -> Control:
	var gap: = Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.custom_minimum_size = Vector2(0.0, height)
	return gap

func _fill(control: Control) -> void :
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	control.offset_left = 0.0
	control.offset_top = 0.0
	control.offset_right = 0.0
	control.offset_bottom = 0.0



func refresh_text() -> void :
	_title.text = PhoneTheme.tr_phone("display.title", "Window size")
	_subtitle.text = PhoneTheme.tr_phone("display.subtitle", "Pick the size that fits your screen. You can change it any time in Settings.")
	_confirm_button.text = PhoneTheme.tr_phone("display.confirm", "Continue")
	_refresh_state()

func _refresh_state() -> void :
	for key in _tiles:
		var value: Vector2i = key
		var tile: Button = _tiles[key]
		var selected: bool = value == _resolution and not _fullscreen
		tile.disabled = _fullscreen
		tile.add_theme_color_override("font_color", PhoneTheme.TEXT if selected else PhoneTheme.TEXT_DIM)
		tile.add_theme_stylebox_override("normal", _tile_style(selected, false))
		tile.add_theme_stylebox_override("hover", _tile_style(selected, true))
		tile.add_theme_stylebox_override("pressed", _tile_style(selected, true))
		tile.add_theme_stylebox_override("disabled", _tile_style(false, false))

	if _fullscreen_button != null:
		_fullscreen_button.text = "%s   %s" % [
			PhoneTheme.tr_phone("display.fullscreen", "Fullscreen"), 
			PhoneTheme.tr_phone("display.on", "on") if _fullscreen else PhoneTheme.tr_phone("display.off", "off")]
		_fullscreen_button.add_theme_color_override("font_color", Color.WHITE if _fullscreen else PhoneTheme.TEXT)
		_fullscreen_button.add_theme_stylebox_override("normal", _toggle_style(_fullscreen, false))
		_fullscreen_button.add_theme_stylebox_override("hover", _toggle_style(_fullscreen, true))
		_fullscreen_button.add_theme_stylebox_override("pressed", _toggle_style(_fullscreen, true))

	if _note != null:
		_note.text = PhoneTheme.tr_phone("display.note_fullscreen", "In fullscreen, the window size does not apply.") if _fullscreen else ""

func _tile_style(selected: bool, hovered: bool) -> StyleBoxFlat:
	var background: = Color(PhoneTheme.ACCENT, 0.26) if selected else Color(1.0, 1.0, 1.0, 0.1 if hovered else 0.055)
	var border: = PhoneTheme.ACCENT if (selected or hovered) else PhoneTheme.STROKE_STRONG
	return PhoneTheme.flat(background, 26.0, 3.0 if selected else 2.0, border)

func _toggle_style(active: bool, hovered: bool) -> StyleBoxFlat:
	var background: = PhoneTheme.ACCENT if active else Color(1.0, 1.0, 1.0, 0.1 if hovered else 0.055)
	if active and hovered:
		background = PhoneTheme.ACCENT.lightened(0.12)
	var border: = PhoneTheme.ACCENT if (active or hovered) else PhoneTheme.STROKE_STRONG
	return PhoneTheme.flat(background, 30.0, 2.0, border)



func prompt(resolution: Vector2i, fullscreen: bool) -> void :
	_answered = false
	_resolution = DisplayPreferencesScript.closest_resolution(resolution)
	_fullscreen = fullscreen
	refresh_text()
	_relayout()
	visible = true
	move_to_front()

	_column.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var tween: = PhoneTheme.tween(self)
	tween.tween_property(_column, "modulate:a", 1.0, 0.3)

func _relayout() -> void :
	if _canvas == null:
		return
	var viewport: = get_viewport_rect().size


	_grid.columns = 4 if viewport.x >= viewport.y else 2

	var scale: = minf(viewport.x * FIT_MARGIN / DESIGN.x, viewport.y * FIT_MARGIN / DESIGN.y)
	scale = maxf(scale, 0.1)
	_canvas.size = DESIGN
	_canvas.scale = Vector2(scale, scale)
	_canvas.position = ((viewport - DESIGN * scale) * 0.5).floor()

	var glow_size: = DESIGN * scale * 0.72
	_glow.size = glow_size
	_glow.position = ((viewport - glow_size) * 0.5).floor()

func _accept() -> void :
	if _answered:
		return
	_answered = true
	var tween: = PhoneTheme.tween(self)
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	await tween.finished
	visible = false
	modulate = Color(1.0, 1.0, 1.0, 1.0)
	confirmed.emit(_resolution, _fullscreen)
