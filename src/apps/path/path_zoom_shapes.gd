# Zoom geometry/style primitives extracted from path_zoom.
# Static helpers called by src/apps/path/path_zoom.gd; behavior is identical to the original inline code.
extends RefCounted

const Canvas = preload("res://src/apps/path/path_canvas.gd")
const S = preload("res://src/apps/path/path_style.gd")

static func _row_top(host: PathZoom, r: Dictionary) -> float:
	return host._list.position.y + (r.row as Control).position.y

static func _row_bottom(host: PathZoom, r: Dictionary) -> float:
	return host._row_top(r) + (r.row as Control).size.y

static func _point(host: PathZoom, lane: int, r: Dictionary) -> Vector2:
	return Vector2(host._list.position.x + host._lane_x(lane), host._row_top(r) + float(r.anchor))

static func _step_done(host: PathZoom) -> bool:
	return str(host.step.get("status", "")) == "done"

static func _item_reached(host: PathZoom, it: Dictionary) -> bool:
	var seg: Dictionary = it.seg
	if str(it.type) == "photos": return int(seg.get("photos_unlocked", 0)) > 0
	return bool(seg.get("seen", false)) or not str(seg.get("taken", "")).is_empty() or bool(seg.get("waiting", false))

static func _lit_from(host: PathZoom, items: Array, i: int) -> bool:
	if host._step_done(): return true
	for j in range(i, items.size()):
		if host._item_reached(items[j]): return true
	return false

static func _merge(host: PathZoom, ends: Array) -> String:
	if ends.is_empty(): return "ahead"
	var all_dim:= true
	for e in ends:
		if str(e.style) == "lit": return "lit"
		if str(e.style) != "dim": all_dim = false
	return "dim" if all_dim else "ahead"

static func _style_into(host: PathZoom, incoming: String, lit_here: bool) -> String:
	if incoming == "lit": return "lit" if lit_here else "ahead"
	return incoming

static func _path(host: PathZoom, pts: PackedVector2Array, style: String, c: Color) -> void:
	if pts.size() < 2: return
	var p:= {"pts": pts, "cum": Canvas.measure(pts), "color": c, "start_y": pts[0].y}
	match style:
		"lit": p["style"] = "lit"
		"dim":
			p["style"] = "branch"
			p["dim"] = true
		_: p["style"] = "ahead"
	host._canvas.paths.append(p)
	if style == "lit" and pts[pts.size() - 1].y > host._last_lit.y: host._last_lit = pts[pts.size() - 1]

static func _node(host: PathZoom, pos: Vector2, kind: String, c: Color) -> void:
	host._canvas.nodes.append({"pos": pos, "kind": kind, "color": c, "tier": 0})

static func _s_curve(host: PathZoom, a: Vector2, b: Vector2) -> PackedVector2Array:
	var out:= PackedVector2Array()
	var mid:= (b.y - a.y) * 0.5
	var c1:= a + Vector2(0, mid)
	var c2:= b - Vector2(0, mid)
	for k in 17:
		var tt:= k / 16.0
		var u:= 1.0 - tt
		out.append(a * u * u * u + c1 * 3.0 * u * u * tt + c2 * 3.0 * u * tt * tt + b * tt * tt * tt)
	return out

static func _diverge(host: PathZoom, from: Vector2, to: Vector2) -> PackedVector2Array:
	if absf(from.x - to.x) < 0.5: return PackedVector2Array([from, to])
	var bend_end:= Vector2(to.x, minf(from.y + PathZoom.BEND, to.y))
	var out:= host._s_curve(from, bend_end)
	if to.y > bend_end.y + 0.5: out.append(to)
	return out

static func _converge(host: PathZoom, from: Vector2, to: Vector2) -> PackedVector2Array:
	if absf(from.x - to.x) < 0.5: return PackedVector2Array([from, to])
	var bend_start:= Vector2(from.x, maxf(from.y, to.y - PathZoom.BEND))
	var out:= PackedVector2Array([from]) if bend_start.y > from.y + 0.5 else PackedVector2Array()
	out.append_array(host._s_curve(bend_start, to))
	return out

static func _geo_items(host: PathZoom, items: Array, ends: Array, lane: int) -> Array:
	for i in items.size():
		var it: Dictionary = items[i]
		var seg: Dictionary = it.seg
		var lit_here:= host._lit_from(items, i)
		var into:= host._style_into(host._merge(ends), lit_here)
		var at:= host._point(lane, it.row)
		for e in ends:
			host._path(host._converge(e.p, at), host._style_into(str(e.style), lit_here), host.color)
		if str(it.type) == "photos":
			host._node(at, "done" if into == "lit" else ("closed" if into == "dim" else "todo"), host.color if into != "dim" else S.GHOST)
			ends = [{"p": at, "style": into}]
			continue

		var waiting:= bool(seg.get("waiting", false))
		var missed:= bool(seg.get("missed", false))
		if waiting: host._waiting_at = at
		else: host._node(at, "fork_closed" if into == "dim" or missed else "fork", host.color)
		if not host._splits(seg):
			var after:= into
			if into == "lit" and (waiting or not host._step_done() and not bool(seg.get("seen", false))): after = "ahead"
			ends = [{"p": at, "style": after}]
			continue
		var taken:= not str(seg.get("taken", "")).is_empty()
		var gathered: Array = []
		for opt in it.options:
			var o: Dictionary = opt.opt
			var oc: Color = opt.color
			var style:= "ahead"
			if into == "dim" or missed: style = "dim"
			elif bool(o.get("taken", false)): style = "lit" if into == "lit" else "ahead"
			elif taken: style = "dim"
			var op:= host._point(int(opt.lane), opt.row)
			host._path(host._diverge(at, op), style, oc)
			host._node(op, "done" if style == "lit" else ("closed" if style == "dim" else "todo"), oc if style != "dim" else S.GHOST)
			var sub:= host._geo_items(opt.items, [{"p": op, "style": style}], int(opt.lane))
			var joins:= str(seg.get("joins", "here"))
			if joins in ["end", "split"]:

				var done:= host._step_done()
				if opt.has("end_row"):
					var ep:= host._point(int(opt.lane), opt.end_row)
					for e in sub: host._path(host._converge(e.p, ep), host._style_into(str(e.style), done), oc)
					var est:= host._style_into(host._merge(sub), done)
					host._node(ep, "end", oc if est != "dim" else S.GHOST)
				else:
					for e in sub:
						var cap:= (e.p as Vector2) + Vector2(0, 30)
						host._path(PackedVector2Array([e.p, cap]), host._style_into(str(e.style), done), oc)
						host._node(cap, "end", oc if str(e.style) != "dim" else S.GHOST)
			else:
				for e in sub: gathered.append({"p": e.p, "style": e.style, "color": oc})
		match str(seg.get("joins", "here")):
			"here":
				var jp:= host._point(lane, it.join_row)
				for e in gathered: host._path(host._converge(e.p, jp), str(e.style), e.color)
				var st:= host._merge(gathered)
				host._node(jp, "junction", host.color if st != "dim" else S.GHOST)
				ends = [{"p": jp, "style": st}]
			"parent":
				ends = gathered
			_:
				ends = []
	return ends

static func _start_style(host: PathZoom) -> String:
	var status:= str(host.step.get("status", ""))
	if status in ["closed", "skipped"]: return "dim"
	if status == "done" or bool(host.step.get("here", false)): return "lit"
	for it in host._items:
		if host._item_reached(it): return "lit"
	return "ahead"