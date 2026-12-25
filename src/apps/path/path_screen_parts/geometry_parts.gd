# Path geometry/graph plotting helpers extracted from PathScreen.
# Static helpers called by src/apps/path_screen.gd; behavior is identical to the original inline code.
extends RefCounted

const Canvas = preload("res://src/apps/path/path_canvas.gd")
const S = preload("res://src/apps/path/path_style.gd")

static func _row_top(host: PathScreen, r: Dictionary) -> float:
	return ((r.lane as Dictionary).box as Control).position.y + (r.row as Control).position.y

static func _row_info(host: PathScreen, ctrl: Control) -> Dictionary:
	for r in host._rows:
		if r.row == ctrl: return r
	return {}

static func _pos_in_content(host: PathScreen, ctrl: Control) -> Vector2:
	var p:= Vector2.ZERO
	var n: Node = ctrl
	while n != null and n != host._content:
		if n is Control:
			var c:= n as Control

			p += Vector2(0.0, c.position.y) if c.has_meta("path_row") else c.position
		n = n.get_parent()
	return p

static func _option_anchor(host: PathScreen, r: Dictionary, index: int) -> Vector2:
	var opts: Array = r.get("opts", [])
	if index < 0 or index >= opts.size(): return Vector2.ZERO
	var ctrl:= opts[index] as Control
	var pos:= host._pos_in_content(ctrl)
	return Vector2(pos.x + ctrl.size.x + 4.0, pos.y + ctrl.size.y * 0.5)

static func _row_point(host: PathScreen, lane: Dictionary, r: Dictionary) -> Vector2:
	return Vector2((lane.box as Control).position.x + host._node_x(), host._row_top(r) + float(r.anchor))

static func _band_of(host: PathScreen, fork_row: Dictionary) -> Dictionary:
	var rows: Array = (fork_row.lane as Dictionary).rows
	var i:= host._index_in(rows, fork_row)
	if i >= 0 and i + 1 < rows.size() and str(rows[i + 1].kind) == "band": return rows[i + 1]
	return {}

static func _index_in(host: PathScreen, rows: Array, row: Dictionary) -> int:
	for j in rows.size():
		if is_same(rows[j], row): return j
	return -1

static func _geometry(host: PathScreen) -> void:

	var col_w:= 336.0
	var col_bottoms:= {}
	for lane in host._lanes:
		if lane.parent_row == null: continue
		var pr:= host._row_info(lane.parent_row)
		if pr.is_empty(): continue
		var start_y: float = host._row_top(pr) + (pr.row as Control).size.y + 40.0
		var band:= host._band_of(pr)
		if not band.is_empty(): start_y = host._row_top(band) + (band.row as Control).size.y + 30.0
		var col:= 1
		while col_bottoms.has(col) and float(col_bottoms[col]) > start_y - 20.0: col += 1
		lane.col = col
		(lane.box as Control).position = Vector2(14 + col * col_w, start_y)
		col_bottoms[col] = start_y + (lane.box as Control).size.y

	if not host.phone:
		for r in host._rows:
			if str(r.kind) != "band": continue
			var fork_row: Dictionary = r.lane.rows[host._index_in(r.lane.rows, r) - 1]
			var order: Array = []
			for k in (r.pills as Array).size():
				var lane_k:= host._lane_for(fork_row, int((r.infos as Array)[k].index))
				order.append({"k": k, "col": int(lane_k.col) if not lane_k.is_empty() else 0})
			order.sort_custom( func(a, b): return int(a.col) > int(b.col))
			var pills: Array = []
			var infos: Array = []
			for e in order:
				pills.append(r.pills[int(e.k)])
				infos.append(r.infos[int(e.k)])
			r.pills = pills
			r.infos = infos
			host._place_band_pills(pills, r.focus_pill)
	host._canvas.paths.clear()
	host._canvas.nodes.clear()
	host._canvas.beacon = {}
	host._lit_total = 0.0
	host._beacon_y = -1.0
	host._reveal_top = 1000000000.0
	var bottom:= 0.0
	host._lanes_w = 0.0
	for lane in host._lanes:
		var box:= lane.box as Control
		host._lanes_w = maxf(host._lanes_w, box.position.x + box.size.x)
		var rows: Array = lane.rows
		if rows.is_empty(): continue
		var main:= int(lane.col) == 0
		var at: Array = []
		var last_lit:= -1
		for i in rows.size():
			var r: Dictionary = rows[i]
			at.append(host._row_point(lane, r))
			if main and bool(r.lit): last_lit = i
			bottom = maxf(bottom, host._row_top(r) + (r.row as Control).size.y)
		if main: host._reveal_top = minf(host._reveal_top, (at[0] as Vector2).y - 40.0)

		if lane.parent_row != null:
			var pr:= host._row_info(lane.parent_row)
			if not pr.is_empty() and host._band_of(pr).is_empty():

				var from:= host._row_point(pr.lane, pr)
				var oc:= host._option_anchor(pr, int(lane.opt_index))
				var conn: PackedVector2Array
				if oc != Vector2.ZERO:
					conn = host._bezier_h(oc, at[0])
					from = oc
				else:
					conn = host._branch_curve(from, host._row_top(pr) + (pr.row as Control).size.y + 10.0, at[0])
				host._canvas.paths.append({"pts": conn, "cum": Canvas.measure(conn), "color": (rows[0] as Dictionary).color,
					"style": "branch", "dim": bool(lane.closed), "start_y": from.y})

		var lit:= PackedVector2Array()
		var groups: Array = []
		for i in range(1, at.size()):
			var r: Dictionary = rows[i]
			var prev: Dictionary = rows[i - 1]

			var seg:= host._segment(at[i - 1], at[i], i, false) if str(r.kind) != "band" and str(prev.kind) != "band"\
			else PackedVector2Array([at[i - 1], at[i]])
			var style:= "branch"
			if main:
				if i <= last_lit:
					lit.append_array(seg if lit.is_empty() else seg.slice(1))
					continue
				style = "closed" if bool(r.closed) else "ahead"
			var dim:= not main and (bool(lane.closed) or bool(r.closed))
			if groups.is_empty() or str(groups[-1].style) != style or not (groups[-1].color as Color).is_equal_approx(r.color) or bool(groups[-1].dim) != dim:
				groups.append({"style": style, "color": r.color, "pts": seg, "dim": dim})
			else:

				var grown: PackedVector2Array = groups[-1].pts
				grown.append_array(seg.slice(1))
				groups[-1].pts = grown
		if lit.size() > 1:
			var lit_cum:= Canvas.measure(lit)
			host._canvas.paths.append({"pts": lit, "cum": lit_cum, "color": (rows[last_lit] as Dictionary).color, "style": "lit", "motes": true})
			host._lit_total = maxf(host._lit_total, lit_cum[lit_cum.size() - 1])
		for gr in groups:
			var pts: PackedVector2Array = gr.pts
			if pts.size() > 1:
				host._canvas.paths.append({"pts": pts, "cum": Canvas.measure(pts), "color": gr.color, "style": gr.style,
					"dim": gr.dim, "start_y": pts[0].y})

		for i in rows.size():
			var r: Dictionary = rows[i]
			var has_band:= str(r.kind) == "fork" and not host._band_of(r).is_empty()
			if bool(r.here) and main:
				host._avatar.position = (at[i] as Vector2) - host._avatar.size * 0.5
				host._avatar_x = host._avatar.position.x
				host._canvas.beacon = {"pos": at[i], "color": (r.color as Color).lerp(Color.WHITE, 0.15), "alpha": 1.0}
				host._beacon_y = (at[i] as Vector2).y
				continue
			if has_band: continue
			var nc: Color = r.color
			if bool(r.closed) or ( not main and bool(lane.closed)): nc = S.GHOST
			var nk:= "fork" if str(r.kind) == "band" else str(r.kind)
			host._canvas.nodes.append({"pos": at[i], "kind": nk, "color": nc, "tier": int(r.tier)})

		for i in rows.size():
			var r: Dictionary = rows[i]
			if str(r.kind) == "band": host._band_branches(lane, rows, at, i)
			if str(r.kind) == "fork": host._fork_extras(rows, at, i)
	if host._swap_from >= 0 and host._swap_from < host._rows.size():
		var sr: Dictionary = host._rows[host._swap_from]
		host._swap_y = host._row_top(sr) + (sr.row as Control).size.y

	host._content_h = bottom + 180.0
	host._content.size.y = host._content_h
	host._content.size.x = maxf(host._content.size.x, host._lanes_w + 20.0)
	host._canvas.size = host._content.size

static func _lane_for(host: PathScreen, fork_row: Dictionary, option_index: int) -> Dictionary:
	for l in host._lanes:
		if l.parent_row == fork_row.row and int(l.opt_index) == option_index: return l
	return {}

static func _band_branches(host: PathScreen, lane: Dictionary, rows: Array, at: Array, i: int) -> void:
	var r: Dictionary = rows[i]
	var node: Vector2 = at[i]
	var fork_row: Dictionary = rows[i - 1] if i > 0 else {}
	var pills: Array = r.pills
	for k in pills.size():
		var c:= pills[k] as Control
		var info: Dictionary = (r.infos as Array)[k]
		var p:= host._pos_in_content(c)
		var y:= p.y + c.size.y * 0.5
		var end:= Vector2(p.x - 4.0, y)
		var bend:= Vector2(node.x + 30.0, y)
		var pts:= PackedVector2Array()
		var c1:= node + Vector2(12.0, (y - node.y) * 0.3)
		var c2:= bend - Vector2(16.0, 0.0)
		for q in 21:
			var tt:= q / 20.0
			var u:= 1.0 - tt
			pts.append(node * u * u * u + c1 * 3.0 * u * u * tt + c2 * 3.0 * u * tt * tt + bend * tt * tt * tt)
		pts.append(end)
		host._canvas.paths.append({"pts": pts, "cum": Canvas.measure(pts), "color": info.color, "style": "branch",
			"dim": bool(info.dim), "start_y": node.y})
		if host.phone or fork_row.is_empty(): continue
		var target:= host._lane_for(fork_row, int(info.index))
		if target.is_empty() or (target.rows as Array).is_empty(): continue
		var first: Vector2 = host._row_point(target, target.rows[0])
		var from:= Vector2(p.x + c.size.x + 4.0, y)
		var corner:= Vector2(first.x - 26.0, y)
		var run:= PackedVector2Array([from, corner])
		var d1:= corner + Vector2(20.0, 0.0)
		var d2:= first - Vector2(0.0, maxf(20.0, (first.y - y) * 0.5))
		for q in range(1, 21):
			var tt:= q / 20.0
			var u:= 1.0 - tt
			run.append(corner * u * u * u + d1 * 3.0 * u * u * tt + d2 * 3.0 * u * tt * tt + first * tt * tt * tt)
		host._canvas.paths.append({"pts": run, "cum": Canvas.measure(run), "color": info.color, "style": "branch",
			"dim": bool(info.dim), "start_y": node.y})
	var fp: Control = r.focus_pill
	if fp != null:
		var p:= host._pos_in_content(fp)
		var y:= p.y + fp.size.y * 0.5
		var tick:= PackedVector2Array([Vector2(node.x, y), Vector2(p.x - 4.0, y)])
		var finfo: Dictionary = r.focus_info
		host._canvas.paths.append({"pts": tick, "cum": Canvas.measure(tick), "color": finfo.get("color", r.color), "style": "branch",
			"dim": false, "start_y": node.y})

static func _fork_extras(host: PathScreen, rows: Array, at: Array, i: int) -> void:
	var r: Dictionary = rows[i]
	var pr: Dictionary = r.plan
	var from: Vector2 = at[i]

	if i + 1 < rows.size() and str((rows[i + 1] as Dictionary).kind) == "band": from = at[i + 1]
	var taken:= bool(pr.taken)
	for o in pr.options:

		var skip: Array = o.get("skip_ids", [])
		if skip.is_empty(): continue
		var land:= -1
		var seen_skip:= false
		for j in range(i + 1, rows.size()):
			var rj: Dictionary = rows[j]
			if str((rj.plan as Dictionary).get("kind", "")) != "step": continue
			if skip.has(str((rj.plan as Dictionary).step.get("id", ""))):
				seen_skip = true
				continue
			if seen_skip:
				land = j
				break
		if land < 0: continue

		var to: Vector2 = at[land] - Vector2(0.0, 52.0 if bool((rows[land] as Dictionary).here) else 30.0)
		host._canvas.nodes.append({"pos": to, "kind": "junction", "color": r.color, "tier": 0})

		var bulge:= (host._gutter() - host._node_x()) * (0.5 if host.phone else 0.72)
		var by:= PackedVector2Array()
		for k in 33:
			var tt:= k / 32.0
			var u:= 1.0 - tt
			var c1:= from + Vector2(bulge * 1.33, (to.y - from.y) * 0.2)
			var c2:= to + Vector2(bulge * 1.33, - (to.y - from.y) * 0.2)
			by.append(from * u * u * u + c1 * 3.0 * u * u * tt + c2 * 3.0 * u * tt * tt + to * tt * tt * tt)
		host._canvas.paths.append({"pts": by, "cum": Canvas.measure(by), "color": r.color, "style": "branch",
			"dim": taken and not bool(o.taken), "start_y": from.y})

static func _branch_curve(host: PathScreen, from: Vector2, under: float, to: Vector2) -> PackedVector2Array:
	var out:= PackedVector2Array()
	var down:= Vector2(from.x, maxf(from.y + 4.0, under))
	for k in 6: out.append(from.lerp(down, k / 5.0))
	var c1:= down + Vector2(0, 46)
	var c2:= to - Vector2(0, maxf(40.0, (to.y - down.y) * 0.5))
	for k in range(1, 29):
		var tt:= k / 28.0
		var u:= 1.0 - tt
		out.append(down * u * u * u + c1 * 3.0 * u * u * tt + c2 * 3.0 * u * tt * tt + to * tt * tt * tt)
	return out

static func _segment(host: PathScreen, a: Vector2, b: Vector2, i: int, curved: bool) -> PackedVector2Array:
	if curved or absf(a.x - b.x) > 2.0: return host._bezier(a, b, true)
	return host._wiggle(a, b, i)

static func _bezier_h(host: PathScreen, a: Vector2, b: Vector2) -> PackedVector2Array:
	var out:= PackedVector2Array()
	var c1:= a + Vector2(maxf(30.0, (b.x - a.x) * 0.9), 0)
	var c2:= b - Vector2(0, maxf(30.0, (b.y - a.y) * 0.6))
	for k in 25:
		var tt:= k / 24.0
		var u:= 1.0 - tt
		out.append(a * u * u * u + c1 * 3.0 * u * u * tt + c2 * 3.0 * u * tt * tt + b * tt * tt * tt)
	return out

static func _wiggle(host: PathScreen, a: Vector2, b: Vector2, i: int) -> PackedVector2Array:
	var out:= PackedVector2Array()
	var amp:= (9.0 if host.phone else 6.0) * (1.0 if i % 2 == 0 else -1.0)
	var mid:= (a + b) * 0.5 + Vector2(amp, 0)
	for k in 13:
		var tt:= k / 12.0
		out.append(a.lerp(mid, tt).lerp(mid.lerp(b, tt), tt))
	return out

static func _bezier(host: PathScreen, a: Vector2, b: Vector2, down_first: bool) -> PackedVector2Array:
	var out:= PackedVector2Array()
	var c1:= a + Vector2(0, (b.y - a.y) * 0.55) if down_first else a + Vector2(0, 60)
	var c2:= b - Vector2(0, (b.y - a.y) * 0.45) if down_first else b + Vector2(40, -60)
	for k in 25:
		var tt:= k / 24.0
		var u:= 1.0 - tt
		out.append(a * u * u * u + c1 * 3.0 * u * u * tt + c2 * 3.0 * u * tt * tt + b * tt * tt * tt)
	return out

static func _closest_arc(host: PathScreen, pts: PackedVector2Array, cum: PackedFloat32Array, p: Vector2) -> float:
	var best:= 0.0
	var bd:= 1000000000.0
	for i in pts.size():
		var d:= pts[i].distance_squared_to(p)
		if d < bd:
			bd = d
			best = cum[i]
	return best