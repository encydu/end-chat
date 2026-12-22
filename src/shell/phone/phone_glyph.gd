class_name PhoneGlyph
extends Control











@export var kind: = "home":
	set(value):
		kind = value
		queue_redraw()

@export var color: = PhoneTheme.TEXT:
	set(value):
		color = value
		queue_redraw()


@export var thickness: = 0.075:
	set(value):
		thickness = value
		queue_redraw()

func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _notification(what: int) -> void :
	if what == NOTIFICATION_RESIZED:
		queue_redraw()

func _draw() -> void :
	var box: = size
	if box.x <= 1.0 or box.y <= 1.0:
		return


	var side: = minf(box.x, box.y)
	var origin: = (box - Vector2(side, side)) * 0.5
	var width: = maxf(side * thickness, 1.0)

	match kind:
		"back":
			_draw_back(origin, side, width)
		"forward":
			_draw_forward(origin, side, width)
		"home":
			_draw_home(origin, side, width)
		"recents":
			_draw_recents(origin, side, width)
		"battery":
			_draw_battery(origin, side, width)
		"signal":
			_draw_signal(origin, side)
		"wifi":
			_draw_wifi(origin, side, width)
		"phone_device":
			_draw_phone_device(origin, side, width)
		"laptop_device":
			_draw_laptop_device(origin, side, width)
		"check":
			_draw_check(origin, side, width)
		"close":
			_draw_close(origin, side, width)
		_:
			_draw_home(origin, side, width)

func _point(origin: Vector2, side: float, x: float, y: float) -> Vector2:
	return origin + Vector2(x * side, y * side)



func _draw_back(origin: Vector2, side: float, width: float) -> void :
	draw_polyline([
		_point(origin, side, 0.62, 0.2), 
		_point(origin, side, 0.3, 0.5), 
		_point(origin, side, 0.62, 0.8), 
	], color, width, true)
	draw_line(
		_point(origin, side, 0.3, 0.5), 
		_point(origin, side, 0.76, 0.5), 
		color, 
		width, 
		true
	)



func _draw_forward(origin: Vector2, side: float, width: float) -> void :
	draw_polyline([
		_point(origin, side, 0.38, 0.2), 
		_point(origin, side, 0.7, 0.5), 
		_point(origin, side, 0.38, 0.8), 
	], color, width, true)
	draw_line(
		_point(origin, side, 0.7, 0.5), 
		_point(origin, side, 0.24, 0.5), 
		color, 
		width, 
		true
	)


func _draw_home(origin: Vector2, side: float, width: float) -> void :
	var rect: = Rect2(_point(origin, side, 0.24, 0.24), Vector2(side * 0.52, side * 0.52))
	draw_rect(rect, color, false, width)


func _draw_recents(origin: Vector2, side: float, width: float) -> void :
	draw_rect(
		Rect2(_point(origin, side, 0.3, 0.18), Vector2(side * 0.46, side * 0.5)), 
		color, 
		false, 
		width
	)
	draw_rect(
		Rect2(_point(origin, side, 0.2, 0.34), Vector2(side * 0.46, side * 0.5)), 
		Color(color, color.a * 0.55), 
		false, 
		width
	)


func _draw_battery(origin: Vector2, side: float, width: float) -> void :
	var body: = Rect2(_point(origin, side, 0.14, 0.33), Vector2(side * 0.62, side * 0.34))
	draw_rect(body, color, false, width)

	draw_rect(
		Rect2(_point(origin, side, 0.79, 0.42), Vector2(side * 0.07, side * 0.16)), 
		color, 
		true
	)

	var inset: = width * 1.6
	var fill: = Rect2(body.position + Vector2(inset, inset), body.size - Vector2(inset, inset) * 2.0)
	fill.size.x *= 0.72
	if fill.size.x > 0.0 and fill.size.y > 0.0:
		draw_rect(fill, color, true)


func _draw_signal(origin: Vector2, side: float) -> void :
	var bar_width: = side * 0.13
	var gap: = side * 0.07
	for index in range(4):
		var height: = side * (0.22 + index * 0.16)
		var x: = 0.13 * side + index * (bar_width + gap)
		draw_rect(
			Rect2(origin + Vector2(x, side * 0.78 - height), Vector2(bar_width, height)), 
			Color(color, 1.0 if index < 3 else 0.4), 
			true
		)

func _draw_wifi(origin: Vector2, side: float, width: float) -> void :
	var centre: = _point(origin, side, 0.5, 0.74)
	for index in range(3):
		draw_arc(centre, side * (0.18 + index * 0.17), PI * 1.2, PI * 1.8, 24, color, width, true)
	draw_circle(centre, width * 0.9, color)



func _draw_phone_device(origin: Vector2, side: float, width: float) -> void :
	var body: = Rect2(_point(origin, side, 0.28, 0.08), Vector2(side * 0.44, side * 0.84))
	_draw_rounded_outline(body, side * 0.09, width)

	draw_line(
		_point(origin, side, 0.44, 0.155), 
		_point(origin, side, 0.56, 0.155), 
		color, 
		width * 0.8, 
		true
	)

	var screen: = Rect2(_point(origin, side, 0.335, 0.21), Vector2(side * 0.33, side * 0.56))
	draw_rect(screen, Color(color, color.a * 0.22), true)

	draw_line(
		_point(origin, side, 0.44, 0.85), 
		_point(origin, side, 0.56, 0.85), 
		color, 
		width * 0.9, 
		true
	)


func _draw_laptop_device(origin: Vector2, side: float, width: float) -> void :
	var lid: = Rect2(_point(origin, side, 0.19, 0.2), Vector2(side * 0.62, side * 0.42))
	_draw_rounded_outline(lid, side * 0.04, width)

	draw_rect(
		Rect2(_point(origin, side, 0.225, 0.235), Vector2(side * 0.55, side * 0.35)), 
		Color(color, color.a * 0.22), 
		true
	)

	draw_polyline([
		_point(origin, side, 0.19, 0.62), 
		_point(origin, side, 0.08, 0.78), 
		_point(origin, side, 0.92, 0.78), 
		_point(origin, side, 0.81, 0.62), 
	], color, width, true)

	draw_line(
		_point(origin, side, 0.42, 0.78), 
		_point(origin, side, 0.58, 0.78), 
		Color(color, color.a * 0.55), 
		width * 0.9, 
		true
	)


func _draw_check(origin: Vector2, side: float, width: float) -> void :
	draw_polyline([
		_point(origin, side, 0.22, 0.53), 
		_point(origin, side, 0.42, 0.72), 
		_point(origin, side, 0.78, 0.3), 
	], color, width, true)

func _draw_close(origin: Vector2, side: float, width: float) -> void :
	draw_line(_point(origin, side, 0.27, 0.27), _point(origin, side, 0.73, 0.73), color, width, true)
	draw_line(_point(origin, side, 0.73, 0.27), _point(origin, side, 0.27, 0.73), color, width, true)



func _draw_rounded_outline(rect: Rect2, radius: float, width: float) -> void :
	var limit: = minf(rect.size.x, rect.size.y) * 0.5
	var corner: = clampf(radius, 0.0, limit)
	var left: = rect.position.x
	var top: = rect.position.y
	var right: = rect.end.x
	var bottom: = rect.end.y

	draw_line(Vector2(left + corner, top), Vector2(right - corner, top), color, width, true)
	draw_line(Vector2(right, top + corner), Vector2(right, bottom - corner), color, width, true)
	draw_line(Vector2(right - corner, bottom), Vector2(left + corner, bottom), color, width, true)
	draw_line(Vector2(left, bottom - corner), Vector2(left, top + corner), color, width, true)

	if corner <= 0.0:
		return

	draw_arc(Vector2(left + corner, top + corner), corner, PI, PI * 1.5, 12, color, width, true)
	draw_arc(Vector2(right - corner, top + corner), corner, PI * 1.5, TAU, 12, color, width, true)
	draw_arc(Vector2(right - corner, bottom - corner), corner, 0.0, PI * 0.5, 12, color, width, true)
	draw_arc(Vector2(left + corner, bottom - corner), corner, PI * 0.5, PI, 12, color, width, true)
