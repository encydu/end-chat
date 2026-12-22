extends Control










const S = preload("res://src/apps/path/path_style.gd")
const G = preload("res://src/apps/path/path_glyph.gd")








var paths: Array = []

var nodes: Array = []
var beacon: = {}
var reveal: = 1000000000.0
var ahead_alpha: = 1.0
var time: = 0.0
var node_scale: = 1.0


var swap_y: = 1000000000.0
var swap_dx: = 0.0
var swap_alpha: = 1.0


var visible_y: = Vector2(-1000000000.0, 1000000000.0)

func _culled(y: float, margin: float = 60.0) -> bool:
	return y < visible_y.x - margin or y > visible_y.y + margin

static func measure(pts: PackedVector2Array) -> PackedFloat32Array:
	var cum: = PackedFloat32Array()
	var total: = 0.0
	for i in pts.size():
		if i > 0: total += pts[i].distance_to(pts[i - 1])
		cum.append(total)
	return cum

static func cut(pts: PackedVector2Array, cum: PackedFloat32Array, length: float) -> PackedVector2Array:
	var out: = PackedVector2Array()
	for i in pts.size():
		if cum[i] <= length:
			out.append(pts[i])
		else:
			if i > 0:
				var k: = (length - cum[i - 1]) / maxf(0.001, cum[i] - cum[i - 1])
				out.append(pts[i - 1].lerp(pts[i], k))
			break
	return out



static func cut_y(pts: PackedVector2Array, y: float) -> PackedVector2Array:
	var out: = PackedVector2Array()
	for i in pts.size():
		if pts[i].y <= y:
			out.append(pts[i])
		else:
			if i > 0:
				var k: = (y - pts[i - 1].y) / maxf(0.001, pts[i].y - pts[i - 1].y)
				out.append(pts[i - 1].lerp(pts[i], clampf(k, 0.0, 1.0)))
			break
	return out

static func point_at(pts: PackedVector2Array, cum: PackedFloat32Array, length: float) -> Vector2:
	for i in range(1, pts.size()):
		if cum[i] >= length:
			var k: = (length - cum[i - 1]) / maxf(0.001, cum[i] - cum[i - 1])
			return pts[i - 1].lerp(pts[i], k)
	return pts[pts.size() - 1]

func _swapping(y: float) -> bool:
	return swap_alpha < 1.0 and y > swap_y

func _draw() -> void :
	var ns: = node_scale

	for p in paths:
		var st: = str(p.style)
		if st != "branch" and st != "stub": continue
		_branch(p, ns)
	for p in paths:
		var pts: PackedVector2Array = p.pts
		if pts.size() < 2: continue
		var c: Color = p.color
		var moved: = _swapping(float(p.get("start_y", pts[0].y)))
		if moved: draw_set_transform(Vector2(swap_dx, 0))
		var fade: = swap_alpha if moved else 1.0
		match str(p.style):
			"lit":
				var shown: = cut_y(pts, reveal)
				if shown.size() >= 2:
					draw_polyline(shown, Color(c, 0.07 * fade), 30.0 * ns, true)
					draw_polyline(shown, Color(c, 0.16 * fade), 15.0 * ns, true)
					draw_polyline(shown, Color(c, 0.95 * fade), 5.0 * ns, true)
					draw_polyline(shown, Color(1, 1, 1, 0.55 * fade), 1.6 * ns, true)

					if reveal < pts[pts.size() - 1].y:
						var tip: = shown[shown.size() - 1]
						S.draw_glow(self, tip, 46.0 * ns, Color(c.lightened(0.4), 0.7))
						S.draw_glow(self, tip, 16.0 * ns, Color(1, 1, 1, 0.9))
			"ahead":
				_dots(p, Color(c, 0.5 * ahead_alpha * fade), 11.0 * ns, 1.9 * ns)
			"closed":
				_dashes(p, Color(c, 0.4 * ahead_alpha * fade), 7.0 * ns, 6.0 * ns, 2.0 * ns)
		if moved: draw_set_transform(Vector2.ZERO)


	if reveal > 100000000.0:
		for p in paths:
			if str(p.style) != "lit" or not p.get("motes", false): continue
			var total: float = p.cum[p.cum.size() - 1]
			if total < 60.0: continue
			for k in 3:
				var at: = fmod(time * 70.0 + k * total / 3.0, total)
				var pos: = point_at(p.pts, p.cum, at)
				if _culled(pos.y, 20.0): continue
				var fade: = clampf(minf(at, total - at) / 50.0, 0.0, 1.0)
				S.draw_glow(self, pos, 13.0 * ns, Color(1, 0.96, 0.85, 0.55 * fade))
				draw_circle(pos, 1.8 * ns, Color(1, 1, 1, 0.9 * fade), true, -1.0, true)

	for n in nodes:
		_node(n)

	if not beacon.is_empty() and float(beacon.get("alpha", 1.0)) > 0.0:
		var bp: Vector2 = beacon.pos
		var bc: Color = beacon.color
		var al: float = beacon.get("alpha", 1.0)
		var r: = 30.0 * ns
		S.draw_glow(self, bp, 92.0 * ns, Color(bc, 0.42 * al))
		for k in 2:
			var ph: = fmod(time / 1.8 + k * 0.5, 1.0)
			draw_arc(bp, r + 4.0 + ph * 30.0 * ns, 0, TAU, 48, Color(bc, (1.0 - ph) * 0.55 * al), 2.0 * ns, true)
		draw_circle(bp, r + 3.5 * ns, Color(bc, al), true, -1.0, true)
		draw_circle(bp, r + 1.0 * ns, Color(S.NIGHT, al), true, -1.0, true)


func _branch(p: Dictionary, ns: float) -> void :
	var pts: PackedVector2Array = p.pts
	if pts.size() < 2: return
	var start_y: = float(p.get("start_y", pts[0].y))
	var grown: = 1000000000.0 if reveal > 100000000.0 else (reveal - start_y) * 2.4
	if grown <= 0.0: return
	var shown: = pts if grown >= float(p.cum[p.cum.size() - 1]) else cut(pts, p.cum, grown)
	if shown.size() < 2: return
	var moved: = _swapping(start_y)
	if moved: draw_set_transform(Vector2(swap_dx, 0))
	var fade: = swap_alpha if moved else 1.0
	var c: Color = p.color
	var dim: bool = p.get("dim", false)


	var a: = (0.4 if dim else 0.7) * fade
	var core: = c.darkened(0.12)
	draw_polyline(shown, Color(c, (0.05 if dim else 0.09) * fade), 14.0 * ns, true)
	draw_polyline(shown, Color(core, a), 3.6 * ns, true)
	if str(p.style) == "stub" and shown.size() == pts.size():

		var end: = pts[pts.size() - 1]
		var dir: = (end - pts[pts.size() - 2]).normalized()
		var side: = Vector2( - dir.y, dir.x) * 7.0 * ns
		draw_line(end - side, end + side, Color(core, a + 0.15), 3.0 * ns, true)
	if moved: draw_set_transform(Vector2.ZERO)

func _node(n: Dictionary) -> void :
	var pos: Vector2 = n.pos
	if _culled(pos.y): return
	var k: = clampf((reveal - pos.y + 12.0) / 46.0, 0.0, 1.0) if reveal < 100000000.0 else 1.0
	if k <= 0.0: return
	var moved: = _swapping(pos.y)
	if moved:
		draw_set_transform(Vector2(swap_dx, 0))
		k *= swap_alpha

	var pop: = 1.0 + 0.35 * sin(k * PI)
	var ns: = node_scale * pop
	var c: Color = n.color
	match str(n.kind):
		"done":
			S.draw_glow(self, pos, 22.0 * ns, Color(c, 0.5 * k))
			draw_circle(pos, 8.0 * ns, Color(c, k), true, -1.0, true)
			draw_circle(pos, 3.2 * ns, Color(1, 1, 1, 0.95 * k), true, -1.0, true)
		"junction":

			draw_circle(pos, 6.5 * ns, Color(S.NIGHT, k), true, -1.0, true)
			draw_arc(pos, 6.0 * ns, 0, TAU, 24, Color(c, 0.95 * k), 2.2 * ns, true)
			draw_circle(pos, 2.4 * ns, Color(c, k), true, -1.0, true)
		"route":
			draw_circle(pos, 5.0 * ns, Color(S.NIGHT, k), true, -1.0, true)
			draw_arc(pos, 4.5 * ns, 0, TAU, 20, Color(c, 0.9 * k), 1.8 * ns, true)
		"todo":
			draw_circle(pos, 8.5 * ns, Color(S.NIGHT, k), true, -1.0, true)
			draw_arc(pos, 7.5 * ns, 0, TAU, 32, Color(c, 0.75 * k), 2.2 * ns, true)
		"closed":
			draw_circle(pos, 6.0 * ns, Color(S.NIGHT, k), true, -1.0, true)
			draw_arc(pos, 5.5 * ns, 0, TAU, 24, Color(S.GHOST, 0.8 * k), 1.6 * ns, true)
		"tier":
			var tc: = S.tier_color(int(n.get("tier", 2)))
			var r: = Rect2(pos - Vector2(12, 12) * ns, Vector2(24, 24) * ns)
			draw_style_box(S.box(Color(S.NIGHT, k), int(8 * ns), Color(tc, 0.85 * k), int(max(1.0, 1.6 * ns))), r)
			draw_style_box(S.box(Color(tc, 0.16 * k), int(8 * ns)), r)
			G.draw_glyph(self, "lock", r.grow(-5.0 * ns), Color(tc.lightened(0.35), k), 1.6 * ns)
		"fork", "fork_closed":
			var closed: bool = str(n.kind) == "fork_closed"
			var fc: = Color(S.GHOST, 0.9 * k) if closed else Color(c, k)
			if not closed: S.draw_glow(self, pos, 34.0 * ns, Color(c, 0.45 * k))
			var s: = (13.0 if not closed else 9.0) * ns
			var diamond: = PackedVector2Array([pos + Vector2(0, - s), pos + Vector2(s, 0), pos + Vector2(0, s), pos + Vector2( - s, 0)])
			draw_colored_polygon(diamond, Color(S.NIGHT, k))
			diamond.append(diamond[0])
			draw_polyline(diamond, fc, 2.2 * ns, true)
			if not closed:
				G.draw_glyph(self, "fork", Rect2(pos - Vector2(7, 7) * ns, Vector2(14, 14) * ns), fc, 1.5 * ns)
		"end", "end_empty":
			var empty: bool = str(n.kind) == "end_empty"
			var ec: = Color(c, (0.45 if empty else 0.85) * k)
			draw_circle(pos, 13.0 * ns, Color(S.NIGHT, k), true, -1.0, true)
			if empty:
				_dashed_circle(pos, 12.0 * ns, ec, 1.6 * ns)
				G.draw_glyph(self, "pen", Rect2(pos - Vector2(7, 7) * ns, Vector2(14, 14) * ns), ec, 1.4 * ns)
			else:
				draw_arc(pos, 12.0 * ns, 0, TAU, 40, ec, 2.0 * ns, true)
				G.draw_glyph(self, "flag", Rect2(pos - Vector2(7, 7) * ns, Vector2(14, 14) * ns), ec, 1.5 * ns)
	if moved: draw_set_transform(Vector2.ZERO)



static func samples(p: Dictionary, gap: float) -> PackedVector2Array:
	var key: = "_s%d" % int(gap * 10.0)
	if p.has(key): return p[key]
	var pts: PackedVector2Array = p.pts
	var cum: PackedFloat32Array = p.cum
	var out: = PackedVector2Array()
	var d: = 0.0
	var i: = 1
	var total: float = cum[cum.size() - 1]
	while d <= total and i < pts.size():
		while i < pts.size() - 1 and cum[i] < d: i += 1
		var k: = (d - cum[i - 1]) / maxf(0.001, cum[i] - cum[i - 1])
		out.append(pts[i - 1].lerp(pts[i], clampf(k, 0.0, 1.0)))
		d += gap
	p[key] = out
	return out

func _dots(p: Dictionary, c: Color, gap: float, r: float) -> void :
	if c.a <= 0.003: return
	for q in samples(p, gap):
		if q.y > reveal: break
		if _culled(q.y, 10.0): continue
		draw_circle(q, r, c, true, -1.0, true)

func _dashes(p: Dictionary, c: Color, dash: float, gap: float, w: float) -> void :
	if c.a <= 0.003: return
	var q: = samples(p, (dash + gap) * 0.5)
	var i: = 0
	while i + 1 < q.size():
		if q[i].y > reveal: break
		if not _culled(q[i].y, 10.0): draw_line(q[i], q[i + 1], c, w, true)
		i += 2

func _dashed_circle(pos: Vector2, r: float, c: Color, w: float) -> void :
	for i in 12:
		var a: = i * TAU / 12.0
		draw_arc(pos, r, a, a + TAU / 24.0, 6, c, w, true)
