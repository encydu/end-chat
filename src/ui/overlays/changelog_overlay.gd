class_name ChangelogOverlay
extends Control









signal closed

const Design = preload("res://src/presentation/design_system.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")

const BACKDROP: = Color(0.03, 0.02, 0.07, 0.86)
const CARD: = Color("161228")
const LINE: = Color("3b2d6b")
const INK: = Color("f4f0f7")
const MUTED: = Color("b7b0d6")
const GLOW: = Color("8e7dff")
const FADE: = 0.22
const PHONE_FACTOR: = 1.9

var _compact: bool = bool(Engine.get_meta("ec_phone_mode", false))
var _card: PanelContainer
var _close: Button
var _closing: = false

func _m(value: float) -> float:
	return value * PHONE_FACTOR if _compact else value

func _mf(value: int) -> int:
	return int(round(_m(float(value))))

static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "?"))

func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 900
	modulate.a = 0.0
	_build()
	resized.connect(_layout)
	_layout()
	create_tween().tween_property(self, "modulate:a", 1.0, FADE)

func _build() -> void :
	var backdrop: = ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.color = BACKDROP
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	_card = PanelContainer.new()
	_card.name = "Card"
	_card.add_theme_stylebox_override("panel", Design.panel(CARD, _m(18.0), LINE))
	add_child(_card)

	var margin: = MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, _mf(24))
	_card.add_child(margin)

	var column: = VBoxContainer.new()
	column.add_theme_constant_override("separation", _mf(10))
	margin.add_child(column)

	column.add_child(_label(TextCatalog.ui_text("changelog.eyebrow", "Update installed"), 13, GLOW))
	var title: = _label(TextCatalog.ui_text("changelog.title", "What's new in version %s") % version(), 24, INK)
	title.name = "Title"
	column.add_child(title)

	var rule: = ColorRect.new()
	rule.color = GLOW
	rule.custom_minimum_size = Vector2(_m(64.0), _m(3.0))
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(rule)

	var scroll: = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var text: = VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", _mf(14))
	scroll.add_child(text)

	var body: = _wrapped(TextCatalog.ui_text("changelog.body", "• Version 1.0: END CHAT starts fresh, with one story — Lucia, NieR and Ruth. Two days, six choices, and what gets said when you cannot see each other."), 15, INK)
	body.name = "Body"

	body.add_theme_constant_override("paragraph_spacing", _mf(8))
	text.add_child(body)
	text.add_child(_label(TextCatalog.ui_text("changelog.team_title", "A word from the END CHAT team"), 17, GLOW))
	text.add_child(_wrapped(TextCatalog.ui_text("changelog.team_body", "Thank you for playing, and thank you for every bug report and every message: they shape each update. Every scene, every animation and every fix in this 1.0 is here for you. — The END CHAT team"), 15, INK))
	text.add_child(_wrapped(TextCatalog.ui_text("changelog.thanks", "Thank you for playing. 💜"), 15, MUTED))

	_close = Button.new()
	_close.name = "Close"
	_close.text = TextCatalog.ui_text("changelog.close", "Close")
	_close.focus_mode = Control.FOCUS_NONE
	_close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_close.custom_minimum_size = Vector2(_m(160.0), _m(44.0))
	_close.size_flags_horizontal = Control.SIZE_SHRINK_END
	_close.add_theme_font_size_override("font_size", _mf(15))
	_close.add_theme_color_override("font_color", Color.WHITE)
	_close.add_theme_color_override("font_hover_color", Color.WHITE)
	_close.add_theme_color_override("font_pressed_color", Color.WHITE)
	_close.add_theme_stylebox_override("normal", Design.panel(GLOW.darkened(0.25), _m(12.0)))
	_close.add_theme_stylebox_override("hover", Design.panel(GLOW, _m(12.0)))
	_close.add_theme_stylebox_override("pressed", Design.panel(GLOW.darkened(0.4), _m(12.0)))
	_close.pressed.connect(dismiss)
	column.add_child(_close)



func _layout() -> void :
	if _card == null: return
	var width: = minf(size.x - _m(32.0), _m(720.0))
	var height: = minf(size.y - _m(32.0), _m(640.0))
	_card.size = Vector2(width, height)
	_card.position = ((size - _card.size) / 2.0).floor()

func dismiss() -> void :
	if _closing: return
	_closing = true
	var tween: = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, FADE)
	tween.tween_callback( func() -> void :
		closed.emit()
		queue_free())

func _label(text: String, size: int, color: Color) -> Label:
	var label: = Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", _mf(size))
	label.add_theme_color_override("font_color", color)
	return label

func _wrapped(text: String, size: int, color: Color) -> Label:
	var label: = _label(text, size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label
