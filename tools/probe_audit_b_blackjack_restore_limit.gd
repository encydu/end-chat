extends SceneTree
## Audit B probe: BlackjackTable restore-path stake validation (headless, isolated user data).
##
## Run with Godot 4.7.2 and a temporary APPDATA / user data directory:
##   godot --headless --path <worktree> --script tools/probe_audit_b_blackjack_restore_limit.gd
##
## The table enforces `_stake_total() + bet <= max_bet`, `hands.size() <= max_hands`
## and an open active hand while playing (deal / split / double). The restore path
## must enforce the same invariants, otherwise a tampered/corrupt save can restore
## a stake the player never paid (and mint it back on settle) or restore a hand
## whose active seat can never act again.
##
## Covers:
##   (a) a tampered hand with bet 1,000,000 is refused; refund stays <= max_bet;
##   (b) two tampered hands whose total stake (800) exceeds max_bet (500) are refused;
##   (c) a tampered save whose active hand is already closed is refused (no soft-lock);
##   (d) a legitimate in-limit playing hand still restores and settles normally.

const CoinScript = preload("res://src/services/nova_coin.gd")
const CasinoScript = preload("res://src/services/nova_blackjack.gd")
const TableScript = preload("res://src/apps/blackjack_table.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")

const STATE_FILE:= "blackjack_state-script.json"
const START_BALANCE:= 1000

var _checks:= 0
var _failures: Array[String] = []
var _coin

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	UiPreferences.set_language_id("en")
	print("AUDIT_B_BJRL user_dir=%s" % ProjectSettings.globalize_path("user://"))
	for name in ["novacoin-script.json", "achievements-v1-script.json", STATE_FILE]:
		var path:= "user://%s" % name
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

	_coin = CoinScript.new()
	_coin.name = "ProbeCoin"
	root.add_child(_coin)
	_coin.add(START_BALANCE)

	# --- (a) tampered bet far above max_bet --------------------------------
	_write_save({"schema": 1, "bet": 100, "chip": 10, "pending_stake": 999999,
		"hand": {"state": "playing", "active": 0, "round": "tamper", "stake": 999999,
			"payout": 0, "balance": 0,
			"hands": [{"cards": ["Ts", "9d"], "bet": 1000000, "doubled": false, "split": false,
				"locked": false, "total": 19, "can": ["hit", "stand"]}],
			"dealer": {"cards": ["Ts", "7d"], "hidden": 1}}})
	var before: int = _coin.balance
	var loaded: Array = await _load_table()
	var casino = loaded[0]
	var table = loaded[1]
	_check(not casino.is_playing(), "tampered bet 1000000 hand is refused (playing=%s)" % str(casino.is_playing()))
	if casino.is_playing():
		_settle(casino)
		print("AUDIT_B_BJRL evidence tampered single hand: stake=%d balance delta=%d" % [int(casino.hand.get("stake", 0)), _coin.balance - before])
	await _free_table(loaded)
	_check(_coin.balance - before <= 500, "tampered single hand cannot mint beyond max_bet=500 (delta %d)" % (_coin.balance - before))

	# --- (b) tampered split: each bet <= max_bet but total stake 800 ------
	_write_save({"schema": 1, "bet": 400, "chip": 10, "pending_stake": 800,
		"hand": {"state": "playing", "active": 0, "round": "tamper2", "stake": 800,
			"payout": 0, "balance": 0,
			"hands": [
				{"cards": ["9d", "8s"], "bet": 400, "doubled": false, "split": true, "locked": false, "total": 17, "can": ["hit", "stand"]},
				{"cards": ["9h", "8d"], "bet": 400, "doubled": false, "split": true, "locked": false, "total": 17, "can": ["hit", "stand"]}],
			"dealer": {"cards": ["Ts", "7d"], "hidden": 1}}})
	before = _coin.balance
	loaded = await _load_table()
	casino = loaded[0]
	table = loaded[1]
	_check(not casino.is_playing(), "hand whose total stake (800) exceeds max_bet is refused (playing=%s)" % str(casino.is_playing()))
	if casino.is_playing():
		_settle(casino)
		print("AUDIT_B_BJRL evidence tampered two hands: stake=%d balance delta=%d" % [int(casino.hand.get("stake", 0)), _coin.balance - before])
	await _free_table(loaded)
	_check(_coin.balance - before <= 500, "tampered split hand cannot mint beyond max_bet=500 (delta %d)" % (_coin.balance - before))

	# --- (c) tampered active hand already closed (bust) --------------------
	_write_save({"schema": 1, "bet": 100, "chip": 10, "pending_stake": 200,
		"hand": {"state": "playing", "active": 1, "round": "tamper3", "stake": 200,
			"payout": 0, "balance": 0,
			"hands": [
				{"cards": ["Ts", "9d"], "bet": 100, "doubled": false, "split": true, "locked": false, "total": 19, "can": ["hit", "stand"]},
				{"cards": ["Td", "9d", "5s"], "bet": 100, "doubled": false, "split": true, "locked": false, "total": 24, "can": ["hit", "stand"]}],
			"dealer": {"cards": ["Ts", "7d"], "hidden": 1}}})
	before = _coin.balance
	loaded = await _load_table()
	casino = loaded[0]
	table = loaded[1]
	_check(not casino.is_playing() or not casino.options().is_empty(),
		"restored playing hand always has an available action (playing=%s options=%s)" % [str(casino.is_playing()), str(casino.options())])
	if casino.is_playing():
		_settle(casino)
	await _free_table(loaded)
	_check(_coin.balance - before <= 500, "tampered closed-active save cannot mint beyond max_bet=500 (delta %d)" % (_coin.balance - before))

	# --- (d) legitimate in-limit hand still restores and settles -----------
	_write_save({"schema": 1, "bet": 100, "chip": 10, "pending_stake": 100,
		"hand": {"state": "playing", "active": 0, "round": "legit", "stake": 100,
			"payout": 0, "balance": 0,
			"hands": [{"cards": ["Ts", "9d"], "bet": 100, "doubled": false, "split": false,
				"locked": false, "total": 19, "can": ["hit", "stand"]}],
			"dealer": {"cards": ["Ts", "7d"], "hidden": 1}}})
	before = _coin.balance
	loaded = await _load_table()
	casino = loaded[0]
	table = loaded[1]
	_check(casino.is_playing(), "legitimate in-limit hand still restores")
	_check(int(casino.hand.get("stake", 0)) == 100, "restored legitimate hand keeps stake 100 (got %s)" % str(casino.hand.get("stake", "-")))
	_check(casino.options().has("stand"), "restored legitimate hand exposes stand (%s)" % str(casino.options()))
	_check(_coin.balance == before, "restoring a legitimate hand neither refunds nor re-charges (delta %d)" % (_coin.balance - before))
	if casino.is_playing():
		_settle(casino)
	await _free_table(loaded)

	print("AUDIT_B_BJRL checks=%d failures=%d" % [_checks, _failures.size()])
	if not _failures.is_empty():
		for failure in _failures:
			print("AUDIT_B_BJRL FAIL: " + failure)
		print("Blackjack restore-limit audit probe: FAIL (%d failures/%d checks)" % [_failures.size(), _checks])
	else:
		print("Blackjack restore-limit audit probe: PASS (%d checks)" % _checks)
	quit(0 if _failures.is_empty() else 1)

func _load_table() -> Array:
	var casino = CasinoScript.new()
	casino.name = "ProbeCasino"
	casino.coin = _coin
	root.add_child(casino)
	casino.load_state()
	var table = TableScript.new()
	root.add_child(table)
	table.setup(casino, _coin)
	await process_frame
	await process_frame
	return [casino, table]

func _free_table(loaded: Array) -> void:
	for node in loaded:
		if node != null and is_instance_valid(node):
			root.remove_child(node)
			node.queue_free()
	await process_frame
	await process_frame

func _settle(casino) -> void:
	var guard:= 0
	while casino.is_playing() and guard < 8:
		guard += 1
		casino.act("stand")

func _write_save(payload: Dictionary) -> void:
	var file:= FileAccess.open("user://%s" % STATE_FILE, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(payload))
	file.close()

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if condition:
		print("AUDIT_B_BJRL ok   %s" % label)
	else:
		_failures.append(label)
		print("AUDIT_B_BJRL FAIL %s" % label)
