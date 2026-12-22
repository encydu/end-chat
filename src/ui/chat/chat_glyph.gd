class_name ChatGlyph
extends Control




@export var kind: = "fast": set = set_kind
@export var color: = Color("e9edef"): set = set_color
@export var weight: = 0.12: set = set_weight

func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_kind(value: String) -> void :
	kind = value
	queue_redraw()

func set_color(value: Color) -> void :
	color = value
	queue_redraw()

func set_weight(value: float) -> void :
	weight = value
	queue_redraw()

func _draw() -> void :
	var side: = minf(size.x, size.y)
	if side <= 2.0:
		return
	var origin: = (size - Vector2(side, side)) * 0.5
	var stroke: = maxf(side * weight, 1.3)
	match kind:
		"fast":
			_stroke(origin, side, stroke, [Vector2(0.14, 0.24), Vector2(0.46, 0.5), Vector2(0.14, 0.76)])
			_stroke(origin, side, stroke, [Vector2(0.5, 0.24), Vector2(0.82, 0.5), Vector2(0.5, 0.76)])
		"back":
			_stroke(origin, side, stroke, [Vector2(0.62, 0.18), Vector2(0.34, 0.5), Vector2(0.62, 0.82)])
		"rewind":
			_rewind(origin, side, stroke)
		"check":
			_stroke(origin, side, stroke, [Vector2(0.18, 0.52), Vector2(0.4, 0.74), Vector2(0.84, 0.26)])
		"check_double":
			_stroke(origin, side, stroke, [Vector2(0.02, 0.52), Vector2(0.24, 0.74), Vector2(0.6, 0.28)])
			_stroke(origin, side, stroke, [Vector2(0.36, 0.52), Vector2(0.58, 0.74), Vector2(0.94, 0.28)])
		"send":
			_send(origin, side)
		"search":
			draw_arc(origin + Vector2(0.44, 0.44) * side, side * 0.24, 0.0, TAU, 26, color, stroke, true)
			draw_line(origin + Vector2(0.62, 0.62) * side, origin + Vector2(0.85, 0.85) * side, color, stroke, true)
		"lock":
			_lock(origin, side, stroke)
		"download":
			_download(origin, side, stroke)
		"flask":
			_flask(origin, side, stroke)
		"photo":
			_photo(origin, side, stroke)
		"branch":


			_stroke(origin, side, stroke, [Vector2(0.5, 0.86), Vector2(0.5, 0.5)])
			_stroke(origin, side, stroke, [Vector2(0.5, 0.5), Vector2(0.26, 0.2)])
			_stroke(origin, side, stroke, [Vector2(0.5, 0.5), Vector2(0.74, 0.2)])
		"caret":

			_stroke(origin, side, stroke, [Vector2(0.24, 0.4), Vector2(0.5, 0.66), Vector2(0.76, 0.4)])
		_:
			draw_circle(origin + Vector2(side, side) * 0.5, side * 0.34, color)

func _stroke(origin: Vector2, side: float, width: float, points: Array) -> void :
	var line: = PackedVector2Array()
	for point in points:
		line.append(origin + point * side)
	draw_polyline(line, color, width, true)

func _rewind(origin: Vector2, side: float, stroke: float) -> void :


	var center: = origin + Vector2(0.52, 0.46) * side
	var radius: = side * 0.28
	draw_arc(center, radius, PI, TAU + 0.35, 30, color, stroke, true)
	var tip: = center + Vector2( - radius, 0.0)
	draw_colored_polygon(PackedVector2Array([
		tip + Vector2(-0.13, -0.02) * side, 
		tip + Vector2(0.13, -0.02) * side, 
		tip + Vector2(0.0, 0.26) * side, 
	]), color)

func _send(origin: Vector2, side: float) -> void :
	var tail_top: = origin + Vector2(0.14, 0.16) * side
	var tail_bottom: = origin + Vector2(0.14, 0.84) * side
	var point: = origin + Vector2(0.88, 0.5) * side
	var notch: = origin + Vector2(0.3, 0.5) * side
	draw_colored_polygon(PackedVector2Array([tail_top, point, notch]), color)
	draw_colored_polygon(PackedVector2Array([notch, point, tail_bottom]), color)

func _lock(origin: Vector2, side: float, stroke: float) -> void :
	draw_arc(origin + Vector2(0.5, 0.46) * side, side * 0.18, PI, TAU, 18, color, stroke, true)
	var box: = StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(maxi(int(side * 0.08), 1))
	draw_style_box(box, Rect2(origin + Vector2(0.26, 0.44) * side, Vector2(0.48, 0.36) * side))


func _flask(origin: Vector2, side: float, stroke: float) -> void :
	draw_line(origin + Vector2(0.3, 0.14) * side, origin + Vector2(0.7, 0.14) * side, color, stroke, true)
	_stroke(origin, side, stroke, [Vector2(0.38, 0.14), Vector2(0.38, 0.42), Vector2(0.18, 0.8)])
	_stroke(origin, side, stroke, [Vector2(0.62, 0.14), Vector2(0.62, 0.42), Vector2(0.82, 0.8)])
	draw_line(origin + Vector2(0.18, 0.8) * side, origin + Vector2(0.82, 0.8) * side, color, stroke, true)
	draw_colored_polygon(PackedVector2Array([
		origin + Vector2(0.29, 0.6) * side, 
		origin + Vector2(0.71, 0.6) * side, 
		origin + Vector2(0.8, 0.78) * side, 
		origin + Vector2(0.2, 0.78) * side, 
	]), color)

func _photo(origin: Vector2, side: float, stroke: float) -> void :
	draw_rect(Rect2(origin + Vector2(0.16, 0.22) * side, Vector2(0.68, 0.56) * side), color, false, stroke)
	draw_circle(origin + Vector2(0.36, 0.4) * side, side * 0.06, color)
	_stroke(origin, side, stroke, [Vector2(0.2, 0.72), Vector2(0.42, 0.5), Vector2(0.58, 0.62), Vector2(0.68, 0.54), Vector2(0.8, 0.72)])



func _download(origin: Vector2, side: float, stroke: float) -> void :
	draw_line(origin + Vector2(0.5, 0.12) * side, origin + Vector2(0.5, 0.6) * side, color, stroke, true)
	_stroke(origin, side, stroke, [Vector2(0.3, 0.42), Vector2(0.5, 0.62), Vector2(0.7, 0.42)])
	_stroke(origin, side, stroke, [Vector2(0.16, 0.64), Vector2(0.16, 0.86), Vector2(0.84, 0.86), Vector2(0.84, 0.64)])
