class_name BlackjackTable
extends Control

const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const NovaCoinServiceScript = preload("res://src/services/nova_coin.gd")
const NovaCoinGlyphScript = preload("res://src/ui/nova_coin_glyph.gd")
const CardRowScript = preload("res://src/ui/card_row.gd")
const BetSpotScript = preload("res://src/ui/bet_spot.gd")
const UiPreferencesScript = preload("res://src/services/ui_preferences.gd")

const STATE_FILE:= "blackjack_state.json"
const DEAL_GUARD_MS:= 300

const FELT_HIGH:= Color("1d6b45")
const FELT_LOW:= Color("082016")
const INK:= Color("f2f7f3")
const DIM:= Color("9db4a6")
const FAINT:= Color("6a8375")
const GOLD:= Color("ffc45a")
const GOOD:= Color("7de2b0")
const BAD:= Color("ff7390")
const PUSH:= Color("cfd8d2")
const SEAT:= Color(0, 0, 0, 0.22)

const CHIPS:= [10, 20, 50, 100]

const ACTIONS:= [
	{"action": "hit", "key": "blackjack.hit", "fallback": "Tirer"},
	{"action": "stand", "key": "blackjack.stand", "fallback": "Rester"},
	{"action": "double", "key": "blackjack.double", "fallback": "Doubler"},
	{"action": "split", "key": "blackjack.split", "fallback": "Split"},
]

var casino: NovaBlackjack
var coin: NovaCoin
var ui_scale:= 1.0
var stacked:= false

var _built:= false
var _chip:= 10
var _bet:= 0

var _state_loaded:= false
var _deal_guard_until:= 0

var _presenting:= false
var _notice:= ""
var _notice_tint:= DIM

var _felt: GradientTexture2D
var _rules: Label
var _dealer_row: CardRow
var _dealer_total: Label
var _hands_box: BoxContainer
var _hand_rows: Array[CardRow] = []
var _bet_spots: Array[BetSpot] = []
var _result_title: Label
var _result_detail: Label
var _page: MarginContainer
var _middle: Control
var _chip_row: Control
var _action_row: Control
var _chip_buttons: Dictionary = {}
var _action_buttons: Dictionary = {}
var _bet_label: Label
var _deal_button: Button
var _clear_button: Button
var _history_row: Control
var _reveal: Tween

func _ready() -> void:
	resized.connect(_on_resized)

func setup(service: NovaBlackjack, wallet: NovaCoin) -> void:
	casino = service
	coin = wallet
	if casino != null:
		if not casino.hand_changed.is_connected(_on_hand_changed):
			casino.hand_changed.connect(_on_hand_changed)
			casino.hand_failed.connect(_on_hand_failed)
			casino.state_changed.connect(_on_state)
		_load_saved_state()
	build()

func build() -> void:
	if _built:
		return
	_built = true
	_make_felt()
	_render()
	# A finished hand survives a phone-layout rebuild; restore its result notice.
	if casino != null and not casino.hand.is_empty() and not casino.is_playing() and _notice.is_empty():
		_announce(casino.hand)
		_refresh_all()

func refresh() -> void:
	if _built:
		_refresh_all()

func _make_felt() -> void:
	var gradient:= Gradient.new()
	gradient.set_color(0, FELT_HIGH)
	gradient.set_color(1, FELT_LOW)
	_felt = GradientTexture2D.new()
	_felt.gradient = gradient
	_felt.fill = GradientTexture2D.FILL_RADIAL
	_felt.fill_from = Vector2(0.5, 0.34)
	_felt.fill_to = Vector2(1.08, 1.0)
	_felt.width = 256
	_felt.height = 256

func _draw() -> void:
	if _felt != null:
		draw_texture_rect(_felt, Rect2(Vector2.ZERO, size), false)
	if size.y < 80.0 or size.x < 80.0:
		return

	var half:= size.x * 0.46
	var sag:= maxf(size.y * 0.05, _s(14.0))

	var top:= size.y * 0.44
	if _middle != null and is_instance_valid(_middle) and _middle.size.y > 0.0:
		# Convert the global position back to local space so the phone shell's
		# scale is not mixed with unscaled sizes.
		var middle_local:= get_global_transform().affine_inverse() * _middle.global_position
		top = middle_local.y + _middle.size.y + _s(10.0)
	var radius:= (half * half + sag * sag) / (2.0 * sag)
	var center:= Vector2(size.x * 0.5, top + sag - radius)
	var span:= asin(clampf(half / radius, 0.0, 1.0))
	draw_arc(center, radius, PI * 0.5 - span, PI * 0.5 + span, 96, Color(GOLD, 0.3), maxf(_s(1.6), 1.0), true)
	draw_arc(center, radius - _s(7.0), PI * 0.5 - span * 0.96, PI * 0.5 + span * 0.96, 96,
		Color(GOLD, 0.12), maxf(_s(1.0), 1.0), true)

func _render() -> void:
	UiKit.clear(self)
	_hand_rows.clear()
	_bet_spots.clear()
	_chip_buttons.clear()
	_action_buttons.clear()

	_page = UiKit.pad(self, _i(16), _i(10), _i(16), _i(10))
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column:= UiKit.column(_page, _i(6), true)

	var dealer_head:= UiKit.row(column, _i(8), true)
	dealer_head.add_child(UiKit.plain_label(_t("blackjack.dealer", "Dealer"), _i(13), FAINT))
	_dealer_total = UiKit.plain_label("", _i(13), GOLD)
	_dealer_total.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dealer_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dealer_head.add_child(_dealer_total)

	_dealer_row = CardRowScript.new()
	_dealer_row.name = "DealerCards"
	_dealer_row.card_height = _card_height()
	_dealer_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(_dealer_row)

	column.add_child(_spacer())

	_middle = UiKit.column(column, _i(2), true)
	_middle.custom_minimum_size.y = _s(46.0)
	_middle.alignment = BoxContainer.ALIGNMENT_CENTER
	_rules = UiKit.wrapped_label(_rules_text(), _i(12), Color(GOLD, 0.62))
	_rules.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rules.max_lines_visible = 2
	_rules.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_middle.add_child(_rules)
	_result_title = UiKit.wrapped_label("", _i(17), INK)
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_title.max_lines_visible = 3
	_result_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_result_title.visible = false
	_middle.add_child(_result_title)
	_result_detail = UiKit.wrapped_label("", _i(13), DIM)
	_result_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_detail.max_lines_visible = 2
	_result_detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_result_detail.visible = false
	_middle.add_child(_result_detail)

	_middle.item_rect_changed.connect(queue_redraw)

	column.add_child(_spacer())

	_hands_box = UiKit.column(column, _i(8), true) if stacked else UiKit.row(column, _i(10), true)
	_hands_box.alignment = BoxContainer.ALIGNMENT_CENTER

	var footer:= UiKit.column(column, _i(8), true)

	_chip_row = UiKit.row(footer, _i(6), true)
	_chip_row.add_child(UiKit.plain_label(_t("casino.chip", "Chip"), _i(13), FAINT))
	for value in CHIPS:
		var chip:= UiKit.sized_button(NovaCoinServiceScript.format_amount(value), Vector2(_s(58.0), _s(38.0)), _i(14))
		chip.name = "Chip_%d" % value
		chip.focus_mode = Control.FOCUS_ALL
		chip.pressed.connect(_on_chip.bind(value))
		_chip_buttons[value] = chip
		_chip_row.add_child(chip)
	_bet_label = UiKit.plain_label("", _i(13), GOLD)
	_bet_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bet_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bet_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_chip_row.add_child(_bet_label)

	_action_row = UiKit.row(footer, _i(8), true)
	for entry in ACTIONS:
		var action:= str(entry["action"])
		var button:= UiKit.sized_button(_t(str(entry["key"]), str(entry["fallback"])),
			Vector2(0.0, _s(42.0)), _i(15), Control.SIZE_EXPAND_FILL)
		button.name = "Action_" + action
		button.focus_mode = Control.FOCUS_ALL
		button.pressed.connect(_on_action.bind(action))
		_action_buttons[action] = button
		_action_row.add_child(button)

	var buttons:= UiKit.row(footer, _i(8), true)
	_clear_button = UiKit.sized_button(_t("casino.clear", "Clear"), Vector2(_s(100.0), _s(40.0)), _i(14), Control.SIZE_EXPAND_FILL)
	_clear_button.name = "ClearBet"
	_clear_button.focus_mode = Control.FOCUS_ALL
	_clear_button.pressed.connect( func() -> void:
		_bet = 0
		_save_state()
		_refresh_all())
	buttons.add_child(_clear_button)
	_deal_button = UiKit.sized_button(_t("blackjack.deal", "Deal"), Vector2(_s(180.0), _s(40.0)), _i(15), Control.SIZE_EXPAND_FILL)
	_deal_button.name = "DealButton"
	_deal_button.focus_mode = Control.FOCUS_ALL
	_deal_button.size_flags_stretch_ratio = 2.0
	_deal_button.pressed.connect(_on_deal)
	buttons.add_child(_deal_button)

	_history_row = UiKit.flow(footer, _i(5), _i(5))
	_history_row.name = "BlackjackHistory"

	_refresh_all()

func _spacer() -> Control:
	var gap:= Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return gap

func _hand_panel(index: int, count: int) -> Control:
	var panel:= UiKit.column(null, _i(4), true)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var seat:= PanelContainer.new()
	seat.name = "Seat_%d" % index

	var inner:= UiKit.pad_all(seat, _i(4))

	var spot:= BetSpotScript.new()
	spot.name = "BetSpot_%d" % index
	inner.add_child(spot)
	_bet_spots.append(spot)
	var row:= CardRowScript.new()
	row.name = "HandCards_%d" % index
	row.card_height = _hand_card_height(count)
	inner.add_child(row)
	_hand_rows.append(row)
	panel.add_child(seat)

	var legend:= UiKit.row(panel, _i(2), true)
	legend.alignment = BoxContainer.ALIGNMENT_CENTER
	var badge:= PanelContainer.new()
	badge.name = "HandBadge_%d" % index
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.add_theme_stylebox_override("panel", _badge_style(GOLD))
	var total:= UiKit.plain_label("", _i(16), GOLD)
	total.name = "HandTotal_%d" % index
	badge.add_child(total)
	legend.add_child(badge)
	var bet:= UiKit.plain_label("", _i(13), DIM)
	bet.name = "HandBet_%d" % index
	bet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	legend.add_child(bet)
	return panel

func _hand_card_height(count: int) -> float:
	return _card_height() if count <= 1 else _card_height() * 0.84

func _badge_style(tint: Color) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.28)
	style.set_corner_radius_all(_i(10))
	style.set_border_width_all(maxi(_i(1), 1))
	style.border_color = Color(tint, 0.45)
	style.content_margin_left = _s(10.0)
	style.content_margin_right = _s(10.0)
	style.content_margin_top = _s(2.0)
	style.content_margin_bottom = _s(2.0)
	return style

func _refresh_all() -> void:
	if not _built:
		return
	_sync_hands()
	_refresh_totals()
	_refresh_controls()
	_refresh_history()
	_fit_minimum()
	queue_redraw()

func _fit_minimum() -> void:
	# The table is mounted inside a ScrollContainer: report the height its content
	# actually needs so short desktop windows scroll the bet controls into view
	# instead of clipping them past the window edge.
	if _page == null or not is_instance_valid(_page) or _page.size.x <= 1.0:
		return
	var need:= _page.get_combined_minimum_size().y
	if need > 1.0 and absf(custom_minimum_size.y - need) > 0.5:
		custom_minimum_size.y = need

func _sync_hands() -> void:
	if _hands_box == null:
		return
	var hands: Array = casino.hand.get("hands", []) if casino != null else []
	var wanted: int = maxi(hands.size(), 1)
	if _hand_rows.size() != wanted:
		UiKit.clear(_hands_box)
		_hand_rows.clear()
		_bet_spots.clear()
		for index in wanted:
			_hands_box.add_child(_hand_panel(index, wanted))

func _refresh_totals() -> void:
	if casino == null or _dealer_row == null:
		return
	var view: Dictionary = casino.hand
	var playing:= casino.is_playing()
	var dealer: Dictionary = view.get("dealer", {})
	var animate:= not _reduced()
	if view.is_empty():
		_dealer_row.clear_hand()
		_dealer_total.text = ""
	else:
		var dealer_cards: Array = dealer.get("cards", [])
		var hidden:= clampi(int(dealer.get("hidden", 0)), 0, dealer_cards.size())
		var visible_cards: Array = dealer_cards.slice(0, dealer_cards.size() - hidden)
		_dealer_row.show_hand(visible_cards, hidden, animate)
		if hidden > 0:
			# The hole card stays face-down and is not part of the shown total.
			var visible_total:= _cards_total(visible_cards)
			_dealer_total.text = _t("blackjack.hidden_total", "%d + ?") % visible_total\
			if not visible_cards.is_empty() else ""
		else:
			_dealer_total.text = _total_text(int(dealer.get("total", 0)), bool(dealer.get("soft", false)),
				bool(dealer.get("bust", false)), bool(dealer.get("blackjack", false)), false)

	var hands: Array = view.get("hands", [])
	var active:= int(view.get("active", -1))
	for index in _hand_rows.size():
		var row: CardRow = _hand_rows[index]
		var spot: BetSpot = _bet_spots[index] if index < _bet_spots.size() else null
		var total_label: Label = _hands_box.find_child("HandTotal_%d" % index, true, false)
		var badge: PanelContainer = _hands_box.find_child("HandBadge_%d" % index, true, false)
		var bet_label: Label = _hands_box.find_child("HandBet_%d" % index, true, false)
		var seat: PanelContainer = _hands_box.find_child("Seat_%d" % index, true, false)
		var hand: Dictionary = hands[index] if index < hands.size() else {}
		var cards: Array = hand.get("cards", [])

		if spot != null:
			spot.visible = cards.is_empty()
			spot.show_amount(_bet, _t("blackjack.spot", "BET"))
		if cards.is_empty():
			row.clear_hand()
			if total_label != null: total_label.text = ""
			if badge != null: badge.visible = false
			if bet_label != null: bet_label.visible = false
			if seat != null: seat.add_theme_stylebox_override("panel", _seat_style(false))
			continue
		row.show_hand(cards, 0, animate)
		var outcome:= str(hand.get("outcome", ""))
		var tint:= _outcome_tint(outcome, GOLD)
		if badge != null:
			badge.visible = true
			badge.add_theme_stylebox_override("panel", _badge_style(tint))
		if total_label != null:
			total_label.text = _total_text(int(hand.get("total", 0)), bool(hand.get("soft", false)),
				bool(hand.get("bust", false)), bool(hand.get("blackjack", false)), playing)
			total_label.add_theme_color_override("font_color", tint)
		if bet_label != null:
			bet_label.visible = true
			bet_label.text = _t("blackjack.hand_bet", "bet %s") % NovaCoinServiceScript.format_amount(int(hand.get("bet", 0)))
		if seat != null:
			seat.add_theme_stylebox_override("panel", _seat_style(index == active))

func _total_text(total: int, soft: bool, bust: bool, natural: bool, playing: bool) -> String:
	if natural:
		return _t("blackjack.total_natural", "Blackjack")
	if total <= 0:
		return ""
	if bust or total > 21:
		return _t("blackjack.total_bust", "%d bust") % total
	if soft and playing and total < 21:
		return _t("blackjack.total_soft", "soft %d") % total
	return str(total)

func _refresh_controls() -> void:
	if _deal_button == null or casino == null:
		return

	var in_hand:= casino.is_playing()
	var done:= not casino.hand.is_empty() and not in_hand
	var busy:= casino.busy or _presenting
	var linked:= coin != null and coin.linked

	_chip_row.visible = not in_hand
	_action_row.visible = in_hand
	for value in _chip_buttons:
		var chip: Button = _chip_buttons[value]
		chip.disabled = busy
		_style_pill(chip, GOLD, value == _chip)
	_bet_label.text = _t("blackjack.staked", "Bet: %s NC") % NovaCoinServiceScript.format_amount(_bet) if _bet > 0\
	else _t("blackjack.no_bet", "Drop a chip in the box.")

	var possible: Array = casino.options() if in_hand else []
	for action in _action_buttons:
		var button: Button = _action_buttons[action]
		var allowed: bool = possible.has(action)
		button.visible = in_hand
		button.disabled = not allowed or busy
		_style_pill(button, GOLD if action == "stand" else Color("8fd6ff"), allowed and not busy)

	_clear_button.visible = not in_hand
	_clear_button.disabled = _bet <= 0 or busy
	_style_pill(_clear_button, DIM, false)

	_deal_button.visible = not in_hand
	if done:
		_deal_button.text = _t("blackjack.again", "New hand")
		_deal_button.disabled = busy
	else:
		var affordable:= linked and coin.balance >= _bet
		_deal_button.text = _t("blackjack.dealing", "The dealer is dealing…") if casino.busy\
		else (_t("blackjack.err_short_short", "Not enough coins") if linked and _bet > 0 and not affordable\
		else _t("blackjack.deal", "Deal"))
		_deal_button.disabled = _bet <= 0 or not affordable or busy
	_style_pill(_deal_button, GOLD, not _deal_button.disabled)

	var speak:= not _notice.is_empty()
	_rules.visible = not speak
	_result_title.visible = speak
	_result_detail.visible = speak and not _result_detail.text.is_empty()
	if speak:
		_result_title.text = _notice
		_result_title.add_theme_color_override("font_color", _notice_tint)

func _refresh_history() -> void:
	if _history_row == null or casino == null or _presenting:
		return
	UiKit.clear(_history_row)
	if casino.history.is_empty():
		return
	_history_row.add_child(UiKit.plain_label(_t("blackjack.last", "Last hands"), _i(12), FAINT))
	for entry in casino.history:
		var row: Dictionary = entry
		var outcome:= str(row.get("outcome", ""))
		var pill:= UiKit.plain_label(" %d " % int(row.get("total", 0)), _i(12), Color("0b1a12"))
		var box:= PanelContainer.new()
		var style:= StyleBoxFlat.new()
		style.bg_color = _outcome_tint(outcome, PUSH)
		style.set_corner_radius_all(_i(7))
		style.set_content_margin_all(_s(3.0))
		box.add_theme_stylebox_override("panel", style)
		box.add_child(pill)
		_history_row.add_child(box)

func _on_chip(value: int) -> void:
	_chip = value
	if casino == null:
		return
	if coin == null or not coin.linked:
		_say(_t("casino.link_where", "Your NovaCoin balance is the same here and in the shop."), DIM)
		_refresh_controls()
		return

	if _bet + value > casino.max_bet:
		_say(_t("blackjack.err_max", "A hand cannot be bet above %s NovaCoins.")
			%NovaCoinServiceScript.format_amount(casino.max_bet), BAD)
		_refresh_controls()
		return
	_bet += value
	_notice = ""
	_save_state()
	_refresh_all()

func _on_deal() -> void:
	if casino == null or _presenting or casino.busy:
		return
	if Time.get_ticks_msec() < _deal_guard_until:
		return

	if not casino.hand.is_empty() and not casino.is_playing():
		casino.clear_hand()
		_notice = ""
		if _dealer_row != null: _dealer_row.clear_hand()
		for row in _hand_rows: row.clear_hand()
		_save_state()
		_refresh_all()
		# One tap on "New hand" clears the finished hand and deals the next one.
	if coin == null or not coin.linked:
		_say(_t("casino.link_where", "Your NovaCoin balance is the same here and in the shop."), DIM)
		_refresh_controls()
		return
	if _bet < casino.min_bet:
		_say(_t("blackjack.err_min", "The minimum bet is %s NovaCoins.")
			%NovaCoinServiceScript.format_amount(casino.min_bet), BAD)
		_refresh_controls()
		return
	_notice = ""
	_refresh_controls()
	casino.deal(_bet)
	if casino.is_playing():
		_deal_guard_until = Time.get_ticks_msec() + DEAL_GUARD_MS

func _on_action(action: String) -> void:
	if casino == null or _presenting or casino.busy:
		return
	_notice = ""
	_refresh_controls()
	casino.act(action)

func _on_state() -> void:
	if _built:
		_refresh_all()

func _on_hand_failed(message: String) -> void:
	_presenting = false
	_say(message, BAD)
	_save_state()
	_refresh_all()

func _on_hand_changed(view: Dictionary) -> void:
	if not _built:
		return
	_notice = ""
	_result_detail.text = ""
	_save_state()
	_sync_hands()

	var incoming:= _incoming_cards(view)
	if str(view.get("state", "")) == "playing":
		_presenting = incoming > 0
		_refresh_all()
		if incoming > 0:
			_after(0.18 + 0.16 * incoming, func() -> void:
				_presenting = false
				_refresh_all())
		return

	_presenting = true
	_refresh_all()
	_after(0.45 + 0.16 * maxf(incoming, 1), func() -> void:
		_presenting = false
		if casino != null:
			casino.settle()
		_announce(view)
		_refresh_all())

func _incoming_cards(view: Dictionary) -> int:
	var dealer: Dictionary = view.get("dealer", {})
	# The dealer row shows every dealer card: face-up cards plus hidden backs.
	var total: int = int(dealer.get("cards", []).size()) - _dealer_row.count()
	var hands: Array = view.get("hands", [])
	for index in hands.size():
		var shown: int = _hand_rows[index].count() if index < _hand_rows.size() else 0
		total += maxi(int((hands[index] as Dictionary).get("cards", []).size()) - shown, 0)
	return maxi(total, 0)

func _announce(view: Dictionary) -> void:
	var payout:= int(view.get("payout", 0))
	var stake:= int(view.get("stake", 0))
	var hands: Array = view.get("hands", [])
	var dealer: Dictionary = view.get("dealer", {})
	var mine: Array = []
	for raw in hands:
		var hand: Dictionary = raw
		mine.append(_total_text(int(hand.get("total", 0)), bool(hand.get("soft", false)),
			bool(hand.get("bust", false)), bool(hand.get("blackjack", false)), false))
	_result_detail.text = _t("blackjack.detail", "You %s · Dealer %s") % [
		" / ".join(mine),
		_total_text(int(dealer.get("total", 0)), bool(dealer.get("soft", false)),
			bool(dealer.get("bust", false)), bool(dealer.get("blackjack", false)), false)]

	var natural:= hands.size() == 1 and bool((hands[0] as Dictionary).get("blackjack", false)) and payout > stake
	if natural:
		_say(_t("blackjack.won_natural", "Blackjack! Paid 3 to 2: %s NovaCoins.")
			%NovaCoinServiceScript.format_amount(payout), GOOD)
	elif hands.size() > 1:

		var words: Array[String] = []
		for raw in hands:
			var hand: Dictionary = raw
			words.append(_hand_word(str(hand.get("outcome", "")), bool(hand.get("bust", false))))
		_say(_t("blackjack.split_summary", "Hands: %s — you take back %s NovaCoins out of %s bet.") % [
			" / ".join(words), NovaCoinServiceScript.format_amount(payout), NovaCoinServiceScript.format_amount(stake)],
			GOOD if payout > stake else (PUSH if payout == stake else BAD))
	elif payout > stake:
		_say(_t("blackjack.won", "You win! You take %s NovaCoins.")
			%NovaCoinServiceScript.format_amount(payout), GOOD)
	elif payout == stake:
		_say(_t("blackjack.push", "Push: your bet comes back."), PUSH)
	elif payout > 0:
		_say(_t("blackjack.partial", "You take back %s NovaCoins out of %s bet.") % [
			NovaCoinServiceScript.format_amount(payout), NovaCoinServiceScript.format_amount(stake)], PUSH)
	else:
		_say(_t("blackjack.lost", "Lost. The table takes %s NovaCoins.")
			%NovaCoinServiceScript.format_amount(stake), BAD)

func _hand_word(outcome: String, bust: bool) -> String:
	if bust or outcome == "bust": return _t("blackjack.hand_bust", "bust")
	match outcome:
		"blackjack": return _t("blackjack.hand_blackjack", "blackjack")
		"win": return _t("blackjack.hand_win", "won")
		"push": return _t("blackjack.hand_push", "push")
		_: return _t("blackjack.hand_lose", "lost")

func _say(message: String, tint: Color) -> void:
	_notice = message
	_notice_tint = tint

func _after(delay: float, what: Callable) -> void:
	if _reveal != null and _reveal.is_valid():
		_reveal.kill()
	if _reduced():
		_reveal = null
		what.call()
		return
	_reveal = create_tween()
	_reveal.tween_interval(delay)
	_reveal.tween_callback(what)

func _on_resized() -> void:
	if not _built or _dealer_row == null:
		return
	if _dealer_row != null:
		_dealer_row.set_card_height(_card_height())
	var height:= _hand_card_height(_hand_rows.size())
	for row in _hand_rows:
		row.set_card_height(height)
	_refresh_all()

func _card_height() -> float:
	# Short windows scroll the table, so measure the visible viewport rather than
	# the (taller) scrolling content.
	var room:= size.y
	if get_parent() is ScrollContainer:
		room = (get_parent() as ScrollContainer).size.y
	if room <= 0.0:
		room = _s(520.0)
	return clampf(room * 0.23, _s(74.0), _s(168.0))

func _seat_style(active: bool) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = SEAT if active else Color(0, 0, 0, 0.1)
	style.set_corner_radius_all(_i(14))
	style.set_border_width_all(maxi(_i(2), 1) if active else 0)
	style.border_color = Color(GOLD, 0.65)
	return style

func _outcome_tint(outcome: String, fallback: Color) -> Color:
	match outcome:
		"win", "blackjack": return GOOD
		"push": return PUSH
		"lose", "bust": return BAD
	return fallback

func _style_pill(button: Button, tint: Color, filled: bool) -> void:
	var style:= StyleBoxFlat.new()
	style.bg_color = tint if filled else Color(tint, 0.15)
	style.set_corner_radius_all(_i(14))
	style.set_border_width_all(maxi(_i(1), 1))
	style.border_color = Color(tint, 0.7)
	style.content_margin_left = _s(10.0)
	style.content_margin_right = _s(10.0)
	style.content_margin_top = _s(6.0)
	style.content_margin_bottom = _s(6.0)
	var focus_style:= style.duplicate() as StyleBoxFlat
	focus_style.border_color = tint
	focus_style.set_border_width_all(maxi(_i(2), 2))
	for state in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, style)
	button.add_theme_stylebox_override("focus", focus_style)
	var ink:= Color("0b1a12") if filled else tint
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, ink)
	button.add_theme_color_override("font_disabled_color", Color(ink, 0.45))

func _reduced() -> bool:
	return UiPreferencesScript.reduced_effects()

func _cards_total(cards: Array) -> int:
	var total:= 0
	var aces:= 0
	for raw in cards:
		var code:= str(raw)
		if code.is_empty():
			continue
		var rank:= code[0].to_upper()
		if rank == "A":
			aces += 1
			total += 11
		elif rank in ["T", "J", "Q", "K"]:
			total += 10
		else:
			total += int(rank)
	while total > 21 and aces > 0:
		total -= 10
		aces -= 1
	return total

func _load_saved_state() -> void:
	if _state_loaded or casino == null:
		return
	_state_loaded = true
	var path:= UserPaths.file(STATE_FILE)
	if not FileAccess.file_exists(path):
		return
	var file:= FileAccess.open(path, FileAccess.READ)
	if file == null:
		return
	var raw: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not (raw is Dictionary):
		return
	var state: Dictionary = raw
	var saved_bet:= int(state.get("bet", 0))
	if saved_bet >= 0 and saved_bet <= casino.max_bet:
		_bet = saved_bet
	var saved_chip:= int(state.get("chip", _chip))
	if CHIPS.has(saved_chip):
		_chip = saved_chip
	if not casino.hand.is_empty():
		_save_state()
		return
	var saved_hand: Variant = state.get("hand", null)
	if saved_hand is Dictionary and _valid_restorable(saved_hand):
		casino.hand = _normalize_hand(saved_hand)
		casino._refresh_hand()
		casino.balance = coin.balance if coin != null else 0
		_save_state()
		return
	# The hand cannot be restored: refund any stake that was taken from the wallet.
	# The table never lets the total stake of all hands exceed max_bet (deal caps
	# the bet, split and double require _stake_total() + bet <= max_bet), so the
	# refund is clamped to that same bound: a tampered/corrupt file cannot mint.
	var cap:= maxi(casino.max_bet, 0)
	var refund:= clampi(maxi(int(state.get("pending_stake", 0)), _pending_from_raw(saved_hand)), 0, cap)
	if refund > 0 and coin != null:
		coin.add(refund)
	_save_state()

func _save_state() -> void:
	if casino == null:
		return
	var hand_view: Dictionary = casino.hand
	var playing:= str(hand_view.get("state", "")) == "playing"
	var payload:= {
		"schema": 1,
		"bet": _bet,
		"chip": _chip,
		"hand": _normalize_hand(hand_view) if playing else null,
		"pending_stake": _pending_of(hand_view) if playing else 0,
	}
	var file:= FileAccess.open(UserPaths.file(STATE_FILE), FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(payload))
	file.close()

func _pending_of(hand_view: Dictionary) -> int:
	if str(hand_view.get("state", "")) != "playing":
		return 0
	var total:= 0
	for raw in hand_view.get("hands", []):
		if raw is Dictionary:
			total += maxi(int((raw as Dictionary).get("bet", 0)), 0)
	return total

func _pending_from_raw(raw: Variant) -> int:
	if not (raw is Dictionary):
		return 0
	return _pending_of(raw as Dictionary)

func _valid_restorable(raw: Dictionary) -> bool:
	if str(raw.get("state", "")) != "playing":
		return false
	var hands_raw: Variant = raw.get("hands", null)
	if not (hands_raw is Array) or (hands_raw as Array).is_empty():
		return false
	var hands: Array = hands_raw
	# Mirror the table's own stake rules so a restore can only bring back a
	# hand the player could really have played: at most max_hands hands, each
	# with a positive bet, and their total at or below max_bet (deal caps the
	# bet, split/double require _stake_total() + bet <= max_bet).
	if hands.size() > maxi(casino.max_hands, 1):
		return false
	var total_bet:= 0
	for item in hands:
		if not (item is Dictionary):
			return false
		var cards: Variant = (item as Dictionary).get("cards", null)
		if not (cards is Array) or (cards as Array).is_empty():
			return false
		var bet:= int((item as Dictionary).get("bet", 0))
		if bet <= 0 or bet > casino.max_bet:
			return false
		total_bet += bet
	if total_bet > casino.max_bet:
		return false
	var active:= int(raw.get("active", -1))
	if active < 0 or active >= hands.size():
		return false
	# A real save only points at a hand that can still act; a closed active
	# hand would restore a playing table with no available action.
	var active_hand: Dictionary = hands[active]
	if bool(active_hand.get("locked", false)) or _cards_total(active_hand.get("cards", []) as Array) > 21:
		return false
	var dealer: Variant = raw.get("dealer", null)
	if not (dealer is Dictionary):
		return false
	var dealer_cards: Variant = (dealer as Dictionary).get("cards", null)
	if not (dealer_cards is Array) or (dealer_cards as Array).size() < 2:
		return false
	return true

func _normalize_hand(raw: Dictionary) -> Dictionary:
	var out: Dictionary = raw.duplicate(true)
	out["state"] = str(out.get("state", "playing"))
	out["active"] = int(out.get("active", 0))
	out["stake"] = int(out.get("stake", 0))
	out["payout"] = int(out.get("payout", 0))
	out["balance"] = int(out.get("balance", 0))
	var hands: Array = []
	for item in out.get("hands", []):
		if not (item is Dictionary):
			continue
		var h: Dictionary = item
		h["bet"] = int(h.get("bet", 0))
		h["total"] = int(h.get("total", 0))
		h["doubled"] = bool(h.get("doubled", false))
		h["split"] = bool(h.get("split", false))
		var cards: Array = []
		for code in h.get("cards", []):
			cards.append(str(code))
		h["cards"] = cards
		var can: Array = []
		for action in h.get("can", []):
			can.append(str(action))
		h["can"] = can
		hands.append(h)
	out["hands"] = hands
	var dealer: Variant = out.get("dealer", {})
	if dealer is Dictionary:
		var d: Dictionary = dealer
		d["hidden"] = int(d.get("hidden", 0))
		d["total"] = int(d.get("total", 0))
		d["soft"] = bool(d.get("soft", false))
		d["bust"] = bool(d.get("bust", false))
		d["blackjack"] = bool(d.get("blackjack", false))
		var dealer_cards: Array = []
		for code in d.get("cards", []):
			dealer_cards.append(str(code))
		d["cards"] = dealer_cards
		out["dealer"] = d
	return out

func _rules_text() -> String:
	if casino == null:
		return ""
	return _t("blackjack.rules", "Blackjack pays 3 to 2 · Dealer stands on %d · %d decks shuffled")\
	%[casino.dealer_stands, casino.decks]

func _t(key: String, fallback: String) -> String:
	return TextCatalogScript.ui_text(key, fallback)

func _s(value: float) -> float:
	return value * ui_scale

func _i(value: int) -> int:
	return int(round(float(value) * ui_scale))
