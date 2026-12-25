# Menu (girl cards) builders extracted from PathScreen.
# Static helpers called by src/apps/path_screen.gd; behavior is identical to the original inline code.
extends RefCounted

const S = preload("res://src/apps/path/path_style.gd")
const G = preload("res://src/apps/path/path_glyph.gd")

static func _build_menu(host: PathScreen) -> void:
	var started:= Time.get_ticks_usec()
	host.menu_builds += 1
	host._kb_index = -1
	if host._menu != null:
		host._menu.queue_free()
	host._hits = host._hits.filter( func(h: Dictionary) -> bool: return str(h.kind) != "girl")
	host._cards.clear()
	host._menu = Control.new()
	host._menu.name = "Menu"
	host._menu.size = Vector2(host.W, host.H)
	host._menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._stage.add_child(host._menu)
	if host._path != null: host._stage.move_child(host._menu, host._path.get_index())
	host._menu_body = Control.new()
	host._menu_body.size = Vector2(host.W, host.H)
	host._menu_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._menu.add_child(host._menu_body)

	host._menu_header = Control.new()
	host._menu_header.size = Vector2(host.W, 140)
	host._menu_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._menu_body.add_child(host._menu_header)
	var x0:= 24.0 if host.phone else 56.0
	var y0:= 22.0 if host.phone else 40.0
	var title:= S.label(host.t("title"), 46 if host.phone else 44, S.INK, 700)
	title.position = Vector2(x0, y0)
	host._menu_header.add_child(title)
	var seen:= 0
	var total:= 0
	for g in host._girls:
		seen += int(g.get("photos_unlocked", 0))
		total += int(g.get("photos_total", 0))
	host._menu_pill = host._photo_pill(seen, total, true)
	host._menu_header.add_child(host._menu_pill)
	host._menu_pill.reset_size()
	host._menu_pill.position = Vector2(host.W - x0 - host._menu_pill.size.x, y0 + 12)
	var sub:= S.wrap(S.label(host.t("subtitle"), 17, S.DIM), 2)
	sub.position = Vector2(x0 + 2, y0 + (62 if host.phone else 60))
	sub.size.x = host.W - x0 * 2 - (0.0 if host.phone else 300.0)
	host._menu_header.add_child(sub)

	if host._girls.is_empty():
		var empty:= S.wrap(S.label(host.t("empty"), 18, S.DIM), 3)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.position = Vector2(x0, host.H * 0.42)
		empty.size.x = host.W - x0 * 2
		host._menu_body.add_child(empty)
	for i in host._girls.size():
		var card:= host._menu_card(i)
		host._menu_body.add_child(card.slot)
		host._cards.append(card)
	host._menu_height = 0.0
	for c in host._cards: host._menu_height = maxf(host._menu_height, (c.slot as Control).position.y + (c.slot as Control).size.y + 28.0)
	host._menu_scroll = clampf(host._menu_scroll, 0.0, maxf(0.0, host._menu_height - host.H))
	host.last_menu_ms = float(Time.get_ticks_usec() - started) / 1000.0

static func _menu_slot_rect(host: PathScreen, i: int) -> Rect2:
	if host.phone:
		return Rect2(16, 142 + i * 256, host.W - 32, 256)
	var n:= maxi(1, host._girls.size())
	var cols:= clampi(int(floor((host.W - 112.0 + 20.0) / 220.0)), 1, n)
	var cw:= minf(300.0, (host.W - 112.0 - (cols - 1) * 20.0) / cols)
	var row:= i / cols
	var col:= i % cols
	var used:= cols * cw + (cols - 1) * 20.0
	var left:= (host.W - used) * 0.5
	var slot_h:= minf(540.0, maxf(320.0, host.H - 150.0 - 28.0))
	return Rect2(left + col * (cw + 20.0), 150 + row * (slot_h + 32.0), cw, slot_h)

static func _update_card(host: PathScreen, i: int) -> void:
	if i < 0 or i >= host._cards.size(): return
	host.card_updates += 1
	var old: Dictionary = host._cards[i]
	var index:= (old.slot as Control).get_index()
	host._hits = host._hits.filter( func(h: Dictionary) -> bool: return not (str(h.kind) == "girl" and int(h.index) == i))
	(old.slot as Control).queue_free()
	var card:= host._menu_card(i)
	host._menu_body.add_child(card.slot)
	host._menu_body.move_child(card.slot, index)
	host._cards[i] = card

	var seen:= 0
	var total:= 0
	for g in host._girls:
		seen += int(g.get("photos_unlocked", 0))
		total += int(g.get("photos_total", 0))
	var label:= host._menu_pill.find_child("Count", true, false) as Label
	if label != null: label.text = "%d / %d" % [seen, total]

static func _photo_pill(host: PathScreen, seen: int, total: int, big: bool = false) -> PanelContainer:
	var p:= S.panel(S.GLASS, 99, 12 if big else 9, 7 if big else 4, S.GLASS_STROKE)
	var r:= S.hbox(7)
	p.add_child(r)
	r.add_child(G.make("camera", 16 if big else 13, S.DIM))
	var l:= S.label("%d / %d" % [seen, total], (20 if big else 18) if host.phone else (15 if big else 13), S.INK, 600)
	l.name = "Count"
	r.add_child(l)
	return p

static func _chip(host: PathScreen, text: String, color: Color, size_: int = 13, filled: bool = false) -> PanelContainer:

	var p:= S.panel(Color(S.NIGHT_2.lerp(color, 0.22 if filled else 0.16), 0.88), 99, 9, 3, Color(color, 0.5))
	var r:= S.hbox(6)
	p.add_child(r)
	r.add_child(G.make("dot", size_ - 1, color))
	r.add_child(S.label(text, size_, color.lightened(0.45), 600))
	return p

static func _tier_pill(host: PathScreen, tier: int, size_: int = 12) -> PanelContainer:
	var c:= S.tier_color(tier)
	var p:= S.panel(Color(c, 0.16), 99, 8, 3, Color(c, 0.5))
	var r:= S.hbox(5)
	p.add_child(r)
	r.add_child(G.make("lock", size_ + 1, c.lightened(0.4)))
	r.add_child(S.label(host._tier_text(tier), size_, c.lightened(0.5), 700))
	return p

static func _menu_card(host: PathScreen, i: int) -> Dictionary:
	var g: Dictionary = host._girls[i]
	var sm:= host._summary(i)
	var accent:= S.girl_accent(i)
	var slot_rect:= host._menu_slot_rect(i)
	var slot:= Control.new()
	slot.name = "Girl_%s" % str(g.get("id", i))
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.position = slot_rect.position
	slot.size = slot_rect.size
	var card_rect: Rect2
	var pr_h: float
	if host.phone:
		card_rect = Rect2(0, 50, slot_rect.size.x, 206)
		pr_h = 318.0
	else:
		card_rect = Rect2(0, 70, slot_rect.size.x, slot_rect.size.y - 70.0)
		pr_h = 560.0
	var rad:= 30 if host.phone else 26

	var card:= Control.new()
	card.position = card_rect.position
	card.size = card_rect.size
	card.clip_contents = true
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.draw.connect( func() -> void:
		card.draw_style_box(S.box(S.NIGHT_2.lerp(accent, 0.09), rad), Rect2(Vector2.ZERO, card.size)))
	slot.add_child(card)
	var light:= Control.new()
	light.size = card.size
	light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	light.draw.connect(host._draw_card_light.bind(light, accent, i))

	S.rounded(light, card.size, rad)
	card.add_child(light)

	var pclip:= Control.new()
	pclip.position = Vector2(0, card_rect.position.y - (54 if host.phone else 76))
	pclip.size = Vector2(card_rect.size.x, card_rect.end.y - pclip.position.y)
	pclip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(pclip)
	var portrait:= TextureRect.new()
	portrait.texture = host._texture(str(g.get("portrait", "")))
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	var asp:= 0.684
	if portrait.texture != null and portrait.texture.get_height() > 0:
		asp = float(portrait.texture.get_width()) / float(portrait.texture.get_height())
	portrait.size = Vector2(pr_h * asp, pr_h)
	if host.phone:
		portrait.position = Vector2(card_rect.size.x - portrait.size.x + 6, 0)
	else:
		portrait.position = Vector2((card_rect.size.x - portrait.size.x) * 0.5, 0)
	portrait.pivot_offset = Vector2(portrait.size.x * 0.5, portrait.size.y)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE

	S.rounded(portrait, Vector2(pclip.size.x, pclip.size.y + 200.0), rad, Vector2( - portrait.position.x, -200.0))
	pclip.add_child(portrait)

	var info:= Control.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(info)
	var col:= S.vbox(6)
	info.add_child(col)
	col.add_child(S.one_line(S.label(str(g.get("name", "")), 34 if host.phone else 30, S.INK, 700)))
	var card_info: Dictionary = sm.get("card", {})
	var here_step: Dictionary = sm.get("here_step", {})
	if bool(g.get("closed", false)):
		col.add_child(S.wrap(S.label(host.t("other_route"), 14, S.FAINT), 2))
	else:
		if not str(card_info.get("name", "")).is_empty():
			var chip_row:= S.hbox(0)
			chip_row.add_child(host._chip(str(card_info.name), S.route_color(str(card_info.get("color_kind", PathScreen.TRUNK)))))
			col.add_child(chip_row)
		col.add_child(S.spacer(2))
		col.add_child(S.label(host.t("here").to_upper(), 13, Color(accent, 0.95), 700, 2))
		var where:= str(here_step.get("title", ""))
		if not str((g.get("position", {}) as Dictionary).get("fork", "")).is_empty(): where = host.t("choice_ahead")
		elif where.is_empty(): where = host._ending_text(g)
		col.add_child(S.wrap(S.label(where, 17, S.INK, 600), 1 if host.phone else 2))
	var stats:= S.hbox(14)
	var st_col:= S.vbox(5)
	var steps_total:= int(card_info.get("steps_total", 0))
	var steps_done:= int(card_info.get("steps_done", 0))
	if steps_total > 0:
		st_col.add_child(S.label(host.t("steps") % [steps_done, steps_total], 13, S.DIM, 600))
		var bar:= Control.new()
		bar.custom_minimum_size = Vector2(110 if host.phone else 120, 5)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ratio:= float(steps_done) / maxf(1.0, float(steps_total))
		bar.draw.connect( func() -> void:
			bar.draw_style_box(S.box(Color(1, 1, 1, 0.1), 3), Rect2(Vector2.ZERO, bar.size))
			bar.draw_style_box(S.box(accent, 3), Rect2(Vector2.ZERO, Vector2(maxf(6.0, bar.size.x * ratio), bar.size.y))))
		st_col.add_child(bar)
		stats.add_child(st_col)
	var cam:= S.hbox(5)
	cam.add_child(G.make("camera", 14, S.DIM))
	cam.add_child(S.label("%d / %d" % [int(g.get("photos_unlocked", 0)), int(g.get("photos_total", 0))], 13, S.INK, 600))
	stats.add_child(cam)
	if int(sm.get("locked", 0)) > 0:
		var lk:= S.hbox(4)
		lk.add_child(G.make("lock", 13, S.FAINT))
		lk.add_child(S.label(str(int(sm.locked)), 13, S.DIM, 600))
		stats.add_child(lk)

	if host.phone:
		info.position = Vector2(22, card_rect.position.y + 16)
		col.custom_minimum_size.x = card_rect.size.x * 0.56
		col.size.x = card_rect.size.x * 0.56
		info.add_child(stats)
		stats.position = Vector2(0, card_rect.size.y - 46)
		var side_fade:= S.fade_rect(Vector2(card_rect.size.x * 0.75, card_rect.size.y), true)
		S.rounded(side_fade, card_rect.size, rad)
		card.add_child(side_fade)
	else:

		var fade_layer:= Control.new()
		fade_layer.position = card_rect.position
		fade_layer.size = card_rect.size
		fade_layer.clip_contents = true
		fade_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(fade_layer)
		slot.move_child(fade_layer, info.get_index())
		var fade:= S.fade_rect(Vector2(card_rect.size.x, 330), false)
		fade.position = Vector2(0, card_rect.size.y - 330)
		S.rounded(fade, card_rect.size, rad, Vector2(0, - (card_rect.size.y - 330)))
		fade_layer.add_child(fade)
		var fade2:= S.fade_rect(Vector2(card_rect.size.x, 250), false)
		fade2.position = Vector2(0, card_rect.size.y - 250)
		S.rounded(fade2, card_rect.size, rad, Vector2(0, - (card_rect.size.y - 250)))
		fade_layer.add_child(fade2)
		for l in col.find_children("*", "Label", true, false):
			if l.get_parent().get_parent() is PanelContainer: continue
			(l as Label).add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
			(l as Label).add_theme_constant_override("shadow_outline_size", 8)
			(l as Label).add_theme_constant_override("shadow_offset_y", 1)
		col.custom_minimum_size.x = card_rect.size.x - 36
		col.size.x = card_rect.size.x - 36
		col.add_child(S.spacer(6))

		stats.remove_child(cam)
		var line2:= S.hbox(14)
		line2.add_child(cam)
		for extra in stats.get_children():
			if extra != st_col:
				stats.remove_child(extra)
				line2.add_child(extra)
		col.add_child(stats)
		col.add_child(line2)
		info.position = Vector2(18, card_rect.end.y - 56)
		col.resized.connect(host._pin_above.bind(col))
	var edge:= Control.new()
	edge.position = card_rect.position
	edge.size = card_rect.size
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(edge)
	edge.draw.connect( func() -> void:
		var hov:= host.hover_index == i
		var b: StyleBoxFlat = S.box(Color.TRANSPARENT, rad, Color(accent, 0.75) if hov else Color(1, 1, 1, 0.1), 2 if hov else 1).duplicate()
		b.draw_center = false
		edge.draw_style_box(b, Rect2(Vector2.ZERO, edge.size)))
	var hint: Control = null
	if not host.phone:
		hint = S.panel(Color(S.NIGHT, 0.7), 99, 10, 5, Color(accent, 0.5))
		var open_row:= S.hbox(6)
		hint.add_child(open_row)
		open_row.add_child(S.label(host.t("open"), 13, accent.lightened(0.35), 700))
		open_row.add_child(G.make("arrow_right", 13, accent.lightened(0.35)))
		hint.position = Vector2(16, card_rect.end.y - 44)
		hint.modulate.a = 0.0
		slot.add_child(hint)

		info.position.y -= 34
	host._hits.append({"kind": "girl", "index": i, "node": edge})
	return {"slot": slot, "card": card, "light": light, "portrait": portrait, "pclip": pclip, "info": info,
		"edge": edge, "hint": hint, "base_y": slot.position.y, "accent": accent, "rect": card_rect}

static func _pin_above(host: PathScreen, col: Control) -> void:
	if is_instance_valid(col): col.position.y = - col.size.y

static func _pin_routes(host: PathScreen, routes: Control, floor_y: float) -> void:
	if is_instance_valid(routes): routes.position.y = maxf(floor_y, host.H - 24.0 - routes.size.y)

static func _ending_text(host: PathScreen, g: Dictionary) -> String:
	match str(g.get("ending", "written")):
		"unwritten": return host.t("ending_unwritten")
		"blocked":
			for r in g.get("routes", []):
				for st in (r as Dictionary).get("steps", []):
					var line:= host._closed_by_line(st)
					if (st as Dictionary).has("closed_by") and not line.is_empty(): return line
			return host.t("ending_blocked")
		"dead_end": return host.t("ending_dead")
	return host.t("end_written")

static func _draw_card_light(host: PathScreen, light: Control, accent: Color, i: int) -> void:
	var sz:= light.size
	var hov:= host.hover_index == i
	if host.phone:
		S.draw_glow(light, Vector2(sz.x * 0.78, sz.y * 0.35), 210, Color(accent, 0.5 if hov else 0.4))
		S.draw_glow(light, Vector2(sz.x * 0.1, sz.y * 1.05), 170, Color(accent, 0.12))
	else:
		S.draw_glow(light, Vector2(sz.x * 0.5, sz.y * 0.3), 230, Color(accent, 0.55 if hov else 0.38))
		S.draw_glow(light, Vector2(sz.x * 0.5, sz.y * 1.0), 200, Color(accent, 0.18))

	var ph:= fmod(host.clock + i * 1.3, 7.0) / 1.1
	if ph < 1.0:
		var x:= lerpf( - sz.x * 0.4, sz.x * 1.4, ph)
		var pts:= PackedVector2Array([Vector2(x, 0), Vector2(x + 46, 0), Vector2(x - 74, sz.y), Vector2(x - 120, sz.y)])
		light.draw_colored_polygon(pts, Color(1, 1, 1, 0.05 * sin(ph * PI)))