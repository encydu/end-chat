class_name BlackjackTable
extends Control

const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const NovaCoinServiceScript = preload("res://src/services/nova_coin.gd")
const NovaCoinGlyphScript = preload("res://src/ui/nova_coin_glyph.gd")
const CardRowScript = preload("res://src/ui/card_row.gd")
const BetSpotScript = preload("res://src/ui/bet_spot.gd")
const UiPreferencesScript = preload("res://src/services/ui_preferences.gd")
const BlackjackWidgets = preload("res://src/apps/blackjack_table_parts/blackjack_table_widgets.gd")
const BlackjackPersistence = preload("res://src/apps/blackjack_table_parts/blackjack_table_persistence.gd")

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
	return BlackjackWidgets.make_felt(self)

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
	return BlackjackWidgets.render(self)

func _spacer() -> Control:
	var gap:= Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return gap

func _hand_panel(index: int, count: int) -> Control:
	return BlackjackWidgets.hand_panel(self, index, count)

func _hand_card_height(count: int) -> float:
	return BlackjackWidgets.hand_card_height(self, count)

func _badge_style(tint: Color) -> StyleBoxFlat:
	return BlackjackWidgets.badge_style(self, tint)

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
	return BlackjackWidgets.total_text(self, total, soft, bust, natural, playing)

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
	return BlackjackWidgets.refresh_history(self)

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
	return BlackjackWidgets.hand_word(self, outcome, bust)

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
	return BlackjackWidgets.card_height(self)

func _seat_style(active: bool) -> StyleBoxFlat:
	return BlackjackWidgets.seat_style(self, active)

func _outcome_tint(outcome: String, fallback: Color) -> Color:
	return BlackjackWidgets.outcome_tint(self, outcome, fallback)

func _style_pill(button: Button, tint: Color, filled: bool) -> void:
	return BlackjackWidgets.style_pill(self, button, tint, filled)

func _reduced() -> bool:
	return UiPreferencesScript.reduced_effects()

func _cards_total(cards: Array) -> int:
	return BlackjackPersistence.cards_total(cards)

func _load_saved_state() -> void:
	return BlackjackPersistence.load_saved_state(self)

func _save_state() -> void:
	return BlackjackPersistence.save_state(self)

func _pending_of(hand_view: Dictionary) -> int:
	return BlackjackPersistence.pending_of(hand_view)

func _pending_from_raw(raw: Variant) -> int:
	return BlackjackPersistence.pending_from_raw(raw)

func _valid_restorable(raw: Dictionary) -> bool:
	return BlackjackPersistence.valid_restorable(self, raw)

func _normalize_hand(raw: Dictionary) -> Dictionary:
	return BlackjackPersistence.normalize_hand(raw)

func _rules_text() -> String:
	return BlackjackWidgets.rules_text(self)

func _t(key: String, fallback: String) -> String:
	return TextCatalogScript.ui_text(key, fallback)

func _s(value: float) -> float:
	return value * ui_scale

func _i(value: int) -> int:
	return int(round(float(value) * ui_scale))
