extends RefCounted
## NovaShop space HUD builders: header, sell bar, PullSheet (counts, odds, pull
## button), front caption/pills and the big-card HUD. Extracted verbatim from
## nova_shop_screen.gd. Static builders receive the screen as `host`.

const Catalog = preload("res://src/apps/novashop/shop_catalog.gd")
const NovaCoinServiceScript = preload("res://src/services/nova_coin.gd")

const RAIL_W:= 256.0
const SHEET_NARROW_X:= 760.0
const SHEET_MARGIN:= 16.0

const INK:= Color("f4f0f7")
const DIM:= Color("a49bb0")
const FAINT:= Color("6b637a")
const PINK:= Color("ff2e88")
const GOOD:= Color("7de2b0")

class PackIcon extends Control:
	var tint:= Color.WHITE
	func _draw() -> void:
		var w:= size.x * 0.62
		var h:= size.y * 0.86
		for k in 3:
			var off:= Vector2(k * size.x * 0.17, (2 - k) * size.y * 0.04)
			var face:= StyleBoxFlat.new()
			face.bg_color = Color("2a1650").lerp(tint.darkened(0.4), 0.3 * k)
			face.set_corner_radius_all(int(size.x * 0.08))
			face.set_border_width_all(1)
			face.border_color = Color(tint.lightened(0.3), 0.5 + 0.2 * k)
			face.anti_aliasing = true
			draw_style_box(face, Rect2(off, Vector2(w, h)))
		var c:= Vector2(size.x * 0.34 + w * 0.5, h * 0.5)
		var s:= w * 0.2
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, - s), c + Vector2(s * 0.25, - s * 0.25), c + Vector2(s, 0), c + Vector2(s * 0.25, s * 0.25), c + Vector2(0, s), c + Vector2( - s * 0.25, s * 0.25), c + Vector2( - s, 0), c + Vector2( - s * 0.25, - s * 0.25)]), Color(1, 1, 1, 0.9))

static func build_space_hud(host: NovaShopScreen, offer: Dictionary) -> void:
	host._pose_dirty = 2
	var key:= "%s|%d|%d|%d|%s|%s|%d|%s|%d|%s" % [str(offer.get("id", "")), host._items.size(), host._offer_count(offer).x, host.shop.duplicates_total(), str(host.shop.free_available), str(host._is_linked()), host._count_choice, str(host.shop.multi_pull), host._balance(), str(host.shop.selling)]
	if key == host._space_key and host._layers["space"].get_child_count() > 0:
		refresh_caption(host, true)
		return
	host._space_key = key

	host._hud_steps.clear()
	for k in ["sheet", "buy", "free_line", "counts", "big_cap", "big_pills", "big_title", "big_who", "big_actions", "big_hint", "big_full", "big_sell"]:
		host._n.erase(k)
	var layer: Control = host._layers["space"]
	for child in layer.get_children():
		layer.remove_child(child)
		child.queue_free()
	var big: Control = host._layers["big"]
	for child in big.get_children():
		big.remove_child(child)
		child.queue_free()
	var tint:= host._offer_tint(offer)
	var pool:= host.shop.offer_items(offer)
	var owned:= host._offer_count(offer).x

	var top:= host._vbox(10, false)
	top.name = "SpaceHeader"
	layer.add_child(top)
	var head:= host._row_box(14)
	head.alignment = BoxContainer.ALIGNMENT_BEGIN
	if host.phone_layout:
		var back:= host._button_round("‹", 60, 30)
		back.name = "Back"
		back.pressed.connect(host._go_home)
		back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(back)
	var titles:= host._vbox(2, false)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title: Label = host._hud.label(host._offer_name(offer), 30 if host.phone_layout else 26, tint.lightened(0.2), true)
	title.name = "SpaceTitle"
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	titles.add_child(title)
	var sub_key:= "novashop.constellation_count" if host._is_orb(offer) else "novashop.pack_count"
	var sub_fallback:= "Sa constellation · %d / %d images" if host._is_orb(offer) else "Le paquet · %d / %d images"
	var sub: Label = host._hud.label(host._t_(sub_key, sub_fallback) % [owned, pool.size()], 13, DIM)
	sub.name = "SpaceCount"
	sub.clip_text = true
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	titles.add_child(sub)
	head.add_child(titles)
	if host.phone_layout:
		var chip:= host._balance_chip()
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(chip)
	top.add_child(head)

	var pills:= HFlowContainer.new()
	pills.name = "RarityCounts"
	pills.alignment = FlowContainer.ALIGNMENT_CENTER if host.phone_layout else FlowContainer.ALIGNMENT_END
	pills.add_theme_constant_override("h_separation", host._hud.i(8))
	pills.add_theme_constant_override("v_separation", host._hud.i(6))
	pills.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var totals: Dictionary = {}
	var mine: Dictionary = {}
	for raw in pool:
		var item: Dictionary = raw
		var r:= str(item.get("rarity", ""))
		totals[r] = int(totals.get(r, 0)) + 1
		if bool(item.get("owned", false)):
			mine[r] = int(mine.get(r, 0)) + 1
	var order:= host._rarity_order()
	order.reverse()
	for r in order:
		if not totals.has(r):
			continue
		var text:= "%d / %d" % [int(mine.get(r, 0)), int(totals[r])]
		if not host.phone_layout:
			text = "%s %s" % [host._rarity_label(r), text]
		pills.add_child(host._hud.pill(text, host._rarity_color(r), 12))

	var sell:= make_sell_bar(host, offer)
	if host.phone_layout:
		top.add_child(pills)
		var sell_row:= host._row_box(0)
		sell_row.add_child(sell)
		top.add_child(sell_row)
		top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		top.offset_left = host._s(18)
		top.offset_right = - host._s(18)
		top.offset_top = host._s(22)
	else:
		top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		top.offset_left = RAIL_W + 34
		top.offset_right = -24
		top.offset_top = 20
		var right:= host._vbox(8, false)
		right.name = "SpaceRight"
		right.add_child(pills)
		var sell_row2:= host._row_box(0)
		sell_row2.alignment = BoxContainer.ALIGNMENT_END
		sell_row2.add_child(sell)
		right.add_child(sell_row2)
		right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		right.offset_right = -24
		right.offset_top = 24
		right.custom_minimum_size = Vector2(minf(480.0, maxf(220.0, host.size.x - RAIL_W - 330.0)), 0)
		layer.add_child(right)
		for side in [-1, 1]:
			var arrow:= host._button_round("‹" if side < 0 else "›", 44, 24)
			arrow.name = "ArrowLeft" if side < 0 else "ArrowRight"
			arrow.pressed.connect(host._step.bind(side))
			layer.add_child(arrow)
			host._n["arrow%d" % side] = arrow

	var cap:= host._vbox(6)
	cap.name = "FrontCaption"
	var t1:= host._centered("", 19, INK, true)
	t1.name = "FrontTitle"
	cap.add_child(t1)
	var row:= host._row_box(8)
	row.name = "FrontPills"
	cap.add_child(row)
	layer.add_child(cap)
	host._n["caption"] = cap
	host._n["caption_title"] = t1
	host._n["caption_row"] = row
	host._n["caption_key"] = ""
	host._n["caption_pills"] = {}
	host._n.erase("caption_copies")
	host._n.erase("caption_place")
	refresh_caption(host, true)
	host._refresh_balance()
	build_sheet(host, offer, layer)
	host._refresh_balance()

	var built_for:= key
	host._hud_steps_frame = host._frames_open
	host._hud_steps.append( func() -> void:
		if host._space_key == built_for:
			build_big_hud(host, offer)
			refresh_caption(host, true))
	if not host._stage_hud:
		host._finish_hud()

static func make_sell_bar(host: NovaShopScreen, offer: Dictionary) -> Control:
	var chars:= host._offer_characters(offer)
	var count:= host.shop.duplicates_of(chars) if not chars.is_empty() else 0
	var value:= count * host.shop.sell_price
	var bar: PanelContainer = host._hud.glass(40, 0.55, 0.0)
	bar.name = "SellBar"
	var face: StyleBoxFlat = bar.get_theme_stylebox("panel")
	face.bg_color = Color(0.03, 0.12, 0.09, 0.7)
	face.border_color = Color(GOOD, 0.35)
	face.content_margin_left = host._hud.s(14)
	face.content_margin_right = host._hud.s(5)
	face.content_margin_top = host._hud.s(4)
	face.content_margin_bottom = host._hud.s(4)
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	var row:= host._row_box(10)
	bar.add_child(row)
	var count_text:= host._t_("novashop.dupes_count_one", "%d duplicate to sell") if count == 1 else host._t_("novashop.dupes_count", "%d duplicates to sell")
	var label: Label = host._hud.label(count_text % count, 13, INK)
	label.name = "SellCount"
	row.add_child(label)
	var button:= host._button_secondary(host._t_("novashop.sell_all", "Sell all · +%s NC") % NovaCoinServiceScript.format_amount(value), 13, Color(GOOD, 0.6))
	button.name = "SellAll"
	button.disabled = host.shop.selling

	button.pressed.connect( func() -> void: host._open_sell_confirm("", chars))
	row.add_child(button)
	bar.visible = count > 0 and host.shop.sell_price > 0 and host._is_linked()
	return bar

static func build_sheet(host: NovaShopScreen, offer: Dictionary, layer: Control) -> void:
	# Captions: 13 on desktop, 12 on phone (phone keeps its current look).
	var cap_size := 12.0 if host.phone_layout else 13.0
	var sheet: PanelContainer = host._hud.glass(28 if host.phone_layout else 22, 0.82, 0.12)
	sheet.name = "PullSheet"
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	var sf: StyleBoxFlat = sheet.get_theme_stylebox("panel")
	sf.set_content_margin_all(host._hud.s(18) if host.phone_layout else 16.0)
	layer.add_child(sheet)
	host._n["sheet"] = sheet
	var tint:= host._offer_tint(offer)
	var col:= host._vbox(14 if host.phone_layout else 10, false)
	sheet.add_child(col)
	var head:= host._row_box(12)
	head.alignment = BoxContainer.ALIGNMENT_BEGIN
	head.add_child(pack_icon(host, tint))
	var texts:= host._vbox(2, false)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var chars:= host._offer_characters(offer)
	var written:= Catalog.offer_title(offer)
	var head_text:= written if not written.is_empty() else (host._t_("novashop.pull_from", "Draw from %s") % host._offer_name(offer) if chars.size() == 1 else host._offer_name(offer))
	var head_label: Label = host._hud.label(head_text, 17, INK, true)
	head_label.name = "SheetTitle"
	# Wrap instead of clipping: long titles ("Tirer chez Toutes les filles", es, pt_br)
	# do not fit the desktop sheet next to the counts and the pull button.
	head_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_label.custom_minimum_size = Vector2(1.0, 0.0)
	texts.add_child(head_label)
	var sub_text:= str(offer.get("subtitle", ""))
	if sub_text.is_empty():
		sub_text = host._t_("novashop.pull_girl_sub", "A random picture of %s") % host._offer_name(offer) if chars.size() == 1 else host._t_("novashop.pull_any_sub", "A random picture from all the girls")
	var sub_label: Label = host._hud.label(sub_text, cap_size, DIM)
	sub_label.name = "SheetSub"
	sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_label.custom_minimum_size = Vector2(1.0, 0.0)
	texts.add_child(sub_label)
	head.add_child(texts)

	var odds:= HFlowContainer.new()
	odds.name = "Odds"
	odds.add_theme_constant_override("h_separation", host._hud.i(10))
	odds.add_theme_constant_override("v_separation", host._hud.i(2))
	odds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for entry in host._offer_odds(offer):
		var rarity:= str(entry["rarity"])
		var pill: Label = host._hud.label("%s %d %%" % [host._rarity_label(rarity), int(entry["percent"])], cap_size, host._rarity_color(rarity).lightened(0.2), true)
		pill.add_theme_constant_override("shadow_outline_size", 0)
		odds.add_child(pill)
	var odds_row:= host._row_box(10)
	odds_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	odds_row.add_child(host._hud.label(host._t_("novashop.odds", "Odds"), cap_size, FAINT, true))
	odds_row.add_child(odds)
	odds.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var counts:= [1]
	if host.shop != null:
		for n in [3, 5]:
			if host.shop.offers_count(n):
				counts.append(n)
	if not counts.has(host._count_choice):
		host._count_choice = 1
	var seg:= HBoxContainer.new()
	seg.name = "Counts"
	seg.add_theme_constant_override("separation", host._hud.i(8))
	seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seg.visible = counts.size() > 1
	for n in counts:
		seg.add_child(host._count_button(offer, n))
	var buy:= host._button_primary("", "", 17)
	buy.name = "PullButton"
	buy.pressed.connect( func() -> void: host._on_pull_pressed(str(offer.get("id", ""))))
	var free_line:= host._row_box(8)
	free_line.name = "FreeLine"
	free_line.alignment = BoxContainer.ALIGNMENT_CENTER if host.phone_layout else BoxContainer.ALIGNMENT_BEGIN
	var free_star: Label = host._hud.label("✦", cap_size, GOOD, true)
	free_star.name = "FreeStar"
	free_line.add_child(free_star)
	var free_text: Label = host._hud.label(host._t_("novashop.free_one", "Free daily draw available (1 card)"), cap_size, GOOD)
	free_text.name = "FreeText"
	free_line.add_child(free_text)
	var narrow:= not host.phone_layout and host.size.x < SHEET_NARROW_X
	if host.phone_layout or narrow:
		if narrow:
			# 640x620 window: the rail keeps RAIL_W, the sheet takes what is left and
			# stacks the info, the counts and the pull button on separate rows so no
			# child can leave the sheet or the window.
			seg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			seg.custom_minimum_size = Vector2.ZERO
			free_line.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_child(head)
		col.add_child(odds_row)
		col.add_child(seg)
		col.add_child(buy)
		col.add_child(free_line)
		sheet.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		if host.phone_layout:
			sheet.offset_left = host._s(14)
			sheet.offset_right = - host._s(14)
			sheet.offset_bottom = - host._s(14)
			sheet.offset_top = - host._s(14)
		else:
			# Sheet width = size.x - RAIL_W - SHEET_MARGIN * 2.
			sheet.offset_left = RAIL_W + SHEET_MARGIN
			sheet.offset_right = - SHEET_MARGIN
			sheet.offset_bottom = -18.0
			sheet.offset_top = -18.0
		sheet.grow_vertical = Control.GROW_DIRECTION_BEGIN
	else:
		var line:= host._row_box(18)
		line.alignment = BoxContainer.ALIGNMENT_BEGIN
		var left:= host._vbox(6, false)
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left.add_child(head)
		left.add_child(odds_row)
		line.add_child(left)
		# Counts ask for 300 only on a wide window, 240 below 1150, and never
		# more than what the sheet can hold next to the info and the pull button.
		var counts_w:= minf(240.0 if host.size.x < 1150.0 else 300.0, maxf(0.0, host.size.x - RAIL_W - SHEET_MARGIN * 2.0 - 220.0))
		seg.custom_minimum_size = Vector2(counts_w, 0)
		seg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(seg)
		var right:= host._vbox(6, false)
		right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		right.add_child(buy)
		right.add_child(free_line)
		line.add_child(right)
		col.add_child(line)
		sheet.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		# Sheet width = size.x - RAIL_W - SHEET_MARGIN * 2.
		sheet.offset_left = RAIL_W + SHEET_MARGIN
		sheet.offset_right = - SHEET_MARGIN
		sheet.offset_bottom = -18.0
		sheet.offset_top = -18.0
		sheet.grow_vertical = Control.GROW_DIRECTION_BEGIN
	host._sheet_narrow = narrow
	if not sheet.resized.is_connected(host._on_sheet_resized):
		sheet.resized.connect(host._on_sheet_resized)
	host._n["buy"] = buy
	host._n["free_line"] = free_line
	host._n["counts"] = seg
	refresh_sheet(host)

static func count_button(host: NovaShopScreen, offer: Dictionary, n: int) -> Button:
	var col:= VBoxContainer.new()
	col.add_theme_constant_override("separation", host._hud.i(1))
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var top: Label = host._hud.label("×%d" % n, 17, INK, true)
	top.name = "Top"
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(top)
	var price: Control = host._hud.coin_amount(NovaCoinServiceScript.format_amount(host.shop.pull_cost(offer, n)), 12.0 if host.phone_layout else 13.0)
	price.name = "Price"
	col.add_child(price)
	var on:= n == host._count_choice
	var bw:= maxi(1, host._hud.i(1)) * (2 if on else 1)
	var faces:= [
		host._face(Color(1, 1, 1, 0.13) if on else Color(1, 1, 1, 0.035), 14, Color("ffd0e4") if on else Color(1, 1, 1, 0.12), bw),
		host._face(Color(1, 1, 1, 0.16) if on else Color(1, 1, 1, 0.07), 14, Color("ffd0e4") if on else Color(1, 1, 1, 0.25), bw),
		host._face(Color(1, 1, 1, 0.2), 14, Color("ffd0e4"), bw),
		host._face(Color(1, 1, 1, 0.16) if on else Color(1, 1, 1, 0.07), 14, Color(1, 1, 1, 0.6), bw),
	]
	var b:= host._button_shell(col, faces, Vector2(host._hud.s(8), host._hud.s(7)))
	b.name = "Count_%d" % n
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_theme_color_override("font_color", INK if on else DIM)
	price.modulate.a = 1.0 if on else 0.7
	b.pressed.connect(host.choose_count.bind(n))
	return b

static func refresh_sheet(host: NovaShopScreen) -> void:
	var buy: Button = host._n.get("buy")
	if buy == null or not is_instance_valid(buy) or host.shop == null:
		return
	var offer: Dictionary = host.shop.offer_of(host._offer_id)
	if offer.is_empty():
		return
	var free:= host._free_for(offer)
	host._refresh_free_line()
	if not host._is_linked():
		host._set_primary(buy, host._t_("novashop.link_button", "Link my NovaCoins"), "", PINK)
		buy.disabled = false
		buy.set_meta("action", "link")
		return
	buy.set_meta("action", "pull")
	if free and host._count_choice == 1:
		host._set_primary(buy, host._t_("novashop.free_button", "Today's free pull"), "", GOOD)
		buy.disabled = false
		return
	var cost:= host.shop.pull_cost(offer, host._count_choice)
	var text:= host._t_("novashop.pull_button", "Pull a picture") if host._count_choice == 1 else host._t_("novashop.open_many", "Open %d cards") % host._count_choice
	host._set_primary(buy, text, NovaCoinServiceScript.format_amount(cost), PINK if host._balance() >= cost else Color(PINK, 0.55))
	buy.disabled = host.shop.buying != ""

static func pack_icon(host: NovaShopScreen, tint: Color) -> Control:
	var c:= PackIcon.new()
	c.tint = tint
	c.custom_minimum_size = Vector2(host._hud.s(44), host._hud.s(50))
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

static func refresh_caption(host: NovaShopScreen, force:= false) -> void:
	var cap: Control = host._n.get("caption")
	if cap == null or not is_instance_valid(cap):
		return
	if host._items.is_empty():
		cap.visible = false
		return
	var index:= clampi(int(roundf(host._scroll)), 0, host._items.size() - 1)
	var item: Dictionary = host._items[index]
	var key:= "%s|%s|%d|%d" % [str(item.get("id", "")), str(item.get("owned", false)), int(item.get("dupes", 0)), host._items.size()]
	if not force and key == str(host._n.get("caption_key", "")):
		return
	host._n["caption_key"] = key
	var owned:= bool(item.get("owned", false))
	(host._n["caption_title"] as Label).text = host._item_title(item) if owned else host._t_("novashop.locked_card", "Card to discover")

	var row: HBoxContainer = host._n["caption_row"]
	var pills: Dictionary = host._n.get("caption_pills", {})
	var rarity:= str(item.get("rarity", "commune"))
	if not pills.has(rarity):
		var pill:= host._rarity_pill(rarity)
		row.add_child(pill)
		row.move_child(pill, 0)
		pills[rarity] = pill
		host._n["caption_pills"] = pills
	for r in pills:
		(pills[r] as Control).visible = r == rarity
	var copies: Control = host._n.get("caption_copies")
	var dupes:= int(item.get("dupes", 0))
	if owned and dupes > 0:
		var text:= host._t_("novashop.copies", "x%d") % (dupes + 1)
		if copies == null or not is_instance_valid(copies) or str(copies.get_meta("text", "")) != text:
			if copies != null and is_instance_valid(copies):
				row.remove_child(copies)
				copies.queue_free()
			copies = host._copies_pill(dupes + 1)
			copies.set_meta("text", text)
			row.add_child(copies)
			host._n["caption_copies"] = copies
		copies.visible = true
	elif copies != null and is_instance_valid(copies):
		copies.visible = false
	var place: Label = host._n.get("caption_place")
	if place == null or not is_instance_valid(place):
		place = host._hud.label("", 12.0 if host.phone_layout else 13.0, DIM)
		host._n["caption_place"] = place
		row.add_child(place)
	row.move_child(place, row.get_child_count() - 1)
	place.text = "%d / %d" % [index + 1, host._items.size()]

	if host._mode == "big" or host._focus > 0.0:
		refresh_big(host)

static func build_big_hud(host: NovaShopScreen, _offer: Dictionary) -> void:
	var layer: Control = host._layers["big"]
	var cap:= host._vbox(8, host.phone_layout)
	cap.name = "BigCaption"
	layer.add_child(cap)
	var pills:= host._row_box(8)
	pills.name = "BigPills"
	if not host.phone_layout:
		pills.alignment = BoxContainer.ALIGNMENT_BEGIN
	cap.add_child(pills)
	var title: Label = host._centered("", 22, INK, true) if host.phone_layout else host._hud.label("", 24, INK, true)
	title.name = "BigTitle"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size = Vector2(host._s(300) if host.phone_layout else 300.0, 0)
	cap.add_child(title)
	var who: Label = host._centered("", 14, DIM) if host.phone_layout else host._hud.label("", 14, DIM)
	who.name = "BigWho"
	cap.add_child(who)
	var actions: BoxContainer = host._row_box(12) if host.phone_layout else host._vbox(10, false)
	actions.name = "BigActions"
	var full:= host._button_secondary(host._t_("novashop.fullscreen", "Full screen") if host.phone_layout else host._t_("novashop.open_in_images", "Open in Pictures"), 14)
	full.name = "OpenFull"
	full.pressed.connect(host._open_front_viewer)
	actions.add_child(full)
	var sell:= host._button_secondary("", 14, Color(GOOD, 0.5))
	sell.name = "SellOne"
	sell.pressed.connect( func() -> void:
		var item:= host._front_item()
		if not item.is_empty():
			host._open_sell_confirm(str(item.get("id", ""))))
	actions.add_child(sell)
	var close:= host._button_secondary(host._t_("novashop.close", "Close"), 14)
	close.name = "CloseBig"
	close.pressed.connect(host._close_big)
	actions.add_child(close)
	var hint: Label = host._centered(host._t_("novashop.tilt_hint_touch", "Slide your finger over the card"), 12, FAINT) if host.phone_layout else host._hud.label(host._t_("novashop.tilt_hint_mouse", "Move the mouse over the card to tilt it."), 12, FAINT)
	hint.name = "BigHint"
	if host.phone_layout:
		layer.add_child(actions)
		layer.add_child(hint)
	else:
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var gap:= Control.new()
		gap.custom_minimum_size = Vector2(0, 10)
		cap.add_child(gap)
		cap.add_child(actions)
		cap.add_child(hint)
	host._n["big_cap"] = cap
	host._n["big_pills"] = pills
	host._n["big_title"] = title
	host._n["big_who"] = who
	host._n["big_actions"] = actions
	host._n["big_hint"] = hint
	host._n["big_full"] = full
	host._n["big_sell"] = sell

static func refresh_big(host: NovaShopScreen) -> void:
	var title: Label = host._n.get("big_title")
	if title == null or not is_instance_valid(title) or host._items.is_empty():
		return
	var item:= host._front_item()
	var owned:= bool(item.get("owned", false))
	title.text = host._item_title(item) if owned else host._t_("novashop.locked_card", "Card to discover")
	var single:= host._offer_characters(host.shop.offer_of(host._offer_id)).size() == 1
	var who: Label = host._n["big_who"]
	who.text = "" if single else host._char_name(str(item.get("character", "")))
	who.visible = not who.text.is_empty()
	var pills: HBoxContainer = host._n["big_pills"]
	for ch in pills.get_children():
		pills.remove_child(ch)
		ch.queue_free()
	pills.add_child(host._rarity_pill(str(item.get("rarity", "commune")), 13))
	var dupes:= int(item.get("dupes", 0))
	if owned and dupes > 0:
		pills.add_child(host._copies_pill(dupes + 1, 13))
	(host._n["big_full"] as Control).visible = owned
	var sell: Button = host._n["big_sell"]
	sell.visible = owned and dupes > 0 and host.shop.sell_price > 0 and host._is_linked()
	if sell.visible:
		host._set_secondary_text(sell, host._t_("novashop.sell_one", "Sell · +%s NC") % NovaCoinServiceScript.format_amount(dupes * host.shop.sell_price))
