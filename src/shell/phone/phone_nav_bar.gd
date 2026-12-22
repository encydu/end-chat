class_name PhoneNavBar
extends Control












signal back_pressed
signal home_pressed
signal recents_pressed

const BUTTON_SIZE: = Vector2(196.0, 96.0)

var _canvas: Control
var _bar: Panel
var _back_button: Button
var _home_button: Button
var _recents_button: Button
var _buttons: Array[Button] = []
var _locked: = false

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_build()

func _build() -> void :
	_canvas = Control.new()
	_canvas.name = "Canvas"
	_canvas.mouse_filter = Control.MOUSE_FILTER_PASS
	_canvas.size = Vector2(PhoneTheme.DESIGN_WIDTH, PhoneTheme.NAV_BAR_HEIGHT)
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

	var rule: = ColorRect.new()
	rule.color = PhoneTheme.STROKE
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.set_anchors_preset(Control.PRESET_TOP_WIDE)
	rule.offset_left = 0.0
	rule.offset_top = 0.0
	rule.offset_right = 0.0
	rule.offset_bottom = 1.0
	_bar.add_child(rule)

	var row: = HBoxContainer.new()
	row.name = "Row"
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 40)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 0.0
	row.offset_top = 0.0
	row.offset_right = 0.0
	row.offset_bottom = 0.0
	_canvas.add_child(row)

	_back_button = _make_button("back", PhoneTheme.tr_phone("back", "Back"))
	_back_button.pressed.connect( func() -> void : back_pressed.emit())
	row.add_child(_back_button)

	_home_button = _make_button("home", PhoneTheme.tr_phone("home", "Home"))
	_home_button.pressed.connect( func() -> void : home_pressed.emit())
	row.add_child(_home_button)

	_recents_button = _make_button("recents", PhoneTheme.tr_phone("recents", "Recents"))
	_recents_button.pressed.connect( func() -> void : recents_pressed.emit())
	row.add_child(_recents_button)

func _make_button(glyph_kind: String, tooltip: String) -> Button:
	var button: = Button.new()
	button.name = glyph_kind.capitalize()
	button.tooltip_text = tooltip
	button.custom_minimum_size = BUTTON_SIZE
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	PhoneTheme.style_touch_button(button, 40.0)
	_buttons.append(button)

	var glyph: = PhoneGlyph.new()
	glyph.kind = glyph_kind
	glyph.color = PhoneTheme.TEXT
	glyph.thickness = 0.08
	glyph.set_anchors_preset(Control.PRESET_CENTER)
	glyph.offset_left = - PhoneTheme.NAV_GLYPH_SIZE * 0.5
	glyph.offset_top = - PhoneTheme.NAV_GLYPH_SIZE * 0.5
	glyph.offset_right = PhoneTheme.NAV_GLYPH_SIZE * 0.5
	glyph.offset_bottom = PhoneTheme.NAV_GLYPH_SIZE * 0.5
	glyph.pivot_offset = Vector2(PhoneTheme.NAV_GLYPH_SIZE, PhoneTheme.NAV_GLYPH_SIZE) * 0.5
	button.add_child(glyph)




	button.button_down.connect( func() -> void :
		var tween: = PhoneTheme.tween(glyph)
		tween.tween_property(glyph, "scale", Vector2(0.78, 0.78), 0.09)
	)
	button.button_up.connect( func() -> void :
		var tween: = glyph.create_tween()
		tween.set_trans(Tween.TRANS_BACK)
		tween.set_ease(Tween.EASE_OUT)
		tween.tween_property(glyph, "scale", Vector2.ONE, 0.24)
	)

	return button

func layout(rect: Rect2, scale: float) -> void :
	position = rect.position
	size = rect.size
	if _canvas != null:
		_canvas.scale = Vector2(scale, scale)
		_canvas.size = Vector2(PhoneTheme.DESIGN_WIDTH, PhoneTheme.NAV_BAR_HEIGHT)

func set_locked(locked: bool) -> void :
	if _locked == locked:
		return

	_locked = locked
	for button in _buttons:
		button.disabled = locked
	modulate = Color(1.0, 1.0, 1.0, 0.35 if locked else 1.0)

func is_locked() -> bool:
	return _locked
