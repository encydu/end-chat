extends SceneTree
## Audit B probe: NovaBlackjack flow smoke (headless, isolated user data).
##
## Run with Godot 4.7.2 and a temporary APPDATA / user data directory:
##   godot --headless --path <worktree> --script tools/probe_audit_b_blackjack.gd
##
## Covers: bust, hit to 21, stand, dealer draw/bust, double, split (including
## aces), split/double rejections, dealer peek blackjack, card/total/status
## consistency, and NovaCoin link precondition.

const CoinScript = preload("res://src/services/nova_coin.gd")
const CasinoScript = preload("res://src/services/nova_blackjack.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")

const RANKS:= "A23456789TJQK"
const SUITS:= "shdc"
const DECKS:= 6

var _checks:= 0
var _failures: Array[String] = []
var _coin
var _casino
var _round:= 0
var _last_failed:= ""
var _hand_changed:= 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	UiPreferences.set_language_id("en")
	print("AUDIT_B_BJ user_dir=%s" % ProjectSettings.globalize_path("user://"))
	for name in ["novacoin-script.json", "achievements-v1-script.json", "blackjack_state-script.json"]:
		var path:= "user://%s" % name
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

	_coin = CoinScript.new()
	_coin.name = "ProbeCoin"
	root.add_child(_coin)
	_coin.add(10000)
	_casino = CasinoScript.new()
	_casino.name = "ProbeCasino"
	_casino.coin = _coin
	root.add_child(_casino)
	_casino.load_state()
	_casino.hand_failed.connect(func(msg: String) -> void: _last_failed = msg)
	_casino.hand_changed.connect(func(_view: Dictionary) -> void: _hand_changed += 1)

	# --- preconditions (linked gate) --------------------------------------
	_check(_coin.linked == true, "NovaCoin.linked stays true in the local build")
	_check(CoinScript.account_linked() == false, "NovaCoin.account_linked() is false locally")
	_check(_casino.linked == true, "NovaBlackjack.linked stays true")
	_check(_casino.can_deal(_casino.min_bet), "can_deal(min_bet) is true on a fresh table")

	# --- a basic deal in headless starts and deducts the stake ------------
	var seed_normal:= _find_seed_normal()
	_check(seed_normal >= 0, "found a deterministic seed for a normal deal")
	seed(seed_normal)
	var before: int = _coin.balance
	_casino.hand = {}
	_casino.deal(10)
	var view: Dictionary = _casino.hand
	_check(_casino.is_playing(), "deal(10) starts a playing hand in headless")
	_check(_coin.balance == before - 10, "deal deducts the stake (10)")
	_check((view.get("hands", []) as Array).size() == 1, "deal creates one hand")
	var first_hand: Dictionary = view.get("hands", [])[0]
	_check((first_hand.get("cards", []) as Array).size() == 2, "player got two cards")
	_check((view.get("dealer", {}).get("cards", []) as Array).size() == 2, "dealer got two cards")
	_check(int(view.get("dealer", {}).get("hidden", 0)) == 1, "dealer hole card is hidden while playing")
	_check_consistent(view, "after deal")
	var opts: Array = _casino.options()
	if str(view.get("state", "")) == "playing":
		_check(not opts.is_empty(), "playing hand exposes at least one action (%s)" % str(opts))
	_check(not _casino.can_act("bogus"), "unknown action is not offered")
	_casino.clear_hand()

	# --- (1) hit to exactly 21 auto-advances and settles ------------------
	_coin.add(1000)
	before = _coin.balance
	_setup_hand(["9s", "6h"], ["9d", "8c"], 10)   # player 15, dealer 17 (stands)
	_check(_casino.can_act("hit"), "15 exposes hit")
	_rig_deck(["6d"])                              # 15 + 6 = 21
	_casino.act("hit")
	view = _casino.hand
	_check_consistent(view, "hit to 21")
	var settled_hand: Dictionary = view["hands"][0]
	_check((settled_hand["cards"] as Array).size() == 3, "hit to 21 appends the drawn card")
	_check(int(settled_hand.get("total", 0)) == 21, "hand total is 21")
	_check(str(view.get("state", "")) == "done", "hitting to 21 settles the single hand automatically")
	_check(str(settled_hand.get("outcome", "")) == "win", "21 vs dealer 17 is a win (got %s)" % str(settled_hand.get("outcome", "")))
	_check(int(view.get("payout", 0)) == 20, "win payout is 2x stake (payout=%d)" % int(view.get("payout", 0)))
	_check(_coin.balance == before + 10, "balance after win is +10 net (%d)" % (_coin.balance - before))
	_check(_casino.options().is_empty(), "done hand offers no actions")
	_check(not _casino.history.is_empty() and int(_casino.history[0].get("total", 0)) == 17, "latest history entry records dealer total 17 (size=%d)" % _casino.history.size())

	# --- (2) bust ---------------------------------------------------------
	before = _coin.balance
	_setup_hand(["9s", "6h"], ["9d", "8c"], 10)   # player 15
	_rig_deck(["Kd"])                              # 15 + 10 = 25 bust
	_check(_casino.can_act("hit"), "15 exposes hit before bust")
	_casino.act("hit")
	view = _casino.hand
	_check_consistent(view, "bust")
	settled_hand = view["hands"][0]
	_check(int(settled_hand.get("total", 0)) == 25, "bust total is 25")
	_check(bool(settled_hand.get("bust", false)), "bust flag set")
	_check(str(view.get("state", "")) == "done", "bust settles immediately")
	_check(str(settled_hand.get("outcome", "")) == "bust", "outcome is bust")
	_check(int(view.get("payout", 0)) == 0, "bust pays nothing")
	_check(_coin.balance == before - 10, "bust loses exactly the stake")

	# --- (3) stand --------------------------------------------------------
	before = _coin.balance
	_setup_hand(["Ts", "9h"], ["Td", "8c"], 10)   # player 19, dealer 18
	_check(_casino.can_act("stand"), "19 exposes stand")
	_check(_casino.can_act("hit"), "19 still allows hit (total < 21)")
	_casino.act("stand")
	view = _casino.hand
	_check_consistent(view, "stand")
	settled_hand = view["hands"][0]
	_check(str(view.get("state", "")) == "done", "stand settles the single hand")
	_check(str(settled_hand.get("outcome", "")) == "win", "19 vs 18 wins")
	_check(_coin.balance == before + 10, "stand win nets +10")

	# --- (4) dealer draws and busts --------------------------------------
	before = _coin.balance
	_setup_hand(["Ts", "8h"], ["Td", "6c"], 10)   # player 18, dealer 16
	_rig_deck(["Kd"])                              # dealer draws 10 -> 26 bust
	_casino.act("stand")
	view = _casino.hand
	_check_consistent(view, "dealer bust")
	_check(int(view["dealer"].get("total", 0)) == 26, "dealer draws to 26")
	_check(bool(view["dealer"].get("bust", false)), "dealer bust flag set")
	_check(int(view["dealer"].get("hidden", 1)) == 0, "dealer hole card revealed on settle")
	_check(str(view["hands"][0].get("outcome", "")) == "win", "player 18 beats dealer bust")
	_check(_coin.balance == before + 10, "dealer bust pays the player +10")

	# --- (5) double -------------------------------------------------------
	before = _coin.balance
	_setup_hand(["6s", "5h"], ["Td", "7c"], 10)   # player 11, dealer 17
	_check(_casino.can_act("double"), "11 exposes double")
	_rig_deck(["Td", "9h", "8s"])                  # player draws 10 -> 21, then dealer 17 already stands
	_casino.act("double")
	view = _casino.hand
	_check_consistent(view, "double")
	settled_hand = view["hands"][0]
	_check(bool(settled_hand.get("doubled", false)), "double marks the hand")
	_check(int(settled_hand.get("bet", 0)) == 20, "double doubles the bet to 20 (got %d)" % int(settled_hand.get("bet", 0)))
	_check(int(settled_hand.get("total", 0)) == 21, "double draws one card (total 21)")
	_check(int(view.get("stake", 0)) == 20, "displayed stake is 20")
	_check(str(view.get("state", "")) == "done", "double settles after one card")
	_check(int(view.get("payout", 0)) == 40, "double win pays 40 (got %d)" % int(view.get("payout", 0)))
	_check(_coin.balance == before + 20, "double win nets +20 (%d)" % (_coin.balance - before))

	# --- double rejection on insufficient funds --------------------------
	before = _coin.balance
	_setup_hand(["6s", "5h"], ["Td", "7c"], 10)
	_coin.balance = 5
	_casino._refresh_hand()
	_check(not _casino.can_act("double"), "double is not offered when coins < bet")
	_last_failed = ""
	_casino.act("double")
	_check(not _last_failed.is_empty(), "refused double reports hand_failed")
	_check(_coin.balance == 5, "refused double does not touch the wallet")
	_check(str(_casino.hand.get("state", "")) == "playing", "refused double keeps the hand playing")
	_coin.add(1000)

	# --- (6) split: pair 8/8, two hands, play both ------------------------
	before = _coin.balance
	_setup_hand(["8s", "8h"], ["Td", "7c"], 10)   # dealer 17
	_check(_casino.can_act("split"), "pair of 8s exposes split")
	_rig_deck(["3c", "5d"])                        # first draw 3c (8+3=11), second 5d (8+5=13)
	_casino.act("split")
	view = _casino.hand
	_check_consistent(view, "after split")
	_check((view["hands"] as Array).size() == 2, "split creates two hands")
	_check(_coin.balance == before - 20, "split deducts one extra stake (total 20)")
	_check(int(view.get("stake", 0)) == 20, "stake is 20 after split")
	_check(int(view.get("active", -1)) == 0, "split keeps the first hand active")
	_check(int(view["hands"][0].get("total", 0)) == 11, "first split hand total is 11")
	_check(int(view["hands"][1].get("total", 0)) == 13, "second split hand total is 13")
	_check(bool(view["hands"][0].get("split", false)) and bool(view["hands"][1].get("split", false)), "both split hands are marked split")
	_check(not _casino.can_act("split"), "no re-split once max_hands is reached")
	var split_opts: Array = _casino.options()
	_check(split_opts.has("hit") and split_opts.has("stand"), "first split hand exposes hit/stand (%s)" % str(split_opts))
	_check(_casino.can_act("double"), "11 after split can still double")
	# hit hand 0 to 21 -> auto advance to hand 1
	_rig_deck(["Td"])                              # hand0 11 + 10 = 21; then hand1 stands vs dealer 17
	_casino.act("hit")
	view = _casino.hand
	_check_consistent(view, "split hit to 21")
	_check(int(view["hands"][0].get("total", 0)) == 21, "first split hand hits 21")
	_check(int(view.get("active", -1)) == 1, "hitting 21 advances to the second split hand")
	_check(str(view.get("state", "")) == "playing", "hand stays playing while second hand is open")
	_check(_casino.can_act("stand"), "second split hand exposes stand")
	_casino.act("stand")
	view = _casino.hand
	_check_consistent(view, "split settled")
	_check(str(view.get("state", "")) == "done", "standing the last hand settles")
	_check(str(view["hands"][0].get("outcome", "")) == "win", "split hand 0 (21) wins")
	_check(str(view["hands"][1].get("outcome", "")) == "lose", "split hand 1 (13) loses")
	_check(int(view.get("payout", 0)) == 20, "split payout is 20 for one winning hand (got %d)" % int(view.get("payout", 0)))
	_check(_coin.balance == before, "split win/lose returns the original balance (%d)" % (_coin.balance - before))

	# --- (7) split aces: one card each, auto-settled ----------------------
	before = _coin.balance
	_setup_hand(["As", "Ah"], ["Td", "7c"], 10)   # dealer 17
	_check(_casino.can_act("split"), "pair of aces exposes split")
	_rig_deck(["Kc", "5d"])                        # first draw Kc (A+K=21), second 5d (A+5=16)
	_casino.act("split")
	view = _casino.hand
	_check_consistent(view, "split aces")
	_check((view["hands"] as Array).size() == 2, "split aces creates two hands")
	_check(int(view["hands"][0].get("total", 21)) == 21, "first ace hand is A+K=21")
	_check(int(view["hands"][1].get("total", 0)) == 16, "second ace hand is A+5=16")
	_check(str(view.get("state", "")) == "done", "split aces auto-settles (locked hands)")
	_check(str(view["hands"][0].get("outcome", "")) != "blackjack", "split ace 21 is not a natural blackjack")
	_check(_casino.options().is_empty(), "split aces offer no further actions")
	_check(int(view.get("payout", 0)) == 20, "split aces pays 20 for the winning 21 hand (got %d)" % int(view.get("payout", 0)))
	_check(_coin.balance == before, "split aces win/lose nets zero (got %d)" % (_coin.balance - before))

	# --- split rejection when not a pair ---------------------------------
	_setup_hand(["8s", "7h"], ["Td", "7c"], 10)
	before = _coin.balance
	_check(not _casino.can_act("split"), "8/7 does not expose split")
	_last_failed = ""
	_casino.act("split")
	_check(not _last_failed.is_empty(), "refused split reports hand_failed")
	_check(_coin.balance == before, "refused split does not touch the wallet")
	_check((_casino.hand["hands"] as Array).size() == 1, "refused split keeps one hand")

	# --- split rejected when stake cap would be exceeded -----------------
	_setup_hand(["8s", "8h"], ["Td", "7c"], 10)
	before = _coin.balance
	_casino.max_bet = 15
	_casino._refresh_hand()
	_check(not _casino.can_act("split"), "split is hidden when 3x stake would exceed max_bet")
	_last_failed = ""
	_casino.act("split")
	_check(not _last_failed.is_empty(), "split over the cap reports hand_failed")
	_check(_coin.balance == before, "cap-refused split leaves the wallet untouched")
	_casino.max_bet = 500

	# --- (8) dealer peek blackjack via seeded deal -------------------------
	var seed_bj:= _find_seed(true)
	_check(seed_bj >= 0, "found a deterministic seed for a dealer blackjack")
	if seed_bj >= 0:
		before = _coin.balance
		seed(seed_bj)
		_casino.hand = {}
		_casino.deal(10)
		view = _casino.hand
		_check(str(view.get("state", "")) == "done", "dealer peek blackjack settles at deal time")
		_check(int(view["dealer"].get("hidden", 1)) == 0, "dealer hole card revealed after peek blackjack")
		_check_consistent(view, "dealer peek blackjack")
		var player_natural: bool = bool(view["hands"][0].get("blackjack", false))
		_check(str(view["hands"][0].get("outcome", "")) == ("push" if player_natural else "lose"), "peek blackjack resolves the hand (outcome=%s)" % str(view["hands"][0].get("outcome", "")))
		_check(_coin.balance == before - 10 + (10 if player_natural else 0), "peek blackjack refunds only a player natural")

	# --- (9) natural blackjack with no dealer blackjack --------------------
	var seed_nat:= _find_seed(false)
	_check(seed_nat >= 0, "found a deterministic seed for a player natural")
	if seed_nat >= 0:
		before = _coin.balance
		seed(seed_nat)
		_casino.hand = {}
		_casino.deal(10)
		view = _casino.hand
		_check_consistent(view, "player natural")
		print("AUDIT_B_BJ natural state=%s options=%s natural=%s" % [str(view.get("state", "")), str(_casino.options()), str(view["hands"][0].get("blackjack", false))])
		if str(view.get("state", "")) == "playing":
			_check(_casino.options() == ["stand"], "player natural stays playing with only stand")
			_casino.act("stand")
		view = _casino.hand
		_check(str(view.get("state", "")) == "done", "natural settles via stand")
		_check(str(view["hands"][0].get("outcome", "")) == "blackjack", "natural outcome is blackjack")
		_check(int(view.get("payout", 0)) == 25, "natural pays 3:2 (10 -> 25, got %d)" % int(view.get("payout", 0)))
		_check(_coin.balance == before + 15, "natural nets +15 (%d)" % (_coin.balance - before))

	# --- (10) double rejection when cap exceeded --------------------------
	before = _coin.balance
	_casino.max_bet = 15
	_setup_hand(["6s", "5h"], ["Td", "7c"], 10)
	_casino._refresh_hand()
	_check(not _casino.can_act("double"), "double hidden when 2x stake exceeds max_bet")
	_casino.max_bet = 500

	print("AUDIT_B_BLACKJACK checks=%d failures=%d" % [_checks, _failures.size()])
	if not _failures.is_empty():
		for failure in _failures:
			print("AUDIT_B_BLACKJACK FAIL: " + failure)
		print("Blackjack audit probe: FAIL (%d failures/%d checks)" % [_failures.size(), _checks])
	else:
		print("Blackjack audit probe: PASS (%d checks)" % _checks)
	_teardown()
	quit(0 if _failures.is_empty() else 1)

func _teardown() -> void:
	for node in [_casino, _coin]:
		if node != null and is_instance_valid(node):
			root.remove_child(node)
			node.queue_free()
	_casino = null
	_coin = null

func _setup_hand(player_cards: Array, dealer_cards: Array, bet: int) -> void:
	_round += 1
	var h:= {
		"round": "probe-%d" % _round,
		"state": "playing",
		"active": 0,
		"stake": bet,
		"payout": 0,
		"balance": _coin.balance,
		"hands": [{"cards": player_cards.duplicate(), "bet": bet, "doubled": false, "split": false, "locked": false, "can": []}],
		"dealer": {"cards": dealer_cards.duplicate(), "hidden": 1},
	}
	if _coin != null:
		_coin.add(-bet)
	_casino.hand = h
	_casino._refresh_hand()

func _rig_deck(draw_order: Array) -> void:
	# _draw() pops from the back of _deck, so reverse the wanted draw order.
	var deck: Array = []
	for i in range(draw_order.size() - 1, -1, -1):
		deck.append(str(draw_order[i]))
	_casino._deck = deck

func _find_seed_normal() -> int:
	for s in range(1, 6000):
		seed(s)
		var deck: Array = []
		for d in DECKS:
			for r in RANKS:
				for su in SUITS:
					deck.append(str(r) + str(su))
		deck.shuffle()
		var p1:= str(deck.pop_back())
		var p2:= str(deck.pop_back())
		var d1:= str(deck.pop_back())
		var d2:= str(deck.pop_back())
		if _casino._total_of([d1, d2]) != 21 and _casino._total_of([p1, p2]) != 21:
			return s
	return -1

func _find_seed(dealer_blackjack: bool) -> int:
	for s in range(1, 6000):
		seed(s)
		var deck: Array = []
		for d in DECKS:
			for r in RANKS:
				for su in SUITS:
					deck.append(str(r) + str(su))
		deck.shuffle()
		var p1:= str(deck.pop_back())
		var p2:= str(deck.pop_back())
		var d1:= str(deck.pop_back())
		var d2:= str(deck.pop_back())
		var dealer_total: int = int(_casino._total_of([d1, d2]))
		var d_bj: bool = dealer_total == 21
		if dealer_blackjack:
			if d_bj:
				return s
		else:
			if not d_bj and _casino._total_of([p1, p2]) == 21:
				return s
	return -1

func _check_consistent(view: Dictionary, label: String) -> void:
	if view.is_empty():
		_check(false, "%s: hand view is not empty" % label)
		return
	var hands: Array = view.get("hands", [])
	if not (view.get("state", "") == "done"):
		var active:= int(view.get("active", -1))
		_check(active >= 0 and active < hands.size(), "%s: active index in range (%d/%d)" % [label, active, hands.size()])
	var stake:= 0
	var cards_ok:= true
	var totals_ok:= true
	var flags_ok:= true
	for raw in hands:
		var h: Dictionary = raw
		var cards: Array = h.get("cards", [])
		var total: int = int(_casino._total_of(cards))
		stake += int(h.get("bet", 0))
		if cards.is_empty() or cards.size() > 11:
			cards_ok = false
		if int(h.get("total", -1)) != total:
			totals_ok = false
		if bool(h.get("bust", false)) != (total > 21):
			flags_ok = false
		var natural: bool = cards.size() == 2 and total == 21 and not bool(h.get("split", false))
		if bool(h.get("blackjack", false)) != natural:
			flags_ok = false
	_check(cards_ok, "%s: every hand has plausible cards" % label)
	_check(totals_ok, "%s: hand totals match card totals" % label)
	_check(flags_ok, "%s: bust/blackjack flags match cards" % label)
	_check(int(view.get("stake", -1)) == stake, "%s: view stake equals sum of hand bets (%d vs %d)" % [label, int(view.get("stake", -1)), stake])
	var dealer: Dictionary = view.get("dealer", {})
	var d_cards: Array = dealer.get("cards", [])
	_check(d_cards.size() >= 2, "%s: dealer has at least two cards" % label)
	_check(int(dealer.get("total", -1)) == _casino._total_of(d_cards), "%s: dealer total matches cards" % label)
	if str(view.get("state", "")) == "done":
		_check(int(dealer.get("hidden", 1)) == 0, "%s: dealer hidden is 0 when done" % label)
		for raw in hands:
			_check(bool((raw as Dictionary).get("can", []).is_empty()), "%s: done hand offers no actions" % label)
			_check(not str((raw as Dictionary).get("outcome", "")).is_empty(), "%s: done hand has an outcome" % label)

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if condition:
		print("AUDIT_B_BJ ok   %s" % label)
	else:
		_failures.append(label)
		print("AUDIT_B_BJ FAIL %s" % label)
