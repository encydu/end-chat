# Zoom row builders extracted from path_zoom.
# Static helpers called by src/apps/path/path_zoom.gd; behavior is identical to the original inline code.
extends RefCounted

const S = preload("res://src/apps/path/path_style.gd")
const G = preload("res://src/apps/path/path_glyph.gd")

static func _build_items(host: PathZoom, segs: Array, lane: int) -> Array:
	var out: Array = []
	for raw in segs:
		var seg: Dictionary = raw
		if str(seg.get("kind", "")) == "photos":
			if int(seg.get("photos_total", 0)) <= 0: continue
			out.append({"type": "photos", "seg": seg, "lane": lane, "row": host._photos_row(seg, lane)})
		elif str(seg.get("kind", "")) == "choice":
			out.append(host._build_choice(seg, lane))
	return out

static func _build_choice(host: PathZoom, seg: Dictionary, lane: int) -> Dictionary:
	var item:= {"type": "choice", "seg": seg, "lane": lane, "options": [], "row": host._choice_row(seg, lane)}
	if not host._splits(seg): return item
	var joins:= str(seg.get("joins", "here"))
	var offset:= lane
	for raw in seg.get("options", []):
		var o: Dictionary = raw
		var opt:= {"opt": o, "lane": offset, "color": host._option_color(seg, o), "items": []}
		opt["row"] = host._option_row(seg, o, offset, host._drawable(o.get("segments", [])))
		offset += host._width(o.get("segments", []))
		(item.options as Array).append(opt)
	for opt in item.options:
		var o: Dictionary = opt.opt
		if not host._drawable(o.get("segments", [])): continue
		var h:= S.hbox(6)
		h.add_child(G.make("arrow_right", 12, Color(opt.color as Color, 0.8)))
		h.add_child(S.wrap(S.label(host._after_text(o), 12, Color((opt.color as Color).lightened(0.3), 0.85), 700), 2))
		opt["head_row"] = host._add_row(h, "after", int(opt.lane), 9.0)
		opt["items"] = host._build_items(o.get("segments", []), int(opt.lane))
		if joins in ["end", "split"]:
			var v:= S.vbox(2)
			v.add_child(S.label(host.t("zoom_end"), 13, S.DIM, 700))
			opt["end_row"] = host._add_row(v, "end", int(opt.lane), 10.0)
	if joins == "here":
		var h:= S.hbox(6)
		h.add_child(S.label(host.t("zoom_join"), 12, Color(host.color.lightened(0.3), 0.85), 700))
		item["join_row"] = host._add_row(h, "join", lane, 9.0)
	return item

static func _option_color(host: PathZoom, seg: Dictionary, o: Dictionary) -> Color:
	if str(seg.get("joins", "")) == "split" and host.fork_target.is_valid():
		var tg: Dictionary = host.fork_target.call(str(seg.get("fork", "")), int(o.get("key", "1")) - 1)
		if not tg.is_empty(): return S.route_color(str(tg.get("color_kind", "")))
	return host.color

static func _add_row(host: PathZoom, content: Control, kind: String, lane: int, anchor: float, extra: Dictionary = {}) -> Dictionary:
	var m:= MarginContainer.new()
	m.add_theme_constant_override("margin_left", int(host._card_left()))
	m.add_theme_constant_override("margin_right", 16 if host.phone else 0)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(content)
	host._list.add_child(m)
	var row:= {"row": m, "kind": kind, "lane": lane, "anchor": anchor, "card": content, "index": host._rows.size()}
	row.merge(extra, true)
	host._rows.append(row)
	return row

static func _photos_text(host: PathZoom, opened: int, total: int, reached: bool) -> String:
	if total <= 0: return host.t("zoom_no_photo")
	if reached: return (host.t("zoom_photo_of_one") % opened) if total == 1 else host.t("photos_of") % [opened, total]
	return host.t("zoom_photo_one") if total == 1 else host.t("photos_n") % total

static func _photos_row(host: PathZoom, seg: Dictionary, lane: int) -> Dictionary:
	var v:= S.vbox(8)
	var head:= S.hbox(6)
	head.add_child(G.make("camera", 14, S.DIM))
	var opened:= int(seg.get("photos_unlocked", 0))
	var total:= int(seg.get("photos_total", 0))
	head.add_child(S.label(host._photos_text(opened, total, true), 13, S.INK if opened > 0 else S.DIM, 600))
	v.add_child(head)
	var flow:= HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(flow)
	var radius:= 12.0 if host.phone else 10.0
	for raw in seg.get("photos", []):
		var ph: Dictionary = raw
		if str(ph.get("state", "")) == "unlocked" and not str(ph.get("path", "")).is_empty():
			var tile:= host._thumb(str(ph.path), host._tile, radius)
			flow.add_child(tile)
			var media_id:= str(ph.get("media_id", ""))
			if not media_id.is_empty():
				host._media.append(media_id)
				host._hits.append({"kind": "photo", "media_id": media_id, "node": tile})
		else:
			flow.add_child(host._glass_tile(host._tile, radius, str(ph.get("state", "")) == "locked", int(ph.get("tier", 0))))
	return host._add_row(v, "photos", lane, 9.0)

static func _thumb(host: PathZoom, path: String, sz: Vector2, radius: float) -> Control:
	var holder:= Control.new()
	holder.custom_minimum_size = sz
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var acc:= host.accent
	holder.draw.connect( func() -> void:
		holder.draw_style_box(S.box(S.NIGHT_2.lerp(acc, 0.14), int(radius)), Rect2(Vector2.ZERO, sz))
		if holder.has_meta("missing"):
			var gl:= minf(sz.x, sz.y) * 0.34
			G.draw_glyph(holder, "camera", Rect2((sz - Vector2(gl, gl)) * 0.5, Vector2(gl, gl)), Color(1, 1, 1, 0.35), maxf(1.2, gl / 9.0)))
	var tr:= TextureRect.new()
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.size = sz
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.rounded(tr, sz, radius)
	holder.add_child(tr)
	var edge:= Control.new()
	edge.size = sz
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.draw.connect( func() -> void:
		var bx: StyleBoxFlat = S.box(Color.TRANSPARENT, int(radius), Color(1, 1, 1, 0.16)).duplicate()
		bx.draw_center = false
		edge.draw_style_box(bx, Rect2(Vector2.ZERO, sz)))
	holder.add_child(edge)
	host._lazy.append({"node": tr, "path": path})
	return holder

static func _glass_tile(host: PathZoom, sz: Vector2, radius: float, locked: bool, tier_value: int) -> Control:
	var c:= Control.new()
	c.custom_minimum_size = sz
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var acc:= host.accent
	var tc:= S.tier_color(tier_value) if locked else Color(1, 1, 1)
	c.draw.connect( func() -> void:
		c.draw_style_box(S.box(S.NIGHT_2.lerp(acc, 0.16), int(radius), Color(1, 1, 1, 0.1)), Rect2(Vector2.ZERO, sz))
		S.draw_glow(c, sz * Vector2(0.35, 0.3), minf(sz.x, sz.y) * 0.5, Color(acc, 0.22))
		S.draw_glow(c, sz * Vector2(0.7, 0.75), minf(sz.x, sz.y) * 0.45, Color(Color("ff5fa2"), 0.12))
		var gl:= minf(sz.x, sz.y) * 0.3
		G.draw_glyph(c, "lock" if locked else "camera", Rect2((sz - Vector2(gl, gl)) * 0.5, Vector2(gl, gl)),
			Color(tc.lightened(0.3), 0.6) if locked else Color(1, 1, 1, 0.35), maxf(1.2, gl / 9.0)))
	return c

static func _choice_row(host: PathZoom, seg: Dictionary, lane: int) -> Dictionary:
	var taken:= not str(seg.get("taken", "")).is_empty()
	var waiting:= bool(seg.get("waiting", false))
	var missed:= bool(seg.get("missed", false))
	var seen:= bool(seg.get("seen", false))
	var options: Array = seg.get("options", [])
	var bg:= Color(host.color, 0.09) if waiting else Color(1, 1, 1, 0.045)
	var border:= Color(host.color, 0.6) if waiting else Color(1, 1, 1, 0.1)
	var p:= S.panel(bg, 18, 14 if host.phone else 13, 12 if host.phone else 11, border)
	var v:= S.vbox(6)
	p.add_child(v)
	var eyebrow:= host.t("zoom_unseen")
	var ec:= S.DIM
	if waiting:
		eyebrow = host.t("here") + " · " + host.t("choice_ahead")
		ec = S.CHOICE
	elif taken:
		eyebrow = host.t("your_choice")
		ec = S.CHOICE
	elif missed:
		eyebrow = host.t("zoom_missed")
		ec = S.FAINT
	elif seen:
		eyebrow = host.t("choice_ahead")
	eyebrow += " · " + (host.t("zoom_answers_n") % options.size())
	v.add_child(S.wrap(S.label(eyebrow.to_upper(), 11, ec, 700, 2), 2))
	if seen and not str(seg.get("prompt", "")).is_empty():
		v.add_child(S.wrap(S.label(str(seg.prompt), 14, S.DIM, 600), 3))
	if missed:
		v.add_child(S.wrap(S.label(host.t("zoom_missed_line"), 13, S.FAINT, 600), 3))
	if not host._splits(seg):

		v.add_child(S.wrap(S.label(host.t("zoom_same"), 13, S.FAINT, 600), 2))
		for o in options:
			var line:= S.hbox(8)
			var mark_taken:= bool((o as Dictionary).get("taken", false))
			line.add_child(G.make("check" if mark_taken else "dot", 12, host.color.lightened(0.3) if mark_taken else S.FAINT))
			line.add_child(S.wrap(S.label(host._option_text(o), 14, S.INK if mark_taken else S.DIM, 600), 3))
			v.add_child(line)
	return host._add_row(p, "choice", lane, 21.0 if host.phone else 19.0, {"seg": seg})

static func _option_text(host: PathZoom, o: Dictionary) -> String:
	if o.has("label"): return "« %s »" % _unquoted(str(o.label))
	return host.t("zoom_answer_n") % int(o.get("key", "1"))

static func _unquoted(text: String) -> String:
	var out:= text.strip_edges()
	var marks:= ["«", "»", "\"", "“", "”", "„"]
	var guard:= 0
	while out.length() > 1 and guard < 4:
		guard += 1
		var first:= out.substr(0, 1)
		var last:= out.substr(out.length() - 1, 1)
		if marks.has(first) and marks.has(last):
			out = out.substr(1, out.length() - 2).strip_edges()
		else:
			break
	return out

static func _option_row(host: PathZoom, seg: Dictionary, o: Dictionary, lane: int, has_content: bool) -> Dictionary:
	var taken:= bool(o.get("taken", false))
	var reached:= bool(o.get("reached", false))
	var choice_taken:= not str(seg.get("taken", "")).is_empty()
	var dim:= (choice_taken and not taken) or bool(seg.get("missed", false))
	var oc:= host._option_color(seg, o)
	var bg:= Color(oc, 0.13) if taken else (Color(1, 1, 1, 0.025) if dim else Color(1, 1, 1, 0.045))
	var border:= Color(oc, 0.6) if taken else Color(1, 1, 1, 0.06 if dim else 0.09)
	var p:= S.panel(bg, 14, 12, 10, border)
	var h:= S.hbox(10)
	p.add_child(h)
	var mark:= Control.new()
	mark.custom_minimum_size = Vector2(22, 22)
	mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.draw.connect( func() -> void:
		if taken:
			mark.draw_circle(Vector2(11, 11), 10, oc, true, -1.0, true)
			G.draw_glyph(mark, "check", Rect2(4, 4, 14, 14), S.NIGHT, 2.0)
		else:
			mark.draw_arc(Vector2(11, 11), 9, 0, TAU, 32, Color(S.FAINT, 0.45 if dim else 0.7), 1.6, true))
	h.add_child(mark)
	var v:= S.vbox(5)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var labelled:= o.has("label")
	v.add_child(S.wrap(S.label(host._option_text(o), (15 if host.phone else 14) if labelled else 14,
		(S.INK if taken else (S.DIM if dim else S.INK)) if labelled else S.FAINT, 600), 4))
	var meta:= HFlowContainer.new()
	meta.add_theme_constant_override("h_separation", 8)
	meta.add_theme_constant_override("v_separation", 4)
	meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(meta)
	var cam:= S.hbox(5)
	var total:= int(o.get("photos_total", 0))
	cam.add_child(G.make("camera", 12, S.FAINT))
	cam.add_child(S.label(host._photos_text(int(o.get("photos_unlocked", 0)), total, reached), 12, S.DIM if reached else S.FAINT, 600))
	meta.add_child(cam)
	if dim and choice_taken: meta.add_child(host._tag(host.t("not_taken")))
	var joins:= str(seg.get("joins", "here"))
	if o.has("rejoins"):
		meta.add_child(host._tag(host._rejoin_text(o.rejoins)))
	elif bool(o.get("empty", false)) and joins == "here":
		meta.add_child(host._tag(host.t("zoom_straight")))

	if joins == "end" and not has_content: meta.add_child(host._tag(host.t("zoom_ends")))
	elif joins == "split" and host.fork_target.is_valid():
		var tg: Dictionary = host.fork_target.call(str(seg.get("fork", "")), int(o.get("key", "1")) - 1)
		if not tg.is_empty():
			var piece:= S.hbox(5)
			piece.add_child(G.make("arrow_right", 12, S.FAINT))
			piece.add_child(G.make("dot", 10, oc))
			piece.add_child(S.label(str(tg.get("name", "")), 12, oc.lightened(0.35), 700))
			meta.add_child(piece)
	return host._add_row(p, "option", lane, 21.0, {"opt": o, "seg": seg, "dim": dim, "taken": taken})

static func _drawable(host: PathZoom, segs: Array) -> bool:
	for raw in segs:
		var seg: Dictionary = raw
		if str(seg.get("kind", "")) == "choice": return true
		if str(seg.get("kind", "")) == "photos" and int(seg.get("photos_total", 0)) > 0: return true
	return false

static func _after_text(host: PathZoom, o: Dictionary) -> String:
	if o.has("label"): return host.t("zoom_after_label") % _unquoted(str(o.label))
	return host.t("zoom_after_n") % int(o.get("key", "1"))

static func _tag(host: PathZoom, text: String) -> PanelContainer:
	var tag:= S.panel(Color(1, 1, 1, 0.06), 99, 8, 2)
	tag.add_child(S.label(text, 11, S.FAINT, 700))
	return tag

static func _rejoin_text(host: PathZoom, rejoins: Variant) -> String:
	if rejoins is Dictionary:
		var target:= host._find_option(host._items_all_segments(), str(rejoins.get("choice", "")), str(rejoins.get("option", "")))
		if target.has("label"): return host.t("zoom_rejoins_label") % _unquoted(str(target.label))
	return host.t("zoom_rejoins")

static func _items_all_segments(host: PathZoom) -> Array:
	return host.data.get("segments", [])

static func _find_option(host: PathZoom, segs: Array, choice_id: String, key: String) -> Dictionary:
	for raw in segs:
		var seg: Dictionary = raw
		if str(seg.get("kind", "")) != "choice": continue
		for o in seg.get("options", []):
			if str(seg.get("id", "")) == choice_id and str((o as Dictionary).get("key", "")) == key: return o
			var found:= host._find_option((o as Dictionary).get("segments", []), choice_id, key)
			if not found.is_empty(): return found
	return {}