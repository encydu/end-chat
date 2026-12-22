extends Control





var kind: = "camera"
var color: = Color.WHITE
var stroke: = 1.6

static func make(kind_: String, size_: float, color_: Color) -> Control:
	var g = load("res://src/apps/path/path_glyph.gd").new()
	g.kind = kind_
	g.color = color_
	g.custom_minimum_size = Vector2(size_, size_)
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.stroke = max(1.4, size_ / 9.0)
	return g

func _draw() -> void :
	draw_glyph(self, kind, Rect2(Vector2.ZERO, size), color, stroke)

static func draw_glyph(ci: CanvasItem, k: String, r: Rect2, c: Color, w: float) -> void :
	var s: = minf(r.size.x, r.size.y)
	var o: = r.position + (r.size - Vector2(s, s)) * 0.5
	var p: = func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * s
	match k:
		"camera":

			_fill_round(ci, Rect2(p.call(0.04, 0.3), Vector2(0.92, 0.58) * s), s * 0.13, c)
			ci.draw_colored_polygon(PackedVector2Array([p.call(0.3, 0.32), p.call(0.38, 0.16), p.call(0.62, 0.16), p.call(0.7, 0.32)]), c)
			ci.draw_circle(p.call(0.5, 0.59), s * 0.2, Color(0, 0, 0, 0.0), true)
			ci.draw_circle(p.call(0.5, 0.59), s * 0.19, Color("0b0912"), true, -1.0, true)
			ci.draw_circle(p.call(0.5, 0.59), s * 0.1, c, true, -1.0, true)
		"lock":
			ci.draw_arc(p.call(0.5, 0.4), s * 0.21, PI, TAU, 18, c, maxf(1.4, s * 0.13), true)
			ci.draw_line(p.call(0.29, 0.4), p.call(0.29, 0.52), c, maxf(1.4, s * 0.13), true)
			ci.draw_line(p.call(0.71, 0.4), p.call(0.71, 0.52), c, maxf(1.4, s * 0.13), true)
			_fill_round(ci, Rect2(p.call(0.14, 0.46), Vector2(0.72, 0.46) * s), s * 0.1, c)
		"check":
			ci.draw_polyline(PackedVector2Array([p.call(0.24, 0.52), p.call(0.43, 0.7), p.call(0.77, 0.32)]), c, w * 1.3, true)
		"chevron_left":
			ci.draw_polyline(PackedVector2Array([p.call(0.62, 0.2), p.call(0.34, 0.5), p.call(0.62, 0.8)]), c, w * 1.3, true)
		"chevron_down":
			ci.draw_polyline(PackedVector2Array([p.call(0.2, 0.38), p.call(0.5, 0.66), p.call(0.8, 0.38)]), c, w * 1.3, true)
		"chevron_up":
			ci.draw_polyline(PackedVector2Array([p.call(0.2, 0.62), p.call(0.5, 0.34), p.call(0.8, 0.62)]), c, w * 1.3, true)
		"chevron_right":
			ci.draw_polyline(PackedVector2Array([p.call(0.38, 0.2), p.call(0.66, 0.5), p.call(0.38, 0.8)]), c, w * 1.3, true)
		"arrow_right":
			ci.draw_line(p.call(0.18, 0.5), p.call(0.8, 0.5), c, w, true)
			ci.draw_polyline(PackedVector2Array([p.call(0.56, 0.28), p.call(0.8, 0.5), p.call(0.56, 0.72)]), c, w, true)
		"flag":
			ci.draw_line(p.call(0.26, 0.12), p.call(0.26, 0.9), c, w, true)
			ci.draw_colored_polygon(PackedVector2Array([p.call(0.28, 0.14), p.call(0.8, 0.3), p.call(0.28, 0.48)]), c)
		"fork":
			ci.draw_line(p.call(0.5, 0.9), p.call(0.5, 0.55), c, w, true)
			ci.draw_polyline(_curve(p.call(0.5, 0.56), p.call(0.22, 0.14)), c, w, true)
			ci.draw_polyline(_curve(p.call(0.5, 0.56), p.call(0.78, 0.14)), c, w, true)
		"pen":
			ci.draw_line(p.call(0.22, 0.78), p.call(0.72, 0.28), c, w * 1.4, true)
			ci.draw_line(p.call(0.18, 0.84), p.call(0.82, 0.84), c, w * 0.8, true)
		"spark":
			var pts: = PackedVector2Array()
			for i in 8:
				var a: = i * TAU / 8.0 - PI / 2.0
				var rr: = 0.46 if i % 2 == 0 else 0.13
				pts.append(p.call(0.5 + cos(a) * rr, 0.5 + sin(a) * rr))
			ci.draw_colored_polygon(pts, c)
		"dot":
			ci.draw_circle(p.call(0.5, 0.5), s * 0.32, c, true, -1.0, true)

static func _curve(a: Vector2, b: Vector2) -> PackedVector2Array:
	var out: = PackedVector2Array()
	for i in 9:
		var t: = i / 8.0
		var m: = Vector2(a.x, lerpf(a.y, b.y, 0.6))
		out.append(a.lerp(m, t).lerp(m.lerp(b, t), t))
	return out

static func _round_rect(ci: CanvasItem, r: Rect2, rad: float, c: Color, w: float) -> void :
	var sb: = StyleBoxFlat.new()
	sb.draw_center = false
	sb.set_border_width_all(int(ceil(w)))
	sb.border_color = c
	sb.set_corner_radius_all(int(rad))
	sb.anti_aliasing = true
	ci.draw_style_box(sb, r)

static var _fills: = {}

static func _fill_round(ci: CanvasItem, r: Rect2, rad: float, c: Color) -> void :
	var key: = "%s|%d" % [c.to_html(), int(rad)]
	var sb: StyleBoxFlat = _fills.get(key)
	if sb == null:
		sb = StyleBoxFlat.new()
		sb.bg_color = c
		sb.set_corner_radius_all(int(rad))
		sb.anti_aliasing = true
		if _fills.size() < 256: _fills[key] = sb
	ci.draw_style_box(sb, r)
