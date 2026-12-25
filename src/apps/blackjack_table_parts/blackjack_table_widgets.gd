extends RefCounted

# Builder & style widget BlackjackTable (dipindah dari blackjack_table.gd, perilaku sama).
# Semua fungsi statis menerima host (BlackjackTable) sebagai parameter pertama.

const NovaCoinServiceScript = preload("res://src/services/nova_coin.gd")
const CardRowScript = preload("res://src/ui/card_row.gd")
const BetSpotScript = preload("res://src/ui/bet_spot.gd")

static func make_felt(host) -> void:
	var gradient:= Gradient.new()
	gradient.set_color(0, host.FELT_HIGH)
	gradient.set_color(1, host.FELT_LOW)
	host._felt = GradientTexture2D.new()
	host._felt.gradient = gradient
	host._felt.fill = GradientTexture2D.FILL_RADIAL
	host._felt.fill_from = Vector2(0.5, 0.34)
	host._felt.fill_to = Vector2(1.08, 1.0)
	host._felt.width = 256
	host._felt.height = 256

static func render(host) -> void:
	UiKit.clear(host)
	host._hand_rows.clear()
	host._bet_spots.clear()
	host._chip_buttons.clear()
	host._action_buttons.clear()

	host._page = UiKit.pad(host, host._i(16), host._i(10), host._i(16), host._i(10))
	host._page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column:= UiKit.column(host._page, host._i(6), true)

	var dealer_head:= UiKit.row(column, host._i(8), true)
	dealer_head.add_child(UiKit.plain_label(host._t("blackjack.dealer", "Dealer"), host._i(13), host.FAINT))
	host._dealer_total = UiKit.plain_label("", host._i(13), host.GOLD)
	host._dealer_total.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._dealer_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dealer_head.add_child(host._dealer_total)

	host._dealer_row = CardRowScript.new()
	host._dealer_row.name = "DealerCards"
	host._dealer_row.card_height = card_height(host)
	host._dealer_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(host._dealer_row)

	column.add_child(host._spacer())

	host._middle = UiKit.column(column, host._i(2), true)
	host._middle.custom_minimum_size.y = host._s(46.0)
	host._middle.alignment = BoxContainer.ALIGNMENT_CENTER
	host._rules = UiKit.wrapped_label(rules_text(host), host._i(12), Color(host.GOLD, 0.62))
	host._rules.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host._rules.max_lines_visible = 2
	host._rules.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	host._middle.add_child(host._rules)
	host._result_title = UiKit.wrapped_label("", host._i(17), host.INK)
	host._result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host._result_title.max_lines_visible = 3
	host._result_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	host._result_title.visible = false
	host._middle.add_child(host._result_title)
	host._result_detail = UiKit.wrapped_label("", host._i(13), host.DIM)
	host._result_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host._result_detail.max_lines_visible = 2
	host._result_detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	host._result_detail.visible = false
	host._middle.add_child(host._result_detail)

	host._middle.item_rect_changed.connect(host.queue_redraw)

	column.add_child(host._spacer())

	host._hands_box = UiKit.column(column, host._i(8), true) if host.stacked else UiKit.row(column, host._i(10), true)
	host._hands_box.alignment = BoxContainer.ALIGNMENT_CENTER

	var footer:= UiKit.column(column, host._i(8), true)

	host._chip_row = UiKit.row(footer, host._i(6), true)
	host._chip_row.add_child(UiKit.plain_label(host._t("casino.chip", "Chip"), host._i(13), host.FAINT))
	for value in host.CHIPS:
		var chip:= UiKit.sized_button(NovaCoinServiceScript.format_amount(value), Vector2(host._s(58.0), host._s(38.0)), host._i(14))
		chip.name = "Chip_%d" % value
		chip.focus_mode = Control.FOCUS_ALL
		chip.pressed.connect(host._on_chip.bind(value))
		host._chip_buttons[value] = chip
		host._chip_row.add_child(chip)
	host._bet_label = UiKit.plain_label("", host._i(13), host.GOLD)
	host._bet_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._bet_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host._bet_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	host._chip_row.add_child(host._bet_label)

	host._action_row = UiKit.row(footer, host._i(8), true)
	for entry in host.ACTIONS:
		var action:= str(entry["action"])
		var button:= UiKit.sized_button(host._t(str(entry["key"]), str(entry["fallback"])),
			Vector2(0.0, host._s(42.0)), host._i(15), Control.SIZE_EXPAND_FILL)
		button.name = "Action_" + action
		button.focus_mode = Control.FOCUS_ALL
		button.pressed.connect(host._on_action.bind(action))
		host._action_buttons[action] = button
		host._action_row.add_child(button)

	var buttons:= UiKit.row(footer, host._i(8), true)
	host._clear_button = UiKit.sized_button(host._t("casino.clear", "Clear"), Vector2(host._s(100.0), host._s(40.0)), host._i(14), Control.SIZE_EXPAND_FILL)
	host._clear_button.name = "ClearBet"
	host._clear_button.focus_mode = Control.FOCUS_ALL
	host._clear_button.pressed.connect( func() -> void:
		host._bet = 0
		host._save_state()
		host._refresh_all())
	buttons.add_child(host._clear_button)
	host._deal_button = UiKit.sized_button(host._t("blackjack.deal", "Deal"), Vector2(host._s(180.0), host._s(40.0)), host._i(15), Control.SIZE_EXPAND_FILL)
	host._deal_button.name = "DealButton"
	host._deal_button.focus_mode = Control.FOCUS_ALL
	host._deal_button.size_flags_stretch_ratio = 2.0
	host._deal_button.pressed.connect(host._on_deal)
	buttons.add_child(host._deal_button)

	host._history_row = UiKit.flow(footer, host._i(5), host._i(5))
	host._history_row.name = "BlackjackHistory"

	host._refresh_all()

static func hand_panel(host, index: int, count: int) -> Control:
	var panel:= UiKit.column(null, host._i(4), true)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var seat:= PanelContainer.new()
	seat.name = "Seat_%d" % index

	var inner:= UiKit.pad_all(seat, host._i(4))

	var spot:= BetSpotScript.new()
	spot.name = "BetSpot_%d" % index
	inner.add_child(spot)
	host._bet_spots.append(spot)
	var row:= CardRowScript.new()
	row.name = "HandCards_%d" % index
	row.card_height = hand_card_height(host, count)
	inner.add_child(row)
	host._hand_rows.append(row)
	panel.add_child(seat)

	var legend:= UiKit.row(panel, host._i(2), true)
	legend.alignment = BoxContainer.ALIGNMENT_CENTER
	var badge:= PanelContainer.new()
	badge.name = "HandBadge_%d" % index
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.add_theme_stylebox_override("panel", badge_style(host, host.GOLD))
	var total:= UiKit.plain_label("", host._i(16), host.GOLD)
	total.name = "HandTotal_%d" % index
	badge.add_child(total)
	legend.add_child(badge)
	var bet:= UiKit.plain_label("", host._i(13), host.DIM)
	bet.name = "HandBet_%d" % index
	bet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	legend.add_child(bet)
	return panel

static func hand_card_height(host, count: int) -> float:
	return card_height(host) if count <= 1 else card_height(host) * 0.84

static func badge_style(host, tint: Color) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.28)
	style.set_corner_radius_all(host._i(10))
	style.set_border_width_all(maxi(host._i(1), 1))
	style.border_color = Color(tint, 0.45)
	style.content_margin_left = host._s(10.0)
	style.content_margin_right = host._s(10.0)
	style.content_margin_top = host._s(2.0)
	style.content_margin_bottom = host._s(2.0)
	return style

static func total_text(host, total: int, soft: bool, bust: bool, natural: bool, playing: bool) -> String:
	if natural:
		return host._t("blackjack.total_natural", "Blackjack")
	if total <= 0:
		return ""
	if bust or total > 21:
		return host._t("blackjack.total_bust", "%d bust") % total
	if soft and playing and total < 21:
		return host._t("blackjack.total_soft", "soft %d") % total
	return str(total)

static func refresh_history(host) -> void:
	if host._history_row == null or host.casino == null or host._presenting:
		return
	UiKit.clear(host._history_row)
	if host.casino.history.is_empty():
		return
	host._history_row.add_child(UiKit.plain_label(host._t("blackjack.last", "Last hands"), host._i(12), host.FAINT))
	for entry in host.casino.history:
		var row: Dictionary = entry
		var outcome:= str(row.get("outcome", ""))
		var pill:= UiKit.plain_label(" %d " % int(row.get("total", 0)), host._i(12), Color("0b1a12"))
		var box:= PanelContainer.new()
		var style:= StyleBoxFlat.new()
		style.bg_color = outcome_tint(host, outcome, host.PUSH)
		style.set_corner_radius_all(host._i(7))
		style.set_content_margin_all(host._s(3.0))
		box.add_theme_stylebox_override("panel", style)
		box.add_child(pill)
		host._history_row.add_child(box)

static func hand_word(host, outcome: String, bust: bool) -> String:
	if bust or outcome == "bust": return host._t("blackjack.hand_bust", "bust")
	match outcome:
		"blackjack": return host._t("blackjack.hand_blackjack", "blackjack")
		"win": return host._t("blackjack.hand_win", "won")
		"push": return host._t("blackjack.hand_push", "push")
		_: return host._t("blackjack.hand_lose", "lost")

static func card_height(host) -> float:
	# Short windows scroll the table, so measure the visible viewport rather than
	# the (taller) scrolling content.
	var room: float = host.size.y
	if host.get_parent() is ScrollContainer:
		room = (host.get_parent() as ScrollContainer).size.y
	if room <= 0.0:
		room = host._s(520.0)
	return clampf(room * 0.23, host._s(74.0), host._s(168.0))

static func seat_style(host, active: bool) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = host.SEAT if active else Color(0, 0, 0, 0.1)
	style.set_corner_radius_all(host._i(14))
	style.set_border_width_all(maxi(host._i(2), 1) if active else 0)
	style.border_color = Color(host.GOLD, 0.65)
	return style

static func outcome_tint(host, outcome: String, fallback: Color) -> Color:
	match outcome:
		"win", "blackjack": return host.GOOD
		"push": return host.PUSH
		"lose", "bust": return host.BAD
	return fallback

static func style_pill(host, button: Button, tint: Color, filled: bool) -> void:
	var style:= StyleBoxFlat.new()
	style.bg_color = tint if filled else Color(tint, 0.15)
	style.set_corner_radius_all(host._i(14))
	style.set_border_width_all(maxi(host._i(1), 1))
	style.border_color = Color(tint, 0.7)
	style.content_margin_left = host._s(10.0)
	style.content_margin_right = host._s(10.0)
	style.content_margin_top = host._s(6.0)
	style.content_margin_bottom = host._s(6.0)
	var focus_style:= style.duplicate() as StyleBoxFlat
	focus_style.border_color = tint
	focus_style.set_border_width_all(maxi(host._i(2), 2))
	for state in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, style)
	button.add_theme_stylebox_override("focus", focus_style)
	var ink:= Color("0b1a12") if filled else tint
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, ink)
	button.add_theme_color_override("font_disabled_color", Color(ink, 0.45))

static func rules_text(host) -> String:
	if host.casino == null:
		return ""
	return host._t("blackjack.rules", "Blackjack pays 3 to 2 · Dealer stands on %d · %d decks shuffled")\
	%[host.casino.dealer_stands, host.casino.decks]
