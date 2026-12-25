extends RefCounted
## NovaShop reveal HUD (top label, rarity stamp, won title, lot labels and the
## end row), extracted verbatim from nova_shop_screen.gd.
## Static builders receive the screen instance as `host`.

const HudScript = preload("res://src/apps/novashop/shop_hud.gd")
const NovaCoinServiceScript = preload("res://src/services/nova_coin.gd")

const INK:= Color("f4f0f7")
const DIM:= Color("a49bb0")
const FAINT:= Color("6b637a")
const GOOD:= Color("7de2b0")

static func build_reveal_hud(host: NovaShopScreen) -> void:
	var old: Control = host._layers.get("reveal")
	if old != null and is_instance_valid(old):
		old.queue_free()
	var layer:= Control.new()
	layer.name = "Reveal"
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host._ui.add_child(layer)
	host._layers["reveal"] = layer
	var n: int = host._rv["n"]
	var offer: Dictionary = host.shop.offer_of(str(host._rv["offer"])) if host.shop != null and not str(host._rv["offer"]).is_empty() else {}
	var name_text:= host._offer_name(offer) if not offer.is_empty() else host._t_("novashop.title", "NovaShop")
	var top:= host._centered("%s · ×%d" % [name_text, n], 15, DIM, true)
	top.name = "Top"
	layer.add_child(top)
	host._rv["hud_top"] = top

	var stamp_box:= Control.new()
	stamp_box.name = "Stamp"
	stamp_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(stamp_box)
	host._rv["hud_stamp_box"] = stamp_box
	var won:= host._vbox(4)
	won.name = "Won"
	var won_line:= host._centered("", 14, DIM, true)
	won_line.name = "WonLine"
	won.add_child(won_line)
	var won_title:= host._centered("", 22, INK, true)
	won_title.name = "WonTitle"
	won_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	won_title.custom_minimum_size = Vector2(host._s(320) if host.phone_layout else 420.0, 0)
	won.add_child(won_title)
	layer.add_child(won)
	host._rv["hud_won"] = won
	host._rv["hud_won_line"] = won_line
	host._rv["hud_won_title"] = won_title
	host._rv["hud_stamp_for"] = -1
	var hint:= host._centered(host._t_("novashop.reveal_hint", "Tap to continue") if host.phone_layout else host._t_("novashop.reveal_hint_click", "Click to continue"), 12, FAINT)
	hint.name = "Hint"
	layer.add_child(hint)
	host._rv["hud_hint"] = hint
	if n == 1:
		set_stamp(host, 0)
		return

	var flip_hint:= host._centered(host._t_("novashop.flip_hint", "Tap a card to flip it") if host.phone_layout else host._t_("novashop.flip_hint_click", "Click a card to flip it"), 13, DIM)
	flip_hint.name = "FlipHint"
	layer.add_child(flip_hint)
	host._rv["hud_flip_hint"] = flip_hint
	var all:= host._button_primary(host._t_("novashop.reveal_all", "Reveal all"), "", 17)
	all.name = "RevealAll"
	all.pressed.connect(host.reveal_all)
	layer.add_child(all)
	host._rv["hud_all"] = all
	var summary:= host._centered(summary_text(host), 15, INK, true)
	summary.name = "Summary"
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.custom_minimum_size = Vector2(host.size.x * 0.8, 0)
	layer.add_child(summary)
	host._rv["hud_summary"] = summary
	var labels: Array = []
	for i in n:
		var card: Dictionary = (host._rv["cards"] as Array)[i]
		var v:= host._vbox(4)
		v.name = "Card%d" % i
		v.add_child(host._rarity_pill(str(card["rarity"]), 11))
		var who:= host._char_name(str(card["character"]))
		var dup:= bool(card["dup"])
		var line:= "%s · %s" % [who, (host._t_("novashop.copies", "x%d") % maxi(int(card["dupes"]) + 1, 2)) if dup else host._t_("novashop.new_card", "New")]
		var line_label:= host._centered(line, 12, DIM if dup else GOOD, true)
		line_label.name = "Line"
		v.add_child(line_label)
		layer.add_child(v)
		labels.append(v)
	host._rv["hud_labels"] = labels
	var row:= host._row_box(12)
	row.name = "End"
	var done:= host._button_secondary(host._t_("novashop.done", "Done"), 15)
	done.name = "Done"
	done.pressed.connect(host._close_reveal)
	row.add_child(done)
	var cost:= host.shop.pull_cost(offer, n) if host.shop != null and not offer.is_empty() else 0
	var again:= host._button_primary(host._t_("novashop.again", "Again ×%d") % n, NovaCoinServiceScript.format_amount(cost), 16)
	again.name = "Again"
	again.visible = not offer.is_empty() and host.shop.offers_count(n)
	var offer_id:= str(host._rv["offer"])
	again.pressed.connect( func() -> void:
		host._close_reveal()
		if not offer_id.is_empty():
			host._open_confirm(offer_id, n))
	row.add_child(again)
	layer.add_child(row)
	host._rv["hud_end"] = row
	host._rv["hud_again"] = again
	host._rv["again_cost"] = cost
	host._refresh_again()

static func summary_text(host: NovaShopScreen) -> String:
	var cards: Array = host._rv.get("cards", [])
	var dupes:= 0
	for raw in cards:
		if bool((raw as Dictionary)["dup"]):
			dupes += 1
	var fresh:= cards.size() - dupes
	var parts: Array = []
	if fresh > 0:
		parts.append((host._t_("novashop.sum_new_one", "%d new") if fresh == 1 else host._t_("novashop.sum_new_many", "%d new")) % fresh)
	if dupes > 0:
		parts.append((host._t_("novashop.sum_dupe_one", "%d duplicate") if dupes == 1 else host._t_("novashop.sum_dupe_many", "%d duplicates")) % dupes)
	var head:= host._t_("novashop.sum_cards", "%d cards pulled") % cards.size()
	return host._t_("novashop.sum_line", "%s: %s.") % [head, ", ".join(parts)]

static var _stamp_fonts: Dictionary = {}
static func stamp_font(host: NovaShopScreen) -> Font:
	var spacing: int = host._hud.i(9)
	if not _stamp_fonts.has(spacing):
		var f:= FontVariation.new()
		f.base_font = HudScript.bold_font(700)
		f.spacing_glyph = spacing
		_stamp_fonts[spacing] = f
	return _stamp_fonts[spacing]

static func set_stamp(host: NovaShopScreen, i: int) -> void:
	if int(host._rv.get("hud_stamp_for", -1)) == i:
		return
	host._rv["hud_stamp_for"] = i
	var box: Control = host._rv["hud_stamp_box"]
	for ch in box.get_children():
		box.remove_child(ch)
		ch.queue_free()
	var card: Dictionary = (host._rv["cards"] as Array)[i]
	var rarity:= str(card["rarity"])
	var stamp: Control
	if rarity == "legendaire":
		var l: Label = host._centered(host._rarity_label(rarity).to_upper(), 30, Color("ffd36b"), true)
		l.add_theme_font_override("font", stamp_font(host))
		l.add_theme_color_override("font_outline_color", Color("6b3a00"))
		l.add_theme_constant_override("outline_size", host._hud.i(6))
		stamp = l
	else:
		stamp = host._hud.pill(host._rarity_label(rarity), host._rarity_color(rarity), 15, true)
	stamp.name = "Rarity"
	box.add_child(stamp)
	var item: Dictionary = card["item"]
	var dup:= bool(card["dup"])
	var line: Label = host._rv["hud_won_line"]
	line.text = host._t_("novashop.reveal_dupe", "Already in your collection") if dup else host._t_("novashop.reveal_title", "You got")
	line.add_theme_color_override("font_color", DIM if dup else host._rarity_color(rarity).lightened(0.25))
	(host._rv["hud_won_title"] as Label).text = host._item_title(item)
