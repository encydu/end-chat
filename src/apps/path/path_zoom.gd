extends Control


























const S = preload("res://src/apps/path/path_style.gd")
const G = preload("res://src/apps/path/path_glyph.gd")
const Canvas = preload("res://src/apps/path/path_canvas.gd")
const TextureProviderScript = preload("res://src/services/texture_provider.gd")


var phone: = false
var data: Dictionary = {}
var step: Dictionary = {}
var color: = Color("cfc6ff")
var accent: = Color("8e7dff")
var girl_name: = ""
var route_name: = ""
var tier: = 0
var avatar: Texture2D
var texts: Callable
var tier_text: Callable
var fork_target: Callable
var rect_of: Callable

var scroll: = 0.0
var unfold: = 1.0
var clock: = 0.0
var builds: = 0

var _header: Control
var _header_box: VBoxContainer
var _header_line: ColorRect
var _header_bg: ColorRect
var _header_fade: TextureRect
var _title: Label
var _back: Control
var _body: Control
var _content: Control
var _canvas: Control
var _list: VBoxContainer
var _items: Array = []
var _rows: Array = []
var _hits: Array = []
var _lazy: Array = []
var _media: Array = []
var _lanes: = 1
var _gap: = 18.0
var _geom_dirty: = 0
var _sig: = 0.0
var _content_h: = 0.0
var _end_row: Dictionary = {}
var _avatar_rect: TextureRect
var _beacon_y: = -1.0
var _tile: = Vector2(96, 128)



func _x0() -> float:

	return 36.0 if phone else 30.0

func _lane_x(i: int) -> float:
	return _x0() + float(i) * _gap

func _card_left() -> float:
	return _lane_x(_lanes - 1) + (28.0 if phone else 26.0)

func _column() -> Rect2:
	if phone: return Rect2(0, 0, size.x, size.y)
	var w: = minf(size.x - 80.0, 780.0)
	return Rect2(roundf((size.x - w) * 0.5), 0, w, size.y)

func t(key: String) -> String:
	return str(texts.call(key)) if texts.is_valid() else key

func max_scroll() -> float:
	if _body == null: return 0.0
	return maxf(0.0, _content_h - _body.size.y)

func content_height() -> float:
	return _content_h

func row_count() -> int:
	return _rows.size()

func rows() -> Array:
	return _rows

func canvas() -> Control:
	return _canvas

func list_node() -> Control:
	return _list

func media_items() -> Array:
	return _media

func lanes() -> int:
	return _lanes

func lane_gap() -> float:
	return _gap

func title_label() -> Label:
	return _title



func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func build(area: Vector2) -> void :
	builds += 1
	size = area
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_rows.clear()
	_hits.clear()
	_lazy.clear()
	_media.clear()
	_end_row = {}
	_avatar_rect = null
	var segs: Array = data.get("segments", [])
	_lanes = _width(segs)
	_gap = 18.0 if phone else 16.0


	var budget: = (150.0 if phone else 220.0)
	if _lanes > 1: _gap = clampf(budget / float(_lanes - 1), 9.0, _gap)
	var col: = _column()
	var card_w: = col.size.x - _card_left() - (16.0 if phone else 0.0)
	if phone:
		var per: = 4
		var tw: = floorf((card_w - (per - 1) * 8.0) / per)
		_tile = Vector2(tw, roundf(tw * 1.32))
	else:
		_tile = Vector2(104, 138)

	_build_header(col)

	_body = Control.new()
	_body.name = "ZoomBody"
	_body.clip_contents = true
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_body)
	_content = Control.new()
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(_content)
	_canvas = Canvas.new()
	_canvas.node_scale = 0.8 if phone else 0.72
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_canvas)
	_list = S.vbox(14 if phone else 12)
	_list.position = Vector2(col.position.x, 44)
	_list.custom_minimum_size.x = col.size.x
	_list.size.x = col.size.x
	_content.add_child(_list)

	_items = _build_items(segs, 0)
	if not bool(data.get("known", true)):
		var v: = S.vbox(4)
		v.add_child(S.wrap(S.label(t("reserved_here"), 14, S.DIM, 600), 3))
		_add_row(v, "note", 0, 11.0)
	if _items.is_empty() and bool(data.get("known", true)):
		var v: = S.vbox(4)
		v.add_child(S.wrap(S.label(t("zoom_nothing"), 14, S.DIM, 600), 3))
		_add_row(v, "note", 0, 11.0)
	if _needs_end(_items):
		var v: = S.vbox(2)
		v.add_child(S.label(t("zoom_end"), 14 if phone else 13, S.DIM, 700))
		_end_row = _add_row(v, "end", 0, 11.0)
	if avatar != null:
		_avatar_rect = S.round_texture(avatar, 30.0 if phone else 26.0)
		_avatar_rect.visible = false
		_content.add_child(_avatar_rect)
	_geom_dirty = 2

func _build_header(col: Rect2) -> void :
	_header = Control.new()
	_header.name = "ZoomHeader"
	_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header.size = Vector2(size.x, 120)
	add_child(_header)


	_header_bg = ColorRect.new()
	_header_bg.color = S.NIGHT
	_header_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header_bg.modulate.a = 0.0
	_header.add_child(_header_bg)
	var left: = col.position.x + (14.0 if phone else 0.0)
	_back = Control.new()
	_back.size = Vector2(44, 44)
	_back.position = Vector2(left, 14 if phone else 28)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b: = _back
	b.draw.connect( func() -> void :
		b.draw_circle(Vector2(22, 22), 22, Color(S.NIGHT, 0.55), true, -1.0, true)
		b.draw_circle(Vector2(22, 22), 21.5, Color(1, 1, 1, 0.14), false, 1.0, true)
		G.draw_glyph(b, "chevron_left", Rect2(12, 12, 20, 20), S.INK, 2.0))
	_header.add_child(_back)
	_hits.append({"kind": "back", "node": _back})
	_header_box = S.vbox(6)
	var tx: = left + 58.0
	_header_box.position = Vector2(tx, 14 if phone else 26)
	var tw: = col.end.x - tx - (18.0 if phone else 0.0)
	_header_box.custom_minimum_size.x = tw
	_header_box.size.x = tw
	_header.add_child(_header_box)
	var eyebrow: PackedStringArray = []
	if not girl_name.is_empty(): eyebrow.append(girl_name)
	eyebrow.append(t("zoom_inside"))
	_header_box.add_child(S.wrap(S.label(" · ".join(eyebrow).to_upper(), 11, Color(color.lightened(0.35), 0.95), 700, 2), 2))
	_title = S.wrap(S.label(str(step.get("title", "")), 24 if phone else 26, S.INK, 700), 2)
	_header_box.add_child(_title)
	var stats: = HFlowContainer.new()
	stats.add_theme_constant_override("h_separation", 8)
	stats.add_theme_constant_override("v_separation", 6)
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header_box.add_child(stats)
	if not route_name.is_empty(): stats.add_child(_chip(route_name, color))
	var n: = int(data.get("choices_total", 0))
	if n > 0 and bool(data.get("subpaths", false)):
		stats.add_child(_pill("fork", t("zoom_choice_one") if n == 1 else t("zoom_choices_n") % n))
	stats.add_child(_pill("camera", "%d / %d" % [int(data.get("photos_unlocked", 0)), int(data.get("photos_total", 0))]))
	if tier > 0: stats.add_child(_tier_pill(tier))
	if not bool(data.get("subpaths", false)) and bool(data.get("known", true)):
		_header_box.add_child(S.wrap(S.label(t("zoom_photos_only"), 13, S.FAINT, 600), 2))
	_header_line = ColorRect.new()
	_header_line.color = Color(1, 1, 1, 0.07)
	_header_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header.add_child(_header_line)
	_header_fade = S.fade_rect(Vector2(size.x, 40), false, 1.0)
	_header_fade.flip_v = true
	_header_fade.modulate.a = 0.0

func _chip(text: String, c: Color) -> PanelContainer:
	var p: = S.panel(Color(S.NIGHT_2.lerp(c, 0.2), 0.9), 99, 9, 3, Color(c, 0.5))
	var r: = S.hbox(6)
	p.add_child(r)
	r.add_child(G.make("dot", 12, c))
	r.add_child(S.label(text, 13, c.lightened(0.45), 600))
	return p

func _pill(glyph: String, text: String) -> PanelContainer:
	var p: = S.panel(S.GLASS, 99, 9, 3, S.GLASS_STROKE)
	var r: = S.hbox(6)
	p.add_child(r)
	r.add_child(G.make(glyph, 13, S.DIM))
	r.add_child(S.label(text, 13, S.INK, 600))
	return p

func _tier_pill(value: int) -> PanelContainer:
	var c: = S.tier_color(value)
	var p: = S.panel(Color(c, 0.16), 99, 8, 3, Color(c, 0.5))
	var r: = S.hbox(5)
	p.add_child(r)
	r.add_child(G.make("lock", 12, c.lightened(0.4)))
	r.add_child(S.label(str(tier_text.call(value)) if tier_text.is_valid() else "", 11, c.lightened(0.5), 700))
	return p




func _width(segs: Array) -> int:
	var w: = 1
	for seg in segs:
		if not _splits(seg): continue
		var s: = 0
		for o in seg.get("options", []): s += _width((o as Dictionary).get("segments", []))
		w = maxi(w, s)
	return w


func _splits(seg: Dictionary) -> bool:
	return str(seg.get("kind", "")) == "choice" and not bool(seg.get("merged", false)) and (seg.get("options", []) as Array).size() >= 2

func _needs_end(items: Array) -> bool:
	if items.is_empty(): return false
	var last: Dictionary = items[items.size() - 1]
	if str(last.type) == "choice" and _splits(last.seg) and str(last.seg.get("joins", "here")) in ["end", "split"]: return false
	return true

func _build_items(segs: Array, lane: int) -> Array:
	var out: Array = []
	for raw in segs:
		var seg: Dictionary = raw
		if str(seg.get("kind", "")) == "photos":
			if int(seg.get("photos_total", 0)) <= 0: continue
			out.append({"type": "photos", "seg": seg, "lane": lane, "row": _photos_row(seg, lane)})
		elif str(seg.get("kind", "")) == "choice":
			out.append(_build_choice(seg, lane))
	return out







func _build_choice(seg: Dictionary, lane: int) -> Dictionary:
	var item: = {"type": "choice", "seg": seg, "lane": lane, "options": [], "row": _choice_row(seg, lane)}
	if not _splits(seg): return item
	var joins: = str(seg.get("joins", "here"))
	var offset: = lane
	for raw in seg.get("options", []):
		var o: Dictionary = raw
		var opt: = {"opt": o, "lane": offset, "color": _option_color(seg, o), "items": []}
		opt["row"] = _option_row(seg, o, offset, _drawable(o.get("segments", [])))
		offset += _width(o.get("segments", []))
		(item.options as Array).append(opt)
	for opt in item.options:
		var o: Dictionary = opt.opt
		if not _drawable(o.get("segments", [])): continue
		var h: = S.hbox(6)
		h.add_child(G.make("arrow_right", 12, Color(opt.color as Color, 0.8)))
		h.add_child(S.wrap(S.label(_after_text(o), 12, Color((opt.color as Color).lightened(0.3), 0.85), 700), 2))
		opt["head_row"] = _add_row(h, "after", int(opt.lane), 9.0)
		opt["items"] = _build_items(o.get("segments", []), int(opt.lane))
		if joins in ["end", "split"]:
			var v: = S.vbox(2)
			v.add_child(S.label(t("zoom_end"), 13, S.DIM, 700))
			opt["end_row"] = _add_row(v, "end", int(opt.lane), 10.0)
	if joins == "here":
		var h: = S.hbox(6)
		h.add_child(S.label(t("zoom_join"), 12, Color(color.lightened(0.3), 0.85), 700))
		item["join_row"] = _add_row(h, "join", lane, 9.0)
	return item



func _option_color(seg: Dictionary, o: Dictionary) -> Color:
	if str(seg.get("joins", "")) == "split" and fork_target.is_valid():
		var tg: Dictionary = fork_target.call(str(seg.get("fork", "")), int(o.get("key", "1")) - 1)
		if not tg.is_empty(): return S.route_color(str(tg.get("color_kind", "")))
	return color

func _add_row(content: Control, kind: String, lane: int, anchor: float, extra: Dictionary = {}) -> Dictionary:
	var m: = MarginContainer.new()
	m.add_theme_constant_override("margin_left", int(_card_left()))
	m.add_theme_constant_override("margin_right", 16 if phone else 0)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(content)
	_list.add_child(m)
	var row: = {"row": m, "kind": kind, "lane": lane, "anchor": anchor, "card": content, "index": _rows.size()}
	row.merge(extra, true)
	_rows.append(row)
	return row

func _photos_text(opened: int, total: int, reached: bool) -> String:
	if total <= 0: return t("zoom_no_photo")
	if reached: return (t("zoom_photo_of_one") % opened) if total == 1 else t("photos_of") % [opened, total]
	return t("zoom_photo_one") if total == 1 else t("photos_n") % total



func _photos_row(seg: Dictionary, lane: int) -> Dictionary:
	var v: = S.vbox(8)
	var head: = S.hbox(6)
	head.add_child(G.make("camera", 14, S.DIM))
	var opened: = int(seg.get("photos_unlocked", 0))
	var total: = int(seg.get("photos_total", 0))
	head.add_child(S.label(_photos_text(opened, total, true), 13, S.INK if opened > 0 else S.DIM, 600))
	v.add_child(head)
	var flow: = HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(flow)
	var radius: = 12.0 if phone else 10.0
	for raw in seg.get("photos", []):
		var ph: Dictionary = raw
		if str(ph.get("state", "")) == "unlocked" and not str(ph.get("path", "")).is_empty():
			var tile: = _thumb(str(ph.path), _tile, radius)
			flow.add_child(tile)
			var media_id: = str(ph.get("media_id", ""))
			if not media_id.is_empty():
				_media.append(media_id)
				_hits.append({"kind": "photo", "media_id": media_id, "node": tile})
		else:
			flow.add_child(_glass_tile(_tile, radius, str(ph.get("state", "")) == "locked", int(ph.get("tier", 0))))
	return _add_row(v, "photos", lane, 9.0)

func _thumb(path: String, sz: Vector2, radius: float) -> Control:
	var holder: = Control.new()
	holder.custom_minimum_size = sz
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var acc: = accent
	holder.draw.connect( func() -> void :
		holder.draw_style_box(S.box(S.NIGHT_2.lerp(acc, 0.14), int(radius)), Rect2(Vector2.ZERO, sz))
		if holder.has_meta("missing"):
			var gl: = minf(sz.x, sz.y) * 0.34
			G.draw_glyph(holder, "camera", Rect2((sz - Vector2(gl, gl)) * 0.5, Vector2(gl, gl)), Color(1, 1, 1, 0.35), maxf(1.2, gl / 9.0)))
	var tr: = TextureRect.new()
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.size = sz
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.rounded(tr, sz, radius)
	holder.add_child(tr)
	var edge: = Control.new()
	edge.size = sz
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.draw.connect( func() -> void :
		var bx: StyleBoxFlat = S.box(Color.TRANSPARENT, int(radius), Color(1, 1, 1, 0.16)).duplicate()
		bx.draw_center = false
		edge.draw_style_box(bx, Rect2(Vector2.ZERO, sz)))
	holder.add_child(edge)
	_lazy.append({"node": tr, "path": path})
	return holder



func _glass_tile(sz: Vector2, radius: float, locked: bool, tier_value: int) -> Control:
	var c: = Control.new()
	c.custom_minimum_size = sz
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var acc: = accent
	var tc: = S.tier_color(tier_value) if locked else Color(1, 1, 1)
	c.draw.connect( func() -> void :
		c.draw_style_box(S.box(S.NIGHT_2.lerp(acc, 0.16), int(radius), Color(1, 1, 1, 0.1)), Rect2(Vector2.ZERO, sz))
		S.draw_glow(c, sz * Vector2(0.35, 0.3), minf(sz.x, sz.y) * 0.5, Color(acc, 0.22))
		S.draw_glow(c, sz * Vector2(0.7, 0.75), minf(sz.x, sz.y) * 0.45, Color(Color("ff5fa2"), 0.12))
		var gl: = minf(sz.x, sz.y) * 0.3
		G.draw_glyph(c, "lock" if locked else "camera", Rect2((sz - Vector2(gl, gl)) * 0.5, Vector2(gl, gl)), 
			Color(tc.lightened(0.3), 0.6) if locked else Color(1, 1, 1, 0.35), maxf(1.2, gl / 9.0)))
	return c


func _choice_row(seg: Dictionary, lane: int) -> Dictionary:
	var taken: = not str(seg.get("taken", "")).is_empty()
	var waiting: = bool(seg.get("waiting", false))
	var missed: = bool(seg.get("missed", false))
	var seen: = bool(seg.get("seen", false))
	var options: Array = seg.get("options", [])
	var bg: = Color(color, 0.09) if waiting else Color(1, 1, 1, 0.045)
	var border: = Color(color, 0.6) if waiting else Color(1, 1, 1, 0.1)
	var p: = S.panel(bg, 18, 14 if phone else 13, 12 if phone else 11, border)
	var v: = S.vbox(6)
	p.add_child(v)
	var eyebrow: = t("zoom_unseen")
	var ec: = S.DIM
	if waiting:
		eyebrow = t("here") + " · " + t("choice_ahead")
		ec = S.CHOICE
	elif taken:
		eyebrow = t("your_choice")
		ec = S.CHOICE
	elif missed:
		eyebrow = t("zoom_missed")
		ec = S.FAINT
	elif seen:
		eyebrow = t("choice_ahead")
	eyebrow += " · " + (t("zoom_answers_n") % options.size())
	v.add_child(S.wrap(S.label(eyebrow.to_upper(), 11, ec, 700, 2), 2))
	if seen and not str(seg.get("prompt", "")).is_empty():
		v.add_child(S.wrap(S.label(str(seg.prompt), 14, S.DIM, 600), 3))
	if missed:
		v.add_child(S.wrap(S.label(t("zoom_missed_line"), 13, S.FAINT, 600), 3))
	if not _splits(seg):


		v.add_child(S.wrap(S.label(t("zoom_same"), 13, S.FAINT, 600), 2))
		for o in options:
			var line: = S.hbox(8)
			var mark_taken: = bool((o as Dictionary).get("taken", false))
			line.add_child(G.make("check" if mark_taken else "dot", 12, color.lightened(0.3) if mark_taken else S.FAINT))
			line.add_child(S.wrap(S.label(_option_text(o), 14, S.INK if mark_taken else S.DIM, 600), 3))
			v.add_child(line)
	return _add_row(p, "choice", lane, 21.0 if phone else 19.0, {"seg": seg})

func _option_text(o: Dictionary) -> String:
	if o.has("label"): return "« %s »" % _unquoted(str(o.label))
	return t("zoom_answer_n") % int(o.get("key", "1"))



static func _unquoted(text: String) -> String:
	var out: = text.strip_edges()
	var marks: = ["«", "»", "\"", "“", "”", "„"]
	var guard: = 0
	while out.length() > 1 and guard < 4:
		guard += 1
		var first: = out.substr(0, 1)
		var last: = out.substr(out.length() - 1, 1)
		if marks.has(first) and marks.has(last):
			out = out.substr(1, out.length() - 2).strip_edges()
		else:
			break
	return out



func _option_row(seg: Dictionary, o: Dictionary, lane: int, has_content: bool) -> Dictionary:
	var taken: = bool(o.get("taken", false))
	var reached: = bool(o.get("reached", false))
	var choice_taken: = not str(seg.get("taken", "")).is_empty()
	var dim: = (choice_taken and not taken) or bool(seg.get("missed", false))
	var oc: = _option_color(seg, o)
	var bg: = Color(oc, 0.13) if taken else (Color(1, 1, 1, 0.025) if dim else Color(1, 1, 1, 0.045))
	var border: = Color(oc, 0.6) if taken else Color(1, 1, 1, 0.06 if dim else 0.09)
	var p: = S.panel(bg, 14, 12, 10, border)
	var h: = S.hbox(10)
	p.add_child(h)
	var mark: = Control.new()
	mark.custom_minimum_size = Vector2(22, 22)
	mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.draw.connect( func() -> void :
		if taken:
			mark.draw_circle(Vector2(11, 11), 10, oc, true, -1.0, true)
			G.draw_glyph(mark, "check", Rect2(4, 4, 14, 14), S.NIGHT, 2.0)
		else:
			mark.draw_arc(Vector2(11, 11), 9, 0, TAU, 32, Color(S.FAINT, 0.45 if dim else 0.7), 1.6, true))
	h.add_child(mark)
	var v: = S.vbox(5)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var labelled: = o.has("label")
	v.add_child(S.wrap(S.label(_option_text(o), (15 if phone else 14) if labelled else 14, 
		(S.INK if taken else (S.DIM if dim else S.INK)) if labelled else S.FAINT, 600), 4))
	var meta: = HFlowContainer.new()
	meta.add_theme_constant_override("h_separation", 8)
	meta.add_theme_constant_override("v_separation", 4)
	meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(meta)
	var cam: = S.hbox(5)
	var total: = int(o.get("photos_total", 0))
	cam.add_child(G.make("camera", 12, S.FAINT))
	cam.add_child(S.label(_photos_text(int(o.get("photos_unlocked", 0)), total, reached), 12, S.DIM if reached else S.FAINT, 600))
	meta.add_child(cam)
	if dim and choice_taken: meta.add_child(_tag(t("not_taken")))
	var joins: = str(seg.get("joins", "here"))
	if o.has("rejoins"):
		meta.add_child(_tag(_rejoin_text(o.rejoins)))
	elif bool(o.get("empty", false)) and joins == "here":
		meta.add_child(_tag(t("zoom_straight")))



	if joins == "end" and not has_content: meta.add_child(_tag(t("zoom_ends")))
	elif joins == "split" and fork_target.is_valid():
		var tg: Dictionary = fork_target.call(str(seg.get("fork", "")), int(o.get("key", "1")) - 1)
		if not tg.is_empty():
			var piece: = S.hbox(5)
			piece.add_child(G.make("arrow_right", 12, S.FAINT))
			piece.add_child(G.make("dot", 10, oc))
			piece.add_child(S.label(str(tg.get("name", "")), 12, oc.lightened(0.35), 700))
			meta.add_child(piece)
	return _add_row(p, "option", lane, 21.0, {"opt": o, "seg": seg, "dim": dim, "taken": taken})


func _drawable(segs: Array) -> bool:
	for raw in segs:
		var seg: Dictionary = raw
		if str(seg.get("kind", "")) == "choice": return true
		if str(seg.get("kind", "")) == "photos" and int(seg.get("photos_total", 0)) > 0: return true
	return false

func _after_text(o: Dictionary) -> String:
	if o.has("label"): return t("zoom_after_label") % _unquoted(str(o.label))
	return t("zoom_after_n") % int(o.get("key", "1"))

func _tag(text: String) -> PanelContainer:
	var tag: = S.panel(Color(1, 1, 1, 0.06), 99, 8, 2)
	tag.add_child(S.label(text, 11, S.FAINT, 700))
	return tag



func _rejoin_text(rejoins: Variant) -> String:
	if rejoins is Dictionary:
		var target: = _find_option(_items_all_segments(), str(rejoins.get("choice", "")), str(rejoins.get("option", "")))
		if target.has("label"): return t("zoom_rejoins_label") % _unquoted(str(target.label))
	return t("zoom_rejoins")

func _items_all_segments() -> Array:
	return data.get("segments", [])

func _find_option(segs: Array, choice_id: String, key: String) -> Dictionary:
	for raw in segs:
		var seg: Dictionary = raw
		if str(seg.get("kind", "")) != "choice": continue
		for o in seg.get("options", []):
			if str(seg.get("id", "")) == choice_id and str((o as Dictionary).get("key", "")) == key: return o
			var found: = _find_option((o as Dictionary).get("segments", []), choice_id, key)
			if not found.is_empty(): return found
	return {}



func _row_top(r: Dictionary) -> float:
	return _list.position.y + (r.row as Control).position.y

func _row_bottom(r: Dictionary) -> float:
	return _row_top(r) + (r.row as Control).size.y

func _point(lane: int, r: Dictionary) -> Vector2:
	return Vector2(_list.position.x + _lane_x(lane), _row_top(r) + float(r.anchor))

func _step_done() -> bool:
	return str(step.get("status", "")) == "done"

func _item_reached(it: Dictionary) -> bool:
	var seg: Dictionary = it.seg
	if str(it.type) == "photos": return int(seg.get("photos_unlocked", 0)) > 0
	return bool(seg.get("seen", false)) or not str(seg.get("taken", "")).is_empty() or bool(seg.get("waiting", false))


func _lit_from(items: Array, i: int) -> bool:
	if _step_done(): return true
	for j in range(i, items.size()):
		if _item_reached(items[j]): return true
	return false

func _merge(ends: Array) -> String:
	if ends.is_empty(): return "ahead"
	var all_dim: = true
	for e in ends:
		if str(e.style) == "lit": return "lit"
		if str(e.style) != "dim": all_dim = false
	return "dim" if all_dim else "ahead"

func _style_into(incoming: String, lit_here: bool) -> String:
	if incoming == "lit": return "lit" if lit_here else "ahead"
	return incoming

func _path(pts: PackedVector2Array, style: String, c: Color) -> void :
	if pts.size() < 2: return
	var p: = {"pts": pts, "cum": Canvas.measure(pts), "color": c, "start_y": pts[0].y}
	match style:
		"lit": p["style"] = "lit"
		"dim":
			p["style"] = "branch"
			p["dim"] = true
		_: p["style"] = "ahead"
	_canvas.paths.append(p)
	if style == "lit" and pts[pts.size() - 1].y > _last_lit.y: _last_lit = pts[pts.size() - 1]

func _node(pos: Vector2, kind: String, c: Color) -> void :
	_canvas.nodes.append({"pos": pos, "kind": kind, "color": c, "tier": 0})


func _s_curve(a: Vector2, b: Vector2) -> PackedVector2Array:
	var out: = PackedVector2Array()
	var mid: = (b.y - a.y) * 0.5
	var c1: = a + Vector2(0, mid)
	var c2: = b - Vector2(0, mid)
	for k in 17:
		var tt: = k / 16.0
		var u: = 1.0 - tt
		out.append(a * u * u * u + c1 * 3.0 * u * u * tt + c2 * 3.0 * u * tt * tt + b * tt * tt * tt)
	return out

const BEND: = 40.0



func _diverge(from: Vector2, to: Vector2) -> PackedVector2Array:
	if absf(from.x - to.x) < 0.5: return PackedVector2Array([from, to])
	var bend_end: = Vector2(to.x, minf(from.y + BEND, to.y))
	var out: = _s_curve(from, bend_end)
	if to.y > bend_end.y + 0.5: out.append(to)
	return out


func _converge(from: Vector2, to: Vector2) -> PackedVector2Array:
	if absf(from.x - to.x) < 0.5: return PackedVector2Array([from, to])
	var bend_start: = Vector2(from.x, maxf(from.y, to.y - BEND))
	var out: = PackedVector2Array([from]) if bend_start.y > from.y + 0.5 else PackedVector2Array()
	out.append_array(_s_curve(bend_start, to))
	return out

var _last_lit: = Vector2(0, -1000000000.0)
var _waiting_at: = Vector2(-1, -1)

func _geo_items(items: Array, ends: Array, lane: int) -> Array:
	for i in items.size():
		var it: Dictionary = items[i]
		var seg: Dictionary = it.seg
		var lit_here: = _lit_from(items, i)
		var into: = _style_into(_merge(ends), lit_here)
		var at: = _point(lane, it.row)
		for e in ends:
			_path(_converge(e.p, at), _style_into(str(e.style), lit_here), color)
		if str(it.type) == "photos":
			_node(at, "done" if into == "lit" else ("closed" if into == "dim" else "todo"), color if into != "dim" else S.GHOST)
			ends = [{"p": at, "style": into}]
			continue

		var waiting: = bool(seg.get("waiting", false))
		var missed: = bool(seg.get("missed", false))
		if waiting: _waiting_at = at
		else: _node(at, "fork_closed" if into == "dim" or missed else "fork", color)
		if not _splits(seg):
			var after: = into
			if into == "lit" and (waiting or not _step_done() and not bool(seg.get("seen", false))): after = "ahead"
			ends = [{"p": at, "style": after}]
			continue
		var taken: = not str(seg.get("taken", "")).is_empty()
		var gathered: Array = []
		for opt in it.options:
			var o: Dictionary = opt.opt
			var oc: Color = opt.color
			var style: = "ahead"
			if into == "dim" or missed: style = "dim"
			elif bool(o.get("taken", false)): style = "lit" if into == "lit" else "ahead"
			elif taken: style = "dim"
			var op: = _point(int(opt.lane), opt.row)
			_path(_diverge(at, op), style, oc)
			_node(op, "done" if style == "lit" else ("closed" if style == "dim" else "todo"), oc if style != "dim" else S.GHOST)
			var sub: = _geo_items(opt.items, [{"p": op, "style": style}], int(opt.lane))
			var joins: = str(seg.get("joins", "here"))
			if joins in ["end", "split"]:



				var done: = _step_done()
				if opt.has("end_row"):
					var ep: = _point(int(opt.lane), opt.end_row)
					for e in sub: _path(_converge(e.p, ep), _style_into(str(e.style), done), oc)
					var est: = _style_into(_merge(sub), done)
					_node(ep, "end", oc if est != "dim" else S.GHOST)
				else:
					for e in sub:
						var cap: = (e.p as Vector2) + Vector2(0, 30)
						_path(PackedVector2Array([e.p, cap]), _style_into(str(e.style), done), oc)
						_node(cap, "end", oc if str(e.style) != "dim" else S.GHOST)
			else:
				for e in sub: gathered.append({"p": e.p, "style": e.style, "color": oc})
		match str(seg.get("joins", "here")):
			"here":
				var jp: = _point(lane, it.join_row)
				for e in gathered: _path(_converge(e.p, jp), str(e.style), e.color)
				var st: = _merge(gathered)
				_node(jp, "junction", color if st != "dim" else S.GHOST)
				ends = [{"p": jp, "style": st}]
			"parent":
				ends = gathered
			_:
				ends = []
	return ends

func _start_style() -> String:
	var status: = str(step.get("status", ""))
	if status in ["closed", "skipped"]: return "dim"
	if status == "done" or bool(step.get("here", false)): return "lit"
	for it in _items:
		if _item_reached(it): return "lit"
	return "ahead"

func _geometry() -> void :
	var hh: = _header_box.position.y + _header_box.size.y + (18.0 if phone else 22.0)
	_header.size = Vector2(size.x, hh)
	_header_line.position = Vector2(0, hh - 1)
	_header_line.size = Vector2(size.x, 1)
	_header_bg.position = Vector2.ZERO
	_header_bg.size = Vector2(size.x, hh)
	if _header_fade.get_parent() == null: add_child(_header_fade)
	move_child(_header_fade, get_child_count() - 1)
	_header_fade.position = Vector2(0, hh)
	_header_fade.size = Vector2(size.x, 40)
	_body.position = Vector2(0, hh)
	_body.size = Vector2(size.x, maxf(10.0, size.y - hh))
	_canvas.paths.clear()
	_canvas.nodes.clear()
	_canvas.beacon = {}
	_last_lit = Vector2(0, -1000000000.0)
	_waiting_at = Vector2(-1, -1)
	_beacon_y = -1.0


	var start: = Vector2(_list.position.x + _lane_x(0), 2.0)
	var st: = _start_style()
	if st == "lit" and not _rows.is_empty(): _last_lit = _point(0, _rows[0])
	var ends: = _geo_items(_items, [{"p": start, "style": st}], 0)
	if not _end_row.is_empty():
		var ep: = _point(0, _end_row)
		var lit_end: = _step_done()
		for e in ends: _path(_converge(e.p, ep), _style_into(str(e.style), lit_end), color)
		var est: = _style_into(_merge(ends), lit_end)
		_node(ep, "end", color if est != "dim" else S.GHOST)


	var here: = Vector2(-1, -1)
	if _waiting_at.y >= 0.0: here = _waiting_at
	elif bool(step.get("here", false)) and not _step_done() and _last_lit.y > -100000000.0: here = _last_lit
	if here.y >= 0.0:
		_canvas.beacon = {"pos": here, "color": color.lerp(Color.WHITE, 0.15), "alpha": 1.0}
		_beacon_y = here.y
		if _avatar_rect != null:
			_avatar_rect.visible = true
			_avatar_rect.position = here - _avatar_rect.size * 0.5
	elif _avatar_rect != null:
		_avatar_rect.visible = false
	_content_h = _list.position.y + _list.size.y + 60.0
	_content.size = Vector2(size.x, _content_h)
	_canvas.size = _content.size
	scroll = clampf(scroll, 0.0, max_scroll())

func beacon_y() -> float:
	return _beacon_y



func _list_signature() -> float:
	return _list.size.y + _header_box.size.y * 0.001

func apply_frame() -> void :
	if _list == null: return
	if _geom_dirty > 0:
		_geom_dirty -= 1
		if _geom_dirty == 0:
			_geometry()
			_sig = _list_signature()
	elif _list_signature() != _sig:

		_geometry()
		_sig = _list_signature()
	_content.position.y = - scroll
	var shade: = smoothstep(2.0, 36.0, scroll)
	_header_line.modulate.a = shade
	_header_bg.modulate.a = shade * 0.96
	_header_fade.modulate.a = shade


	var reveal: = 1000000000.0
	if unfold < 1.0: reveal = -20.0 + (minf(_content_h, _body.size.y + scroll) + 80.0) * S.ease_in_out(unfold)
	_canvas.reveal = reveal
	_canvas.ahead_alpha = smoothstep(0.0, 0.3, unfold)
	_canvas.time = clock
	_canvas.visible_y = Vector2(scroll, scroll + _body.size.y)
	if not _canvas.beacon.is_empty():
		_canvas.beacon.alpha = 1.0 if unfold >= 1.0 else smoothstep(_beacon_y - 10.0, _beacon_y + 60.0, reveal)
	_canvas.queue_redraw()
	for r in _rows:
		var top: = _row_top(r)
		var a: = 1.0 if unfold >= 1.0 else clampf((reveal - top + 10.0) / 70.0, 0.0, 1.0)
		(r.row as Control).modulate.a = a
	if _avatar_rect != null and _avatar_rect.visible:
		_avatar_rect.modulate.a = 1.0 if unfold >= 1.0 else smoothstep(_beacon_y - 10.0, _beacon_y + 60.0, reveal)



func load_thumbs(budget: int = 2) -> void :
	if _lazy.is_empty() or _body == null or not rect_of.is_valid(): return
	var box: Rect2 = rect_of.call(_body)
	var view: = box.grow(box.size.y * 0.6)
	var i: = 0
	while i < _lazy.size() and budget > 0:
		var item: Dictionary = _lazy[i]
		var node: = item.node as TextureRect
		if not is_instance_valid(node):
			_lazy.remove_at(i)
			continue
		if view.intersects(rect_of.call(node)):
			var tex: = TextureProviderScript.load_texture(str(item.path))
			node.texture = tex
			if tex == null and node.get_parent() is Control:
				(node.get_parent() as Control).set_meta("missing", true)
				(node.get_parent() as Control).queue_redraw()
			_lazy.remove_at(i)
			budget -= 1
			continue
		i += 1

func load_all_thumbs_now() -> void :
	for i in 64: load_thumbs(8)


func hit_at(gp: Vector2) -> Dictionary:
	if not rect_of.is_valid(): return {}
	var body: Rect2 = rect_of.call(_body) if _body != null else Rect2()
	for i in range(_hits.size() - 1, -1, -1):
		var h: Dictionary = _hits[i]
		var node: = h.node as Control
		if not is_instance_valid(node) or not node.is_visible_in_tree(): continue
		var rect: Rect2 = rect_of.call(node)
		if str(h.kind) == "back": rect = rect.grow(8.0)
		elif not body.has_point(gp): continue
		if rect.has_point(gp): return h
	return {}

func back_button() -> Control:
	return _back

func photo_nodes() -> Array:
	return _hits.filter( func(h): return str(h.kind) == "photo").map( func(h): return h.node)
