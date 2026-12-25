extends RefCounted
## NovaShop home HUD (header, offer captions, balance chip), extracted verbatim
## from nova_shop_screen.gd. Static builders receive the screen as `host`.

const NovaCoinGlyphScript = preload("res://src/ui/nova_coin_glyph.gd")
const NovaCoinServiceScript = preload("res://src/services/nova_coin.gd")

const RAIL_W:= 256.0
const INK:= Color("f4f0f7")
const DIM:= Color("a49bb0")
const FAINT:= Color("6b637a")

static func balance_chip(host: NovaShopScreen) -> Control:
	var chip: PanelContainer = host._hud.glass(40, 0.6, 0.12)
	chip.name = "Balance"
	var face: StyleBoxFlat = chip.get_theme_stylebox("panel")
	face.content_margin_left = host._hud.s(10)
	face.content_margin_right = host._hud.s(14)
	face.content_margin_top = host._hud.s(5)
	face.content_margin_bottom = host._hud.s(5)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", host._hud.i(6))
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(row)
	var glyph:= NovaCoinGlyphScript.create(host._hud.s(21.0))
	row.add_child(glyph)
	var amount: Label = host._hud.label("", 16, Color("ffe7f1"), true)
	amount.name = "Amount"
	amount.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(amount)
	host._amount_labels.append(amount)
	var link:= host._button_secondary(host._t_("novashop.link_button", "Link my NovaCoins"), 13)
	link.name = "LinkButton"
	link.pressed.connect(host._open_link_panel)
	row.add_child(link)
	host._link_buttons.append(link)
	return chip

static func refresh_balance(host: NovaShopScreen) -> void:
	host._pose_dirty = 2
	host._amount_labels = host._amount_labels.filter( func(l) -> bool: return is_instance_valid(l))
	host._link_buttons = host._link_buttons.filter( func(b) -> bool: return is_instance_valid(b))
	var linked:= host._is_linked()
	var text:= NovaCoinServiceScript.format_amount(host._balance())
	for label in host._amount_labels:
		if is_instance_valid(label):
			(label as Label).text = text
			(label as Label).visible = linked
			var glyph: Control = (label as Label).get_parent().get_child(0)
			glyph.visible = linked
	for button in host._link_buttons:
		if is_instance_valid(button):
			(button as Control).visible = not linked
	host._refresh_sheet()
	host._refresh_again()

static func build_home_hud(host: NovaShopScreen, offers: Array) -> void:
	var layer: Control = host._layers["home"]
	for child in layer.get_children():
		layer.remove_child(child)
		child.queue_free()
	host._n["counts_all"] = []
	var top:= host._vbox(0, false)
	top.name = "Header"
	layer.add_child(top)
	if host.phone_layout:
		var head:= host._row_box(12)
		head.alignment = BoxContainer.ALIGNMENT_BEGIN
		var titles:= host._vbox(2, false)
		titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title: Label = host._hud.label(host._t_("novashop.title", "NovaShop"), 30, INK, true)
		title.name = "Title"
		titles.add_child(title)
		titles.add_child(count_line(host))
		head.add_child(titles)
		var chip:= host._balance_chip()
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(chip)
		top.add_child(head)
		top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		top.offset_left = host._s(22)
		top.offset_right = - host._s(18)
		top.offset_top = host._s(22)
		var hint:= host._centered(host._t_("novashop.home_hint_touch", "Tap a girl to enter her constellation"), 12, FAINT)
		hint.name = "Hint"
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		hint.offset_left = host._s(24)
		hint.offset_right = - host._s(24)
		hint.offset_top = - host._s(44)
		hint.offset_bottom = - host._s(16)
		layer.add_child(hint)
	else:
		var title2: Label = host._hud.label(host._t_("novashop.space_title", "Space"), 26, INK, true)
		title2.name = "Title"
		top.add_child(title2)
		var sub: Label = host._hud.label(host._t_("novashop.space_sub", "Pick a constellation, or try your luck with all the girls."), 13, DIM)
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		top.add_child(sub)
		top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		top.offset_left = RAIL_W + 34
		top.offset_right = -24
		top.offset_top = 22

	var notes:= host._vbox(10)
	notes.name = "Notes"
	layer.add_child(notes)
	var empty:= UiKit.wrapped_label("", host._i(16), DIM)
	empty.name = "Empty"
	empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty.custom_minimum_size = Vector2(host._s(320), 0)
	notes.add_child(empty)
	var status:= UiKit.wrapped_label("", host._i(14), Color("d9c6ff"))
	status.name = "Status"
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.custom_minimum_size = Vector2(host._s(320), 0)
	status.visible = false
	notes.add_child(status)
	host._n["status"] = status
	host._n["empty"] = empty
	host._n["notes"] = notes

	var marks: Array = []
	for raw in offers:
		var offer: Dictionary = raw
		var id:= str(offer.get("id", ""))
		var hit:= host._hit_button("Offer_" + id)
		hit.set_meta("offer", id)
		hit.set_meta("character", id)
		hit.pressed.connect(host._enter_space.bind(id))
		layer.add_child(hit)
		var cap:= host._vbox(1)
		cap.name = "Caption_" + id
		var name_label:= host._centered(host._offer_name(offer), 17 if not host._is_orb(offer) else 16, host._offer_tint(offer).lightened(0.25) if host._is_orb(offer) else INK, true)
		name_label.name = "Name"
		cap.add_child(name_label)
		var n:= host._offer_count(offer)
		if host._is_orb(offer):
			var progress:= host._centered(host._t_("novashop.remaining", "%d / %d pictures") % [n.x, n.y], 12, DIM)
			progress.name = "Progress"
			cap.add_child(progress)
		else:
			var price:= host._row_box(6)
			price.name = "Progress"
			var sub_text:= str(offer.get("subtitle", ""))
			if sub_text.is_empty():
				sub_text = host._t_("novashop.pull_any_short", "A random picture")

			var sub_label: Label = host._hud.label(sub_text + " ·", 13, DIM)
			var limit:= host._s(260) if host.phone_layout else 280.0
			var font: Font = sub_label.get_theme_font("font")
			var wide:= font.get_string_size(sub_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, host._hud.i(13)).x if font != null else 0.0
			if wide > limit:
				sub_label.clip_text = true
				sub_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				sub_label.custom_minimum_size.x = limit
			price.add_child(sub_label)
			price.add_child(host._hud.coin_amount(NovaCoinServiceScript.format_amount(host.shop.offer_price(offer)), 13))
			cap.add_child(price)
		layer.add_child(cap)
		marks.append({"id": id, "hit": hit, "cap": cap, "orb": host._is_orb(offer)})
	host._n["marks"] = marks
	refresh_status(host)

static func count_line(host: NovaShopScreen) -> Control:
	var row:= host._row_box(6)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(host._hud.label(host._t_("novashop.collection", "Your collection") + " ·", 13, DIM))
	var count: Label = host._hud.label("", 13, INK, true)
	count.name = "Count"
	row.add_child(count)
	var counts: Array = host._n.get("counts_all", [])
	counts.append(count)
	host._n["counts_all"] = counts
	return row

static func refresh_status(host: NovaShopScreen) -> void:
	var total:= host.shop.items.size() if host.shop != null else 0
	var owned:= host.shop.owned_items().size() if host.shop != null else 0
	for raw in host._n.get("counts_all", []):
		if is_instance_valid(raw):
			(raw as Label).text = host._t_("novashop.count", "%d / %d pictures") % [owned, total] if total > 0 else ""
	if not host._n.has("empty") or not is_instance_valid(host._n["empty"]):
		return
	var empty: Label = host._n["empty"]
	var shown:= host._offers().size()
	empty.visible = shown == 0
	if shown == 0:
		if host.shop == null or not host.shop.reachable:
			empty.text = host._t_("novashop.offline", "Offline: the shop will reload on the next launch.")
		else:
			empty.text = host._t_("novashop.empty_shop", "The shop opens soon: the first pictures are on their way.")
	var status: Label = host._n["status"]
	status.visible = not host._is_linked() and total > 0
	status.text = host._t_("novashop.link_hint", "Link your NovaCoins to pull.") if status.visible else ""
