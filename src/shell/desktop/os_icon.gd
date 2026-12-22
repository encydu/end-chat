class_name OsIcon
extends Control








const GRID: = 16.0

var kind: String = "":
	set(value):
		kind = value
		queue_redraw()

var color: Color = OsTheme.TEXT:
	set(value):
		color = value
		queue_redraw()

var thickness: float = 1.25:
	set(value):
		thickness = value
		queue_redraw()

static func create(icon_kind: String, box: float = 16.0, icon_color: Color = OsTheme.TEXT, line_width: float = 1.25) -> OsIcon:
	var icon: = OsIcon.new()
	icon.kind = icon_kind
	icon.color = icon_color
	icon.thickness = line_width
	icon.custom_minimum_size = Vector2(box, box)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return icon

func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void :
	var box: = minf(size.x, size.y)
	if box <= 0.0:
		return

	var unit: = box / GRID
	var origin: = (size - Vector2(box, box)) * 0.5
	var width: = maxf(thickness * unit, 1.0)
	match kind:
		"minimize":
			_line(origin, unit, Vector2(3.0, 8.0), Vector2(13.0, 8.0), width)
		"maximize":
			_frame(origin, unit, Rect2(3.5, 3.5, 9.0, 9.0), width)
		"restore":
			_frame(origin, unit, Rect2(3.0, 5.5, 7.5, 7.5), width)
			_line(origin, unit, Vector2(5.5, 5.0), Vector2(5.5, 3.0), width)
			_line(origin, unit, Vector2(5.5, 3.0), Vector2(13.0, 3.0), width)
			_line(origin, unit, Vector2(13.0, 3.0), Vector2(13.0, 10.5), width)
			_line(origin, unit, Vector2(13.0, 10.5), Vector2(11.0, 10.5), width)
		"close":
			_line(origin, unit, Vector2(3.6, 3.6), Vector2(12.4, 12.4), width)
			_line(origin, unit, Vector2(12.4, 3.6), Vector2(3.6, 12.4), width)
		"back":
			_line(origin, unit, Vector2(9.5, 3.5), Vector2(5.5, 8.0), width)
			_line(origin, unit, Vector2(5.5, 8.0), Vector2(9.5, 12.5), width)
		"chevron_down":
			_line(origin, unit, Vector2(4.0, 6.5), Vector2(8.0, 10.0), width)
			_line(origin, unit, Vector2(8.0, 10.0), Vector2(12.0, 6.5), width)
		"chevron_right":
			_line(origin, unit, Vector2(6.5, 4.0), Vector2(10.0, 8.0), width)
			_line(origin, unit, Vector2(10.0, 8.0), Vector2(6.5, 12.0), width)
		"start":
			_start_logo(origin, unit)
		"search":
			draw_arc(_at(origin, unit, Vector2(7.0, 7.0)), 3.9 * unit, 0.0, TAU, 28, color, width, true)
			_line(origin, unit, Vector2(9.9, 9.9), Vector2(13.2, 13.2), width)
		"task_view":
			_frame(origin, unit, Rect2(1.5, 4.0, 6.5, 8.0), width)
			_frame(origin, unit, Rect2(9.5, 4.0, 5.0, 8.0), width)
		"desktop":
			_frame(origin, unit, Rect2(2.0, 3.0, 12.0, 8.5), width)
			_line(origin, unit, Vector2(5.5, 13.5), Vector2(10.5, 13.5), width)
		"bell":
			_bell(origin, unit, width)
		"wifi":
			_wifi(origin, unit, width)
		"battery":
			_battery(origin, unit, width)
		"volume":
			_volume(origin, unit, width)
		"power":
			draw_arc(_at(origin, unit, Vector2(8.0, 8.6)), 4.6 * unit, -1.15, PI + 0.35, 28, color, width, true)
			_line(origin, unit, Vector2(8.0, 2.4), Vector2(8.0, 7.4), width)
		"user":
			draw_arc(_at(origin, unit, Vector2(8.0, 5.8)), 2.7 * unit, 0.0, TAU, 24, color, width, true)
			draw_arc(_at(origin, unit, Vector2(8.0, 14.2)), 5.0 * unit, PI, TAU, 24, color, width, true)
		"pin":
			_line(origin, unit, Vector2(8.0, 9.5), Vector2(8.0, 14.0), width)
			_frame(origin, unit, Rect2(4.5, 2.5, 7.0, 7.0), width)
		"grid":
			_frame(origin, unit, Rect2(2.5, 2.5, 4.5, 4.5), width)
			_frame(origin, unit, Rect2(9.0, 2.5, 4.5, 4.5), width)
			_frame(origin, unit, Rect2(2.5, 9.0, 4.5, 4.5), width)
			_frame(origin, unit, Rect2(9.0, 9.0, 4.5, 4.5), width)
		"gem":
			var points: = PackedVector2Array([_at(origin, unit, Vector2(8, 1.5)), _at(origin, unit, Vector2(14, 8)), _at(origin, unit, Vector2(8, 14.5)), _at(origin, unit, Vector2(2, 8))])
			draw_colored_polygon(points, color)
			_line(origin, unit, Vector2(8, 3), Vector2(11, 8), maxf(0.8, unit))
		"list":
			for y in [4.0, 8.0, 12.0]:
				draw_circle(_at(origin, unit, Vector2(3.0, y)), unit, color)
				_line(origin, unit, Vector2(6.0, y), Vector2(13.0, y), width)
		"more":
			for x in [3.5, 8.0, 12.5]: draw_circle(_at(origin, unit, Vector2(x, 8.0)), 1.2 * unit, color)
		"settings":
			draw_arc(_at(origin, unit, Vector2(8.0, 8.0)), 2.4 * unit, 0.0, TAU, 22, color, width, true)
			draw_arc(_at(origin, unit, Vector2(8.0, 8.0)), 5.4 * unit, 0.0, TAU, 30, color, width, true)
		"save":
			_frame(origin, unit, Rect2(2.5, 2.5, 11.0, 11.0), width)
			_line(origin, unit, Vector2(5.5, 2.5), Vector2(5.5, 6.5), width)
			_line(origin, unit, Vector2(10.5, 2.5), Vector2(10.5, 6.5), width)
			_line(origin, unit, Vector2(5.5, 6.5), Vector2(10.5, 6.5), width)
		"dot":
			draw_circle(_at(origin, unit, Vector2(8.0, 8.0)), 2.4 * unit, color)



		"play":
			_triangle(origin, unit, Vector2(4.5, 3.0), Vector2(13.0, 8.0), Vector2(4.5, 13.0))
		"pause":
			_bar(origin, unit, Rect2(4.5, 3.0, 2.2, 10.0))
			_bar(origin, unit, Rect2(9.3, 3.0, 2.2, 10.0))
		"next":
			_triangle(origin, unit, Vector2(3.5, 3.5), Vector2(10.5, 8.0), Vector2(3.5, 12.5))
			_bar(origin, unit, Rect2(11.2, 3.5, 1.9, 9.0))
		"previous":
			_bar(origin, unit, Rect2(2.9, 3.5, 1.9, 9.0))
			_triangle(origin, unit, Vector2(12.5, 3.5), Vector2(5.5, 8.0), Vector2(12.5, 12.5))
		"shuffle":
			_line(origin, unit, Vector2(2.5, 4.5), Vector2(6.0, 4.5), width)
			_line(origin, unit, Vector2(6.0, 4.5), Vector2(11.0, 11.5), width)
			_line(origin, unit, Vector2(11.0, 11.5), Vector2(13.0, 11.5), width)
			_line(origin, unit, Vector2(2.5, 11.5), Vector2(6.0, 11.5), width)
			_line(origin, unit, Vector2(6.0, 11.5), Vector2(8.2, 8.4), width)
			_line(origin, unit, Vector2(10.0, 5.9), Vector2(11.0, 4.5), width)
			_line(origin, unit, Vector2(11.0, 4.5), Vector2(13.0, 4.5), width)
			_triangle(origin, unit, Vector2(11.6, 2.9), Vector2(14.2, 4.5), Vector2(11.6, 6.1))
			_triangle(origin, unit, Vector2(11.6, 9.9), Vector2(14.2, 11.5), Vector2(11.6, 13.1))
		"repeat":
			_repeat_loop(origin, unit, width)
		"repeat_one":
			_repeat_loop(origin, unit, width)
			draw_circle(_at(origin, unit, Vector2(8.0, 8.0)), 1.5 * unit, color)
		"music":
			draw_circle(_at(origin, unit, Vector2(5.0, 11.6)), 2.1 * unit, color)
			draw_circle(_at(origin, unit, Vector2(11.8, 10.2)), 2.1 * unit, color)
			_bar(origin, unit, Rect2(6.4, 3.2, 1.5, 8.4))
			_bar(origin, unit, Rect2(12.4, 2.0, 1.5, 8.2))
			_bar(origin, unit, Rect2(6.4, 3.2, 7.5, 1.9))
		_:
			_frame(origin, unit, Rect2(3.0, 3.0, 10.0, 10.0), width)

func _at(origin: Vector2, unit: float, point: Vector2) -> Vector2:
	return origin + point * unit

func _line(origin: Vector2, unit: float, from: Vector2, to: Vector2, width: float) -> void :
	draw_line(_at(origin, unit, from), _at(origin, unit, to), color, width, true)

func _triangle(origin: Vector2, unit: float, a: Vector2, b: Vector2, c: Vector2) -> void :
	draw_colored_polygon(PackedVector2Array([
		_at(origin, unit, a), _at(origin, unit, b), _at(origin, unit, c)]), color)

func _bar(origin: Vector2, unit: float, rect: Rect2) -> void :
	draw_rect(Rect2(_at(origin, unit, rect.position), rect.size * unit), color, true)



func _repeat_loop(origin: Vector2, unit: float, width: float) -> void :
	_line(origin, unit, Vector2(4.0, 4.5), Vector2(11.0, 4.5), width)
	_line(origin, unit, Vector2(12.5, 4.5), Vector2(12.5, 10.0), width)
	_line(origin, unit, Vector2(12.0, 11.5), Vector2(5.0, 11.5), width)
	_line(origin, unit, Vector2(3.5, 11.5), Vector2(3.5, 6.0), width)
	_triangle(origin, unit, Vector2(9.8, 2.9), Vector2(12.4, 4.5), Vector2(9.8, 6.1))
	_triangle(origin, unit, Vector2(6.2, 9.9), Vector2(3.6, 11.5), Vector2(6.2, 13.1))

func _frame(origin: Vector2, unit: float, rect: Rect2, width: float) -> void :
	var scaled: = Rect2(_at(origin, unit, rect.position), rect.size * unit)
	draw_rect(scaled, color, false, width, true)

func _start_logo(origin: Vector2, unit: float) -> void :

	var bubble: = OsTheme.flat(color, int(3 * unit))
	draw_style_box(bubble, Rect2(_at(origin, unit, Vector2(1, 2)), Vector2(14, 11) * unit))
	draw_colored_polygon(PackedVector2Array([
		_at(origin, unit, Vector2(4, 12)), _at(origin, unit, Vector2(4, 15)), 
		_at(origin, unit, Vector2(8, 12))]), color)
	for x in [4.5, 8.0, 11.5]:
		draw_circle(_at(origin, unit, Vector2(x, 7.5)), 0.85 * unit, OsTheme.CHROME_SOLID)


func _bell(origin: Vector2, unit: float, width: float) -> void :
	var points: = PackedVector2Array([
		_at(origin, unit, Vector2(3.4, 11.2)), 
		_at(origin, unit, Vector2(4.6, 9.6)), 
		_at(origin, unit, Vector2(4.6, 7.0)), 
		_at(origin, unit, Vector2(8.0, 3.2)), 
		_at(origin, unit, Vector2(11.4, 7.0)), 
		_at(origin, unit, Vector2(11.4, 9.6)), 
		_at(origin, unit, Vector2(12.6, 11.2)), 
		_at(origin, unit, Vector2(3.4, 11.2)), 
	])
	draw_polyline(points, color, width, true)
	draw_arc(_at(origin, unit, Vector2(8.0, 11.6)), 1.7 * unit, 0.0, PI, 14, color, width, true)

func _wifi(origin: Vector2, unit: float, width: float) -> void :
	var center: = _at(origin, unit, Vector2(8.0, 12.2))
	draw_arc(center, 6.6 * unit, PI + 0.55, TAU - 0.55, 26, color, width, true)
	draw_arc(center, 4.3 * unit, PI + 0.6, TAU - 0.6, 22, color, width, true)
	draw_circle(_at(origin, unit, Vector2(8.0, 11.8)), 1.15 * unit, color)

func _battery(origin: Vector2, unit: float, width: float) -> void :
	_frame(origin, unit, Rect2(1.6, 5.0, 11.2, 6.0), width)
	draw_rect(Rect2(_at(origin, unit, Vector2(13.4, 6.9)), Vector2(1.1, 2.2) * unit), color, true, -1.0, false)
	draw_rect(Rect2(_at(origin, unit, Vector2(2.9, 6.3)), Vector2(7.4, 3.4) * unit), color, true, -1.0, false)

func _volume(origin: Vector2, unit: float, width: float) -> void :
	var points: = PackedVector2Array([
		_at(origin, unit, Vector2(3.0, 6.2)), 
		_at(origin, unit, Vector2(5.6, 6.2)), 
		_at(origin, unit, Vector2(8.6, 3.4)), 
		_at(origin, unit, Vector2(8.6, 12.6)), 
		_at(origin, unit, Vector2(5.6, 9.8)), 
		_at(origin, unit, Vector2(3.0, 9.8)), 
		_at(origin, unit, Vector2(3.0, 6.2)), 
	])
	draw_polyline(points, color, width, true)
	draw_arc(_at(origin, unit, Vector2(9.4, 8.0)), 2.6 * unit, -1.0, 1.0, 14, color, width, true)
	draw_arc(_at(origin, unit, Vector2(9.4, 8.0)), 4.4 * unit, -1.0, 1.0, 16, color, width, true)
