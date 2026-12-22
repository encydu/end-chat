class_name BlackjackTable
extends Control

















const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const NovaCoinServiceScript = preload("res://src/services/nova_coin.gd")
const NovaCoinGlyphScript = preload("res://src/ui/nova_coin_glyph.gd")
const CardRowScript = preload("res://src/ui/card_row.gd")
const BetSpotScript = preload("res://src/ui/bet_spot.gd")

const FELT_HIGH: = Color("1d6b45")
const FELT_LOW: = Color("082016")
const INK: = Color("f2f7f3")
const DIM: = Color("9db4a6")
const FAINT: = Color("6a8375")
const GOLD: = Color("ffc45a")
const GOOD: = Color("7de2b0")
const BAD: = Color("ff7390")
const PUSH: = Color("cfd8d2")
const SEAT: = Color(0, 0, 0, 0.22)


const CHIPS: = [10, 20, 50, 100]


const ACTIONS: = [
	{"action": "hit", "key": "blackjack.hit", "fallback": "Tirer"}, 
	{"action": "stand", "key": "blackjack.stand", "fallback": "Rester"}, 
	{"action": "double", "key": "blackjack.double", "fallback": "Doubler"}, 
	{"action": "split", "key": "blackjack.split", "fallback": "Split"}, 
]

var casino: NovaBlackjack
var coin: NovaCoin
var ui_scale: = 1.0
var stacked: = false

var _built: = false
var _chip: = 10
var _bet: = 0


var _presenting: = false
var _notice: = ""
var _notice_tint: = DIM

var _felt: GradientTexture2D
var _rules: Label
var _dealer_row: CardRow
var _dealer_total: Label
var _hands_box: HBoxContainer
var _hand_rows: Array[CardRow] = []
var _bet_spots: Array[BetSpot] = []
var _result_title: Label
var _result_detail: Label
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

func _ready() -> void :
	resized.connect(_on_resized)

func setup(service: NovaBlackjack, wallet: NovaCoin) -> void :
	casino = service
	coin = wallet
	if casino != null:
		if not casino.hand_changed.is_connected(_on_hand_changed):
			casino.hand_changed.connect(_on_hand_changed)
			casino.hand_failed.connect(_on_hand_failed)
			casino.state_changed.connect(_on_state)
	build()

func build() -> void :
	if _built:
		return
	_built = true
	_make_felt()
	_render()

func refresh() -> void :
	if _built:
		_refresh_all()



func _make_felt() -> void :
	var gradient: = Gradient.new()
	gradient.set_color(0, FELT_HIGH)
	gradient.set_color(1, FELT_LOW)
	_felt = GradientTexture2D.new()
	_felt.gradient = gradient
	_felt.fill = GradientTexture2D.FILL_RADIAL
	_felt.fill_from = Vector2(0.5, 0.34)
	_felt.fill_to = Vector2(1.08, 1.0)
	_felt.width = 256
	_felt.height = 256

func _draw() -> void :
	if _felt != null:
		draw_texture_rect(_felt, Rect2(Vector2.ZERO, size), false)
	if size.y < 80.0 or size.x < 80.0:
		return




	var half: = size.x * 0.46
	var sag: = maxf(size.y * 0.05, _s(14.0))


	var top: = size.y * 0.44
	if _middle != null and is_instance_valid(_middle) and _middle.size.y > 0.0:
		top = _middle.global_position.y - global_position.y + _middle.size.y + _s(10.0)
	var radius: = (half * half + sag * sag) / (2.0 * sag)
	var center: = Vector2(size.x * 0.5, top + sag - radius)
	var span: = asin(clampf(half / radius, 0.0, 1.0))
	draw_arc(center, radius, PI * 0.5 - span, PI * 0.5 + span, 96, Color(GOLD, 0.3), maxf(_s(1.6), 1.0), true)
	draw_arc(center, radius - _s(7.0), PI * 0.5 - span * 0.96, PI * 0.5 + span * 0.96, 96, 
		Color(GOLD, 0.12), maxf(_s(1.0), 1.0), true)



func _render() -> void :
	UiKit.clear(self)
	_hand_rows.clear()
	_bet_spots.clear()
	_chip_buttons.clear()
	_action_buttons.clear()

	var page: = UiKit.pad(self, _i(16), _i(12), _i(16), _i(14))
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column: = UiKit.column(page, _i(8), true)


	var dealer_head: = UiKit.row(column, _i(8), true)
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
	_middle.custom_minimum_size.y = _s(58.0)
	_middle.alignment = BoxContainer.ALIGNMENT_CENTER
	_rules = UiKit.plain_label(_rules_text(), _i(11), Color(GOLD, 0.62))
	_rules.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_middle.add_child(_rules)
	_result_title = UiKit.plain_label("", _i(17), INK)
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_title.visible = false
	_middle.add_child(_result_title)
	_result_detail = UiKit.plain_label("", _i(12), DIM)
	_result_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_detail.visible = false
	_middle.add_child(_result_detail)



	_middle.item_rect_changed.connect(queue_redraw)

	column.add_child(_spacer())


	_hands_box = UiKit.row(column, _i(10), true)
	_hands_box.alignment = BoxContainer.ALIGNMENT_CENTER


	var footer: = UiKit.column(column, _i(8), true)

	_chip_row = UiKit.row(footer, _i(6), true)
	_chip_row.add_child(UiKit.plain_label(_t("casino.chip", "Chip"), _i(12), FAINT))
	for value in CHIPS:
		var chip: = UiKit.sized_button(NovaCoinServiceScript.format_amount(value), Vector2(_s(58.0), _s(40.0)), _i(14))
		chip.name = "Chip_%d" % value
		chip.focus_mode = Control.FOCUS_NONE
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
		var action: = str(entry["action"])
		var button: = UiKit.sized_button(_t(str(entry["key"]), str(entry["fallback"])), 
			Vector2(0.0, _s(44.0)), _i(15), Control.SIZE_EXPAND_FILL)
		button.name = "Action_" + action
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_on_action.bind(action))
		_action_buttons[action] = button
		_action_row.add_child(button)

	var buttons: = UiKit.row(footer, _i(8), true)
	_clear_button = UiKit.sized_button(_t("casino.clear", "Clear"), Vector2(_s(100.0), _s(42.0)), _i(14), Control.SIZE_EXPAND_FILL)
	_clear_button.name = "ClearBet"
	_clear_button.focus_mode = Control.FOCUS_NONE
	_clear_button.pressed.connect( func() -> void :
		_bet = 0
		_refresh_all())
	buttons.add_child(_clear_button)
	_deal_button = UiKit.sized_button(_t("blackjack.deal", "Deal"), Vector2(_s(180.0), _s(42.0)), _i(15), Control.SIZE_EXPAND_FILL)
	_deal_button.name = "DealButton"
	_deal_button.focus_mode = Control.FOCUS_NONE
	_deal_button.size_flags_stretch_ratio = 2.0
	_deal_button.pressed.connect(_on_deal)
	buttons.add_child(_deal_button)

	_history_row = UiKit.flow(footer, _i(5), _i(5))
	_history_row.name = "BlackjackHistory"

	_refresh_all()


func _spacer() -> Control:
	var gap: = Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return gap






func _hand_panel(index: int, count: int) -> Control:
	var panel: = UiKit.column(null, _i(4), true)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var seat: = PanelContainer.new()
	seat.name = "Seat_%d" % index




	var inner: = UiKit.pad_all(seat, _i(6))



	var spot: = BetSpotScript.new()
	spot.name = "BetSpot_%d" % index
	inner.add_child(spot)
	_bet_spots.append(spot)
	var row: = CardRowScript.new()
	row.name = "HandCards_%d" % index
	row.card_height = _hand_card_height(count)
	inner.add_child(row)
	_hand_rows.append(row)
	panel.add_child(seat)

	var legend: = UiKit.row(panel, _i(6), true)
	legend.alignment = BoxContainer.ALIGNMENT_CENTER
	var badge: = PanelContainer.new()
	badge.name = "HandBadge_%d" % index
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.add_theme_stylebox_override("panel", _badge_style(GOLD))
	var total: = UiKit.plain_label("", _i(16), GOLD)
	total.name = "HandTotal_%d" % index
	badge.add_child(total)
	legend.add_child(badge)
	var bet: = UiKit.plain_label("", _i(12), DIM)
	bet.name = "HandBet_%d" % index
	bet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	legend.add_child(bet)
	return panel



func _hand_card_height(count: int) -> float:
	return _card_height() if count <= 1 else _card_height() * 0.84

func _badge_style(tint: Color) -> StyleBoxFlat:
	var style: = StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.28)
	style.set_corner_radius_all(_i(10))
	style.set_border_width_all(maxi(_i(1), 1))
	style.border_color = Color(tint, 0.45)
	style.content_margin_left = _s(10.0)
	style.content_margin_right = _s(10.0)
	style.content_margin_top = _s(2.0)
	style.content_margin_bottom = _s(2.0)
	return style



func _refresh_all() -> void :
	if not _built:
		return
	_sync_hands()
	_refresh_totals()
	_refresh_controls()
	_refresh_history()
	queue_redraw()



func _sync_hands() -> void :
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

func _refresh_totals() -> void :
	if casino == null or _dealer_row == null:
		return
	var view: Dictionary = casino.hand
	var playing: = casino.is_playing()
	var dealer: Dictionary = view.get("dealer", {})
	var hidden: = int(dealer.get("hidden", 0))
	if view.is_empty():
		_dealer_row.clear_hand()
		_dealer_total.text = ""
	else:
		_dealer_row.show_hand(dealer.get("cards", []), hidden, true)
		var shown: = int(dealer.get("total", 0))
		_dealer_total.text = _t("blackjack.hidden_total", "%d + ?") % shown if hidden > 0\
		else _total_text(shown, bool(dealer.get("soft", false)), bool(dealer.get("bust", false)), 
			bool(dealer.get("blackjack", false)), false)

	var hands: Array = view.get("hands", [])
	var active: = int(view.get("active", -1))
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
		row.show_hand(cards, 0, true)
		var outcome: = str(hand.get("outcome", ""))
		var tint: = _outcome_tint(outcome, GOLD)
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

func _refresh_controls() -> void :
	if _deal_button == null or casino == null:
		return





	var in_hand: = casino.is_playing()
	var done: = not casino.hand.is_empty() and not in_hand
	var busy: = casino.busy or _presenting
	var linked: = coin != null and coin.linked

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
		var affordable: = linked and coin.balance >= _bet
		_deal_button.text = _t("blackjack.dealing", "The dealer is dealing…") if casino.busy\
		else (_t("blackjack.err_short_short", "Not enough coins") if linked and _bet > 0 and not affordable\
		else _t("blackjack.deal", "Deal"))
		_deal_button.disabled = _bet <= 0 or not affordable or busy
	_style_pill(_deal_button, GOLD, not _deal_button.disabled)


	var speak: = not _notice.is_empty()
	_rules.visible = not speak
	_result_title.visible = speak
	_result_detail.visible = speak and not _result_detail.text.is_empty()
	if speak:
		_result_title.text = _notice
		_result_title.add_theme_color_override("font_color", _notice_tint)

func _refresh_history() -> void :
	if _history_row == null or casino == null or _presenting:
		return
	UiKit.clear(_history_row)
	if casino.history.is_empty():
		return
	_history_row.add_child(UiKit.plain_label(_t("blackjack.last", "Last hands"), _i(11), FAINT))
	for entry in casino.history:
		var row: Dictionary = entry
		var outcome: = str(row.get("outcome", ""))
		var pill: = UiKit.plain_label(" %d " % int(row.get("total", 0)), _i(11), Color("0b1a12"))
		var box: = PanelContainer.new()
		var style: = StyleBoxFlat.new()
		style.bg_color = _outcome_tint(outcome, PUSH)
		style.set_corner_radius_all(_i(7))
		style.set_content_margin_all(_s(3.0))
		box.add_theme_stylebox_override("panel", style)
		box.add_child(pill)
		_history_row.add_child(box)



func _on_chip(value: int) -> void :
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
	_refresh_all()

func _on_deal() -> void :
	if casino == null or _presenting:
		return

	if not casino.hand.is_empty() and not casino.is_playing():
		casino.clear_hand()
		_notice = ""
		if _dealer_row != null: _dealer_row.clear_hand()
		for row in _hand_rows: row.clear_hand()
		_refresh_all()
		return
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

func _on_action(action: String) -> void :
	if casino == null or _presenting or casino.busy:
		return
	_notice = ""
	_refresh_controls()
	casino.act(action)



func _on_state() -> void :
	if _built:
		_refresh_all()

func _on_hand_failed(message: String) -> void :
	_presenting = false
	_say(message, BAD)
	_refresh_all()

func _on_hand_changed(view: Dictionary) -> void :
	if not _built:
		return
	_notice = ""
	_result_detail.text = ""
	_sync_hands()


	var incoming: = _incoming_cards(view)
	if str(view.get("state", "")) == "playing":
		_presenting = incoming > 0
		_refresh_all()
		if incoming > 0:
			_after(0.18 + 0.16 * incoming, func() -> void :
				_presenting = false
				_refresh_all())
		return


	_presenting = true
	_refresh_all()
	_after(0.45 + 0.16 * maxf(incoming, 1), func() -> void :
		_presenting = false
		if casino != null:
			casino.settle()
		_announce(view)
		_refresh_all())


func _incoming_cards(view: Dictionary) -> int:
	var dealer: Dictionary = view.get("dealer", {})
	var total: int = int(dealer.get("cards", []).size()) + int(dealer.get("hidden", 0)) - _dealer_row.count()
	var hands: Array = view.get("hands", [])
	for index in hands.size():
		var shown: int = _hand_rows[index].count() if index < _hand_rows.size() else 0
		total += maxi(int((hands[index] as Dictionary).get("cards", []).size()) - shown, 0)
	return maxi(total, 0)

func _announce(view: Dictionary) -> void :
	var payout: = int(view.get("payout", 0))
	var stake: = int(view.get("stake", 0))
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

	var natural: = hands.size() == 1 and bool((hands[0] as Dictionary).get("blackjack", false)) and payout > stake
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

func _say(message: String, tint: Color) -> void :
	_notice = message
	_notice_tint = tint

func _after(delay: float, what: Callable) -> void :
	if _reveal != null and _reveal.is_valid():
		_reveal.kill()
	_reveal = create_tween()
	_reveal.tween_interval(delay)
	_reveal.tween_callback(what)



func _on_resized() -> void :
	if not _built:
		return
	if _dealer_row != null:
		_dealer_row.set_card_height(_card_height())
	var height: = _hand_card_height(_hand_rows.size())
	for row in _hand_rows:
		row.set_card_height(height)
	queue_redraw()



func _card_height() -> float:
	var room: = size.y if size.y > 0.0 else _s(520.0)
	return clampf(room * 0.26, _s(74.0), _s(168.0))

func _seat_style(active: bool) -> StyleBoxFlat:
	var style: = StyleBoxFlat.new()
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

func _style_pill(button: Button, tint: Color, filled: bool) -> void :
	var style: = StyleBoxFlat.new()
	style.bg_color = tint if filled else Color(tint, 0.15)
	style.set_corner_radius_all(_i(14))
	style.set_border_width_all(maxi(_i(1), 1))
	style.border_color = Color(tint, 0.7)
	style.content_margin_left = _s(10.0)
	style.content_margin_right = _s(10.0)
	style.content_margin_top = _s(6.0)
	style.content_margin_bottom = _s(6.0)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		button.add_theme_stylebox_override(state, style)
	var ink: = Color("0b1a12") if filled else tint
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, ink)
	button.add_theme_color_override("font_disabled_color", Color(ink, 0.45))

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
