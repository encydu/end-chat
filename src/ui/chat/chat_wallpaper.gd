class_name ChatWallpaper
extends Control




const CELL: = 104.0

@export var base: = Color("0b141a")
@export var glow: = Color("15323a")
@export var doodle: = Color("8696a0")

var _wash: GradientTexture2D

func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void :
	if size.x <= 2.0 or size.y <= 2.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), base)
	draw_texture_rect(_wash_texture(), Rect2(Vector2.ZERO, size), false)
	var columns: = int(size.x / CELL) + 1
	var rows: = int(size.y / CELL) + 1
	for column in range(columns):
		for row in range(rows):
			_draw_doodle(column, row)

func _wash_texture() -> GradientTexture2D:
	if _wash != null:
		return _wash
	var ramp: = Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	ramp.colors = PackedColorArray([Color(glow, 0.85), Color(glow, 0.3), Color(glow, 0.0)])
	_wash = GradientTexture2D.new()
	_wash.gradient = ramp
	_wash.fill = GradientTexture2D.FILL_RADIAL
	_wash.fill_from = Vector2(0.5, 0.0)
	_wash.fill_to = Vector2(1.15, 1.0)
	_wash.width = 192
	_wash.height = 192
	return _wash

func _draw_doodle(column: int, row: int) -> void :
	var random: = RandomNumberGenerator.new()
	random.seed = column * 73856093 ^ row * 19349663
	var center: = Vector2(float(column) + random.randf_range(0.25, 0.75), float(row) + random.randf_range(0.25, 0.75)) * CELL
	var radius: = CELL * random.randf_range(0.05, 0.09)
	var tint: = doodle
	tint.a = random.randf_range(0.016, 0.034)
	match random.randi_range(0, 3):
		0:
			draw_arc(center, radius, 0.0, TAU, 18, tint, 1.4, true)
		1:
			draw_arc(center, radius, PI * 0.15, PI * 0.85, 12, tint, 1.4, true)
			draw_line(center + Vector2( - radius, 0.0), center + Vector2(radius, 0.0), tint, 1.4, true)
		2:
			draw_circle(center, radius * 0.4, tint)
		_:
			draw_line(center - Vector2(radius, radius) * 0.7, center + Vector2(radius, radius) * 0.7, tint, 1.4, true)
