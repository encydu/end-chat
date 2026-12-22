class_name Chevron
extends Control





@export var kind: = "back": set = _set_kind
@export var color: = Color("171421"): set = _set_color
@export var thickness: = 0.1: set = _set_thickness

func _ready() -> void : mouse_filter = Control.MOUSE_FILTER_IGNORE
func _set_kind(value: String) -> void : kind = value;queue_redraw()
func _set_color(value: Color) -> void : color = value;queue_redraw()
func _set_thickness(value: float) -> void : thickness = value;queue_redraw()

func _draw() -> void :
	var side: = minf(size.x, size.y)
	if side <= 1.0: return
	var origin: = (size - Vector2(side, side)) * 0.5
	var width: = maxf(side * thickness, 1.0)
	var points: = PackedVector2Array([origin + Vector2(side * 0.64, side * 0.2), origin + Vector2(side * 0.32, side * 0.5), origin + Vector2(side * 0.64, side * 0.8)])
	if kind == "forward":
		points = PackedVector2Array([origin + Vector2(side * 0.36, side * 0.2), origin + Vector2(side * 0.68, side * 0.5), origin + Vector2(side * 0.36, side * 0.8)])
	draw_polyline(points, color, width, true)
