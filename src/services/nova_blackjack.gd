extends Node
class_name NovaBlackjack

# Blackjack lokal: tidak ada server. Saldo memakai NovaCoin lokal.

const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const NovaCoinScript = preload("res://src/services/nova_coin.gd")
const AchievementsScript = preload("res://src/services/achievements.gd")

const RANKS: = "A23456789TJQK"
const SUITS: = "shdc"

signal state_changed
signal hand_changed
signal hand_failed

var coin: NovaCoin

var min_bet: = 10
var max_bet: = 500
var decks: = 6
var blackjack_pays: = "3:2"
var dealer_stands: = 17
var max_hands: = 2
var history: Array = []
var balance: = 0
var linked: = true
var reachable: = true
var loading: = false
var busy: = false
var hand: Dictionary = {}

var _deck: Array = []
var _counted_round: = ""

func load_state() -> void :
	balance = coin.balance if coin != null else 0
	linked = true
	reachable = true
	state_changed.emit()

func is_playing() -> bool:
	return not hand.is_empty() and str(hand.get("state", "")) == "playing"

func can_deal(bet: int) -> bool:
	if is_playing() or busy:
		return false
	return bet >= min_bet and bet <= max_bet

func options() -> Array:
	if not is_playing():
		return []
	var index: = int(hand.get("active", -1))
	var hands: Array = hand.get("hands", [])
	if index < 0 or index >= hands.size():
		return []
	return (hands[index] as Dictionary).get("can", [])

func can_act(action: String) -> bool:
	return options().has(action)

func deal(bet: int) -> void :
	if busy or is_playing():
		return
	if not can_deal(bet):
		hand_failed.emit(TextCatalogScript.ui_text("blackjack.err_bet", "That bet is not possible."))
		return
	if coin == null or coin.balance < bet:
		hand_failed.emit(TextCatalogScript.ui_text("blackjack.err_short", "You need more NovaCoins for that bet."))
		return
	busy = true
	coin.add(-bet)
	_build_deck()
	var player: Array = [_draw(), _draw()]
	var dealer: Array = [_draw(), _draw()]
	var view: = {
		"round": _new_round_id(),
		"state": "playing",
		"active": 0,
		"stake": bet,
		"payout": 0,
		"balance": coin.balance,
		"hands": [{"cards": player, "bet": bet, "doubled": false, "split": false, "can": []}],
		"dealer": {"cards": dealer, "hidden": 1},
	}
	hand = view
	_refresh_hand()
	busy = false
	hand_changed.emit(hand)

func act(action: String) -> void :
	if busy or not is_playing():
		return
	if not can_act(action):
		hand_failed.emit(TextCatalogScript.ui_text("blackjack.err_action", "That move is not possible here."))
		return
	busy = true
	var index: = int(hand.get("active", 0))
	var hands: Array = hand.get("hands", [])
	var current: Dictionary = hands[index]
	match action:
		"hit":
			(current.cards as Array).append(_draw())
		"stand":
			_advance(index)
		"double":
			var bet: = int(current.get("bet", 0))
			if coin != null and coin.balance >= bet:
				coin.add(-bet)
				current["bet"] = bet * 2
				current["doubled"] = true
				(current.cards as Array).append(_draw())
				_advance(index)
			else:
				hand_failed.emit(TextCatalogScript.ui_text("blackjack.err_short", "You need more NovaCoins for that bet."))
	busy = false
	_refresh_hand()
	hand_changed.emit(hand)

func _advance(index: int) -> void :
	var hands: Array = hand.get("hands", [])
	var next: = index + 1
	if next < hands.size():
		hand["active"] = next
		return
	_finish()

func _finish() -> void :
	var hands: Array = hand.get("hands", [])
	var dealer: Dictionary = hand.get("dealer", {})
	dealer["hidden"] = 0
	var dealer_cards: Array = dealer.get("cards", [])
	while _total_of(dealer_cards) < dealer_stands and dealer_cards.size() < 10:
		dealer_cards.append(_draw())
	var dealer_total: = _total_of(dealer_cards)
	var dealer_bust: = dealer_total > 21
	var dealer_blackjack: = dealer_cards.size() == 2 and dealer_total == 21
	var payout: = 0
	for raw in hands:
		var h: Dictionary = raw
		var total: = _total_of(h.get("cards", []))
		var bet: = int(h.get("bet", 0))
		var outcome: = "lose"
		if total > 21:
			outcome = "bust"
		elif h.get("cards", []).size() == 2 and total == 21:
			outcome = "blackjack"
			payout += bet + int(bet * 1.5)
		elif dealer_bust or total > dealer_total:
			outcome = "win"
			payout += bet * 2
		elif total == dealer_total:
			outcome = "push"
			payout += bet
		h["outcome"] = outcome
		h["bust"] = total > 21
		h["can"] = []
	hand["state"] = "done"
	hand["payout"] = payout
	if payout > 0 and coin != null:
		coin.add(payout)
	hand["balance"] = coin.balance if coin != null else 0
	balance = hand["balance"]
	_count_hand(hand)
	history.push_front({"total": dealer_total, "outcome": str(hands[0].get("outcome", "")) if not hands.is_empty() else ""})
	while history.size() > 8:
		history.pop_back()

func _refresh_hand() -> void :
	var hands: Array = hand.get("hands", [])
	var dealer: Dictionary = hand.get("dealer", {})
	var playing: = str(hand.get("state", "")) == "playing"
	for raw in hands:
		var h: Dictionary = raw
		var total: = _total_of(h.get("cards", []))
		h["total"] = total
		h["soft"] = _is_soft(h.get("cards", []))
		h["bust"] = total > 21
		h["blackjack"] = h.get("cards", []).size() == 2 and total == 21
		var can: Array = []
		if playing and h == hands[int(hand.get("active", 0))]:
			if total < 21:
				can.append("hit")
				can.append("stand")
			if h.get("cards", []).size() == 2 and coin != null and coin.balance >= int(h.get("bet", 0)):
				can.append("double")
		h["can"] = can
	var dealer_cards: Array = dealer.get("cards", [])
	dealer["total"] = _total_of(dealer_cards)
	dealer["soft"] = _is_soft(dealer_cards)
	dealer["bust"] = dealer["total"] > 21
	dealer["blackjack"] = dealer_cards.size() == 2 and dealer["total"] == 21

func _total_of(cards: Array) -> int:
	var total: = 0
	var aces: = 0
	for raw in cards:
		var code: = str(raw)
		if code.is_empty():
			continue
		var rank: = code[0].to_upper()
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

func _is_soft(cards: Array) -> bool:
	var total: = 0
	var aces: = 0
	for raw in cards:
		var code: = str(raw)
		if code.is_empty():
			continue
		var rank: = code[0].to_upper()
		if rank == "A":
			aces += 1
			total += 11
		elif rank in ["T", "J", "Q", "K"]:
			total += 10
		else:
			total += int(rank)
	return aces > 0 and total <= 21

func _build_deck() -> void :
	_deck = []
	for d in decks:
		for r in RANKS:
			for s in SUITS:
				_deck.append(str(r) + str(s))
	_deck.shuffle()

func _draw() -> String:
	if _deck.is_empty():
		_build_deck()
	return str(_deck.pop_back())

func _new_round_id() -> String:
	var out: = ""
	for i in range(4):
		out += "%08x" % (randi() & 4294967295)
	return out

func _count_hand(view: Dictionary) -> void :
	var round_id: = str(view.get("round", ""))
	if str(view.get("state", "")) != "done" or round_id.is_empty() or round_id == _counted_round:
		return
	_counted_round = round_id
	var split: = false
	for raw in view.get("hands", []):
		if raw is not Dictionary: continue
		var played: Dictionary = raw
		AchievementsScript.bump("blackjack_hands")
		var outcome: = str(played.get("outcome", ""))
		if outcome == "blackjack": AchievementsScript.bump("blackjack_naturals")
		if bool(played.get("doubled", false)) and outcome == "win": AchievementsScript.bump("blackjack_double_wins")
		if bool(played.get("bust", false)) or outcome == "bust": AchievementsScript.bump("blackjack_busts")
		if bool(played.get("split", false)): split = true
	if split: AchievementsScript.bump("blackjack_splits")
	var payout: = int(view.get("payout", 0))
	var stake: = int(view.get("stake", view.get("bet", 0)))
	AchievementsScript.record_max("casino_biggest_payout", payout)
	if payout < stake:
		AchievementsScript.bump("casino_lost_total", stake - payout)
		if int(view.get("balance", balance)) < min_bet: AchievementsScript.bump("casino_broke")

func settle() -> void :
	balance = coin.balance if coin != null else 0
	state_changed.emit()

func clear_hand() -> void :
	hand = {}
	state_changed.emit()

func claim_pending() -> void :
	pass

func has_pending() -> bool:
	return false
