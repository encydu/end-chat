extends RefCounted
# SitePreview parts: logo/shape/mark drawing. Extracted from site_preview.gd (R5).

const FreelanceDataScript = preload("res://src/domain/freelance_data.gd")

static func _draw_logo_tile(host, rect: Rect2) -> void:
	if host.logo_id.is_empty():
		host._placeholder(rect, host._slot_placeholder("logo"))
		return

	host._bar(rect, host.PAPER)
	host._fill_round(rect.grow( - rect.size.y * 0.06), host._lift(host.color_1, 0.93), rect.size.y * 0.06)
	var side:= minf(rect.size.x, rect.size.y) * 0.58
	host._draw_logo(Rect2(rect.position + (rect.size - Vector2(side, side)) * 0.5, Vector2(side, side)))

static func _draw_mini_logo(host, rect: Rect2, tint: Color) -> void:
	var entry:= FreelanceDataScript.component(host.category_id, "logo", host.logo_id)
	var shape:= str(entry.get("shape", "circle")) if not entry.is_empty() else "circle"
	host._draw_shape(rect, shape, tint, false)

static func _draw_logo(host, rect: Rect2) -> void:
	var entry:= FreelanceDataScript.component(host.category_id, "logo", host.logo_id)
	var shape:= str(entry.get("shape", "circle")) if not entry.is_empty() else "circle"
	var mark:= str(entry.get("mark", "dot")) if not entry.is_empty() else "dot"

	var centre:= rect.position + rect.size * 0.5
	var radius:= minf(rect.size.x, rect.size.y) * 0.5
	host._draw_shape(
		Rect2(rect.position + Vector2(0.0, radius * 0.08), rect.size),
		shape,
		Color(0.05, 0.06, 0.09, 0.16),
		false
	)

	host._draw_shape(rect, shape, host.color_1, true)

	var ink: Color = host.color_2 if host._contrast(host.color_1, host.color_2) > 0.22 else host._on_color(host.color_1, 1.0)
	var inner:= rect
	if shape == "ring":
		inner = Rect2(centre - rect.size * 0.29, rect.size * 0.58)
	elif shape == "wave":

		inner = Rect2(centre - rect.size * Vector2(0.26, 0.2), rect.size * Vector2(0.52, 0.4))
	host._draw_mark(inner, mark, ink)

static func _contrast(host, a: Color, b: Color) -> float:
	var luma_a:= a.r * 0.299 + a.g * 0.587 + a.b * 0.114
	var luma_b:= b.r * 0.299 + b.g * 0.587 + b.b * 0.114
	return absf(luma_a - luma_b)

static func _draw_shape(host, rect: Rect2, shape: String, tint: Color, rich: bool = false) -> void:
	var centre:= rect.position + rect.size * 0.5
	var radius:= minf(rect.size.x, rect.size.y) * 0.5
	var top: Color = host._lift(tint, 0.16) if rich else tint
	var bottom: Color = host._shade(tint, 0.18) if rich else tint

	match shape:
		"circle":
			if rich:
				host._draw_disc_gradient(centre, radius, top, bottom)
			else:
				host.draw_circle(centre, radius, tint)
		"ring":
			var thickness:= radius * 0.3
			host.draw_arc(centre, radius - thickness * 0.5, 0.0, TAU, 72, tint, thickness, true)
			if rich:
				host.draw_arc(centre, radius - thickness * 0.5, PI * 1.15, PI * 1.85, 32, host._lift(tint, 0.3), thickness * 0.34, true)
		"square":
			if rich:
				host._gradient_round(rect, top, bottom, radius * 0.3)
			else:
				host._fill_round(rect, tint, radius * 0.3)
		"diamond":
			host._draw_polygon_shape(host._diamond_points(centre, radius), tint, rich, top, bottom)
		"hex":
			host._draw_polygon_shape(host._regular_points(centre, radius, 6, - PI * 0.5), tint, rich, top, bottom)
		"shield":
			host._draw_polygon_shape(host._shield_points(centre, radius), tint, rich, top, bottom)
		"wave":
			host._draw_polygon_shape(host._ribbon_points(centre, radius), tint, rich, top, bottom)
		_:
			host.draw_circle(centre, radius, tint)

static func _draw_disc_gradient(host, centre: Vector2, radius: float, top: Color, bottom: Color) -> void:
	host.draw_circle(centre, radius, bottom)
	var steps:= 26
	for index in range(steps):
		var t:= float(index) / float(steps - 1)
		host.draw_circle(
			centre - Vector2(0.0, radius * 0.12 * t),
			radius * (1.0 - t * 0.34),
			bottom.lerp(top, t)
		)

static func _gradient_round(host, rect: Rect2, top: Color, bottom: Color, radius: float) -> void:
	host._fill_round(rect, bottom, radius)
	host._fill_round(
		Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.55)),
		top,
		radius
	)
	host._fill_round(
		Rect2(rect.position + Vector2(0.0, rect.size.y * 0.42), Vector2(rect.size.x, rect.size.y * 0.3)),
		top.lerp(bottom, 0.6),
		0.0
	)

static func _draw_polygon_shape(host, points: PackedVector2Array, tint: Color, rich: bool, top: Color, bottom: Color) -> void:
	if rich:
		host.draw_colored_polygon(points, bottom)

		var lit:= PackedVector2Array()
		var centre_y:= 0.0
		for point in points: centre_y += point.y
		centre_y /= float(points.size())
		for point in points:
			lit.append(Vector2(point.x, minf(point.y, centre_y)))
		host.draw_colored_polygon(lit, top)
	else:
		host.draw_colored_polygon(points, tint)

static func _regular_points(host, centre: Vector2, radius: float, sides: int, offset: float) -> PackedVector2Array:
	var points:= PackedVector2Array()
	for index in range(sides):
		var angle:= TAU * index / float(sides) + offset
		points.append(centre + Vector2(cos(angle), sin(angle)) * radius)
	return points

static func _diamond_points(host, centre: Vector2, radius: float) -> PackedVector2Array:
	return PackedVector2Array([
		centre + Vector2(0.0, - radius),
		centre + Vector2(radius * 0.82, 0.0),
		centre + Vector2(0.0, radius),
		centre + Vector2( - radius * 0.82, 0.0),
	])

static func _shield_points(host, centre: Vector2, radius: float) -> PackedVector2Array:
	var points:= PackedVector2Array([
		centre + Vector2( - radius * 0.82, - radius * 0.92),
		centre + Vector2(radius * 0.82, - radius * 0.92),
		centre + Vector2(radius * 0.82, radius * 0.1),
	])
	var steps:= 14
	for index in range(steps + 1):
		var t:= float(index) / float(steps)
		var angle:= lerpf(0.0, PI, t)
		points.append(centre + Vector2(
			cos(angle) * radius * 0.82,
			radius * 0.1 + sin(angle) * radius * 0.9
		))
	points.append(centre + Vector2( - radius * 0.82, radius * 0.1))
	return points

static func _ribbon_points(host, centre: Vector2, radius: float) -> PackedVector2Array:
	var points:= PackedVector2Array()
	var steps:= 40
	var amplitude:= radius * 0.34
	var thickness:= radius * 0.44
	for index in range(steps + 1):
		var t:= float(index) / float(steps)
		points.append(centre + Vector2(
			lerpf( - radius, radius, t),
			sin(t * TAU - PI * 0.5) * amplitude - thickness * 0.5
		))
	for index in range(steps, -1, -1):
		var t2:= float(index) / float(steps)
		points.append(centre + Vector2(
			lerpf( - radius, radius, t2),
			sin(t2 * TAU - PI * 0.5) * amplitude + thickness * 0.5
		))
	return points

static func _draw_mark(host, rect: Rect2, mark: String, tint: Color) -> void:
	var centre:= rect.position + rect.size * 0.5
	var radius:= minf(rect.size.x, rect.size.y) * 0.5
	var thick:= maxf(radius * 0.15, 1.5)

	match mark:
		"dot":
			host.draw_circle(centre, radius * 0.27, tint)
			host.draw_arc(centre, radius * 0.44, 0.0, TAU, 40, tint, thick * 0.5, true)
		"cross":
			host.draw_line(centre - Vector2(radius * 0.44, 0.0), centre + Vector2(radius * 0.44, 0.0), tint, thick, true)
			host.draw_line(centre - Vector2(0.0, radius * 0.44), centre + Vector2(0.0, radius * 0.44), tint, thick, true)
			host.draw_circle(centre, thick * 0.9, tint)
		"grid":

			var cell:= radius * 0.28
			for row in range(2):
				for col in range(2):
					host._fill_round(Rect2(
						centre + Vector2( - cell * 1.1 + col * cell * 1.25, - cell * 1.1 + row * cell * 1.25),
						Vector2(cell, cell)
					), tint, cell * 0.28)

			for side in range(4):
				var angle:= TAU * side / 4.0 + PI * 0.25
				var direction:= Vector2(cos(angle), sin(angle))
				host.draw_line(
					centre + direction * radius * 0.5,
					centre + direction * radius * 0.68,
					Color(tint, 0.6),
					thick * 0.45,
					true
				)
		"bar":
			for index in range(3):
				var width:= radius * (0.86 - index * 0.22)
				host._fill_round(Rect2(
					centre + Vector2( - width * 0.5, radius * (-0.4 + index * 0.28)),
					Vector2(width, thick * 1.1)
				), Color(tint, 1.0 - index * 0.22), thick * 0.5)
		"wave":
			for band in range(2):
				var points:= PackedVector2Array()
				for index in range(25):
					var t:= float(index) / 24.0
					points.append(centre + Vector2(
						lerpf( - radius * 0.52, radius * 0.52, t),
						sin(t * TAU) * radius * 0.2 + radius * (band * 0.26 - 0.13)
					))
				host.draw_polyline(points, Color(tint, 1.0 - band * 0.35), thick * 0.8, true)
		"leaf":

			var leaf:= PackedVector2Array()
			var steps:= 16
			for index in range(steps + 1):
				var t:= float(index) / float(steps)
				leaf.append(centre + Vector2(sin(t * PI) * radius * 0.34, lerpf( - radius * 0.5, radius * 0.5, t)))
			for index in range(steps, -1, -1):
				var t2:= float(index) / float(steps)
				leaf.append(centre + Vector2( - sin(t2 * PI) * radius * 0.34, lerpf( - radius * 0.5, radius * 0.5, t2)))
			host.draw_colored_polygon(leaf, tint)
			host.draw_line(centre + Vector2(0.0, - radius * 0.42), centre + Vector2(0.0, radius * 0.46), Color(0, 0, 0, 0.18), thick * 0.5, true)
		"note":
			var head:= centre + Vector2( - radius * 0.18, radius * 0.3)
			host.draw_circle(head, radius * 0.21, tint)
			host.draw_line(head + Vector2(radius * 0.19, 0.0), head + Vector2(radius * 0.19, - radius * 0.72), tint, thick * 0.85, true)
			host.draw_colored_polygon(PackedVector2Array([
				head + Vector2(radius * 0.19, - radius * 0.72),
				head + Vector2(radius * 0.56, - radius * 0.6),
				head + Vector2(radius * 0.56, - radius * 0.42),
				head + Vector2(radius * 0.19, - radius * 0.54),
			]), tint)
		"heart":
			var heart:= PackedVector2Array()
			var steps2:= 40
			for index in range(steps2 + 1):
				var t:= float(index) / float(steps2) * TAU

				var x:= 16.0 * pow(sin(t), 3.0)
				var y:= 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
				heart.append(centre + Vector2(x, - y) * (radius * 0.033))
			host.draw_colored_polygon(heart, tint)
		"key":
			host.draw_arc(centre + Vector2(0.0, - radius * 0.3), radius * 0.22, 0.0, TAU, 32, tint, thick * 0.9, true)
			host.draw_line(centre + Vector2(0.0, - radius * 0.1), centre + Vector2(0.0, radius * 0.52), tint, thick * 0.9, true)
			host.draw_line(centre + Vector2(0.0, radius * 0.22), centre + Vector2(radius * 0.26, radius * 0.22), tint, thick * 0.7, true)
			host.draw_line(centre + Vector2(0.0, radius * 0.42), centre + Vector2(radius * 0.19, radius * 0.42), tint, thick * 0.7, true)
		"roof":
			host.draw_colored_polygon(PackedVector2Array([
				centre + Vector2(0.0, - radius * 0.52),
				centre + Vector2(radius * 0.58, radius * 0.02),
				centre + Vector2(radius * 0.4, radius * 0.02),
				centre + Vector2(0.0, - radius * 0.3),
				centre + Vector2( - radius * 0.4, radius * 0.02),
				centre + Vector2( - radius * 0.58, radius * 0.02),
			]), tint)
			host._fill_round(Rect2(centre + Vector2( - radius * 0.3, radius * 0.02), Vector2(radius * 0.6, radius * 0.4)), tint, radius * 0.06)

			host._fill_round(Rect2(centre + Vector2( - radius * 0.1, radius * 0.16), Vector2(radius * 0.2, radius * 0.26)), Color(0, 0, 0, 0.25), radius * 0.04)
		"star":
			var star:= PackedVector2Array()
			for index in range(10):
				var angle:= TAU * index / 10.0 - PI * 0.5
				var reach:= radius * (0.54 if index % 2 == 0 else 0.23)
				star.append(centre + Vector2(cos(angle), sin(angle)) * reach)
			host.draw_colored_polygon(star, tint)
		"split":

			host.draw_colored_polygon(PackedVector2Array([
				centre + Vector2(0.0, - radius * 0.56),
				centre + Vector2(radius * 0.5, radius * 0.28),
				centre + Vector2(0.0, radius * 0.56),
			]), tint)
			host.draw_colored_polygon(PackedVector2Array([
				centre + Vector2(0.0, - radius * 0.56),
				centre + Vector2( - radius * 0.5, radius * 0.28),
				centre + Vector2(0.0, radius * 0.56),
			]), Color(tint, 0.55))
		"mask":
			var mask_points:= PackedVector2Array()
			var mask_steps:= 18
			for index in range(mask_steps + 1):
				var t:= float(index) / float(mask_steps)
				mask_points.append(centre + Vector2(
					lerpf( - radius * 0.56, radius * 0.56, t),
					- radius * 0.26 - sin(t * PI) * radius * 0.12
				))
			for index in range(mask_steps, -1, -1):
				var t2:= float(index) / float(mask_steps)
				mask_points.append(centre + Vector2(
					lerpf( - radius * 0.56, radius * 0.56, t2),
					radius * 0.1 + sin(t2 * PI) * radius * 0.26
				))
			host.draw_colored_polygon(mask_points, tint)
			host.draw_circle(centre + Vector2( - radius * 0.22, - radius * 0.06), radius * 0.09, Color(0, 0, 0, 0.35))
			host.draw_circle(centre + Vector2(radius * 0.22, - radius * 0.06), radius * 0.09, Color(0, 0, 0, 0.35))
		"thread":
			host.draw_arc(centre + Vector2(0.0, - radius * 0.06), radius * 0.32, PI * 0.3, PI * 1.7, 32, tint, thick * 0.9, true)
			host.draw_line(
				centre + Vector2(radius * 0.19, radius * 0.19),
				centre + Vector2(radius * 0.54, radius * 0.5),
				tint,
				thick * 0.7,
				true
			)
			host.draw_circle(centre + Vector2(radius * 0.54, radius * 0.5), thick * 0.55, tint)
		"fork":

			for index in range(3):
				var x:= centre.x + (index - 1) * radius * 0.22
				host.draw_line(Vector2(x, centre.y - radius * 0.5), Vector2(x, centre.y - radius * 0.12), tint, thick * 0.55, true)
			host._fill_round(Rect2(centre + Vector2( - radius * 0.26, - radius * 0.16), Vector2(radius * 0.52, radius * 0.12)), tint, radius * 0.05)
			host.draw_line(centre + Vector2(0.0, - radius * 0.06), centre + Vector2(0.0, radius * 0.52), tint, thick * 0.9, true)
		"monogram":
			var font: Font = host.get_theme_default_font()
			if font == null:
				host.draw_circle(centre, radius * 0.28, tint)
				return
			var text:= FreelanceDataScript.company_initials(host.company)
			var font_size:= int(maxf(radius * 0.86, 10.0))
			var text_size:= font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
			host.draw_string(
				font,
				centre + Vector2( - text_size.x * 0.5, text_size.y * 0.34),
				text,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1.0,
				font_size,
				tint
			)
			host.draw_line(
				centre + Vector2( - text_size.x * 0.55, text_size.y * 0.52),
				centre + Vector2(text_size.x * 0.55, text_size.y * 0.52),
				Color(tint, 0.6),
				thick * 0.45,
				true
			)
		_:
			host.draw_circle(centre, radius * 0.28, tint)
