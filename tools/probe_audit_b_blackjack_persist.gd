extends SceneTree
## Audit B probe: BlackjackTable persistence / refund flow (headless, isolated user data).
##
## Run with Godot 4.7.2 and a temporary APPDATA / user data directory:
##   godot --headless --path <worktree> --script tools/probe_audit_b_blackjack_persist.gd
##
## Covers:
##   (a) mid-hand save written by the real table after a deal (stake deducted, hand playing);
##   (b) restart restores the playing hand without refunding or double-charging;
##   (c) an invalid saved hand refunds pending_stake exactly once;
##   (d) a tampered pending_stake cannot mint more than the table cap;
##   (e) a finished hand persists no pending stake and never refunds.

const CoinScript = preload("res://src/services/nova_coin.gd")
const CasinoScript = preload("res://src/services/nova_blackjack.gd")
const TableScript = preload("res://src/apps/blackjack_table.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")

const STATE_FILE:= "blackjack_state-script.json"

var _checks:= 0
var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	UiPreferences.set_language_id("en")
	print("AUDIT_B_BJP user_dir=%s" % ProjectSettings.globalize_path("user://"))
	for name in ["novacoin-script.json", "achievements-v1-script.json", STATE_FILE]:
		var path:= "user://%s" % name
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

	var coin = CoinScript.new()
	coin.name = "ProbeCoin"
	root.add_child(coin)
	coin.add(1000)

	# --- (a) real table deal writes a mid-hand save ------------------------
	var casino = CasinoScript.new()
	casino.name = "ProbeCasino1"
	casino.coin = coin
	root.add_child(casino)
	casino.load_state()
	var table = TableScript.new()
	root.add_child(table)
	table.setup(casino, coin)
	await process_frame
	table._bet = 100
	var before: int = coin.balance
	table._on_deal()
	await process_frame
	_check(casino.is_playing(), "table Deal starts a playing hand")
	_check(coin.balance == before - 100, "table Deal deducts the 100 stake (balance %d)" % coin.balance)
	var saved: Dictionary = _read_save()
	_check(str(saved.get("hand", {}).get("state", "")) == "playing", "mid-hand save stores the playing hand")
	_check(int(saved.get("pending_stake", 0)) == 100, "mid-hand save records pending_stake 100 (got %s)" % str(saved.get("pending_stake", -1)))
	var saved_cards: int = ((saved.get("hand", {}).get("hands", [{}])[0] as Dictionary).get("cards", []) as Array).size() if not (saved.get("hand", {}).get("hands", []) as Array).is_empty() else -1
	_check(saved_cards == 2, "saved hand keeps its two player cards (got %d)" % saved_cards)

	# --- (b) restart restores the playing hand, no non-refund --------------
	table.queue_free()
	await process_frame
	casino.queue_free()
	await process_frame
	var mid_balance: int = coin.balance
	var casino2 = CasinoScript.new()
	casino2.name = "ProbeCasino2"
	casino2.coin = coin
	root.add_child(casino2)
	casino2.load_state()
	var table2 = TableScript.new()
	root.add_child(table2)
	table2.setup(casino2, coin)
	await process_frame
	_check(casino2.is_playing(), "restart restores the playing hand")
	_check(str(casino2.hand.get("state", "")) == "playing", "restored hand state is playing")
	_check((casino2.hand.get("hands", []) as Array).size() == 1 and ((casino2.hand["hands"][0] as Dictionary).get("cards", []) as Array).size() == 2, "restored hand keeps one hand with two cards")
	_check(coin.balance == mid_balance, "restore neither refunds nor re-charges the stake (balance %d, expected %d)" % [coin.balance, mid_balance])
	_check(table2._bet == 100, "restored bet is 100 (got %d)" % table2._bet)
	_check(casino2.options().has("stand"), "restored playing hand exposes its actions (%s)" % str(casino2.options()))
	# finish the restored hand: playing then stand must settle without errors
	var coins_before_settle: int = coin.balance
	casino2.act("stand")
	await process_frame
	_check(not casino2.is_playing(), "restored hand can be finished with stand")
	_check(str(casino2.hand.get("state", "")) == "done", "restored hand reaches state done")
	var after_settle: int = coin.balance
	_check(after_settle >= coins_before_settle, "settling never reduces the balance further (payout %d)" % int(casino2.hand.get("payout", 0)))
	var saved_done: Dictionary = _read_save()
	_check(saved_done.get("hand", null) == null, "finished hand saves no restorable hand")
	_check(int(saved_done.get("pending_stake", 0)) == 0, "finished hand saves pending_stake 0")
	table2.queue_free()
	await process_frame
	casino2.queue_free()
	await process_frame

	# --- (c) invalid saved hand refunds pending_stake exactly once ---------
	var base_balance: int = coin.balance
	_write_save({"schema": 1, "bet": 100, "chip": 10,
		"hand": {"state": "playing", "active": 0, "round": "bad", "stake": 100,
			"hands": [], "dealer": {"cards": ["Ts", "9d"], "hidden": 1}},
		"pending_stake": 100})
	var casino3 = CasinoScript.new()
	casino3.name = "ProbeCasino3"
	casino3.coin = coin
	root.add_child(casino3)
	casino3.load_state()
	var table3 = TableScript.new()
	root.add_child(table3)
	table3.setup(casino3, coin)
	await process_frame
	_check(not casino3.is_playing(), "invalid saved hand is not restored")
	_check(coin.balance == base_balance + 100, "invalid saved hand refunds pending_stake 100 (balance %d, base %d)" % [coin.balance, base_balance])
	var after_refund: int = coin.balance
	table3.queue_free()
	await process_frame
	casino3.queue_free()
	await process_frame
	var casino4 = CasinoScript.new()
	casino4.name = "ProbeCasino4"
	casino4.coin = coin
	root.add_child(casino4)
	casino4.load_state()
	var table4 = TableScript.new()
	root.add_child(table4)
	table4.setup(casino4, coin)
	await process_frame
	_check(coin.balance == after_refund, "refund is not repeated on the next launch (balance %d, expected %d)" % [coin.balance, after_refund])
	table4.queue_free()
	await process_frame
	casino4.queue_free()
	await process_frame

	# --- (d) tampered pending_stake is capped ------------------------------
	# The table never lets the total stake exceed max_bet, so the refund cap is
	# max_bet (500), not max_bet * max_hands.
	var cap_expected: int = 500
	var before_cap: int = coin.balance
	_write_save({"schema": 1, "bet": 100, "chip": 10, "hand": {"state": "playing", "hands": []}, "pending_stake": 999999})
	var casino5 = CasinoScript.new()
	casino5.name = "ProbeCasino5"
	casino5.coin = coin
	root.add_child(casino5)
	casino5.load_state()
	var table5 = TableScript.new()
	root.add_child(table5)
	table5.setup(casino5, coin)
	await process_frame
	_check(coin.balance == before_cap + cap_expected, "tampered pending_stake refund is capped at %d (delta %d)" % [cap_expected, coin.balance - before_cap])
	table5.queue_free()
	await process_frame
	casino5.queue_free()
	await process_frame

	# --- (e) the finished-hand payload the table writes never refunds ------
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s" % STATE_FILE))
	var before_done: int = coin.balance
	_write_save({"schema": 1, "bet": 100, "chip": 10, "hand": null, "pending_stake": 0})
	var casino6 = CasinoScript.new()
	casino6.name = "ProbeCasino6"
	casino6.coin = coin
	root.add_child(casino6)
	casino6.load_state()
	var table6 = TableScript.new()
	root.add_child(table6)
	table6.setup(casino6, coin)
	await process_frame
	_check(not casino6.is_playing(), "finished save restores no hand")
	_check(coin.balance == before_done, "finished save never refunds (delta %d)" % (coin.balance - before_done))
	table6.queue_free()
	await process_frame
	casino6.queue_free()
	await process_frame

	print("AUDIT_B_BJP checks=%d failures=%d" % [_checks, _failures.size()])
	if not _failures.is_empty():
		for failure in _failures:
			print("AUDIT_B_BJP FAIL: " + failure)
		print("Blackjack persistence audit probe: FAIL (%d failures/%d checks)" % [_failures.size(), _checks])
	else:
		print("Blackjack persistence audit probe: PASS (%d checks)" % _checks)
	quit(0 if _failures.is_empty() else 1)

func _read_save() -> Dictionary:
	var path:= "user://%s" % STATE_FILE
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}

func _write_save(payload: Dictionary) -> void:
	var file:= FileAccess.open("user://%s" % STATE_FILE, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(payload))
	file.close()

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if condition:
		print("AUDIT_B_BJP ok   %s" % label)
	else:
		_failures.append(label)
		print("AUDIT_B_BJP FAIL %s" % label)
