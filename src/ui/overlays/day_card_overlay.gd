class_name DayCardOverlay
extends CinematicOverlay







const HOLD: = 1.9
const RISE: = 0.55
const RULE_WIDTH: = 260.0

var _title: = ""
var _subtitle: = ""

var _title_label: Label
var _subtitle_label: Label
var _rule: ColorRect

func configure(title: String, subtitle: String = "") -> void :
	_title = title
	_subtitle = subtitle

func _build() -> void :
	var center: = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var column: = VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", _mf(22))
	center.add_child(column)

	_title_label = Label.new()
	_title_label.text = _title.to_upper()
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", _mf(76))
	_title_label.add_theme_color_override("font_color", Color.WHITE)
	column.add_child(_title_label)



	var rule_row: = CenterContainer.new()
	rule_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(rule_row)
	var rule_width: = _m(RULE_WIDTH)
	var rule_height: = maxf(_m(3.0), 3.0)
	_rule = ColorRect.new()
	_rule.color = ACCENT
	_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rule.custom_minimum_size = Vector2(rule_width, rule_height)
	_rule.pivot_offset = Vector2(rule_width * 0.5, rule_height * 0.5)
	_rule.scale = Vector2(0.0, 1.0)
	rule_row.add_child(_rule)

	if not _subtitle.strip_edges().is_empty():
		_subtitle_label = Label.new()
		_subtitle_label.text = _subtitle
		_subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_subtitle_label.add_theme_font_size_override("font_size", _mf(24))
		_subtitle_label.add_theme_color_override("font_color", Color("b9bcd0"))
		column.add_child(_subtitle_label)

func _play() -> void :



	var rise: = RISE
	var tween: = create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)

	if _title_label != null:
		_title_label.modulate.a = 0.0
		tween.tween_property(_title_label, "modulate:a", 1.0, rise)
	if _rule != null:
		tween.tween_property(_rule, "scale:x", 1.0, rise).set_delay(rise * 0.35)
	if _subtitle_label != null:
		_subtitle_label.modulate.a = 0.0
		tween.tween_property(_subtitle_label, "modulate:a", 1.0, rise).set_delay(rise * 0.6)

	_dismiss_after(rise + HOLD)
