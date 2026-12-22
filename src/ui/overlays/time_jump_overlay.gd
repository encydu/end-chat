class_name TimeJumpOverlay
extends CinematicOverlay











const MIN_JUMP_MINUTES: = 60
const TextCatalog = preload("res://src/services/text_catalog.gd")

const DIAL_SIZE: = 224.0
const SWEEP: = 1.8
const HOLD: = 0.75

const DIAL_FACE: = Color(0.085, 0.088, 0.17, 0.97)
const DIAL_HALO: = Color(0.553, 0.447, 1.0, 0.16)
const DIAL_RING: = Color(0.643, 0.557, 1.0, 1.0)
const DIAL_TICK: = Color(1.0, 1.0, 1.0, 0.5)
const HAND_HOUR: = Color(1.0, 1.0, 1.0, 0.95)
const HAND_MINUTE: = Color(0.553, 0.447, 1.0)

var _from_minutes: = 0
var _span_minutes: = 0


var _date_text: = ""



var _progress: float = 0.0:
	set(value):
		_progress = value
		_refresh_readout()
		queue_redraw()

var _dial: Control
var _clock_label: Label
var _caption_label: Label


static func worth_showing(from_time: String, to_time: String) -> bool:
	return span_minutes(from_time, to_time) > MIN_JUMP_MINUTES



static func span_minutes(from_time: String, to_time: String) -> int:
	return posmod(minutes_of(to_time) - minutes_of(from_time), 1440)

func configure(from_time: String, to_time: String, date_text: = "") -> void :
	_from_minutes = minutes_of(from_time)
	_span_minutes = span_minutes(from_time, to_time)
	_date_text = date_text


static func crosses_midnight(from_time: String, to_time: String) -> bool:
	return minutes_of(to_time) <= minutes_of(from_time)

func _build() -> void :
	var center: = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var column: = VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", _mf(18))
	center.add_child(column)

	column.add_child(_make_label(TextCatalog.ui_text("overlay.time_passes", "TIME PASSES"), _mf(18), ACCENT))



	_dial = Control.new()
	_dial.custom_minimum_size = Vector2(_m(DIAL_SIZE), _m(DIAL_SIZE))
	_dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_dial)

	_clock_label = _make_label("", _mf(68), Color.WHITE)
	column.add_child(_clock_label)

	_caption_label = _make_label(_span_text(), _mf(21), Color("b9bcd0"))
	column.add_child(_caption_label)



	if not _date_text.is_empty():
		column.add_child(_make_label(_date_text, _mf(19), ACCENT))

	_refresh_readout()

func _play() -> void :
	var tween: = create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)


	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "_progress", 1.0, SWEEP)
	_dismiss_after(SWEEP + HOLD)

func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label: = Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _refresh_readout() -> void :
	if _clock_label == null:
		return
	_clock_label.text = format_minutes(_from_minutes + int(round(_progress * float(_span_minutes))))

func _span_text() -> String:
	var hours: = _span_minutes / 60
	var minutes: = _span_minutes % 60
	if hours <= 0:
		return TextCatalog.ui_text("overlay.minutes_later", "%d min later") % minutes
	if minutes == 0:
		return TextCatalog.ui_text("overlay.hours_later", "%d h later") % hours
	return TextCatalog.ui_text("overlay.hours_minutes_later", "%d h %02d later") % [hours, minutes]



func _draw() -> void :
	super ()
	if _dial == null:
		return





	var into_local: = get_global_transform().affine_inverse() * _dial.get_global_transform()
	var area: = Rect2(into_local * Vector2.ZERO, _dial.size * into_local.get_scale())
	var center: = area.get_center()
	var radius: = minf(area.size.x, area.size.y) * 0.5 - _m(6.0)
	if radius <= 0.0:
		return



	draw_arc(center, radius + _m(5.0), 0.0, TAU, 64, DIAL_HALO, _m(12.0), true)
	draw_circle(center, radius, DIAL_FACE)
	draw_arc(center, radius, 0.0, TAU, 64, DIAL_RING, _m(3.0), true)



	for index in range(12):
		var angle: = float(index) / 12.0 * TAU - PI * 0.5
		var direction: = Vector2(cos(angle), sin(angle))
		var length: = _m(13.0) if index % 3 == 0 else _m(8.0)
		draw_line(
			center + direction * (radius - length), 
			center + direction * (radius - _m(4.0)), 
			DIAL_TICK, 
			_m(3.0) if index % 3 == 0 else _m(2.0), 
			true
		)



	var swept: = float(_span_minutes) * _progress
	if swept > 0.0:
		draw_arc(
			center, 
			radius - 1.0, 
			- PI * 0.5, 
			- PI * 0.5 + minf(swept / 720.0, 1.0) * TAU, 
			72, 
			Color(HAND_MINUTE, 0.55), 
			_m(4.0), 
			true
		)

	var minutes: = float(_from_minutes) + swept
	_draw_hand(center, minutes / 720.0 * TAU, radius * 0.52, _m(5.0), HAND_HOUR)
	_draw_hand(center, minutes / 60.0 * TAU, radius * 0.78, _m(3.0), HAND_MINUTE)
	draw_circle(center, _m(4.5), HAND_HOUR)

func _draw_hand(center: Vector2, angle: float, length: float, width: float, color: Color) -> void :
	var direction: = Vector2(cos(angle - PI * 0.5), sin(angle - PI * 0.5))


	draw_line(center - direction * length * 0.16, center + direction * length, color, width, true)
