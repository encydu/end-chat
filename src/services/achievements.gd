class_name Achievements
extends RefCounted

const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const UiPreferencesScript = preload("res://src/services/ui_preferences.gd")
const ContentAudienceScript = preload("res://src/services/content_audience.gd")
const CustomWallpapersScript = preload("res://src/services/custom_wallpapers.gd")
const JournalScript = preload("res://src/services/game_journal.gd")

const CATALOGUE_PATH:= "res://content/achievements/catalogue.json"
const FILE_NAME:= "achievements-v1.json"

const DEVICE:= "mc_main"
const DOGEX:= "dogex"

const SERVER_KINDS:= ["novacoin_balance"]

const TIERS:= ["public", "incoming", "supporter", "playtest"]
const WEEKDAYS:= {"sunday": 0, "monday": 1, "tuesday": 2, "wednesday": 3, "thursday": 4, "friday": 5, "saturday": 6}

const SOFT_FLUSH_SECONDS:= 30.0

static var path_override:= ""

static var clock_override: Dictionary = {}

class Bus:
	extends RefCounted

	signal unlocked(achievement_id: String, source: String)

	signal changed

	signal caught_up(achievement_ids: Array)

static var bus: Bus = Bus.new()

static var _catalogue: Array = []
static var _by_id: Dictionary = {}
static var _categories: Array = []
static var _catalogue_read:= false

static var _state: Dictionary = {}
static var _loaded:= false
static var _dirty:= false
static var _soft_dirty:= false
static var _soft_timer:= 0.0

static var _done_flags: Dictionary = {}
static var _done_flags_source: int = 0

static func catalogue() -> Array:
	_read_catalogue()
	return _catalogue

static func categories() -> Array:
	_read_catalogue()
	return _categories

static func get_achievement(achievement_id: String) -> Dictionary:
	_read_catalogue()
	return _by_id.get(achievement_id, {})

static func has_achievement(achievement_id: String) -> bool:
	_read_catalogue()
	return _by_id.has(achievement_id)

static func total() -> int:
	return catalogue().size()

static func ids_of_category(category_id: String) -> Array:
	var out: Array = []
	for entry in catalogue():
		if str(entry.get("category", "")) == category_id: out.append(str(entry.id))
	return out

static func is_secret(achievement_id: String) -> bool:
	return bool(get_achievement(achievement_id).get("secret", false))

static func name_of(achievement_id: String) -> String:
	return _localized(get_achievement(achievement_id).get("name", {}))

static func description_of(achievement_id: String) -> String:
	return _localized(get_achievement(achievement_id).get("description", {}))

static func category_name(category_id: String) -> String:
	for category in categories():
		if str(category.get("id", "")) == category_id: return _localized(category.get("name", {}))
	return category_id

static func tier_of(achievement_id: String) -> String:
	var entry:= get_achievement(achievement_id)
	if entry.is_empty(): return "public"
	var tier:= str(entry.get("tier", ""))
	var computed:= ""
	var quests: Variant = entry.get("quests", [])
	for quest in quests if quests is Array else []:
		computed = _narrower_of(computed, _known_tier(ContentAudienceScript.step_audience(str(quest))))
	var measure: Dictionary = entry.get("measure", {})
	if str(measure.get("kind", "")) == "gallery_unlocked" and str(measure.get("scope", "")) == "game":
		var collection:= str(measure.get("collection", ""))
		for media_id in (ContentAudienceScript.table().get("photos", {}) as Dictionary):
			if not collection.is_empty() and not _media_collection(str(media_id)).is_empty()\
			and _media_collection(str(media_id)) != collection:
				continue
			computed = _narrower_of(computed, _known_tier(ContentAudienceScript.photo_audience(str(media_id))))
	if not computed.is_empty(): return computed
	return tier if TIERS.has(tier) else "public"

static func path() -> String:
	return path_override if not path_override.is_empty() else UserPaths.file(FILE_NAME)

static func is_unlocked(achievement_id: String) -> bool:
	_load()
	return (_state.unlocked as Dictionary).has(achievement_id)

static func unlocked_ids() -> Array:
	_load()
	var out: Array = []
	for id in (_state.unlocked as Dictionary):
		if has_achievement(str(id)): out.append(str(id))
	out.sort_custom( func(a: String, b: String) -> bool:
		return int(_state.unlocked[a]) < int(_state.unlocked[b]) or (int(_state.unlocked[a]) == int(_state.unlocked[b]) and a < b))
	return out

static func unlocked_count() -> int:
	_load()
	var count:= 0
	for id in (_state.unlocked as Dictionary):
		if has_achievement(str(id)): count += 1
	return count

static func unlocked_at(achievement_id: String) -> int:
	_load()
	return int((_state.unlocked as Dictionary).get(achievement_id, 0))

static func counter(name: String) -> float:
	_load()
	return float((_state.counters as Dictionary).get(name, 0))

static func playtime() -> float:
	_load()
	return float(_state.get("playtime", 0.0))

static func bump(name: String, amount: float = 1.0) -> void:
	if name.is_empty() or amount <= 0.0: return
	_load()
	_state.counters[name] = float((_state.counters as Dictionary).get(name, 0)) + amount
	_dirty = true

static func record_max(name: String, value: float) -> void:
	if name.is_empty(): return
	_load()
	if value > float((_state.counters as Dictionary).get(name, 0)):
		_state.counters[name] = value
		_dirty = true

static func streak(name: String, keeps_going: bool) -> void:
	_load()
	var value:= float((_state.counters as Dictionary).get(name, 0)) + 1.0 if keeps_going else 0.0
	_state.counters[name] = value
	_dirty = true
	record_max(name + "_max", value)

static func note_app(app_id: String) -> void:
	_load()
	if app_id.is_empty() or (_state.apps as Array).has(app_id): return
	(_state.apps as Array).append(app_id)
	_dirty = true

static func note_site(url: String) -> void:
	var site:= _site_of(url)
	_load()
	if site.is_empty() or (_state.sites as Array).has(site): return
	(_state.sites as Array).append(site)
	_dirty = true

static func seen_apps() -> Array:
	_load()
	return _state.apps

static func seen_sites() -> Array:
	_load()
	return _state.sites

static func add_playtime(seconds: float) -> void:
	if seconds <= 0.0 or not is_finite(seconds): return
	_load()
	_state.playtime = float(_state.get("playtime", 0.0)) + seconds
	_soft_dirty = true
	_soft_timer += seconds
	if _soft_timer >= SOFT_FLUSH_SECONDS:
		flush()

static func unlock(achievement_id: String, source: String = "game") -> bool:
	if not has_achievement(achievement_id) or is_unlocked(achievement_id): return false
	_state.unlocked[achievement_id] = _now_unix()
	_dirty = true
	JournalScript.write("achievement", achievement_id, {"source": source})
	bus.unlocked.emit(achievement_id, source)
	return true

static func export_section() -> Dictionary:
	return {"unlocked": unlocked_ids()}

static func merge_section(section: Variant) -> Array:
	var fresh: Array = []
	if section is Dictionary:
		for raw in (section as Dictionary).get("unlocked", []):
			if unlock(str(raw), "catch_up"): fresh.append(str(raw))
	if not _catching and not fresh.is_empty():
		_pending_catch_up.append_array(fresh)
		bus.caught_up.emit(fresh)
	return fresh

static var _catching:= false

static var _pending_catch_up: Array = []

static func take_pending_catch_up() -> Array:
	var out:= _pending_catch_up.duplicate()
	_pending_catch_up.clear()
	return out

static func flush() -> void:
	if not _loaded or ( not _dirty and not _soft_dirty): return
	var changed:= _dirty
	_dirty = false
	_soft_dirty = false
	_soft_timer = 0.0
	_write()
	if changed: bus.changed.emit()

static func reset_for_tests() -> void:
	_state = _empty()
	_loaded = true
	_dirty = false
	_soft_dirty = false
	_soft_timer = 0.0
	_done_flags = {}
	_done_flags_source = 0
	_pending_catch_up.clear()
	clock_override = {}
	if FileAccess.file_exists(path()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path()))

static func reload_from_disk() -> void:
	_loaded = false
	_state = {}
	_load()

static func evaluate(engine: StoryEngine, source: String = "game") -> Array:
	if engine == null: return []
	_load()
	_observe(engine)
	_note_day()
	var context:= {"engine": engine, "live": true, "flags": engine.flags,
		"day": engine.day, "wallet": _live_wallet()}
	var fresh:= _evaluate_with(context, source)
	if _dirty: flush()
	return fresh

static func catch_up(engine: StoryEngine, saves: Variant = null) -> Array:
	if engine == null: return []
	_load()
	var fresh: Array = []
	_catching = true
	if saves != null and saves.has_method("list"):
		for payload in saves.list():
			if payload is not Dictionary: continue
			var sections: Variant = (payload as Dictionary).get("sections", {})
			if sections is not Dictionary: continue
			fresh.append_array(merge_section((sections as Dictionary).get("achievements", {})))
			_absorb_playtime(float((payload as Dictionary).get("playtime", 0.0)))
			var story: Variant = (sections as Dictionary).get("story", {})
			var owned: Variant = (sections as Dictionary).get("owned_apps", {})
			_absorb_owned_apps(owned if owned is Dictionary else {})
			if story is Dictionary:
				var wallet: Variant = ((owned if owned is Dictionary else {}) as Dictionary).get("wallet", {})
				var main_wallet: Variant = (wallet as Dictionary).get(DEVICE, {}) if wallet is Dictionary else {}
				fresh.append_array(_evaluate_with({"engine": engine, "live": false,
					"flags": (story as Dictionary).get("flags", {}),
					"day": int((story as Dictionary).get("day", 0)),
					"wallet": _wallet_view(main_wallet if main_wallet is Dictionary else {})}, "catch_up"))

	_absorb_live_apps()
	fresh.append_array(evaluate(engine, "catch_up"))
	_catching = false
	if not fresh.is_empty():
		_pending_catch_up.append_array(fresh)
		bus.caught_up.emit(fresh)
	return fresh

static func _evaluate_with(context: Dictionary, source: String) -> Array:
	var fresh: Array = []

	for _pass in 3:
		var moved:= false
		for entry in catalogue():
			var id:= str(entry.get("id", ""))
			if is_unlocked(id): continue
			var measure: Dictionary = entry.get("measure", {})
			if SERVER_KINDS.has(str(measure.get("kind", ""))): continue
			if _met(measure, context, id) and unlock(id, source):
				fresh.append(id)
				moved = true
		if not moved: break
	return fresh

static func _met(measure: Dictionary, context: Dictionary, self_id: String) -> bool:
	var engine: StoryEngine = context.get("engine")
	var live:= bool(context.get("live", false))
	var flags: Dictionary = context.get("flags", {}) if context.get("flags", {}) is Dictionary else {}
	match str(measure.get("kind", "")):
		"flag":
			return _flag_on(flags, str(measure.get("flag", "")))
		"flags_any":
			for flag in measure.get("flags", []):
				if _flag_on(flags, str(flag)): return true
			return false
		"flag_number":
			return float(flags.get(str(measure.get("flag", "")), 0)) >= float(measure.get("min", 0))
		"quest_done":
			var done:= _done_flag(engine, str(measure.get("quest", "")))
			return not done.is_empty() and _flag_on(flags, done)
		"all_of":
			var parts: Array = measure.get("measures", [])
			if parts.is_empty(): return false
			for part in parts:
				if part is not Dictionary or not _met(part, context, self_id): return false
			return true
		"achievements":
			var ids: Array = measure.get("ids", [])
			if ids.is_empty(): return false
			for id in ids:
				if not is_unlocked(str(id)): return false
			return true
		"achievement_count":
			if str(measure.get("count", "")) == "all":
				for entry in catalogue():
					var id:= str(entry.get("id", ""))
					if id != self_id and not is_unlocked(id): return false
				return true
			return unlocked_count() >= int(measure.get("min", 0))
		"story_day":

			return int(context.get("day", 0)) >= int(measure.get("min", 0))
		"story_exhausted":
			return live and engine != null and engine.is_story_exhausted()
		"wallet_balance":
			return _wallet_met(measure, context.get("wallet", {}))
		"novacoin_linked":
			return live and not NovaCoin.stored_token().is_empty()
		"novacoin_balance":
			return false
		"gallery_unlocked":
			return engine != null and _gallery_met(measure, engine, context)
		"playtime":
			return playtime() >= float(measure.get("seconds", 0))
		"real_time":
			return live and _real_time_met(measure)
		"apps_opened":
			var apps: Array = measure.get("ids", [])
			if apps.is_empty(): return false
			for app_id in apps:
				if not (_state.apps as Array).has(str(app_id)): return false
			return true
		"browser_sites":
			var sites: Array = measure.get("ids", [])
			if sites.is_empty(): return false
			for site in sites:
				if not (_state.sites as Array).has(str(site)): return false
			return true
		"counter":
			return counter(str(measure.get("counter", ""))) >= float(measure.get("min", 0))
	return false

static func _flag_on(flags: Dictionary, flag: String) -> bool:
	if flag.is_empty(): return false
	if bool(flags.get(flag, false)): return true
	if flag == StoryEngine.PROLOGUE_DONE_FLAG:
		for end in StoryEngine.PROLOGUE_ENDS:
			if bool(flags.get(end, false)): return true
	return false

static func _done_flag(engine: StoryEngine, step_id: String) -> String:
	if engine == null or engine.repository == null: return ""
	var source:= engine.repository.get_instance_id()
	if source != _done_flags_source or _done_flags.is_empty():
		_done_flags = {}
		_done_flags_source = source
		for quest in engine.repository.quests:
			for step in (quest as Dictionary).get("steps", []):
				var done:= str((step as Dictionary).get("done_flag", ""))
				if not done.is_empty(): _done_flags[str((step as Dictionary).get("id", ""))] = done
	return str(_done_flags.get(step_id, ""))

static func _live_wallet() -> Dictionary:
	return {"balance": WalletState.get_balance(DEVICE), "pots": WalletState.get_pots_total(DEVICE),
		"cheat": WalletState.get_cheat_total(DEVICE)}

static func _wallet_view(raw: Dictionary) -> Dictionary:
	var pots:= 0.0
	for pot in raw.get("pots", []) if raw.get("pots", []) is Array else []:
		if pot is Dictionary: pots += float((pot as Dictionary).get("balance", 0.0))
	return {"balance": float(raw.get("balance", 0.0)), "pots": pots,
		"cheat": WalletState.cheat_total_of(raw), "known": not raw.is_empty()}

static func _wallet_met(measure: Dictionary, wallet: Variant) -> bool:
	if wallet is not Dictionary or (wallet as Dictionary).is_empty(): return false
	if (wallet as Dictionary).has("known") and not bool(wallet.known): return false
	var balance:= float(wallet.get("balance", 0.0))
	if measure.has("below"):
		return balance < float(measure.get("below", 0)) and counter("wallet_income_seen") > 0.0
	var total:= balance + float(wallet.get("pots", 0.0))
	if bool(measure.get("without_cheat", false)): total -= float(wallet.get("cheat", 0.0))
	return total >= float(measure.get("min", 0))

static var _gallery_cache: Dictionary = {}
static var _gallery_cache_source:= ""

static func gallery_ids(engine: StoryEngine, scope: String, collection: String = "") -> Array:
	var out: Array = []
	if engine == null or engine.repository == null: return out
	var repository:= engine.repository

	var source:= "%d|%d|%d" % [repository.get_instance_id(), repository.media.size(), repository.delivered_media.size()]
	if source != _gallery_cache_source:
		_gallery_cache = {}
		_gallery_cache_source = source
	var key:= scope + "|" + collection
	if _gallery_cache.has(key): return _gallery_cache[key]
	_gallery_cache[key] = out
	for media_id in repository.media:
		var record: Dictionary = repository.media[media_id]
		if bool(record.get("playtest", false)): continue
		if not collection.is_empty() and str(record.get("collection", "")) != collection: continue
		if scope == "access":
			if not repository.delivered_media.has(str(media_id)): continue
		elif not repository.gallery_media.has(media_id) and not bool(record.get("premium", false)):
			continue
		out.append(str(media_id))
	return out

static func _gallery_met(measure: Dictionary, engine: StoryEngine, context: Dictionary) -> bool:
	var collection:= str(measure.get("collection", ""))
	if str(measure.get("count", "")) == "all":
		var ids:= gallery_ids(engine, str(measure.get("scope", "game")), collection)
		if ids.is_empty(): return false

		if not context.has("unlocked_set"):
			var unlocked:= {}
			for media_id in engine.unlocked_media: unlocked[str(media_id)] = true
			context["unlocked_set"] = unlocked
		var opened: Dictionary = context["unlocked_set"]
		for media_id in ids:
			if not opened.has(media_id): return false
		return true
	var count:= 0
	for media_id in engine.unlocked_media:
		var record: Dictionary = engine.repository.media.get(str(media_id), {}) if engine.repository != null else {}
		if record.is_empty() or bool(record.get("playtest", false)): continue
		if not collection.is_empty() and str(record.get("collection", "")) != collection: continue
		count += 1
	return count >= int(measure.get("min", 0))

static func _media_collection(media_id: String) -> String:
	if not Engine.has_meta("ec_story_engine"): return ""
	var engine: Variant = Engine.get_meta("ec_story_engine")
	if engine is StoryEngine and (engine as StoryEngine).repository != null:
		return str(((engine as StoryEngine).repository.media.get(media_id, {}) as Dictionary).get("collection", ""))
	return ""

static func _now() -> Dictionary:
	return clock_override if not clock_override.is_empty() else Time.get_datetime_dict_from_system(false)

static func _now_unix() -> int:
	return int(Time.get_unix_time_from_system())

static func _real_time_met(measure: Dictionary) -> bool:
	var now:= _now()
	if measure.has("weekday"):
		return int(now.get("weekday", -1)) == int(WEEKDAYS.get(str(measure.weekday).to_lower(), -2))
	var hour:= int(now.get("hour", -1))
	return hour >= int(measure.get("hour_from", 0)) and hour < int(measure.get("hour_to", 0))

static func _note_day() -> void:
	var now:= _now()
	var today:= "%04d-%02d-%02d" % [int(now.get("year", 0)), int(now.get("month", 0)), int(now.get("day", 0))]
	if str(_state.days.get("last", "")) == today: return
	_state.days["last"] = today
	_state.days["count"] = int(_state.days.get("count", 0)) + 1
	_state.counters["days_played"] = float(_state.days["count"])
	_dirty = true

static func _observe(engine: StoryEngine) -> void:
	record_max("gallery_favorites_max", engine.favorite_media.size())
	_observe_wallet()
	_absorb_live_apps()
	var chosen:= UiPreferencesScript.get_chosen_wallpaper()
	if CustomWallpapersScript.is_import(chosen): record_max("wallpaper_custom_set", 1)

static func _observe_wallet() -> void:
	if counter("wallet_income_seen") > 0.0: return
	if _has_wallet_income({"balance": WalletState.get_balance(DEVICE), "transactions": WalletState.get_transactions(DEVICE)}):
		record_max("wallet_income_seen", 1.0)

static func _has_wallet_income(state: Dictionary) -> bool:
	if float(state.get("balance", 0.0)) > 0.0: return true
	for transaction in state.get("transactions", []) if state.get("transactions", []) is Array else []:
		if transaction is Dictionary and float((transaction as Dictionary).get("amount", 0.0)) > 0.0: return true
	return false

static func _absorb_live_apps() -> void:

	var held:= 0
	for coin_id in CryptoState.get_coin_ids():
		if CryptoState.get_holding(DEVICE, str(coin_id)) > 0.0: held += 1
	record_max("crypto_max_coins_held", held)
	record_max("crypto_max_dgx_held", CryptoState.get_holding(DEVICE, DOGEX))
	record_max("crypto_portfolio_value_max", CryptoState.get_portfolio_value(DEVICE))
	record_max("freelance_reputation_max", roundf(FreelanceState.reputation(DEVICE) * 100.0))
	_absorb_livestream(load("res://src/domain/livestream_state.gd").get_save_data())

static func _absorb_livestream(sessions: Variant) -> void:
	if sessions is not Dictionary: return
	for id in sessions:
		var state: Variant = sessions[id]
		if state is not Dictionary: continue
		var donated:= float((state as Dictionary).get("donations_total", 0))
		record_max("livestream_donated_total", donated)
		if str(id).begins_with("livestream_1") and bool((state as Dictionary).get("ended", false)):
			record_max("livestream_confidence_max", float((state as Dictionary).get("confidence", 0)))

static func _absorb_playtime(seconds: float) -> void:
	if seconds > playtime():
		_state.playtime = seconds
		_dirty = true

static func _absorb_owned_apps(owned: Dictionary) -> void:
	var freelance: Variant = owned.get("freelance", {})
	if freelance is Dictionary:
		for device in freelance:
			var state: Variant = freelance[device]
			if state is not Dictionary: continue
			var s: Dictionary = state
			if bool(s.get("published", false)) or int(s.get("completed", 0)) > 0: record_max("freelance_published", 1)
			record_max("freelance_delivered", int(s.get("completed", 0)))
			record_max("freelance_five_stars", int(s.get("five_stars", 0)))
			record_max("freelance_earned", float(s.get("earned", 0.0)))
			record_max("freelance_reputation_max", roundf(FreelanceState._reputation_of(s) * 100.0))
			for job in s.get("jobs", []) if s.get("jobs", []) is Array else []:
				if job is not Dictionary: continue
				match str((job as Dictionary).get("status", "")):
					"expired": record_max("freelance_timed_out", 1)
					"cancelled": record_max("freelance_cancelled", 1)
					"refused": record_max("freelance_refused", 1)
	var crypto: Variant = owned.get("crypto", {})
	if crypto is Dictionary:
		for device in crypto:
			var state: Variant = crypto[device]
			if state is not Dictionary: continue
			var s: Dictionary = state
			var trades: Array = s.get("trades", []) if s.get("trades", []) is Array else []
			record_max("crypto_trades", trades.size())
			record_max("crypto_fees_paid", float(s.get("fees_paid", 0.0)))
			for trade in trades:
				if trade is not Dictionary or str((trade as Dictionary).get("side", "")) != "sell": continue
				var realized:= float((trade as Dictionary).get("realized", 0.0))
				record_max("crypto_best_trade_profit", realized)
				record_max("crypto_worst_trade_loss", - realized)
			if s.get("alerts", []) is Array and not (s.get("alerts", []) as Array).is_empty(): record_max("crypto_alerts_set", 1)
			var filled:= 0
			for order in s.get("orders", []) if s.get("orders", []) is Array else []:
				if order is Dictionary and str((order as Dictionary).get("status", "")) in ["filled", "partially_filled"]: filled += 1
			record_max("crypto_orders_filled", filled)
			var holdings: Variant = s.get("holdings", {})
			if holdings is Dictionary:
				var held:= 0
				for coin_id in holdings:
					if float(holdings[coin_id]) > 0.0: held += 1
				record_max("crypto_max_coins_held", held)
				record_max("crypto_max_dgx_held", float((holdings as Dictionary).get(DOGEX, 0.0)))
	var wallet: Variant = owned.get("wallet", {})
	if wallet is Dictionary:
		for device in wallet:
			var state: Variant = wallet[device]
			if state is not Dictionary: continue
			var s: Dictionary = state
			if str(device) == DEVICE and _has_wallet_income(s): record_max("wallet_income_seen", 1.0)
			var pots: Array = s.get("pots", []) if s.get("pots", []) is Array else []
			if not pots.is_empty(): record_max("wallet_pots_created", pots.size())
			for pot in pots:
				if pot is Dictionary and float((pot as Dictionary).get("goal", 0.0)) > 0.0\
				and float((pot as Dictionary).get("balance", 0.0)) >= float((pot as Dictionary).get("goal", 0.0)):
					record_max("wallet_pot_goals_reached", 1)
			if s.get("card", {}) is Dictionary and bool((s.get("card", {}) as Dictionary).get("frozen", false)): record_max("wallet_card_frozen", 1)
			if s.get("budgets", {}) is Dictionary and not (s.get("budgets", {}) as Dictionary).is_empty(): record_max("wallet_budgets_set", 1)
			var cheat:= WalletState.cheat_total_of(s)
			if cheat > 0.0: record_max("cheat_uses", ceilf(cheat / 1000.0))
	var browser: Variant = owned.get("browser", {})
	if browser is Dictionary:
		for device in browser:
			var state: Variant = browser[device]
			if state is not Dictionary: continue
			for visit in (state as Dictionary).get("history", []) if (state as Dictionary).get("history", []) is Array else []:
				if visit is Dictionary: note_site(str((visit as Dictionary).get("url", "")))
	_absorb_livestream(owned.get("livestream", {}))

static func _empty() -> Dictionary:
	return {"schema": 1, "unlocked": {}, "counters": {}, "apps": [], "sites": [], "playtime": 0.0,
		"days": {"last": "", "count": 0}}

static func _load() -> void:
	if _loaded: return
	_loaded = true
	_state = _empty()
	if not FileAccess.file_exists(path()): return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path()))
	if parsed is not Dictionary: return
	var raw: Dictionary = parsed

	if raw.get("unlocked", {}) is Dictionary:
		for id in raw.unlocked: _state.unlocked[str(id)] = int(raw.unlocked[id])
	if raw.get("counters", {}) is Dictionary:
		for name in raw.counters: _state.counters[str(name)] = float(raw.counters[name])
	for key in ["apps", "sites"]:
		if raw.get(key, []) is Array:
			for value in raw[key]:
				if not (_state[key] as Array).has(str(value)): (_state[key] as Array).append(str(value))
	_state.playtime = maxf(float(raw.get("playtime", 0.0)), 0.0)
	if raw.get("days", {}) is Dictionary:
		_state.days = {"last": str(raw.days.get("last", "")), "count": int(raw.days.get("count", 0))}

static func _write() -> void:
	var target:= path()
	var absolute_target:= ProjectSettings.globalize_path(target)
	var temporary:= target + ".tmp"
	var backup:= target + ".bak"
	var absolute_temporary:= ProjectSettings.globalize_path(temporary)
	var absolute_backup:= ProjectSettings.globalize_path(backup)
	var file:= FileAccess.open(temporary, FileAccess.WRITE)
	if file == null: return
	file.store_string(JSON.stringify(_state, "\t"))
	file.close()
	if FileAccess.file_exists(target):
		if FileAccess.file_exists(backup): DirAccess.remove_absolute(absolute_backup)
		if DirAccess.rename_absolute(absolute_target, absolute_backup) != OK:
			DirAccess.remove_absolute(absolute_temporary)
			return
	if DirAccess.rename_absolute(absolute_temporary, absolute_target) != OK:
		if FileAccess.file_exists(backup) and not FileAccess.file_exists(target):
			DirAccess.rename_absolute(absolute_backup, absolute_target)
		DirAccess.remove_absolute(absolute_temporary)

static func _read_catalogue() -> void:
	if _catalogue_read: return
	_catalogue_read = true
	_catalogue = []
	_by_id = {}
	_categories = []
	if not FileAccess.file_exists(CATALOGUE_PATH): return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CATALOGUE_PATH))
	if parsed is not Dictionary: return
	for entry in (parsed as Dictionary).get("achievements", []):
		if entry is not Dictionary or str((entry as Dictionary).get("id", "")).is_empty(): continue
		if _by_id.has(str(entry.id)): continue
		_catalogue.append(entry)
		_by_id[str(entry.id)] = entry
	for category in (parsed as Dictionary).get("categories", []):
		if category is Dictionary: _categories.append(category)

static func _localized(texts: Variant) -> String:
	if texts is not Dictionary: return ""
	var language:= UiPreferencesScript.get_language_id()
	for code in [language, "en", "fr"]:
		var value:= str((texts as Dictionary).get(code, ""))
		if not value.is_empty(): return value
	return ""

static func _site_of(url: String) -> String:
	var clean:= url.strip_edges().to_lower()
	for prefix in ["https://", "http://", "www."]:
		if clean.begins_with(prefix): clean = clean.substr(prefix.length())
	var slash:= clean.find("/")
	return clean.substr(0, slash) if slash > 0 else clean

static func _known_tier(value: String) -> String:
	return value if TIERS.has(value) else ""

static func _narrower_of(a: String, b: String) -> String:
	if a.is_empty(): return b
	if b.is_empty(): return a
	return a if TIERS.find(a) >= TIERS.find(b) else b
