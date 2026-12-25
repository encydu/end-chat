extends Control
class_name PathZoom

const S = preload("res://src/apps/path/path_style.gd")
const G = preload("res://src/apps/path/path_glyph.gd")
const Canvas = preload("res://src/apps/path/path_canvas.gd")
const TextureProviderScript = preload("res://src/services/texture_provider.gd")
const ZoomRows = preload("res://src/apps/path/path_zoom_rows.gd")
const ZoomShapes = preload("res://src/apps/path/path_zoom_shapes.gd")

var phone:= false
var data: Dictionary = {}
var step: Dictionary = {}
var color:= Color("cfc6ff")
var accent:= Color("8e7dff")
var girl_name:= ""
var route_name:= ""
var tier:= 0
var avatar: Texture2D
var texts: Callable
var tier_text: Callable
var fork_target: Callable
var rect_of: Callable

var scroll:= 0.0
var unfold:= 1.0
var clock:= 0.0
var builds:= 0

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
var _lanes:= 1
var _gap:= 18.0
var _geom_dirty:= 0
var _sig:= 0.0
var _content_h:= 0.0
var _end_row: Dictionary = {}
var _avatar_rect: TextureRect
var _beacon_y:= -1.0
var _tile:= Vector2(96, 128)

func _x0() -> float:

	return 36.0 if phone else 30.0

func _lane_x(i: int) -> float:
	return _x0() + float(i) * _gap

func _card_left() -> float:
	return _lane_x(_lanes - 1) + (28.0 if phone else 26.0)

func _column() -> Rect2:
	if phone: return Rect2(0, 0, size.x, size.y)
	var w:= minf(size.x - 80.0, 780.0)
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

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func build(area: Vector2) -> void:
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

	var budget:= (150.0 if phone else 220.0)
	if _lanes > 1: _gap = clampf(budget / float(_lanes - 1), 9.0, _gap)
	var col:= _column()
	var card_w:= col.size.x - _card_left() - (16.0 if phone else 0.0)
	if phone:
		var per:= 4
		var tw:= floorf((card_w - (per - 1) * 8.0) / per)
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
		var v:= S.vbox(4)
		v.add_child(S.wrap(S.label(t("reserved_here"), 14, S.DIM, 600), 3))
		_add_row(v, "note", 0, 11.0)
	if _items.is_empty() and bool(data.get("known", true)):
		var v:= S.vbox(4)
		v.add_child(S.wrap(S.label(t("zoom_nothing"), 14, S.DIM, 600), 3))
		_add_row(v, "note", 0, 11.0)
	if _needs_end(_items):
		var v:= S.vbox(2)
		v.add_child(S.label(t("zoom_end"), 14 if phone else 13, S.DIM, 700))
		_end_row = _add_row(v, "end", 0, 11.0)
	if avatar != null:
		_avatar_rect = S.round_texture(avatar, 30.0 if phone else 26.0)
		_avatar_rect.visible = false
		_content.add_child(_avatar_rect)
	_geom_dirty = 2

func _build_header(col: Rect2) -> void:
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
	var left:= col.position.x + (14.0 if phone else 0.0)
	_back = Control.new()
	_back.size = Vector2(44, 44)
	_back.position = Vector2(left, 14 if phone else 28)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.tooltip_text = t("back")
	var b:= _back
	b.draw.connect( func() -> void:
		b.draw_circle(Vector2(22, 22), 22, Color(S.NIGHT, 0.55), true, -1.0, true)
		b.draw_circle(Vector2(22, 22), 21.5, Color(1, 1, 1, 0.14), false, 1.0, true)
		G.draw_glyph(b, "chevron_left", Rect2(12, 12, 20, 20), S.INK, 2.0))
	_header.add_child(_back)
	_hits.append({"kind": "back", "node": _back})
	_header_box = S.vbox(6)
	var tx:= left + 58.0
	_header_box.position = Vector2(tx, 14 if phone else 26)
	var tw:= col.end.x - tx - (18.0 if phone else 0.0)
	_header_box.custom_minimum_size.x = tw
	_header_box.size.x = tw
	_header.add_child(_header_box)
	var eyebrow: PackedStringArray = []
	if not girl_name.is_empty(): eyebrow.append(girl_name)
	eyebrow.append(t("zoom_inside"))
	_header_box.add_child(S.wrap(S.label(" · ".join(eyebrow).to_upper(), 11, Color(color.lightened(0.35), 0.95), 700, 2), 2))
	_title = S.wrap(S.label(str(step.get("title", "")), 24 if phone else 26, S.INK, 700), 2)
	_header_box.add_child(_title)
	var stats:= HFlowContainer.new()
	stats.add_theme_constant_override("h_separation", 8)
	stats.add_theme_constant_override("v_separation", 6)
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header_box.add_child(stats)
	if not route_name.is_empty(): stats.add_child(_chip(route_name, color))
	var n:= int(data.get("choices_total", 0))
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
	var p:= S.panel(Color(S.NIGHT_2.lerp(c, 0.2), 0.9), 99, 9, 3, Color(c, 0.5))
	var r:= S.hbox(6)
	p.add_child(r)
	r.add_child(G.make("dot", 12, c))
	r.add_child(S.label(text, 13, c.lightened(0.45), 600))
	return p

func _pill(glyph: String, text: String) -> PanelContainer:
	var p:= S.panel(S.GLASS, 99, 9, 3, S.GLASS_STROKE)
	var r:= S.hbox(6)
	p.add_child(r)
	r.add_child(G.make(glyph, 13, S.DIM))
	r.add_child(S.label(text, 13, S.INK, 600))
	return p

func _tier_pill(value: int) -> PanelContainer:
	var c:= S.tier_color(value)
	var p:= S.panel(Color(c, 0.16), 99, 8, 3, Color(c, 0.5))
	var r:= S.hbox(5)
	p.add_child(r)
	r.add_child(G.make("lock", 12, c.lightened(0.4)))
	r.add_child(S.label(str(tier_text.call(value)) if tier_text.is_valid() else "", 11, c.lightened(0.5), 700))
	return p

func _width(segs: Array) -> int:
	var w:= 1
	for seg in segs:
		if not _splits(seg): continue
		var s:= 0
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

func _build_items(segs: Array, lane: int) -> Array: return ZoomRows._build_items(self, segs, lane)

func _build_choice(seg: Dictionary, lane: int) -> Dictionary: return ZoomRows._build_choice(self, seg, lane)

func _option_color(seg: Dictionary, o: Dictionary) -> Color: return ZoomRows._option_color(self, seg, o)

func _add_row(content: Control, kind: String, lane: int, anchor: float, extra: Dictionary = {}) -> Dictionary: return ZoomRows._add_row(self, content, kind, lane, anchor, extra)

func _photos_text(opened: int, total: int, reached: bool) -> String: return ZoomRows._photos_text(self, opened, total, reached)

func _photos_row(seg: Dictionary, lane: int) -> Dictionary: return ZoomRows._photos_row(self, seg, lane)

func _thumb(path: String, sz: Vector2, radius: float) -> Control: return ZoomRows._thumb(self, path, sz, radius)

func _glass_tile(sz: Vector2, radius: float, locked: bool, tier_value: int) -> Control: return ZoomRows._glass_tile(self, sz, radius, locked, tier_value)

func _choice_row(seg: Dictionary, lane: int) -> Dictionary: return ZoomRows._choice_row(self, seg, lane)

func _option_text(o: Dictionary) -> String: return ZoomRows._option_text(self, o)

static func _unquoted(text: String) -> String: return ZoomRows._unquoted(text)

func _option_row(seg: Dictionary, o: Dictionary, lane: int, has_content: bool) -> Dictionary: return ZoomRows._option_row(self, seg, o, lane, has_content)

func _drawable(segs: Array) -> bool: return ZoomRows._drawable(self, segs)

func _after_text(o: Dictionary) -> String: return ZoomRows._after_text(self, o)

func _tag(text: String) -> PanelContainer: return ZoomRows._tag(self, text)

func _rejoin_text(rejoins: Variant) -> String: return ZoomRows._rejoin_text(self, rejoins)

func _items_all_segments() -> Array: return ZoomRows._items_all_segments(self)

func _find_option(segs: Array, choice_id: String, key: String) -> Dictionary: return ZoomRows._find_option(self, segs, choice_id, key)

func _row_top(r: Dictionary) -> float: return ZoomShapes._row_top(self, r)

func _row_bottom(r: Dictionary) -> float: return ZoomShapes._row_bottom(self, r)

func _point(lane: int, r: Dictionary) -> Vector2: return ZoomShapes._point(self, lane, r)

func _step_done() -> bool: return ZoomShapes._step_done(self)

func _item_reached(it: Dictionary) -> bool: return ZoomShapes._item_reached(self, it)

func _lit_from(items: Array, i: int) -> bool: return ZoomShapes._lit_from(self, items, i)

func _merge(ends: Array) -> String: return ZoomShapes._merge(self, ends)

func _style_into(incoming: String, lit_here: bool) -> String: return ZoomShapes._style_into(self, incoming, lit_here)

func _path(pts: PackedVector2Array, style: String, c: Color) -> void: ZoomShapes._path(self, pts, style, c)

func _node(pos: Vector2, kind: String, c: Color) -> void: ZoomShapes._node(self, pos, kind, c)

func _s_curve(a: Vector2, b: Vector2) -> PackedVector2Array: return ZoomShapes._s_curve(self, a, b)

const BEND:= 40.0

func _diverge(from: Vector2, to: Vector2) -> PackedVector2Array: return ZoomShapes._diverge(self, from, to)

func _converge(from: Vector2, to: Vector2) -> PackedVector2Array: return ZoomShapes._converge(self, from, to)

var _last_lit:= Vector2(0, -1000000000.0)
var _waiting_at:= Vector2(-1, -1)

func _geo_items(items: Array, ends: Array, lane: int) -> Array: return ZoomShapes._geo_items(self, items, ends, lane)

func _start_style() -> String: return ZoomShapes._start_style(self)

func _geometry() -> void:
	var hh:= _header_box.position.y + _header_box.size.y + (18.0 if phone else 22.0)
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

	var start:= Vector2(_list.position.x + _lane_x(0), 2.0)
	var st:= _start_style()
	if st == "lit" and not _rows.is_empty(): _last_lit = _point(0, _rows[0])
	var ends:= _geo_items(_items, [{"p": start, "style": st}], 0)
	if not _end_row.is_empty():
		var ep:= _point(0, _end_row)
		var lit_end:= _step_done()
		for e in ends: _path(_converge(e.p, ep), _style_into(str(e.style), lit_end), color)
		var est:= _style_into(_merge(ends), lit_end)
		_node(ep, "end", color if est != "dim" else S.GHOST)

	var here:= Vector2(-1, -1)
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

func apply_frame() -> void:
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
	var shade:= smoothstep(2.0, 36.0, scroll)
	_header_line.modulate.a = shade
	_header_bg.modulate.a = shade * 0.96
	_header_fade.modulate.a = shade

	var reveal:= 1000000000.0
	if unfold < 1.0: reveal = -20.0 + (minf(_content_h, _body.size.y + scroll) + 80.0) * S.ease_in_out(unfold)
	_canvas.reveal = reveal
	_canvas.ahead_alpha = smoothstep(0.0, 0.3, unfold)
	_canvas.time = clock
	_canvas.visible_y = Vector2(scroll, scroll + _body.size.y)
	if not _canvas.beacon.is_empty():
		_canvas.beacon.alpha = 1.0 if unfold >= 1.0 else smoothstep(_beacon_y - 10.0, _beacon_y + 60.0, reveal)
	_canvas.queue_redraw()
	for r in _rows:
		var top:= _row_top(r)
		var a:= 1.0 if unfold >= 1.0 else clampf((reveal - top + 10.0) / 70.0, 0.0, 1.0)
		(r.row as Control).modulate.a = a
	if _avatar_rect != null and _avatar_rect.visible:
		_avatar_rect.modulate.a = 1.0 if unfold >= 1.0 else smoothstep(_beacon_y - 10.0, _beacon_y + 60.0, reveal)

func load_thumbs(budget: int = 2) -> void:
	if _lazy.is_empty() or _body == null or not rect_of.is_valid(): return
	var box: Rect2 = rect_of.call(_body)
	var view:= box.grow(box.size.y * 0.6)
	var i:= 0
	while i < _lazy.size() and budget > 0:
		var item: Dictionary = _lazy[i]
		var node:= item.node as TextureRect
		if not is_instance_valid(node):
			_lazy.remove_at(i)
			continue
		if view.intersects(rect_of.call(node)):
			var tex:= TextureProviderScript.load_texture(str(item.path))
			node.texture = tex
			if tex == null and node.get_parent() is Control:
				(node.get_parent() as Control).set_meta("missing", true)
				(node.get_parent() as Control).queue_redraw()
			_lazy.remove_at(i)
			budget -= 1
			continue
		i += 1

func load_all_thumbs_now() -> void:
	for i in 64: load_thumbs(8)

func hit_at(gp: Vector2) -> Dictionary:
	if not rect_of.is_valid(): return {}
	var body: Rect2 = rect_of.call(_body) if _body != null else Rect2()
	for i in range(_hits.size() - 1, -1, -1):
		var h: Dictionary = _hits[i]
		var node:= h.node as Control
		if not is_instance_valid(node) or not node.is_visible_in_tree(): continue
		var rect: Rect2 = rect_of.call(node)
		if str(h.kind) == "back": rect = rect.grow(8.0)
		elif not body.has_point(gp): continue
		if rect.has_point(gp): return h
	return {}

func kb_hits() -> Array:
	var out: Array = []
	for h in _hits:
		var node:= h.node as Control
		if not is_instance_valid(node) or not node.is_visible_in_tree(): continue
		out.append(h)
	return out

func back_button() -> Control:
	return _back

func photo_nodes() -> Array:
	return _hits.filter( func(h): return str(h.kind) == "photo").map( func(h): return h.node)
