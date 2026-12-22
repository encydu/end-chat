extends Node
class_name NovaCasino

# Roulette lokal: tidak ada server. Saldo memakai NovaCoin lokal.

const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const NovaCoinScript = preload("res://src/services/nova_coin.gd")
const AchievementsScript = preload("res://src/services/achievements.gd")

signal state_changed
signal spin_finished(ok: bool, message: String, number: int, payout: int)

var coin: NovaCoin

var min_bet: = 10
var max_stake: = 500
var max_bets: = 12
var pockets: = 37
var red: Array = [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]
var bet_kinds: Array = [
	{"type": "straight", "pays": 35},
	{"type": "dozen", "pays": 2},
	{"type": "column", "pays": 2},
	{"type": "low", "pays": 1},
	{"type": "high", "pays": 1},
	{"type": "even", "pays": 1},
	{"type": "odd", "pays": 1},
	{"type": "red", "pays": 1},
	{"type": "black", "pays": 1},
]
var history: Array = []
var balance: = 0
var linked: = true
var reachable: = true
var loading: = false
var spinning: = false

func is_red(number: int) -> bool:
	return red.has(number)

func pays_of(kind: String) -> int:
	for entry in bet_kinds:
		if str((entry as Dictionary).get("type", "")) == kind:
			return int((entry as Dictionary).get("pays", 0))
	return 0

func has_bet_kind(kind: String) -> bool:
	for entry in bet_kinds:
		if str((entry as Dictionary).get("type", "")) == kind:
			return true
	return false

func load_state() -> void :
	balance = coin.balance if coin != null else 0
	linked = true
	reachable = true
	state_changed.emit()

func total_of(bets: Array) -> int:
	var stake: = 0
	for bet in bets:
		stake += int((bet as Dictionary).get("amount", 0))
	return stake

func can_spin(bets: Array) -> bool:
	if bets.is_empty() or bets.size() > max_bets:
		return false
	var stake: = total_of(bets)
	if stake > max_stake:
		return false
	for bet in bets:
		if int((bet as Dictionary).get("amount", 0)) < min_bet:
			return false
	return true

func spin(bets: Array) -> void :
	if spinning:
		return
	if not can_spin(bets):
		spin_finished.emit(false, TextCatalogScript.ui_text("casino.err_bets", "Those bets aren't possible."), -1, 0)
		return
	var stake: = total_of(bets)
	if coin == null or coin.balance < stake:
		spin_finished.emit(false, TextCatalogScript.ui_text("casino.err_short", "You don't have enough NovaCoins for these bets."), -1, 0)
		return
	spinning = true
	coin.add(-stake)
	var number: = randi() % pockets
	var payout: = _payout_of(bets, number)
	if payout > 0:
		coin.add(payout)
	balance = coin.balance
	spinning = false
	history.push_front({"number": number})
	while history.size() > 12:
		history.pop_back()
	_count_spin(bets, number, stake, payout, balance)
	state_changed.emit()
	var message: = ""
	if payout > stake:
		message = TextCatalogScript.ui_text("casino.won", "You win! %d comes up, and you take %d NovaCoins.") % [number, payout]
	elif payout > 0:
		message = TextCatalogScript.ui_text("casino.partial", "%d comes up. You get %d NovaCoins back out of %d staked.") % [number, payout, stake]
	else:
		message = TextCatalogScript.ui_text("casino.lost", "%d comes up. Nothing for you this time.") % number
	spin_finished.emit(true, message, number, payout)

func _payout_of(bets: Array, number: int) -> int:
	var total: = 0
	for raw in bets:
		if not (raw is Dictionary):
			continue
		var bet: Dictionary = raw
		var kind: = str(bet.get("type", ""))
		var value: = int(bet.get("value", -1))
		var amount: = int(bet.get("amount", 0))
		var won: = false
		match kind:
			"straight":
				won = value == number
			"dozen":
				won = number > 0 and int((number - 1) / 12) + 1 == value
			"column":
				won = number > 0 and ((number - 1) % 3) + 1 == value
			"low":
				won = number >= 1 and number <= 18
			"high":
				won = number >= 19 and number <= 36
			"even":
				won = number > 0 and number % 2 == 0
			"odd":
				won = number % 2 == 1
			"red":
				won = is_red(number)
			"black":
				won = number > 0 and not is_red(number)
		if won:
			total += amount + amount * pays_of(kind)
	return total

func _count_spin(bets: Array, number: int, stake: int, payout: int, settled: int) -> void :
	AchievementsScript.bump("roulette_spins")
	if number == 0: AchievementsScript.bump("roulette_zero_seen")
	for bet in bets:
		if bet is Dictionary and str((bet as Dictionary).get("type", "")) == "straight"\
		and int((bet as Dictionary).get("value", -1)) == number:
			AchievementsScript.bump("roulette_straight_wins")
			break
	AchievementsScript.record_max("casino_biggest_payout", payout)
	if payout < stake:
		AchievementsScript.bump("casino_lost_total", stake - payout)
		if settled < min_bet: AchievementsScript.bump("casino_broke")

func settle() -> void :
	balance = coin.balance if coin != null else 0
	state_changed.emit()

func claim_pending() -> void :
	pass

func has_pending() -> bool:
	return false
