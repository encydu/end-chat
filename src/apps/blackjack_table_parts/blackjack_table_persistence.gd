extends RefCounted

# Persistensi state BlackjackTable (dipindah dari blackjack_table.gd, logika sama).
# _valid_restorable & refund clamp dipindah apa adanya (PR #48).

static func cards_total(cards: Array) -> int:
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

static func load_saved_state(host) -> void:
	if host._state_loaded or host.casino == null:
		return
	host._state_loaded = true
	var path:= UserPaths.file(host.STATE_FILE)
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
	if saved_bet >= 0 and saved_bet <= host.casino.max_bet:
		host._bet = saved_bet
	var saved_chip:= int(state.get("chip", host._chip))
	if host.CHIPS.has(saved_chip):
		host._chip = saved_chip
	if not host.casino.hand.is_empty():
		save_state(host)
		return
	var saved_hand: Variant = state.get("hand", null)
	if saved_hand is Dictionary and valid_restorable(host, saved_hand):
		host.casino.hand = normalize_hand(saved_hand)
		host.casino._refresh_hand()
		host.casino.balance = host.coin.balance if host.coin != null else 0
		save_state(host)
		return
	# The hand cannot be restored: refund any stake that was taken from the wallet.
	# The table never lets the total stake of all hands exceed max_bet (deal caps
	# the bet, split and double require _stake_total() + bet <= max_bet), so the
	# refund is clamped to that same bound: a tampered/corrupt file cannot mint.
	var cap:= maxi(host.casino.max_bet, 0)
	var refund:= clampi(maxi(int(state.get("pending_stake", 0)), pending_from_raw(saved_hand)), 0, cap)
	if refund > 0 and host.coin != null:
		host.coin.add(refund)
	save_state(host)

static func save_state(host) -> void:
	if host.casino == null:
		return
	var hand_view: Dictionary = host.casino.hand
	var playing:= str(hand_view.get("state", "")) == "playing"
	var payload:= {
		"schema": 1,
		"bet": host._bet,
		"chip": host._chip,
		"hand": normalize_hand(hand_view) if playing else null,
		"pending_stake": pending_of(hand_view) if playing else 0,
	}
	var file:= FileAccess.open(UserPaths.file(host.STATE_FILE), FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(payload))
	file.close()

static func pending_of(hand_view: Dictionary) -> int:
	if str(hand_view.get("state", "")) != "playing":
		return 0
	var total:= 0
	for raw in hand_view.get("hands", []):
		if raw is Dictionary:
			total += maxi(int((raw as Dictionary).get("bet", 0)), 0)
	return total

static func pending_from_raw(raw: Variant) -> int:
	if not (raw is Dictionary):
		return 0
	return pending_of(raw as Dictionary)

static func valid_restorable(host, raw: Dictionary) -> bool:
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
	if hands.size() > maxi(host.casino.max_hands, 1):
		return false
	var total_bet:= 0
	for item in hands:
		if not (item is Dictionary):
			return false
		var cards: Variant = (item as Dictionary).get("cards", null)
		if not (cards is Array) or (cards as Array).is_empty():
			return false
		var bet:= int((item as Dictionary).get("bet", 0))
		if bet <= 0 or bet > host.casino.max_bet:
			return false
		total_bet += bet
	if total_bet > host.casino.max_bet:
		return false
	var active:= int(raw.get("active", -1))
	if active < 0 or active >= hands.size():
		return false
	# A real save only points at a hand that can still act; a closed active
	# hand would restore a playing table with no available action.
	var active_hand: Dictionary = hands[active]
	if bool(active_hand.get("locked", false)) or cards_total(active_hand.get("cards", []) as Array) > 21:
		return false
	var dealer: Variant = raw.get("dealer", null)
	if not (dealer is Dictionary):
		return false
	var dealer_cards: Variant = (dealer as Dictionary).get("cards", null)
	if not (dealer_cards is Array) or (dealer_cards as Array).size() < 2:
		return false
	return true

static func normalize_hand(raw: Dictionary) -> Dictionary:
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
