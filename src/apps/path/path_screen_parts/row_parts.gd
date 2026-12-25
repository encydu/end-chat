# Path row builders (routes, steps, forks, branches, options) extracted from PathScreen.
# Static helpers called by src/apps/path_screen.gd; behavior is identical to the original inline code.
extends RefCounted

const S = preload("res://src/apps/path/path_style.gd")
const G = preload("res://src/apps/path/path_glyph.gd")

static func _new_lane(host: PathScreen, plan_lane: Dictionary, pos: Vector2, width: float) -> Dictionary:
	var v:= S.vbox(22 if host.phone else 16)
	v.position = pos
	v.custom_minimum_size.x = width
	v.size.x = width
	host._content.add_child(v)
	var parent_ctrl: Control = null
	var parent_lane:= int(plan_lane.get("parent_lane", -1))
	if parent_lane >= 0 and parent_lane < host._lanes.size():
		var pl: Dictionary = host._lanes[parent_lane]

		var pr:= int(plan_lane.get("parent_row", -1))
		if pr >= 0 and pr < (pl.plan_map as Array).size(): parent_ctrl = (pl.plan_map[pr] as Dictionary).row
	var lane:= {"box": v, "col": 0 if parent_lane < 0 else -1, "plan": plan_lane, "rows": [], "plan_map": [], "width": width,
		"kind": str(plan_lane.get("kind", PathScreen.TRUNK)), "parent_row": parent_ctrl, "opt_index": int(plan_lane.get("option", -1)),
		"closed": bool(plan_lane.get("closed", false)), "index": host._lanes.size()}
	host._lanes.append(lane)
	if parent_lane >= 0:
		host._hits.append({"kind": "lane", "lane": lane.index, "node": v})
	return lane

static func _gutter(host: PathScreen) -> float:
	return 92.0 if host.phone else 58.0

static func _node_x(host: PathScreen) -> float:
	return 50.0 if host.phone else 28.0

static func _fill_lane(host: PathScreen, lane: Dictionary) -> void:
	for pr in (lane.plan as Dictionary).get("rows", []):
		var row: Dictionary = pr
		match str(row.kind):
			"route": host._route_row(lane, row)
			"step": host._step_row(lane, row)
			"fork", "fork_closed":
				host._fork_row(lane, row)
				if str(row.kind) == "fork": host._band_row(lane, row)
			"end", "end_empty": host._end_row(lane, row)

static func _add_row(host: PathScreen, lane: Dictionary, content: Control, kind: String, plan_row: Dictionary, anchor: float, extra: Dictionary = {}) -> Dictionary:
	var m:= MarginContainer.new()
	m.set_meta("path_row", true)
	m.add_theme_constant_override("margin_left", int(host._gutter()))
	m.add_theme_constant_override("margin_right", 16 if host.phone else 14)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(content)
	(lane.box as Control).add_child(m)
	var ck:= str(plan_row.get("color_kind", lane.kind))
	var row:= {"row": m, "lane": lane, "kind": kind, "anchor": anchor, "color": S.route_color(ck), "plan": plan_row,
		"lit": bool(plan_row.get("lit", false)), "closed": bool(plan_row.get("closed", false)),
		"here": bool(plan_row.get("here", false)), "tier": 0, "at": -1.0, "index": host._rows.size()}
	row.merge(extra, true)
	(lane.rows as Array).append(row)
	if kind != "band": (lane.plan_map as Array).append(row)
	host._rows.append(row)
	return row

static func _route_row(host: PathScreen, lane: Dictionary, pr: Dictionary) -> void:
	var c:= S.route_color(str(pr.color_kind))
	var closed:= bool(pr.closed)
	var v:= S.vbox(3)
	var top:= S.hbox(8)
	v.add_child(top)
	top.add_child(S.one_line(S.label(str(pr.name).to_upper(), 13 if host.phone else 12, S.GHOST if closed else c.lightened(0.3), 700, 2)))
	var meta:= HFlowContainer.new()
	meta.add_theme_constant_override("h_separation", 8)
	meta.add_theme_constant_override("v_separation", 4)
	meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(meta)
	if int(pr.steps_total) > 0:
		meta.add_child(S.label(host.t("steps") % [int(pr.steps_done), int(pr.steps_total)], 12, S.FAINT, 600))
		var cam:= S.hbox(5)
		cam.add_child(G.make("camera", 12, S.FAINT))
		cam.add_child(S.label("%d / %d" % [int(pr.photos_unlocked), int(pr.photos_total)], 12, S.FAINT, 600))
		meta.add_child(cam)
	if closed:
		meta.add_child(S.label("· " + host.t("route_closed"), 12, S.GHOST, 600))
	elif int(pr.tier) > 0:
		meta.add_child(host._tier_pill(int(pr.tier), 11))
	host._add_row(lane, v, "route", pr, 9.0)

static func _step_kind(host: PathScreen, pr: Dictionary) -> String:
	var s: Dictionary = pr.step
	if bool(pr.here): return "current"
	match str(s.get("status", "")):
		"done": return "done"
		"locked": return "tier"
		"closed", "skipped": return "closed"
	return "todo"

static func _step_row(host: PathScreen, lane: Dictionary, pr: Dictionary) -> void:
	var s: Dictionary = pr.step
	var kind:= host._step_kind(pr)
	var c:= S.route_color(str(pr.color_kind))
	var closed:= bool(pr.closed) or kind == "closed"
	var v:= S.vbox(6)
	var title_size:= 16 if host.phone else 14
	var photos_total:= int(s.get("photos_total", 0))
	var photos_open:= int(s.get("photos_unlocked", 0))
	var tier:= int(s.get("tier", 0))
	var row: Dictionary = {}
	match kind:
		"done":
			v.add_child(host._title_line(S.wrap(S.label(str(s.get("title", "")), title_size, S.DIM if closed else S.INK, 600), 2), s))
			var meta:= S.hbox(10)
			v.add_child(meta)
			if photos_total > 0:
				var cam:= S.hbox(5)
				cam.add_child(G.make("camera", 13, S.FAINT))
				var full:= photos_open >= photos_total
				cam.add_child(S.label("%d / %d" % [photos_open, photos_total], 12, S.DIM if full else S.WARM, 600))
				meta.add_child(cam)
				var tsz:= Vector2(30, 40)
				meta.add_child(host._thumb_row(s, tsz, mini(4, host._thumbs_that_fit(tsz.x, 5.0, 70.0)), 6))
			row = host._add_row(lane, v, "done", pr, 11.0 if host.phone else 10.0)
		"current":
			var status:= str(s.get("status", ""))
			var p:= S.panel(Color(c, 0.09), 22, 16, 14, Color(c, 0.55))
			var pv:= S.vbox(6)
			p.add_child(pv)
			var eye:= HFlowContainer.new()
			eye.add_theme_constant_override("h_separation", 8)
			eye.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pv.add_child(eye)
			eye.add_child(S.label(host.t("here").to_upper(), 13 if host.phone else 11, c.lightened(0.4), 700, 2))
			if status == "locked":
				eye.add_child(host._tier_pill(tier, 13 if host.phone else 11))
			else:
				eye.add_child(S.label("·", 13 if host.phone else 11, S.FAINT))
				eye.add_child(S.label((host.t("waiting") if status == "waiting" else host.t("in_progress")).to_upper(), 13 if host.phone else 11, S.FAINT, 700, 2))
			pv.add_child(host._title_line(S.wrap(S.label(str(s.get("title", "")), 22 if host.phone else 18, S.INK, 700), 2), s))
			if status == "locked":
				pv.add_child(S.wrap(S.label(host.t("reserved_here"), 13, S.DIM, 600), 2))
			for line in host._wait_lines(s):
				pv.add_child(S.wrap(S.label(line, 13, S.DIM, 600), 3))
			if photos_total > 0:
				var cam:= S.hbox(6)
				cam.add_child(G.make("camera", 14, S.DIM))
				cam.add_child(S.label(host.t("photos_of") % [photos_open, photos_total], 13, S.INK, 600))
				pv.add_child(cam)
				pv.add_child(S.spacer(2))
				var tsz:= Vector2(62, 82) if host.phone else Vector2(34, 46)
				pv.add_child(host._thumb_row(s, tsz, host._thumbs_that_fit(tsz.x, 10.0 if host.phone else 7.0, 32.0), 10 if host.phone else 7))
			v.add_child(p)
			row = host._add_row(lane, v, "current", pr, 26.0, {"tier": tier if status == "locked" else 0})
		_:
			var locked:= kind == "tier"
			var col:= S.GHOST if closed else (S.DIM if not locked else Color(S.DIM, 0.85))

			v.add_child(host._title_line(S.wrap(S.label(str(s.get("title", "")), title_size, col, 600), 2), s))
			var meta:= HFlowContainer.new()
			meta.add_theme_constant_override("h_separation", 8)
			meta.add_theme_constant_override("v_separation", 4)
			meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(meta)
			if locked: meta.add_child(host._tier_pill(tier, 13 if host.phone else 11))
			if str(s.get("status", "")) == "skipped":
				var tag:= S.panel(Color(1, 1, 1, 0.06), 99, 8, 2)
				tag.add_child(S.label(host.t("skipped"), 11, S.FAINT, 700))
				meta.add_child(tag)
			var cam:= S.hbox(5)
			cam.add_child(G.make("camera", 13, S.GHOST if closed else S.FAINT))
			cam.add_child(S.label(host.t("photos_n") % photos_total, 12, S.GHOST if closed else S.FAINT, 600))
			meta.add_child(cam)
			if host._only_on_step_fork(s) and str(s.get("status", "")) != "skipped" and kind != "closed":
				var tag:= S.panel(Color(1, 1, 1, 0.05), 99, 8, 2)
				tag.add_child(S.label(host.t("only_on"), 11, S.FAINT, 700))
				meta.add_child(tag)

			var by_line:= host._closed_by_line(s)
			if not by_line.is_empty():
				v.add_child(S.wrap(S.label(by_line, 12, S.FAINT, 600), 3))
			row = host._add_row(lane, v, "tier" if locked else ("closed" if closed else "todo"), pr, 11.0 if host.phone else 10.0, {"tier": tier})

	if not row.is_empty() and zoomable_step(s):
		host._hits.append({"kind": "step", "step": str(s.get("id", "")), "node": row.row})

static func _title_line(host: PathScreen, title: Label, s: Dictionary) -> Control:
	if not zoomable_step(s): return title
	var h:= S.hbox(8)
	h.add_child(title)
	var c:= S.FAINT
	if bool(s.get("subpaths", false)):
		var chip:= S.panel(Color(1, 1, 1, 0.06), 99, 7, 2, Color(1, 1, 1, 0.08))
		chip.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var cr:= S.hbox(4)
		chip.add_child(cr)
		cr.add_child(G.make("fork", 12, S.DIM))

		if host.phone: cr.add_child(S.label(host.t("zoom_chip"), 11, S.DIM, 700))
		h.add_child(chip)
	else:
		var chev:= G.make("chevron_right", 14, c)
		chev.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(chev)
	return h

static func zoomable_step(s: Dictionary) -> bool:
	return bool(s.get("subpaths", false)) or int(s.get("photos_total", 0)) > 0

static func _wait_lines(host: PathScreen, s: Dictionary) -> Array:
	var out: Array = []
	var waits: Variant = s.get("waits", [])
	if not (waits is Array): return out
	for raw in waits:
		if not (raw is Dictionary): continue
		var w: Dictionary = raw
		match str(w.get("kind", "")):
			"prologue": out.append(host.t("wait_prologue"))
			"girl":
				var titles: PackedStringArray = []
				for st in w.get("steps", []):
					if st is Dictionary and not str(st.get("title", "")).is_empty(): titles.append("« %s »" % str(st.title))
				var line:= host.t("wait_girl") % str(w.get("name", ""))
				if not titles.is_empty(): line += " : " + ", ".join(titles)
				out.append(line)
			_: out.append(host.t("wait_story"))
	return out

static func _only_on_step_fork(host: PathScreen, s: Dictionary) -> bool:
	var only: Variant = s.get("only_on", {})
	if not (only is Dictionary) or (only as Dictionary).is_empty(): return false
	for f in host._girl.get("forks", []):
		if str((f as Dictionary).get("id", "")) == str(only.get("fork", "")):
			return str(f.get("kind", "route")) == "step"
	return false

static func _closed_by_line(host: PathScreen, s: Dictionary) -> String:
	var by: Variant = s.get("closed_by", [])
	if by is Dictionary: by = [by]
	if not (by is Array) or (by as Array).is_empty(): return ""
	var names: PackedStringArray = []
	for raw in by:
		if raw is Dictionary and str(raw.get("kind", "")) == "girl" and not str(raw.get("name", "")).is_empty():
			names.append(str(raw.name))
	if names.is_empty(): return host.t("ending_blocked")
	return host.t("closed_by") % " / ".join(names)

static func _thumbs_that_fit(host: PathScreen, w: float, gap: float, reserved: float) -> int:
	var lane_w:= host.W if host.phone else 286.0
	var avail:= lane_w - host._gutter() - (16.0 if host.phone else 14.0) - reserved - 34.0
	return clampi(int(floor((avail + gap) / (w + gap))), 1, 6)

static func _thumb_row(host: PathScreen, s: Dictionary, sz: Vector2, max_n: int, radius: float) -> HBoxContainer:
	var h:= S.hbox(5 if sz.x < 40 else 8)
	var photos: Array = s.get("photos", [])
	var n:= mini(photos.size(), max_n)
	for i in n:
		var ph: Dictionary = photos[i]
		if str(ph.get("state", "")) == "unlocked" and not str(ph.get("path", "")).is_empty():
			h.add_child(host._thumb(str(ph.path), sz, radius))
		else:
			h.add_child(host._glass_tile(sz, radius, str(ph.get("state", "")) == "locked"))
	if photos.size() > max_n:
		h.add_child(S.label("+%d" % (photos.size() - max_n), 12, S.FAINT, 700))
	return h

static func _thumb(host: PathScreen, path: String, sz: Vector2, radius: float) -> Control:
	var holder:= Control.new()
	holder.custom_minimum_size = sz
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var acc:= host._accent
	holder.draw.connect( func() -> void:
		holder.draw_style_box(S.box(S.NIGHT_2.lerp(acc, 0.12), int(radius)), Rect2(Vector2.ZERO, sz))

		if holder.has_meta("missing"):
			holder.draw_style_box(S.box(S.NIGHT_2.lerp(acc, 0.16), int(radius), Color(1, 1, 1, 0.1)), Rect2(Vector2.ZERO, sz))
			var gl:= minf(sz.x, sz.y) * 0.42
			G.draw_glyph(holder, "camera", Rect2((sz - Vector2(gl, gl)) * 0.5, Vector2(gl, gl)), Color(1, 1, 1, 0.35), maxf(1.2, gl / 9.0)))
	var tr:= TextureRect.new()
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.size = sz
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.rounded(tr, sz, radius)
	holder.add_child(tr)
	host._lazy.append({"node": tr, "path": path})
	return holder

static func _glass_tile(host: PathScreen, sz: Vector2, radius: float, locked: bool) -> Control:
	var c:= Control.new()
	c.custom_minimum_size = sz
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var acc:= host._accent
	c.draw.connect( func() -> void:
		c.draw_style_box(S.box(S.NIGHT_2.lerp(acc, 0.16), int(radius), Color(1, 1, 1, 0.1)), Rect2(Vector2.ZERO, sz))
		S.draw_glow(c, sz * Vector2(0.35, 0.3), minf(sz.x, sz.y) * 0.45, Color(acc, 0.22))
		S.draw_glow(c, sz * Vector2(0.7, 0.75), minf(sz.x, sz.y) * 0.4, Color(Color("ff5fa2"), 0.12))
		var gl:= minf(sz.x, sz.y) * 0.42
		G.draw_glyph(c, "lock" if locked else "camera", Rect2((sz - Vector2(gl, gl)) * 0.5, Vector2(gl, gl)), Color(1, 1, 1, 0.35), maxf(1.2, gl / 9.0)))
	return c

static func _end_row(host: PathScreen, lane: Dictionary, pr: Dictionary) -> void:
	var empty:= str(pr.kind) == "end_empty"
	var c:= S.route_color(str(pr.color_kind))
	var v:= S.vbox(3)
	if empty:
		v.add_child(S.label(str(pr.get("name", "")), 15 if host.phone else 14, S.DIM, 700))
		v.add_child(S.wrap(S.label(host.t("end_unwritten"), 12, S.FAINT, 600), 2))
	else:
		v.add_child(S.wrap(S.label(host.t("end_written"), 15 if host.phone else 13, S.GHOST if bool(pr.closed) else c.lightened(0.3), 700), 2))
	host._add_row(lane, v, "end_empty" if empty else "end", pr, 12.0)

static func _fork_row(host: PathScreen, lane: Dictionary, pr: Dictionary) -> void:
	var options: Array = pr.options
	var c:= S.route_color(str(pr.color_kind))
	var v:= S.vbox(8)
	if str(pr.kind) == "fork_closed":
		v.add_child(S.wrap(S.label(host.t("junction") % options.size(), 13 if host.phone else 12, S.GHOST, 600), 2))
		host._add_row(lane, v, "fork_closed", pr, 9.0)
		return
	var here:= bool(pr.here)
	var taken:= bool(pr.taken)
	var reached:= bool(pr.reached)
	var p:= S.panel(Color(c, 0.08) if here else Color(1, 1, 1, 0.045), 22, 14 if host.phone else 12, 14 if host.phone else 12,
		Color(c, 0.55) if here else Color(1, 1, 1, 0.1))
	var pv:= S.vbox(8)
	p.add_child(pv)
	v.add_child(p)
	var eyebrow:= host.t("your_choice") if taken else host.t("choice_ahead")
	if here: eyebrow = host.t("here") + " · " + host.t("choice_ahead")
	pv.add_child(S.wrap(S.label(eyebrow.to_upper(), 11, S.CHOICE if taken or here else S.DIM, 700, 2), 2))
	if bool(pr.get("missed", false)):
		pv.add_child(S.wrap(S.label(host.t("missed"), 13, S.DIM, 600), 3))
	if not reached:
		var n:= 0
		var seen:= {}
		for o in options:
			for tg in o.targets:
				if not seen.has(str(tg.route)):
					seen[str(tg.route)] = true
					n += 1
		pv.add_child(S.label(host.t("routes_n") % n if n > 1 else host.t("choices_n") % options.size(), 13, S.FAINT, 600))
	var opts: Array = []
	for o in options:
		var orow:= host._option_row(o, pr)
		pv.add_child(orow)
		opts.append(orow)
		host._hits.append({"kind": "option", "fork": str(pr.fork), "index": int(o.index), "node": orow})
	host._add_row(lane, v, "fork", pr, 22.0 if host.phone else 20.0, {"opts": opts})

static func _band_gap(host: PathScreen) -> float:
	return 50.0 if host.phone else 48.0

static func _band_row(host: PathScreen, lane: Dictionary, pr: Dictionary) -> void:
	var options: Array = pr.options
	var with_lane:= options.filter( func(o): return bool(o.lane))
	if with_lane.is_empty(): return

	var by_route:= {}
	for o in with_lane:
		var key:= host._route_key(o)
		if not by_route.has(key) or int(o.index) == int(pr.focus): by_route[key] = int(o.index)
	var others: Array = []
	var focused: Dictionary = {}
	for o in with_lane:
		if int(by_route[host._route_key(o)]) != int(o.index): continue
		if int(o.index) == int(pr.focus): focused = o
		else: others.append(o)
	if others.is_empty(): return
	var gap:= host._band_gap()
	var band:= Control.new()
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.custom_minimum_size = Vector2(0, PathScreen.BAND_TOP + gap * (others.size() + (1 if not focused.is_empty() else 0)) + 6.0)
	var pills: Array = []
	var infos: Array = []
	for o in others:
		var pill:= host._branch_pill(o, pr, false)
		band.add_child(pill)
		pills.append(pill)
		infos.append(host._branch_info(o, pr))
		host._hits.append({"kind": "option", "fork": str(pr.fork), "index": int(o.index), "node": pill})
	var focus_pill: Control = null
	if not focused.is_empty():
		focus_pill = host._branch_pill(focused, pr, true)
		band.add_child(focus_pill)
	host._place_band_pills(pills, focus_pill)
	var focused_taken:= not focused.is_empty() and bool(focused.taken)
	var row:= {"kind": "band", "fork": str(pr.fork), "color_kind": str(pr.color_kind), "closed": bool(pr.closed),
		"lit": bool(pr.lit) and focused_taken, "here": false}
	host._add_row(lane, band, "band", row, 6.0, {"pills": pills, "infos": infos, "others": others,
		"focus_pill": focus_pill, "focus_info": host._branch_info(focused, pr) if not focused.is_empty() else {}})

static func _route_key(host: PathScreen, o: Dictionary) -> String:
	return ",".join((o.targets as Array).map( func(tg): return str(tg.route)))

static func _place_band_pills(host: PathScreen, pills: Array, focus_pill: Control) -> void:
	var gap:= host._band_gap()
	var all:= pills.duplicate()
	if focus_pill != null: all.append(focus_pill)
	for k in all.size():
		var c:= all[k] as Control
		c.reset_size()
		c.position = Vector2(10.0, PathScreen.BAND_TOP + gap * (k + 0.5) - c.size.y * 0.5)

static func _branch_info(host: PathScreen, o: Dictionary, pr: Dictionary) -> Dictionary:
	var color:= S.FAINT
	var state:= ""
	for tg in o.targets:
		if str(tg.note) != "": continue
		color = S.route_color(str(tg.color_kind))
		state = str(tg.get("state", ""))
		break
	var dim:= bool(pr.closed) or state == "closed" or (bool(pr.taken) and not bool(o.taken))
	return {"color": color, "state": state, "dim": dim, "index": int(o.index)}

static func _branch_pill(host: PathScreen, o: Dictionary, pr: Dictionary, focused: bool) -> Control:
	var info:= host._branch_info(o, pr)
	var color: Color = info.color
	var names: PackedStringArray = []
	var steps:= 0
	var tier:= 0
	for tg in o.targets:
		if str(tg.note) != "": continue
		names.append(str(tg.name))
		steps += int(tg.steps)
		tier = maxi(tier, int(tg.tier))
	var pill:= S.panel(S.NIGHT_2.lerp(color, 0.2 if focused else 0.08), 99, 11, 6, Color(color, 0.8 if focused else 0.4))
	pill.set_meta("branch_pill", true)
	pill.custom_minimum_size.y = PathScreen.BRANCH_PILL_HEIGHT
	var h:= S.hbox(6)
	h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_child(h)
	if bool(o.taken):
		h.add_child(G.make("check", 13, color.lightened(0.4)))
	else:
		h.add_child(G.make("dot", 11, color))
	var fs:= 14 if host.phone else 13
	h.add_child(S.label(" · ".join(names), fs, color.lightened(0.45) if not bool(info.dim) else Color(color.lightened(0.3), 0.75), 700))
	if steps > 0: h.add_child(S.label(host.t("steps_n") % steps, fs - 2, S.FAINT, 600))
	if tier > 0 and not bool(info.dim): h.add_child(G.make("lock", fs - 1, S.tier_color(tier).lightened(0.3)))
	if host.phone and not focused and not bool(pr.taken) and not bool(pr.closed): h.add_child(G.make("chevron_right", fs, S.FAINT))
	return pill

static func _option_row(host: PathScreen, o: Dictionary, pr: Dictionary) -> Control:
	var targets: Array = o.targets
	var reached:= bool(pr.reached)
	var is_taken:= bool(o.taken)
	var fork_taken:= bool(pr.taken)
	var focused:= int(pr.focus) == int(o.index) and not fork_taken and bool(o.lane)
	var main:= S.route_color(str(targets[0].color_kind)) if not targets.is_empty() else S.FAINT
	var bg:= Color(main, 0.14) if is_taken else (Color(main, 0.07) if focused else Color(1, 1, 1, 0.03))
	var border:= Color(main, 0.6) if is_taken else (Color(main, 0.35) if focused else Color(1, 1, 1, 0.08))
	var p:= S.panel(bg, 14, 12, 10, border)
	var h:= S.hbox(10)
	p.add_child(h)
	if reached:
		var mark:= Control.new()
		mark.custom_minimum_size = Vector2(22, 22)
		mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.draw.connect( func() -> void:
			if is_taken:
				mark.draw_circle(Vector2(11, 11), 10, main, true, -1.0, true)
				G.draw_glyph(mark, "check", Rect2(4, 4, 14, 14), S.NIGHT, 2.0)
			else:
				mark.draw_arc(Vector2(11, 11), 9, 0, TAU, 32, Color(S.FAINT, 0.7), 1.6, true))
		h.add_child(mark)
	var v:= S.vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)

	if o.has("label"):
		v.add_child(S.wrap(S.label("« %s »" % str(o.label).trim_prefix("« ").trim_suffix(" »"), 15 if host.phone else 13,
			S.INK if is_taken or not fork_taken else S.DIM, 600), 3))
	var rr:= HFlowContainer.new()
	rr.add_theme_constant_override("h_separation", 8)
	rr.add_theme_constant_override("v_separation", 4)
	rr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(rr)
	var arrow:= S.hbox(6)
	if reached: arrow.add_child(G.make("arrow_right", 13, S.FAINT))
	var steps:= 0
	var photos:= 0
	var tier:= 0
	if targets.is_empty():
		var what:= host.t("same_route")
		if bool(o.ends): what = host.t("no_follow")
		elif int(o.get("skips", 0)) > 0: what = (host.t("skips_one") if int(o.skips) == 1 else host.t("skips_n") % int(o.skips))
		arrow.add_child(S.label(what, 13, S.FAINT, 600))
	rr.add_child(arrow)

	var first:= true
	for tg in targets:
		var rc:= S.route_color(str(tg.color_kind))
		var dim:= str(tg.note) != "" or (fork_taken and not is_taken)
		var piece: HBoxContainer = arrow if first else S.hbox(6)
		first = false
		piece.add_child(G.make("dot", 11, rc if not dim else Color(rc, 0.55)))
		piece.add_child(S.label(str(tg.name), 13, rc.lightened(0.35) if not dim else Color(rc.lightened(0.2), 0.7), 700))
		if str(tg.note) == "unwritten": piece.add_child(S.label("· " + host.t("route_unwritten"), 12, S.FAINT, 600))
		elif str(tg.note) == "elsewhere": piece.add_child(S.label("· " + host.t("elsewhere"), 12, S.FAINT, 600))
		else:
			steps += int(tg.steps)
			photos += int(tg.photos)
			tier = maxi(tier, int(tg.tier))
		if piece != arrow: rr.add_child(piece)
	if steps > 0:
		var meta:= S.hbox(5)
		meta.add_child(S.label(host.t("steps_n") % steps, 12, S.FAINT, 600))
		meta.add_child(S.label("·", 12, S.GHOST))
		meta.add_child(G.make("camera", 12, S.FAINT))
		meta.add_child(S.label(str(photos), 12, S.FAINT, 600))
		rr.add_child(meta)
	if tier > 0: rr.add_child(host._tier_pill(tier, 11))
	if fork_taken and not is_taken:

		var tag:= S.panel(Color(1, 1, 1, 0.06), 99, 8, 2)
		tag.add_child(S.label(host.t("not_taken"), 11, S.FAINT, 700))
		rr.add_child(tag)
	elif not fork_taken and bool(o.lane):
		h.add_child(G.make("chevron_right", 16, S.FAINT))
	return p