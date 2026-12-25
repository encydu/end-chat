# Girl detail page layout builders (phone + desktop) extracted from PathScreen.
# Static helpers called by src/apps/path_screen.gd; behavior is identical to the original inline code.
extends RefCounted

const Plan = preload("res://src/apps/path/path_plan.gd")
const S = preload("res://src/apps/path/path_style.gd")
const G = preload("res://src/apps/path/path_glyph.gd")
const Canvas = preload("res://src/apps/path/path_canvas.gd")

static func _here_card(host: PathScreen) -> Dictionary:
	var owner:= str(host._plan.get("here_route", ""))
	for c in host._plan.get("cards", []):
		if str(c.route) == owner: return c
	return {}

static func _hero_stats(host: PathScreen, col: VBoxContainer, horizontal: bool) -> void:
	var card:= host._here_card()
	var sm:= Plan.summary(host._girl, host._girls)
	var rows: Array = []
	if not card.is_empty():
		var chip_row:= S.hbox(0)
		chip_row.add_child(host._chip(str(card.name), S.route_color(str(card.color_kind)), 14 if host.phone else 13, true))
		col.add_child(chip_row)
	col.add_child(S.spacer(6 if host.phone else 4))
	var line:= S.hbox(8)
	col.add_child(line)
	var steps_card: Dictionary = sm.get("card", {})
	if int(steps_card.get("steps_total", 0)) > 0:
		line.add_child(host._stat_block(host.t("steps") % [int(steps_card.steps_done), int(steps_card.steps_total)]))
		if not horizontal:
			line = S.hbox(8)
			col.add_child(line)
	line.add_child(host._photo_pill(int(host._girl.get("photos_unlocked", 0)), int(host._girl.get("photos_total", 0))))
	if int(sm.get("locked", 0)) > 0:
		var lk:= S.panel(S.GLASS, 99, 9, 4, S.GLASS_STROKE)
		var lkr:= S.hbox(5)
		lk.add_child(lkr)
		lkr.add_child(G.make("lock", 13, S.DIM))
		lkr.add_child(S.label(str(int(sm.locked)), 13, S.INK, 600))
		line.add_child(lk)

static func _stat_block(host: PathScreen, text: String) -> Control:
	var p:= S.panel(S.GLASS, 99, 10, 4, S.GLASS_STROKE)
	p.add_child(S.label(text, 13, S.INK, 600))
	return p

static func _build_path_phone(host: PathScreen) -> void:
	host._scroll_box = host._path
	host._content = Control.new()
	host._content.size = Vector2(host.W, 4000)
	host._content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._path.add_child(host._content)

	var hero:= Control.new()
	hero.size = Vector2(host.W, 360)
	hero.clip_contents = true
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._content.add_child(hero)
	var hl:= Control.new()
	hl.size = hero.size
	hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var accent:= host._accent
	hl.draw.connect( func() -> void: S.draw_glow(hl, Vector2(host.W * 0.72, 150), 260, Color(accent, 0.42)))
	hero.add_child(hl)
	host._hero_portrait = host._portrait_rect(560.0)
	host._hero_portrait.position = Vector2(host.W - host._hero_portrait.size.x + 40, 20)
	hero.add_child(host._hero_portrait)
	var fade:= S.fade_rect(Vector2(host.W, 150), false)
	fade.position = Vector2(0, 210)
	hero.add_child(fade)
	hero.add_child(S.fade_rect(Vector2(host.W * 0.7, 360), true))
	var col:= S.vbox(8)
	col.position = Vector2(24, 120)
	col.custom_minimum_size.x = host.W * 0.6
	col.size.x = host.W * 0.6
	hero.add_child(col)
	col.add_child(S.one_line(S.label(str(host._girl.get("name", "")), 56, S.INK, 700)))
	host._hero_stats(col, true)

	var y:= 372.0
	var cards: Array = host._plan.get("cards", [])
	if not cards.is_empty():
		var grid:= GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		grid.position = Vector2(16, y)
		grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		host._content.add_child(grid)
		var cw:= (host.W - 32.0 - 10.0) * 0.5
		for c in cards:
			var rc:= host._route_card(c, cw)
			grid.add_child(rc)
			host._hits.append({"kind": "route", "route": str(c.route), "node": rc})
		y += grid.get_combined_minimum_size().y + 26.0
	else:
		y += 4.0
	var head:= S.label((host.t("path_of") % str(host._girl.get("name", ""))).to_upper(), 12, S.FAINT, 700, 2)
	head.position = Vector2(24, y)
	host._content.add_child(head)

	host._canvas = Canvas.new()
	host._canvas.size = host._content.size
	host._canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._content.add_child(host._canvas)
	var plan_lanes: Array = host._plan.get("lanes", [])
	if not plan_lanes.is_empty():
		var lane:= host._new_lane(plan_lanes[0], Vector2(0, y + 40.0), host.W)
		host._fill_lane(lane)
	host._avatar = S.round_texture(host._texture(str(host._girl.get("avatar", ""))), 54.0)
	host._avatar.modulate.a = 0.0
	host._content.add_child(host._avatar)

	host._sticky = Control.new()
	host._sticky.size = Vector2(host.W, 64)
	host._sticky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._path.add_child(host._sticky)
	var bar_bg:= ColorRect.new()
	bar_bg.name = "Bg"
	bar_bg.color = S.NIGHT
	bar_bg.size = host._sticky.size
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._sticky.add_child(bar_bg)
	var bar_line:= ColorRect.new()
	bar_line.color = Color(1, 1, 1, 0.07)
	bar_line.position = Vector2(0, host._sticky.size.y - 1)
	bar_line.size = Vector2(host.W, 1)
	bar_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.add_child(bar_line)

	var bar_fade:= S.fade_rect(Vector2(host.W, 34), false, 1.0)
	bar_fade.flip_v = true
	bar_fade.position = Vector2(0, host._sticky.size.y)
	bar_bg.add_child(bar_fade)
	var mini:= S.hbox(10)
	mini.name = "Mini"
	mini.position = Vector2(72, 12)
	host._sticky.add_child(mini)
	mini.add_child(S.round_texture(host._texture(str(host._girl.get("avatar", ""))), 36.0))
	var mc:= S.vbox(-2)
	mini.add_child(mc)
	mc.add_child(S.label(str(host._girl.get("name", "")), 17, S.INK, 700))
	var card:= host._here_card()
	var sub:= str(card.get("name", ""))
	if int(card.get("steps_total", 0)) > 0:
		sub = ("%s · " % sub if not sub.is_empty() else "") + host.t("steps") % [int(card.steps_done), int(card.steps_total)]
	mc.add_child(S.label(sub, 12, S.DIM))
	var back:= host._back_button()
	back.position = Vector2(14, 10)
	host._sticky.add_child(back)
	host._hits.append({"kind": "back", "node": back})

static func _portrait_rect(host: PathScreen, height: float) -> TextureRect:
	var r:= TextureRect.new()
	r.texture = host._texture(str(host._girl.get("portrait", "")))
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	var asp:= 0.684
	if r.texture != null and r.texture.get_height() > 0: asp = float(r.texture.get_width()) / float(r.texture.get_height())
	r.size = Vector2(height * asp, height)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

static func _back_button(host: PathScreen) -> Control:
	var b:= Control.new()
	b.size = Vector2(44, 44)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.tooltip_text = host.t("back")
	b.draw.connect( func() -> void:
		b.draw_circle(Vector2(22, 22), 22, Color(S.NIGHT, 0.55), true, -1.0, true)
		b.draw_circle(Vector2(22, 22), 21.5, Color(1, 1, 1, 0.14), false, 1.0, true)
		G.draw_glyph(b, "chevron_left", Rect2(12, 12, 20, 20), S.INK, 2.0))
	return b

static func _route_status_text(host: PathScreen, c: Dictionary) -> String:
	match str(c.get("status", "")):
		"current": return host.t("route_current")
		"done": return host.t("route_done")
		"closed": return host.t("route_closed")
		"unwritten": return host.t("route_unwritten")
	return host.t("route_ahead")

static func _route_card(host: PathScreen, c: Dictionary, width: float) -> Control:
	var color:= S.route_color(str(c.color_kind))
	var mine:= str(c.status) == "current"
	var p:= S.panel(Color(color, 0.1) if mine else S.GLASS, 18, 14, 11, Color(color, 0.55) if mine else S.GLASS_STROKE)
	p.custom_minimum_size.x = width
	var v:= S.vbox(4)
	p.add_child(v)
	var top:= S.hbox(7)
	v.add_child(top)
	top.add_child(G.make("dot", 12, color))
	top.add_child(S.one_line(S.label(str(c.name), 15, S.INK, 700)))
	v.add_child(S.one_line(S.label(host._route_status_text(c), 12, color.lightened(0.35) if mine else S.FAINT, 600)))
	var cam:= S.hbox(5)
	v.add_child(cam)
	cam.add_child(G.make("camera", 13, S.DIM))
	cam.add_child(S.label("%d / %d" % [int(c.photos_unlocked), int(c.photos_total)], 13, S.INK, 600))
	var sp:= Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cam.add_child(sp)
	cam.add_child(S.label(host.t("steps_n") % int(c.steps_total), 12, S.FAINT, 600))

	if int(c.tier) > 0 and str(c.status) != "closed":
		var tr:= S.hbox(0)
		tr.add_child(host._tier_pill(int(c.tier), 11))
		v.add_child(tr)
	var bar:= Control.new()
	bar.custom_minimum_size = Vector2(0, 4)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ratio:= float(c.photos_unlocked) / maxf(1.0, float(c.photos_total))
	bar.draw.connect( func() -> void:
		bar.draw_style_box(S.box(Color(1, 1, 1, 0.08), 2), Rect2(Vector2.ZERO, bar.size))
		if ratio > 0.0:
			bar.draw_style_box(S.box(color, 2), Rect2(Vector2.ZERO, Vector2(maxf(4.0, bar.size.x * ratio), bar.size.y))))
	v.add_child(bar)
	return p

static func _route_line(host: PathScreen, c: Dictionary) -> Control:
	var color:= S.route_color(str(c.color_kind))
	var mine:= str(c.status) == "current"
	var p:= S.panel(Color(color, 0.1) if mine else S.GLASS, 14, 14, 8, Color(color, 0.55) if mine else S.GLASS_STROKE)
	var h:= S.hbox(10)
	p.add_child(h)
	h.add_child(G.make("dot", 12, color))
	var v:= S.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(S.one_line(S.label(str(c.name), 14, S.INK, 700)))
	var status:= S.hbox(6)
	v.add_child(status)
	status.add_child(S.one_line(S.label(host._route_status_text(c), 11, color.lightened(0.35) if mine else S.FAINT, 600)))
	if int(c.tier) > 0 and str(c.status) != "closed":
		h.add_child(host._tier_pill(int(c.tier), 11))
	var cam:= S.hbox(5)
	cam.custom_minimum_size.x = 78
	cam.alignment = BoxContainer.ALIGNMENT_END
	cam.add_child(G.make("camera", 13, S.DIM))
	cam.add_child(S.label("%d / %d" % [int(c.photos_unlocked), int(c.photos_total)], 13, S.INK, 600))
	h.add_child(cam)
	return p

static func _left_width(host: PathScreen) -> float:
	return 404.0 if host.W >= 1100.0 else 344.0

static func _build_path_desktop(host: PathScreen) -> void:
	var lw:= host._left_width()

	var left:= Control.new()
	left.size = Vector2(lw, host.H)
	left.clip_contents = true
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._path.add_child(left)
	var ll:= Control.new()
	ll.size = left.size
	ll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var accent:= host._accent
	var hh:= host.H
	ll.draw.connect( func() -> void:
		S.draw_glow(ll, Vector2(lw * 0.62, 250), 300, Color(accent, 0.4))
		ll.draw_line(Vector2(lw - 1, 0), Vector2(lw - 1, hh), Color(1, 1, 1, 0.06), 1.0))
	left.add_child(ll)
	host._hero_portrait = host._portrait_rect(minf(600.0, host.H * 0.84))
	host._hero_portrait.position = Vector2(lw - host._hero_portrait.size.x + 46, 24)
	left.add_child(host._hero_portrait)

	var fade:= S.fade_rect(Vector2(lw, 240), false, 1.0)
	fade.position = Vector2(0, roundf(minf(280.0, host.H * 0.39)))
	left.add_child(fade)
	var solid:= ColorRect.new()
	solid.color = S.NIGHT
	solid.position = Vector2(0, fade.position.y + 240.0)
	solid.size = Vector2(lw, host.H)
	solid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(solid)
	left.add_child(S.fade_rect(Vector2(lw * 0.65, host.H), true))

	var back:= host._back_button()
	back.position = Vector2(28, 28)
	left.add_child(back)
	host._left_back = back
	host._hits.append({"kind": "back", "node": back})
	var col:= S.vbox(8)
	col.position = Vector2(30, 92)
	col.custom_minimum_size.x = lw - 60
	col.size.x = lw - 60
	left.add_child(col)
	col.add_child(S.one_line(S.label(str(host._girl.get("name", "")), 50, S.INK, 700)))
	host._hero_stats(col, false)

	var cards: Array = host._plan.get("cards", [])
	if not cards.is_empty():
		var routes:= S.vbox(8)
		routes.custom_minimum_size.x = lw - 48
		routes.size.x = lw - 48
		routes.position = Vector2(24, 400)
		left.add_child(routes)
		routes.add_child(S.label(host.t("routes").to_upper(), 11, S.FAINT, 700, 2))
		for c in cards:
			var line:= host._route_line(c)
			routes.add_child(line)
			host._hits.append({"kind": "route", "route": str(c.route), "node": line})
		routes.resized.connect(host._pin_routes.bind(routes, 92.0 + 210.0))

	host._scroll_box = Control.new()
	host._scroll_box.position = Vector2(lw, 0)
	host._scroll_box.size = Vector2(host.W - lw, host.H)
	host._scroll_box.clip_contents = true
	host._scroll_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._path.add_child(host._scroll_box)
	host._content = Control.new()
	host._content.size = Vector2(host.W - lw, 4000)
	host._content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._scroll_box.add_child(host._content)
	var head:= S.label((host.t("path_of") % str(host._girl.get("name", ""))).to_upper(), 11, S.FAINT, 700, 2)
	head.position = Vector2(34, 32)
	host._content.add_child(head)
	host._canvas = Canvas.new()
	host._canvas.size = host._content.size
	host._canvas.node_scale = 0.9
	host._canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._content.add_child(host._canvas)
	for plan_lane in host._plan.get("lanes", []):
		var lane:= host._new_lane(plan_lane, Vector2(14, 74), 286.0)
		host._fill_lane(lane)
	host._avatar = S.round_texture(host._texture(str(host._girl.get("avatar", ""))), 46.0)
	host._avatar.modulate.a = 0.0
	host._content.add_child(host._avatar)