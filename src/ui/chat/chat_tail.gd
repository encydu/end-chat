class_name ChatTail
extends Control



@export var color: = Color("1f2c34"): set = set_color
@export var mirrored: = false: set = set_mirrored
@export var drawn: = true: set = set_drawn

func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_color(value: Color) -> void :
	color = value
	queue_redraw()

func set_mirrored(value: bool) -> void :
	mirrored = value
	queue_redraw()

func set_drawn(value: bool) -> void :
	drawn = value
	queue_redraw()

func _draw() -> void :
	if not drawn or size.x <= 1.0 or size.y <= 1.0:
		return
	var width: = size.x
	var height: = minf(size.y, width * 1.7)
	var shape: = PackedVector2Array([
		Vector2(width, 0.0), 
		Vector2(width * 0.05, 0.0), 
		Vector2(width * 0.34, height * 0.42), 
		Vector2(width * 0.72, height * 0.82), 
		Vector2(width, height), 
	])
	if mirrored:
		for index in range(shape.size()):
			shape[index] = Vector2(width - shape[index].x, shape[index].y)
	draw_colored_polygon(shape, color)
