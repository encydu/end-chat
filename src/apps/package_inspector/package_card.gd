class_name PackageInspectorCard
extends Control

signal flipped_changed(flipped: bool)

const PackageState = preload("res://src/domain/package_shift_state.gd")

var parcel: Dictionary = {}
var flipped:= false
var compact:= false
# Desktop shell: art geometry follows the logical pane scale, text follows the font scale.
var ui_scale:= 1.0
var font_scale:= 1.0
var stamp_text:= ""
var stamp_color:= Color.TRANSPARENT
var _angle:= -0.07
var _scan:= -1.0
var _scan_tween: Tween
var _dragging:= false
var _drag_start:= Vector2.ZERO
var _touch:= false

func _process(_delta: float) -> void:
	if _scan >= 0.0: queue_redraw()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	tooltip_text = PackageState.text("packages.card.flip_hint", "Click to flip · drag to tilt")
	set_meta("package_card", true)

func set_package(value: Dictionary) -> void:
	stop_scan()
	parcel = value.duplicate(true)
	flipped = false
	stamp_text = ""
	_angle = -0.07
	queue_redraw()

func flip_side() -> void:
	flipped = not flipped
	flipped_changed.emit(flipped)
	stop_scan()
	queue_redraw()

func play_scan() -> void:
	stop_scan()
	_scan = 0.0
	_scan_tween = create_tween()
	_scan_tween.tween_property(self, "_scan", 1.0, 0.45)
	_scan_tween.tween_callback(func(): _scan = -1.0)
	_scan_tween.tween_callback(queue_redraw)

func stop_scan() -> void:
	if _scan_tween != null and _scan_tween.is_valid(): _scan_tween.kill()
	_scan = -1.0

func stamp(value: String, tint: Color) -> void:
	stop_scan()
	stamp_text = value
	stamp_color = tint
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER]:
			flip_side()
			accept_event()
		return
	if event is InputEventScreenTouch:
		_touch = true
		if event.pressed:
			_dragging = true
			_drag_start = event.position
		else:
			if event.position.distance_to(_drag_start) < 15.0: flip_side()
			_dragging = false
			_touch = false
		accept_event()
	if event is InputEventScreenDrag and _dragging:
		_angle = clampf(_angle + event.relative.x * 0.0015, -0.22, 0.22)
		queue_redraw()
		accept_event()
	if _touch: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging = true
			_drag_start = event.position
			grab_focus()
		else:
			if event.position.distance_to(_drag_start) < 7.0: flip_side()
			_dragging = false
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_angle = clampf(_angle + event.relative.x * 0.0015, -0.22, 0.22)
		queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED: queue_redraw()

func _art_scale() -> float:
	return 1.0 if compact else maxf(ui_scale, 0.01)

func _text_scale() -> float:
	return 1.4 if compact else maxf(font_scale, 0.01)

func _draw() -> void:
	if parcel.is_empty(): return
	var art:= _art_scale()
	var width:= size.x
	var height:= size.y
	var box_width:= minf(width * 0.69, 500.0 * art)
	var box_height:= minf(height * 0.61, 315.0 * art)
	var mid:= Vector2(width * 0.51, height * 0.48)
	var depth:= Vector2(36.0 * art, -34.0 * art)
	var left_rect:= Rect2(mid + Vector2(-box_width / 2, -box_height / 2), Vector2(box_width, box_height))
	var shade:= Color("080710")
	shade.a = 0.3
	draw_style_box(_box(shade, Color.TRANSPARENT, int(round(18 * art))), Rect2(width * 0.08, 18 * art, width * 0.84, height - 26 * art))
	# Papan meja, matras pengukuran, dan bayangan kardus.
	var desk_width:= maxf(1.0, 1.0 * art)
	draw_line(Vector2(width * 0.09, height - 23 * art), Vector2(width * 0.91, height - 23 * art), Color("4c3a4b"), desk_width, true)
	for mark in range(11):
		var x:= lerpf(width * 0.14, width * 0.86, float(mark) / 10.0)
		draw_line(Vector2(x, height - 23 * art), Vector2(x, height - 18 * art - (mark % 2) * 3 * art), Color("65516a"), desk_width, true)
	_draw_shadow_ellipse(mid + Vector2(20 * art, box_height * 0.52), Vector2(box_width * 0.53, 22 * art), Color(0.02, 0.01, 0.035, 0.55))
	# Dua sisi kardus bergaya isometrik supaya ada benda yang diperiksa, bukan form kosong.
	draw_set_transform(mid, _angle)
	if flipped:
		_draw_back(Vector2.ZERO, box_width, box_height)
	else:
		_draw_front(Rect2(left_rect.position - mid, left_rect.size), depth)
	if stamp_text != "":
		_draw_stamp(Vector2(box_width * 0.15, box_height * 0.22))
	draw_set_transform(Vector2.ZERO)
	if _scan >= 0.0:
		var area:= Rect2(width * 0.13, height * 0.13, width * 0.74, height * 0.68)
		var line_y:= area.position.y + area.size.y * _scan
		var scan_color:= Color("75ead0")
		draw_rect(Rect2(area.position, Vector2(area.size.x, line_y - area.position.y)), Color(scan_color, 0.07))
		draw_line(Vector2(area.position.x, line_y), Vector2(area.end.x, line_y), scan_color, 2.0 * art, true)
		draw_rect(Rect2(area.position, Vector2(3 * art, area.size.y)), Color(scan_color, 0.45))

func _draw_shadow_ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points:= PackedVector2Array()
	for i in range(48):
		var theta:= TAU * float(i) / 48.0
		points.append(center + Vector2(cos(theta), sin(theta)) * radius)
	draw_colored_polygon(points, color)

func _draw_front(rect: Rect2, depth: Vector2) -> void:
	var art:= _art_scale()
	var top:= rect.position
	var right:= rect.position + Vector2(rect.size.x, 0)
	var bottom_right:= rect.position + rect.size
	draw_colored_polygon(PackedVector2Array([top + depth, right + depth, right, top]), Color("e3b077"))
	draw_colored_polygon(PackedVector2Array([right + depth, bottom_right + depth, bottom_right, right]), Color("a97649"))
	draw_rect(rect, Color("c79359"))
	_draw_tape(rect, depth, false)
	var label_rect:= Rect2(rect.position + Vector2(rect.size.x * 0.09, rect.size.y * 0.16), Vector2(rect.size.x * 0.59, rect.size.y * 0.60))
	draw_style_box(_box(Color("fff8e8"), Color("d4c5aa"), int(round(4 * art))), label_rect)
	var inset:= 13.0 * art
	var text_width:= -1.0 if compact else label_rect.size.x - inset * 2.0
	_label(PackageState.text("packages.card.to", "TO"), label_rect.position + Vector2(inset, 24 * art), 11, Color("816957"), text_width)
	_label(str(parcel.get("printed_recipient", "")), label_rect.position + Vector2(inset, 55 * art), 21, Color("292135"), text_width)
	_label(PackageState.text("packages.card.room", "ROOM") + " / UNIT", label_rect.position + Vector2(inset, 84 * art), 10, Color("856d58"), text_width)
	_label(str(parcel.get("printed_room", "—")), label_rect.position + Vector2(inset, 121 * art), 35, Color("4b3554"), text_width)
	_barcode(label_rect.position + Vector2(label_rect.size.x * 0.38, label_rect.size.y - 48 * art), label_rect.size.x * 0.53)
	_draw_condition(rect)

func _draw_back(mid: Vector2, width: float, height: float) -> void:
	var art:= _art_scale()
	var rect:= Rect2(mid - Vector2(width * 0.48, height * 0.42), Vector2(width * 0.88, height * 0.92))
	draw_style_box(_box(Color("d0a16b"), Color("f0c694"), int(round(10 * art))), rect)
	_draw_tape(rect, Vector2.ZERO, true)
	var inset:= 24.0 * art
	var block:= Rect2(rect.position + Vector2(inset, inset), rect.size - Vector2(inset * 2.0, inset * 2.0))
	_label(PackageState.text("packages.card.from", "SENDER"), block.position, 11, Color("61462f"))
	_label(str(parcel.get("sender", "")), block.position + Vector2(0, 32 * art), 18, Color("33243d"), -1.0 if compact else block.size.x)
	_label(str(parcel.get("tracking_code", "")), block.position + Vector2(0, 80 * art), 18, Color("f9e5c5"), block.size.x * 0.75)
	_barcode(block.position + Vector2(0, 96 * art), minf(block.size.x * 0.70, 220.0 * art))
	var contents:= PackageState.text(str(parcel.get("contents_key", "")), "Contents")
	var baseline:= block.position.y + block.size.y - 16 * art
	_label(contents, Vector2(block.position.x, baseline), 14, Color("584034"), minf(190.0 * art, block.size.x - 116.0 * art))
	_label("%.2f kg" % float(parcel.get("declared_weight", 0.0)), Vector2(block.end.x - 95.0 * art, baseline), 14, Color("614b3e"), 95.0 * art)

func _draw_tape(rect: Rect2, depth: Vector2, back: bool) -> void:
	var art:= _art_scale()
	var tint:= Color("eddbb5") if String(parcel.get("tape_color", "")) != "violet" else Color("79648f")
	tint.a = 0.90
	draw_colored_polygon(PackedVector2Array([rect.position + Vector2(rect.size.x * 0.45, 0) + depth,
		rect.position + Vector2(rect.size.x * 0.59, 0) + depth,
		rect.position + Vector2(rect.size.x * 0.59, 0),
		rect.position + Vector2(rect.size.x * 0.45, 0)]), tint)
	draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.45, 0), Vector2(rect.size.x * 0.14, rect.size.y)), tint)
	if str(parcel.get("condition", "")) == "secondary_tape":
		draw_line(rect.position + Vector2(20 * art, rect.size.y * 0.2), rect.position + Vector2(rect.size.x - 18 * art, rect.size.y * 0.82), Color("8c578c"), 17.0 * art, true)

func _draw_condition(rect: Rect2) -> void:
	var art:= _art_scale()
	var kind:= str(parcel.get("condition", ""))
	if kind in ["corner_scuffed", "water_stain"]:
		var stain:= Color("775038")
		stain.a = 0.46 if kind == "water_stain" else 0.64
		draw_colored_polygon(PackedVector2Array([rect.position + Vector2(0, rect.size.y * 0.75),
			rect.position + Vector2(0, rect.size.y), rect.position + Vector2(rect.size.x * 0.5, rect.size.y),
			rect.position + Vector2(rect.size.x * 0.13, rect.size.y * 0.83)]), stain)
	if kind in ["fragile_label", "handwritten_fragile"]:
		var frag:= Rect2(rect.end - Vector2(125 * art, 58 * art), Vector2(109 * art, 39 * art))
		draw_style_box(_box(Color("f6d5d2"), Color("b94d5f"), int(round(4 * art))), frag)
		_label("FRAGILE", frag.position + Vector2(10 * art, 26 * art), 17, Color("9b3444"), -1.0 if compact else frag.size.x - 20 * art)
	if kind == "double_label":
		var old:= Rect2(rect.position + Vector2(rect.size.x * 0.53, rect.size.y * 0.74), Vector2(rect.size.x * 0.30, rect.size.y * 0.15))
		draw_rect(old, Color("eadcc8"))
		draw_line(old.position, old.position + Vector2(old.size.x * 0.55, 0), Color("786681"), 3.0 * art, true)

func _barcode(position: Vector2, width: float) -> void:
	var art:= _art_scale()
	var source:= str(parcel.get("tracking_code", ""))
	var x:= position.x
	for i in range(source.length() * 2):
		var step:= (2.0 if i % 2 == 0 else 1.0) * art
		draw_rect(Rect2(x, position.y, step, 22 * art), Color("342a3a"))
		x += step + 2 * art
	_label(source, position + Vector2(0, 34 * art), 10, Color("654936"))

func _label(value: String, position: Vector2, font_size: int, color: Color, max_text_width: float = -1.0) -> void:
	var font:= get_theme_default_font()
	var art:= _art_scale()
	var text_scale:= _text_scale()
	var fitted:= int(round(float(font_size) * text_scale))
	var max_width:= maxf(70.0 * art, size.x * 0.47) if max_text_width < 0.0 else max_text_width
	var min_fitted:= 11 if compact else int(round(11.0 * text_scale))
	while fitted >= min_fitted and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted).x > max_width:
		fitted -= 1
	draw_string(font, position, value, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted, color)

func _draw_stamp(center: Vector2) -> void:
	var stamp_scale:= 1.0 if compact else maxf(font_scale, 0.01)
	var font_size:= 23 if compact else int(round(19.0 * stamp_scale))
	var width:= maxf(140.0, float(stamp_text.length()) * 12.0) * stamp_scale
	var half:= 28.0 * stamp_scale
	var height:= 56.0 * stamp_scale
	draw_set_transform(center, -0.10)
	var rect:= Rect2(Vector2(-width / 2.0, -half), Vector2(width, height))
	draw_style_box(_box(Color(stamp_color, 0.17), stamp_color, int(round(9 * stamp_scale))), rect)
	var text_pos:= Vector2(-width / 2 + 14 * stamp_scale, 8 * stamp_scale)
	draw_string(get_theme_default_font(), text_pos, stamp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, stamp_color)
	draw_set_transform(Vector2.ZERO)

func _box(background: Color, border: Color, radius: int) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1 if border.a > 0.0 else 0)
	style.set_corner_radius_all(radius)
	return style
