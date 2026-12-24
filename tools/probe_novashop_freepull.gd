extends SceneTree
## NovaShop free-pull probe (headless, isolated user data).
##
## Run with Godot 4.7.2 and a temporary APPDATA / user data directory:
##   godot --headless --path <worktree> --script tools/probe_novashop_freepull.gd
##
## Checks:
##   (a) first free pull: no coin deduction, one card granted, shop_free_pulls bumped,
##       shop_free achievement unlocked;
##   (b) a second free pull on the same story day is rejected without side effects;
##   (c) moving to the next story day restores the free pull (and persists across reload);
##   (d) a paid pull still deducts coins and never bumps shop_free_pulls / shop_free;
##   (e) free_available / free_seconds_left agree with the story day and clock.

const StoryRepositoryScript = preload("res://src/domain/story_repository.gd")
const StoryEngineScript = preload("res://src/domain/story_engine.gd")
const CoinScript = preload("res://src/services/nova_coin.gd")
const ShopScript = preload("res://src/services/nova_shop.gd")
const AchievementsScript = preload("res://src/services/achievements.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")

const STORY_ID:= "lucia_pilihan_sendiri"
const START_BALANCE:= 1000
const PULL_PRICE:= 100
const DAY_SECONDS:= 86400

var _checks:= 0
var _failures: Array[String] = []
var _engine: StoryEngine
var _coin
var _shop
var _last_ok:= false
var _last_message:= ""
var _last_cards: Array = []
var _events:= 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	UiPreferences.set_language_id("en")
	print("FREEPULL user_dir=%s" % ProjectSettings.globalize_path("user://"))
	for name in ["novashop-script.json", "novacoin-script.json", "achievements-v1-script.json"]:
		var path:= "user://%s" % name
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	AchievementsScript.reset_for_tests()

	var repository:= StoryRepositoryScript.new()
	_check(repository.load_story(STORY_ID), "story fixture '%s' loads" % STORY_ID)
	_engine = StoryEngineScript.new(repository)
	Engine.set_meta("ec_story_engine", _engine)
	_check(_engine.day == 1, "fresh story engine starts on day 1")
	_check(not str(_engine.clock).is_empty(), "story clock is available (%s)" % str(_engine.clock))

	_coin = CoinScript.new()
	_coin.name = "ProbeCoin"
	root.add_child(_coin)
	_coin.add(START_BALANCE)
	_check(_coin.balance == START_BALANCE, "probe wallet seeded with %d NovaCoins" % START_BALANCE)

	_shop = ShopScript.new()
	_shop.name = "ProbeShop"
	_shop.coin = _coin
	root.add_child(_shop)
	_shop.pull_finished.connect(_on_pull_finished)
	_check(_shop.items.size() > 0, "catalog loaded (%d items)" % _shop.items.size())
	_check(not _shop.offer_of("all").is_empty(), "mixed offer exists")
	print("FREEPULL rarity: %s" % _rarity_summary())

	# --- (e) initial free state on day 1 -----------------------------------
	_check(bool(_shop.free_available), "day 1: free_available is true on a fresh shop")
	_check(_shop.has_method("free_seconds_left"), "service exposes free_seconds_left()")
	_check(int(_call_seconds_left()) == 0, "day 1: free_seconds_left is 0 while the free pull is available")

	# --- (d) a normal paid pull first, on a fresh achievements state -------
	var balance_before: int = _coin.balance
	var copies_before:= _total_copies()
	_pull("all", false, 1)
	_check(_last_ok, "paid pull on day 1 succeeds")
	_check(_coin.balance == balance_before - PULL_PRICE, "paid pull deducts %d NovaCoins (%d -> %d)" % [PULL_PRICE, balance_before, _coin.balance])
	_check(_total_copies() == copies_before + 1, "paid pull grants exactly one card copy")
	_check(AchievementsScript.counter("shop_free_pulls") == 0.0, "paid pull does not bump shop_free_pulls")
	_check(AchievementsScript.counter("shop_pulls") >= 1.0, "paid pull bumps shop_pulls")
	AchievementsScript.evaluate(_engine)
	AchievementsScript.flush()
	_check(not AchievementsScript.is_unlocked("shop_free"), "paid pull does not unlock shop_free")
	_check(bool(_shop.free_available), "paid pull does not consume the day's free pull")

	# --- (a) first free pull on day 1 --------------------------------------
	balance_before = _coin.balance
	copies_before = _total_copies()
	var free_before:= AchievementsScript.counter("shop_free_pulls")
	_pull("all", true, 1)
	_check(_last_ok, "first free pull on day 1 succeeds")
	_check(_coin.balance == balance_before, "free pull keeps the balance unchanged (%d)" % _coin.balance)
	_check(_total_copies() == copies_before + 1, "free pull grants exactly one card copy")
	var free_card_id:= str(_last_cards[0].get("id", "")) if not _last_cards.is_empty() else ""
	_check(_last_cards.size() == 1 and not free_card_id.is_empty(), "free pull returns one card (%s)" % free_card_id)
	_check(AchievementsScript.counter("shop_free_pulls") == free_before + 1.0, "free pull bumps shop_free_pulls")
	_check(not bool(_shop.free_available), "free pull marks today's free pull as used")
	AchievementsScript.evaluate(_engine)
	AchievementsScript.flush()
	_check(AchievementsScript.is_unlocked("shop_free"), "free pull unlocks the shop_free achievement")

	# --- (e) countdown after the free pull is used -------------------------
	_engine.clock = "05:21"
	_check(int(_call_seconds_left()) == DAY_SECONDS - (5 * 60 + 21) * 60, "free_seconds_left at 05:21 is %d (got %d)" % [DAY_SECONDS - (5 * 60 + 21) * 60, int(_call_seconds_left())])
	_engine.clock = "23:30"
	_check(int(_call_seconds_left()) == 1800, "free_seconds_left at 23:30 is 1800 (got %d)" % int(_call_seconds_left()))
	_engine.clock = "12:00"
	_check(int(_call_seconds_left()) == 43200, "free_seconds_left at 12:00 is 43200 (got %d)" % int(_call_seconds_left()))
	_engine.clock = "00:00"
	_check(int(_call_seconds_left()) == DAY_SECONDS, "free_seconds_left at 00:00 is 86400 (got %d)" % int(_call_seconds_left()))
	_engine.clock = "18:40"

	# --- (b) second free pull on the same story day is rejected ------------
	balance_before = _coin.balance
	copies_before = _total_copies()
	free_before = AchievementsScript.counter("shop_free_pulls")
	var pulls_before:= AchievementsScript.counter("shop_pulls")
	_pull("all", true, 1)
	_check(not _last_ok, "second free pull on day 1 is rejected")
	_check(not _last_message.is_empty(), "rejected free pull reports a message (%s)" % _last_message)
	_check(_coin.balance == balance_before, "rejected free pull leaves coins untouched")
	_check(_total_copies() == copies_before, "rejected free pull grants no card")
	_check(AchievementsScript.counter("shop_free_pulls") == free_before, "rejected free pull does not bump shop_free_pulls")
	_check(AchievementsScript.counter("shop_pulls") == pulls_before, "rejected free pull does not bump shop_pulls")
	_check(not bool(_shop.free_available), "free pull stays unavailable after the rejected attempt")

	_pull("all", true, 5)
	_check(not _last_ok, "free pull with count 5 is rejected")
	_check(_coin.balance == balance_before, "rejected free multi-pull leaves coins untouched")

	# --- (c) next story day restores the free pull -------------------------
	_engine.day = 2
	_engine.clock = "18:40"
	_check(bool(_shop.free_available), "day 2: free_available is true again after day change")
	_check(int(_call_seconds_left()) == 0, "day 2: free_seconds_left is 0 while free is available")
	balance_before = _coin.balance
	copies_before = _total_copies()
	free_before = AchievementsScript.counter("shop_free_pulls")
	_pull("all", true, 1)
	_check(_last_ok, "day 2 free pull succeeds")
	_check(_coin.balance == balance_before, "day 2 free pull keeps the balance unchanged (%d)" % _coin.balance)
	_check(_total_copies() == copies_before + 1, "day 2 free pull grants exactly one card copy")
	_check(AchievementsScript.counter("shop_free_pulls") == free_before + 1.0, "day 2 free pull bumps shop_free_pulls")
	_check(not bool(_shop.free_available), "day 2 free pull marks day 2 as used")
	_check(int(_call_seconds_left()) == DAY_SECONDS - (18 * 60 + 40) * 60, "day 2 countdown at 18:40 is %d (got %d)" % [DAY_SECONDS - (18 * 60 + 40) * 60, int(_call_seconds_left())])

	# --- persistence in the existing shop save (novashop*.json) -----------
	var state_path:= ProjectSettings.globalize_path(ShopScript._state_path())
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(state_path)) if FileAccess.file_exists(state_path) else null
	_check(typeof(saved) == TYPE_DICTIONARY, "shop state file written: %s" % state_path)
	if typeof(saved) == TYPE_DICTIONARY:
		_check(int((saved as Dictionary).get("free_day", 0)) == 2, "shop state stores free_day=2 (got %s)" % str((saved as Dictionary).get("free_day", "<missing>")))
		_check((saved as Dictionary).has("owned") and (saved as Dictionary).has("dupes"), "existing owned/dupes fields remain in shop state")

	var reloaded:= ShopScript.new()
	reloaded.name = "ProbeShopReloaded"
	reloaded.coin = _coin
	root.add_child(reloaded)
	_check(not bool(reloaded.free_available), "reloaded shop on day 2 still has today's free used")
	_engine.day = 3
	_check(bool(reloaded.free_available), "reloaded shop unlocks the free pull on day 3")
	_engine.day = 2
	_check(not bool(reloaded.free_available), "reloaded shop follows the story day again when back to day 2")
	reloaded.queue_free()

	# --- (d) paid pull with free available does not consume or grant it ----
	_engine.day = 3
	_engine.clock = "18:40"
	_check(bool(_shop.free_available), "day 3: free pull is available before the paid pull")
	balance_before = _coin.balance
	copies_before = _total_copies()
	free_before = AchievementsScript.counter("shop_free_pulls")
	pulls_before = AchievementsScript.counter("shop_pulls")
	_pull("all", false, 1)
	_check(_last_ok, "paid pull on day 3 succeeds")
	_check(_coin.balance == balance_before - PULL_PRICE, "paid pull still deducts %d NovaCoins (%d -> %d)" % [PULL_PRICE, balance_before, _coin.balance])
	_check(_total_copies() == copies_before + 1, "paid pull grants one card copy")
	_check(AchievementsScript.counter("shop_free_pulls") == free_before, "paid pull leaves shop_free_pulls unchanged")
	_check(AchievementsScript.counter("shop_pulls") == pulls_before + 1.0, "paid pull bumps shop_pulls only")
	_check(bool(_shop.free_available), "paid pull does not consume day 3's free pull")

	print("FREEPULL checks=%d failures=%d" % [_checks, _failures.size()])
	if not _failures.is_empty():
		for failure in _failures:
			print("FREEPULL FAIL: " + failure)
		print("NovaShop free pull: FAIL (%d failures/%d checks)" % [_failures.size(), _checks])
	else:
		print("NovaShop free pull: PASS (%d checks)" % _checks)
	await _teardown()
	quit(0 if _failures.is_empty() else 1)

func _teardown() -> void:
	for node in [_shop, _coin]:
		if node != null and is_instance_valid(node):
			root.remove_child(node)
			node.queue_free()
	_shop = null
	_coin = null
	if Engine.has_meta("ec_story_engine"):
		Engine.remove_meta("ec_story_engine")
	_engine = null
	await process_frame
	await process_frame

func _on_pull_finished(ok: bool, message: String, cards: Array) -> void:
	_events += 1
	_last_ok = ok
	_last_message = message
	_last_cards = cards

func _pull(offer_id: String, use_free: bool, count: int) -> void:
	_last_ok = false
	_last_message = ""
	_last_cards = []
	_shop.pull(offer_id, use_free, count)

func _call_seconds_left() -> int:
	if _shop == null or not _shop.has_method("free_seconds_left"):
		return -1
	return int(_shop.call("free_seconds_left"))

func _owned_count() -> int:
	var count:= 0
	for entry in _shop.items:
		if bool((entry as Dictionary).get("owned", false)):
			count += 1
	return count

func _total_copies() -> int:
	return _owned_count() + int(_shop.duplicates_total())

func _rarity_summary() -> String:
	var counts: Dictionary = {}
	for entry in _shop.items:
		var key:= str((entry as Dictionary).get("rarity", "?"))
		counts[key] = int(counts.get(key, 0)) + 1
	return str(counts)

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if condition:
		print("FREEPULL ok   %s" % label)
	else:
		_failures.append(label)
		print("FREEPULL FAIL %s" % label)


