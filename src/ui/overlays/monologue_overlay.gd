class_name MonologueOverlay
extends Control






















signal acknowledged

const TextCatalog = preload("res://src/services/text_catalog.gd")

const BAND_RATIO: = 0.34
const BAND_MIN_HEIGHT: = 210.0


const BAND_MAX_RATIO: = 0.62
const PAD_TOP: = 34
const PAD_BOTTOM: = 30


const HAZE_HEIGHT: = 130.0
const COLUMN_MAX: = 980.0

const INK: = Color("f2eefc")
const MUTED: = Color("968cb4")
const ACCENT: = Color("b79bff")




const OUTLINE: = Color(0.05, 0.03, 0.09, 0.92)
const DEEP: = Color(0.043, 0.031, 0.078)

const FADE: = 0.26
const TYPE_SPEED: = 54.0




const PHONE_FACTOR: = 1.9

var _compact: bool = bool(Engine.get_meta("ec_phone_mode", false))


func _m(value: float) -> float:
	return value * PHONE_FACTOR if _compact else value

func _mf(value: int) -> int:
	return int(round(_m(float(value))))

var _text: = ""


var _speaker: = ""
var _title: Label
var _band: Control
var _column: VBoxContainer
var _body: RichTextLabel
var _hint: Label
var _hint_dot: Control
var _typing: = false
var _typed: = 0.0
var _closing: = false
var _pulse: = 0.0

func configure(text: String, speaker: String = "") -> void :
	_text = text
	_speaker = speaker

func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 880
	modulate.a = 0.0
	_build()
	create_tween().tween_property(self, "modulate:a", 1.0, FADE)
	set_process(true)

func _build() -> void :



	_band = Control.new()
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_band.offset_top = - _band_height()
	add_child(_band)

	var margin: = MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_top", _mf(PAD_TOP))
	margin.add_theme_constant_override("margin_bottom", _mf(PAD_BOTTOM))
	_band.add_child(margin)



	var centre: = CenterContainer.new()
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(centre)

	var column: = VBoxContainer.new()
	_column = column
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE


	column.custom_minimum_size.x = 936.0 if _compact else COLUMN_MAX
	column.add_theme_constant_override("separation", _mf(14))
	centre.add_child(column)

	var heading: = HBoxContainer.new()
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.add_theme_constant_override("separation", _mf(10))
	column.add_child(heading)


	var rule: = Control.new()
	rule.custom_minimum_size = Vector2(_m(22.0), maxf(_m(2.0), 2.0))
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.draw.connect( func() -> void :
		rule.draw_rect(Rect2(Vector2.ZERO, rule.size), ACCENT)
	)
	heading.add_child(rule)

	_title = Label.new()
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_theme_font_size_override("font_size", _mf(13))
	_title.add_theme_color_override("font_outline_color", OUTLINE)
	_title.add_theme_constant_override("outline_size", _mf(5))
	heading.add_child(_title)
	_apply_speaker()

	_body = RichTextLabel.new()
	_body.bbcode_enabled = false
	_body.fit_content = true
	_body.scroll_active = false
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_font_size_override("normal_font_size", _mf(27))
	_body.add_theme_color_override("default_color", INK)
	_body.add_theme_color_override("font_outline_color", OUTLINE)
	_body.add_theme_constant_override("outline_size", _mf(9))

	_body.add_theme_constant_override("line_separation", _mf(9))
	_body.text = _text
	column.add_child(_body)

	var footer: = HBoxContainer.new()
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_theme_constant_override("separation", _mf(9))
	column.add_child(footer)

	var spring: = Control.new()
	spring.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(spring)

	_hint = Label.new()
	_hint.text = TextCatalog.ui_text("monologue.hint", "Click to continue")
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_theme_font_size_override("font_size", _mf(14))
	_hint.add_theme_color_override("font_color", MUTED)
	_hint.add_theme_color_override("font_outline_color", OUTLINE)
	_hint.add_theme_constant_override("outline_size", _mf(5))
	footer.add_child(_hint)


	_hint_dot = Control.new()
	_hint_dot.custom_minimum_size = Vector2(_m(13.0), _m(13.0))
	_hint_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hint_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_dot.draw.connect(_draw_chevron)
	footer.add_child(_hint_dot)


	_body.visible_characters = 0
	_typed = 0.0
	_typing = true

	call_deferred("_resize_band")








func _band_height() -> float:
	var floor_height: = maxf(size.y * BAND_RATIO, _m(BAND_MIN_HEIGHT))
	if _column == null or not is_instance_valid(_column):
		return floor_height
	var needed: = _column.get_combined_minimum_size().y + _m(float(PAD_TOP + PAD_BOTTOM))
	return minf(maxf(floor_height, needed), size.y * BAND_MAX_RATIO)




func _resize_band() -> void :
	if _band == null or not is_instance_valid(_band): return
	_band.offset_top = - _band_height()
	queue_redraw()

func _notification(what: int) -> void :
	if what == NOTIFICATION_RESIZED and _band != null:
		_resize_band()



func _draw() -> void :
	draw_rect(Rect2(Vector2.ZERO, size), Color(DEEP, 0.34))

	var band_top: = size.y - _band_height()
	var haze_top: = maxf(band_top - _m(HAZE_HEIGHT), 0.0)
	var steps: = 26
	var span: = size.y - haze_top
	for index in range(steps):
		var t: = float(index) / float(steps - 1)
		var y: = haze_top + span * t


		var alpha: = pow(t, 1.7) * 0.93
		draw_rect(Rect2(Vector2(0.0, y), Vector2(size.x, span / float(steps) + 1.0)), Color(DEEP, alpha))



	var line_y: = size.y - _band_height()
	draw_rect(Rect2(Vector2(0.0, line_y), Vector2(size.x, 1.0)), Color(ACCENT, 0.28))

func _draw_chevron() -> void :
	if _hint_dot == null: return
	var box: = _hint_dot.size
	var glow: = 0.45 + 0.55 * (0.5 + 0.5 * sin(_pulse * 3.4))
	var mid: = box * 0.5
	var reach: = box.x * 0.32

	var stroke: = maxf(_m(2.0), 2.0)
	_hint_dot.draw_line(mid + Vector2( - reach, - reach * 0.5), mid + Vector2(0.0, reach * 0.6), Color(ACCENT, glow), stroke, true)
	_hint_dot.draw_line(mid + Vector2(reach, - reach * 0.5), mid + Vector2(0.0, reach * 0.6), Color(ACCENT, glow), stroke, true)

func _process(delta: float) -> void :
	_pulse += delta
	if _hint_dot != null: _hint_dot.queue_redraw()
	if not _typing: return
	_typed += delta * TYPE_SPEED
	_body.visible_characters = int(_typed)
	if _typed >= float(_body.get_total_character_count()):
		_typing = false
		_body.visible_characters = -1

func _gui_input(event: InputEvent) -> void :
	if not (event is InputEventMouseButton and (event as InputEventMouseButton).pressed): return
	if _closing: return
	accept_event()


	if _typing:
		_typing = false
		_body.visible_characters = -1
		return
	acknowledged.emit()






func show_text(text: String, speaker: String = "") -> void :
	if _closing or _body == null or not is_instance_valid(_body): return
	_speaker = speaker
	_apply_speaker()
	_text = text
	_body.text = text
	_body.visible_characters = 0
	_typed = 0.0
	_typing = true
	set_process(true)
	call_deferred("_resize_band")




func _apply_speaker() -> void :
	if _title == null or not is_instance_valid(_title): return
	if _speaker.is_empty():
		_title.text = TextCatalog.ui_text("monologue.title", "THOUGHT")
		_title.add_theme_color_override("font_color", ACCENT)
	else:
		_title.text = _speaker.to_upper()
		_title.add_theme_color_override("font_color", INK)

func close() -> void :
	if _closing: return
	_closing = true
	set_process(false)
	var tween: = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, FADE)
	tween.tween_callback(queue_free)
