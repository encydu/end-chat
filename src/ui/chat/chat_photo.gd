class_name ChatPhoto
extends Control








@export var texture: Texture2D = null: set = set_texture
@export var radius: = 14.0: set = set_radius
@export var placeholder: = Color("2a3942"): set = set_placeholder




var reveal: = 1.0
var _reveal_time: = 0.0
var _reveal_delay: = 0.0
var _reveal_elapsed: = 0.0

func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)



func play_reveal(duration: float, delay: = 0.0) -> void :
	if texture == null or duration <= 0.0: return
	reveal = 0.0
	_reveal_time = duration
	_reveal_delay = delay
	_reveal_elapsed = 0.0
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void :
	_reveal_elapsed += delta
	var t: = clampf((_reveal_elapsed - _reveal_delay) / _reveal_time, 0.0, 1.0)
	reveal = 1.0 - (1.0 - t) * (1.0 - t)
	queue_redraw()
	if t >= 1.0:
		reveal = 1.0
		set_process(false)

func set_texture(value: Texture2D) -> void :
	texture = value
	queue_redraw()

func set_radius(value: float) -> void :
	radius = value
	queue_redraw()

func set_placeholder(value: Color) -> void :
	placeholder = value
	queue_redraw()








func fit_box(max_width: float, max_height: float) -> Vector2:
	var source: = texture.get_size() if texture != null else Vector2.ZERO
	if source.x <= 0.0 or source.y <= 0.0:

		return Vector2(max_width, minf(max_width * 0.62, max_height))
	var ratio: = minf(max_width / source.x, max_height / source.y)
	return (source * ratio).round()

func _draw() -> void :
	if size.x <= 2.0 or size.y <= 2.0:
		return
	var shape: = _rounded_rect(minf(radius, minf(size.x, size.y) * 0.5))
	if texture == null:
		draw_colored_polygon(shape, placeholder)
		return
	if reveal < 1.0:
		draw_colored_polygon(shape, placeholder)
		if reveal <= 0.0: return
	draw_colored_polygon(shape, Color(1, 1, 1, reveal), _contain_uvs(shape), texture)

func _rounded_rect(corner: float) -> PackedVector2Array:
	var points: = PackedVector2Array()
	var centers: = [
		Vector2(size.x - corner, size.y - corner), 
		Vector2(corner, size.y - corner), 
		Vector2(corner, corner), 
		Vector2(size.x - corner, corner), 
	]
	for index in range(4):
		var start: = PI * 0.5 * float(index)
		for step in range(7):
			var angle: = start + PI * 0.5 * float(step) / 6.0
			points.append(centers[index] + Vector2(cos(angle), sin(angle)) * corner)
	return points





func _contain_uvs(points: PackedVector2Array) -> PackedVector2Array:
	var source: = texture.get_size()
	var factor: = minf(size.x / source.x, size.y / source.y)
	var painted: = source * factor
	var offset: = (painted - size) * 0.5
	var uvs: = PackedVector2Array()
	for point in points:
		uvs.append((point + offset) / painted)
	return uvs
