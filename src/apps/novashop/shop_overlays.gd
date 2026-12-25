extends RefCounted
## NovaShop modal overlays: pull confirmation, sell confirmation, full-size
## viewer, scrim and sheet chrome. Extracted verbatim from nova_shop_screen.gd.
## Static builders receive the screen instance as `host`.

const Catalog = preload("res://src/apps/novashop/shop_catalog.gd")
const NovaCoinGlyphScript = preload("res://src/ui/nova_coin_glyph.gd")
const NovaCoinBadgeScript = preload("res://src/ui/nova_coin_badge.gd")
const NovaCoinServiceScript = preload("res://src/services/nova_coin.gd")
const HudScript = preload("res://src/apps/novashop/shop_hud.gd")

const INK:= Color("f4f0f7")
const DIM:= Color("a49bb0")
const PINK:= Color("ff2e88")
const GOOD:= Color("7de2b0")
const BAD:= Color("ff7390")

static func open_confirm(host: NovaShopScreen, offer_id: String, count:= 1) -> void:
	host._close_overlay()
	var offer: Dictionary = host.shop.offer_of(offer_id) if host.shop != null else {}
	var free:= count == 1 and host.shop != null and host.shop.free_available and host.shop.offer_takes_free(offer)
	var price:= host.shop.pull_cost(offer, count) if host.shop != null else 0
	var balance:= host._balance()
	host._overlay = host._make_scrim()
	host._overlay.name = "Confirm"
	host._overlay.set_meta("offer", offer_id)
	host._overlay.set_meta("count", count)
	var width:= host._s(400.0)
	var sheet:= host._make_sheet(host._overlay, width)
	var column:= UiKit.column(sheet, host._i(10), true)
	var mixed:= host._offer_characters(offer).size() != 1
	var written:= Catalog.offer_title(offer)
	var title_text:= ""
	if count > 1:
		if not written.is_empty():
			title_text = host._t_("novashop.confirm_many_pack", "Open %d “%s” cards?") % [count, written]
		elif mixed:
			title_text = host._t_("novashop.confirm_many_mixed", "Open %d random cards?") % count
		else:
			title_text = host._t_("novashop.confirm_many_title", "Open %d cards of %s?") % [count, host._offer_name(offer)]
	elif not written.is_empty():
		title_text = host._t_("novashop.confirm_pack_title", "Open “%s”?") % written
	elif mixed:
		title_text = host._t_("novashop.confirm_mixed_title", "Pull a random picture?")
	else:
		title_text = host._t_("novashop.confirm_pull_title", "Pull a picture of %s?") % host._offer_name(offer)
	var title:= UiKit.wrapped_label(title_text, host._i(20), INK)
	title.add_theme_font_override("font", HudScript.bold_font(700))
	column.add_child(title)
	var body_text:= str(offer.get("subtitle", ""))
	if body_text.is_empty():
		body_text = host._t_("novashop.confirm_mixed_body", "A random girl, a random picture among all of them. Duplicates happen, like in a real card pack.") if mixed\
		else host._t_("novashop.confirm_pull_body", "One random picture of this girl. Rarity is rolled, and duplicates happen: that's what makes a legendary precious.")
	if count > 1:
		body_text += " " + host._t_("novashop.confirm_many_body", "%d draws at once, same price per card and same odds.") % count
	var body:= UiKit.wrapped_label(body_text, host._i(13), DIM)
	column.add_child(body)
	var price_row:= UiKit.row(column, host._i(6))
	if free:
		price_row.add_child(UiKit.plain_label(host._t_("novashop.free_price", "Free"), host._i(16), GOOD))
	else:
		price_row.add_child(NovaCoinGlyphScript.create(host._s(20.0)))
		var price_label:= Label.new()
		NovaCoinBadgeScript.style_gold(price_label, host._i(16), host._i(2))
		price_label.text = NovaCoinServiceScript.format_amount(price)
		price_row.add_child(price_label)
	var after:= UiKit.wrapped_label("", host._i(14), DIM)
	after.name = "After"
	var affordable:= free or balance >= price
	if free:
		after.text = host._t_("novashop.free_line", "Your free pull of the day, no NovaCoins needed. The next one tomorrow.")
		after.add_theme_color_override("font_color", GOOD)
	elif affordable:
		after.text = host._t_("novashop.confirm_after", "Balance after purchase: %s NovaCoins") % NovaCoinServiceScript.format_amount(balance - price)
	else:
		after.text = host._t_("novashop.confirm_short", "You are %s NovaCoins short.") % NovaCoinServiceScript.format_amount(maxi(price - maxi(balance, 0), 0))
		after.add_theme_color_override("font_color", BAD)
	column.add_child(after)
	var result:= UiKit.wrapped_label("", host._i(14), BAD)
	result.name = "Result"
	result.visible = false
	column.add_child(result)
	for label in [title, body, after, result]:
		(label as Control).size = Vector2(width - host._s(36.0), 0.0)
	var buttons:= UiKit.row(column, host._i(8))
	var cancel:= host._button_secondary(host._t_("novashop.confirm_no", "Cancel"), 14)
	cancel.name = "Cancel"
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(host._close_overlay)
	buttons.add_child(cancel)
	var yes_text:= host._t_("novashop.free_confirm_yes", "Pull for free") if free else (host._t_("novashop.confirm_pull_yes", "Pull") if count == 1 else host._t_("novashop.open_many", "Open %d cards") % count)
	var confirm:= host._button_primary(yes_text, "", 14)
	confirm.name = "ConfirmButton"
	confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if free:
		host._set_primary(confirm, yes_text, "", GOOD)
	confirm.disabled = not affordable
	confirm.pressed.connect( func() -> void:
		host._set_primary(confirm, host._t_("novashop.drawing", "Pulling…"), "", GOOD if free else PINK)
		confirm.disabled = true
		cancel.disabled = true
		if host.shop != null:
			host.shop.pull(offer_id, free, count))
	buttons.add_child(confirm)

static func open_sell_confirm(host: NovaShopScreen, item_id: String, chars: Array = []) -> void:
	host._close_overlay()
	if host.shop == null:
		return
	var count:= host.shop.dupes_of(item_id) if not item_id.is_empty() else host.shop.duplicates_of(chars)
	var value:= count * host.shop.sell_price
	host._overlay = host._make_scrim()
	host._overlay.name = "SellConfirm"
	host._overlay.set_meta("item_id", item_id)
	var width:= host._s(380.0)
	var sheet:= host._make_sheet(host._overlay, width)
	var column:= UiKit.column(sheet, host._i(10), true)
	var title_text:= host._t_("novashop.sell_one_title", "Sell the duplicate of “%s”?") % host._item_title(host.shop.item(item_id)) if not item_id.is_empty()\
	else host._t_("novashop.sell_title", "Sell your duplicates?")
	var title:= UiKit.wrapped_label(title_text, host._i(20), INK)
	title.add_theme_font_override("font", HudScript.bold_font(700))
	column.add_child(title)
	var body:= UiKit.wrapped_label(host._t_("novashop.sell_body", "You keep one copy of every picture. %d duplicate(s) go for %s NovaCoins (%s each).") % [count, NovaCoinServiceScript.format_amount(value), NovaCoinServiceScript.format_amount(host.shop.sell_price)], host._i(13), DIM)
	column.add_child(body)
	var gain_row:= UiKit.row(column, host._i(6))
	gain_row.add_child(NovaCoinGlyphScript.create(host._s(20.0)))
	var gain:= Label.new()
	NovaCoinBadgeScript.style_gold(gain, host._i(16), host._i(2))
	gain.name = "Gain"
	gain.text = "+" + NovaCoinServiceScript.format_amount(value)
	gain_row.add_child(gain)
	var result:= UiKit.wrapped_label("", host._i(14), BAD)
	result.name = "Result"
	result.visible = false
	column.add_child(result)
	for label in [title, body, result]:
		(label as Control).size = Vector2(width - host._s(36.0), 0.0)
	var buttons:= UiKit.row(column, host._i(8))
	var cancel:= host._button_secondary(host._t_("novashop.confirm_no", "Cancel"), 14)
	cancel.name = "Cancel"
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(host._close_overlay)
	buttons.add_child(cancel)
	var confirm:= host._button_primary(host._t_("novashop.sell_yes", "Sell"), "", 14)
	confirm.name = "SellButton"
	confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._set_primary(confirm, host._t_("novashop.sell_yes", "Sell"), "", GOOD)
	confirm.disabled = count <= 0
	confirm.pressed.connect( func() -> void:
		host._set_primary(confirm, host._t_("novashop.selling", "Selling…"), "", GOOD)
		confirm.disabled = true
		cancel.disabled = true
		if item_id.is_empty() and not chars.is_empty():
			host.shop.sell_duplicates_of(chars)
		else:
			host.shop.sell_duplicates(item_id))
	buttons.add_child(confirm)

static func open_viewer(host: NovaShopScreen, item: Dictionary) -> void:
	if not host.phone_layout and bool(item.get("owned", false)) and host.external_card_opener.is_valid()\
	and bool(host.external_card_opener.call(str(item.get("id", "")))): return
	host._close_overlay()
	var item_id:= str(item.get("id", ""))
	host._viewer = host._make_scrim(0.94)
	host._viewer.name = "Viewer"
	host._viewer.set_meta("item_id", item_id)
	host._overlay = host._viewer
	var shown:= TextureRect.new()
	shown.name = "Shown"
	shown.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shown.offset_left = host._s(16.0)
	shown.offset_top = host._s(16.0)
	shown.offset_right = - host._s(16.0)
	shown.offset_bottom = - host._s(64.0)
	shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shown.texture = host.shop.texture_for(item_id) if host.shop != null else null
	host._viewer.add_child(shown)
	var wait:= UiKit.plain_label(host._t_("novashop.downloading", "Downloading…"), host._i(15), DIM)
	wait.name = "Wait"
	wait.set_anchors_preset(Control.PRESET_CENTER)
	wait.grow_horizontal = Control.GROW_DIRECTION_BOTH
	wait.grow_vertical = Control.GROW_DIRECTION_BOTH
	wait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wait.visible = shown.texture == null
	host._viewer.add_child(wait)
	var caption:= HBoxContainer.new()
	caption.name = "Caption"
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.alignment = BoxContainer.ALIGNMENT_CENTER
	caption.add_theme_constant_override("separation", host._i(10))
	caption.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_top = - host._s(52.0)
	caption.offset_bottom = - host._s(14.0)
	host._viewer.add_child(caption)
	caption.add_child(host._rarity_pill(str(item.get("rarity", "commune"))))
	var title:= UiKit.plain_label(host._item_title(item), host._i(17), INK)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	caption.add_child(title)
	var dupes:= host.shop.dupes_of(item_id) if host.shop != null else 0
	if dupes > 0 and host.shop.sell_price > 0 and host._is_linked():
		caption.add_child(host._copies_pill(dupes + 1))
		var sell:= host._button_secondary(host._t_("novashop.sell_one", "Sell · +%s NC") % NovaCoinServiceScript.format_amount(dupes * host.shop.sell_price), 13, Color(GOOD, 0.6))
		sell.name = "SellOne"
		sell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sell.pressed.connect( func() -> void: host._open_sell_confirm(item_id))
		caption.add_child(sell)

static func make_scrim(host: NovaShopScreen, alpha: float = 0.62) -> Control:
	var scrim:= Button.new()
	scrim.flat = false
	scrim.focus_mode = Control.FOCUS_NONE
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var face:= StyleBoxFlat.new()
	face.bg_color = Color(0.02, 0.01, 0.05, alpha)
	for state in ["normal", "hover", "pressed", "focus"]:
		scrim.add_theme_stylebox_override(state, face)
	scrim.pressed.connect(host._close_overlay)
	host.add_child(scrim)
	return scrim

static func make_sheet(host: NovaShopScreen, sheet_host: Control, width: float) -> PanelContainer:
	var sheet:= PanelContainer.new()
	sheet.name = "Sheet"
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet.custom_minimum_size = Vector2(width, 0.0)
	var face:= StyleBoxFlat.new()
	face.bg_color = Color(0.075, 0.05, 0.14, 0.96)
	face.set_corner_radius_all(host._i(22))
	face.set_border_width_all(1)
	face.border_color = Color(1.0, 1.0, 1.0, 0.12)
	face.set_content_margin_all(host._s(18.0))
	face.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	face.shadow_size = host._i(24)
	face.anti_aliasing = true
	sheet.add_theme_stylebox_override("panel", face)
	sheet.set_anchors_preset(Control.PRESET_CENTER)
	sheet.grow_horizontal = Control.GROW_DIRECTION_BOTH
	sheet.grow_vertical = Control.GROW_DIRECTION_BOTH
	sheet_host.add_child(sheet)
	return sheet

static func close_overlay(host: NovaShopScreen) -> void:
	if host._overlay != null and is_instance_valid(host._overlay):
		host._overlay.queue_free()
	host._overlay = null
	host._viewer = null
