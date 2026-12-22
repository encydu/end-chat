class_name InputOverlay
extends Control














signal submitted(text: String)

const TextCatalog = preload("res://src/services/text_catalog.gd")

const INK: = Color("f2eefc")
const MUTED: = Color("968cb4")
const ACCENT: = Color("b79bff")
const DEEP: = Color(0.043, 0.031, 0.078)
const FADE: = 0.26
const COLUMN_MAX: = 980.0
const BAND_HEIGHT: = 236.0

var _prompt: = ""
var _placeholder: = ""
var _limit: = 60
var _speaker: = ""
var _field: LineEdit
var _closing: = false

func configure(prompt: String, placeholder: String, limit: int, speaker: String = "") -> void :
	_prompt = prompt
	_placeholder = placeholder
	_limit = maxi(limit, 1)
	_speaker = speaker




const BAND_Z: = 880

func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = BAND_Z
	_build()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, FADE)
	if _field != null:
		_field.call_deferred("grab_focus")

func _build() -> void :
	var band: = PanelContainer.new()
	var style: = StyleBoxFlat.new()
	style.bg_color = Color(DEEP, 0.94)
	style.content_margin_left = 28.0
	style.content_margin_right = 28.0
	style.content_margin_top = 26.0
	style.content_margin_bottom = 26.0
	band.add_theme_stylebox_override("panel", style)
	band.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	band.anchor_top = 1.0
	band.offset_top = - BAND_HEIGHT
	band.offset_bottom = 0.0
	add_child(band)

	var column: = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.custom_minimum_size.x = COLUMN_MAX
	column.add_theme_constant_override("separation", 12)
	band.add_child(column)

	if not _speaker.is_empty():
		var who: = Label.new()
		who.text = _speaker.to_upper()
		who.add_theme_font_size_override("font_size", 15)
		who.add_theme_color_override("font_color", ACCENT)
		column.add_child(who)

	var prompt: = Label.new()
	prompt.text = _prompt
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.add_theme_font_size_override("font_size", 24)
	prompt.add_theme_color_override("font_color", INK)
	column.add_child(prompt)

	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)

	_field = LineEdit.new()
	_field.placeholder_text = _placeholder
	_field.max_length = _limit
	_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_field.custom_minimum_size.y = 52.0
	_field.add_theme_font_size_override("font_size", 22)
	_field.add_theme_color_override("font_color", INK)
	_field.add_theme_color_override("font_placeholder_color", MUTED)
	var box: = StyleBoxFlat.new()
	box.bg_color = Color(1.0, 1.0, 1.0, 0.08)
	box.set_corner_radius_all(10)
	box.content_margin_left = 14.0
	box.content_margin_right = 14.0
	_field.add_theme_stylebox_override("normal", box)
	var focus: StyleBoxFlat = box.duplicate()
	focus.bg_color = Color(ACCENT, 0.18)
	focus.border_color = ACCENT
	focus.set_border_width_all(1)
	_field.add_theme_stylebox_override("focus", focus)
	_field.text_submitted.connect( func(_typed: String) -> void : _submit())
	row.add_child(_field)

	var send: = Button.new()
	send.text = TextCatalog.ui_text("messages.send_input", "Send")
	send.focus_mode = Control.FOCUS_NONE
	send.custom_minimum_size = Vector2(150.0, 52.0)
	send.add_theme_font_size_override("font_size", 20)
	send.add_theme_color_override("font_color", INK)
	var pill: = StyleBoxFlat.new()
	pill.bg_color = Color(ACCENT, 0.35)
	pill.set_corner_radius_all(10)
	send.add_theme_stylebox_override("normal", pill)
	var hover: StyleBoxFlat = pill.duplicate()
	hover.bg_color = Color(ACCENT, 0.5)
	send.add_theme_stylebox_override("hover", hover)
	send.add_theme_stylebox_override("pressed", hover)
	send.pressed.connect(_submit)
	row.add_child(send)



func _submit() -> void :
	if _closing: return
	_closing = true
	var text: = _field.text.strip_edges() if _field != null else ""
	submitted.emit(text)
	var tween: = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, FADE)
	tween.tween_callback(queue_free)
