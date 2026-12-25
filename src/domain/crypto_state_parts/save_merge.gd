extends RefCounted
# R4: simpan/muat tabel state Crypto, penggabungan state lama (second line),
# nomor revisi, pembersih device id, dan pencatatan trade ke ledger (_log_trade).
# Dipisah verbatim dari crypto_state.gd. _state_by_device sendiri tetap milik
# CryptoState; helper ini membacanya lewat prefiks CryptoState.

const CryptoState = preload("res://src/domain/crypto_state.gd")
const AchievementsScript = preload("res://src/services/achievements.gd")

static func get_save_data() -> Dictionary:
	var data:= CryptoState._state_by_device.duplicate(true)
	for device_id in data.keys():
		var state = data.get(device_id, {})
		if typeof(state) != TYPE_DICTIONARY:
			continue

		var markets = state.get("markets", {})
		if typeof(markets) != TYPE_DICTIONARY:
			continue

		for coin_id in markets.keys():
			var market = markets.get(coin_id, {})
			if typeof(market) == TYPE_DICTIONARY:
				market.erase("candles")
	return data

static func load_save_data(data: Dictionary) -> void:
	CryptoState._state_by_device = _absorb_second_lines(DeviceStateStore.import_table(data))
	CryptoState._touch_ledger()

static func restore_devices(device_ids: Array, state_by_phone: Dictionary) -> void:
	CryptoState._state_by_device = _absorb_second_lines(
		DeviceStateStore.restore_devices(CryptoState._state_by_device, device_ids, state_by_phone))
	CryptoState._touch_ledger()

static func forget_devices(device_ids: Array) -> void:
	CryptoState._state_by_device = DeviceStateStore.forget_devices(CryptoState._state_by_device, device_ids)
	CryptoState._touch_ledger()

static func _absorb_second_lines(table: Dictionary) -> Dictionary:
	var merged:= table.duplicate(true)
	for raw_line in CryptoState.SECOND_LINE_OWNER.keys():
		var line:= str(raw_line)
		if not merged.has(line):
			continue

		var stray: Variant = merged.get(line, null)
		merged.erase(line)
		if typeof(stray) != TYPE_DICTIONARY:
			continue

		var owner:= str(CryptoState.SECOND_LINE_OWNER[line])
		var kept: Variant = merged.get(owner, null)
		if typeof(kept) != TYPE_DICTIONARY:

			merged[owner] = stray
			continue
		merged[owner] = _merge_states(kept as Dictionary, stray as Dictionary)
	return merged

static func _merge_states(kept: Dictionary, extra: Dictionary) -> Dictionary:
	var result:= kept.duplicate(true)

	var holdings: Dictionary = result.get("holdings", {})
	var costs: Dictionary = result.get("average_costs", {})
	var stray_holdings: Dictionary = extra.get("holdings", {})
	var stray_costs: Dictionary = extra.get("average_costs", {})
	for raw_coin_id in stray_holdings.keys():
		var coin_id:= str(raw_coin_id)
		var here:= float(holdings.get(coin_id, 0.0))
		var there:= float(stray_holdings.get(coin_id, 0.0))
		var total:= here + there
		if total <= 0.0:
			continue

		holdings[coin_id] = total
		costs[coin_id] = (here * float(costs.get(coin_id, 0.0))
			+ there * float(stray_costs.get(coin_id, 0.0))) / total
	result["holdings"] = holdings
	result["average_costs"] = costs

	result["realized_pnl"] = float(result.get("realized_pnl", 0.0)) + float(extra.get("realized_pnl", 0.0))
	result["fees_paid"] = float(result.get("fees_paid", 0.0)) + float(extra.get("fees_paid", 0.0))

	var watchlist: Array = result.get("watchlist", [])
	for coin_id in extra.get("watchlist", []):
		if not watchlist.has(coin_id):
			watchlist.append(coin_id)
	result["watchlist"] = watchlist

	result["trades"] = _merge_log(result.get("trades", []), extra.get("trades", []), CryptoState.MAX_TRADES)
	result["news"] = _merge_log(result.get("news", []), extra.get("news", []), CryptoState.MAX_NEWS)
	return result

static func _merge_log(kept: Variant, extra: Variant, limit: int) -> Array:
	var entries:= []
	if typeof(kept) == TYPE_ARRAY:
		entries.append_array(kept as Array)
	if typeof(extra) == TYPE_ARRAY:
		entries.append_array(extra as Array)
	entries.sort_custom( func(left, right) -> bool:
		var left_time:= float(left.get("time", 0.0)) if typeof(left) == TYPE_DICTIONARY else 0.0
		var right_time:= float(right.get("time", 0.0)) if typeof(right) == TYPE_DICTIONARY else 0.0
		return left_time > right_time
	)
	return entries.slice(0, limit)

static func get_revision() -> int:
	return RevisionBus.revision(RevisionBus.CRYPTO_MARKET)

static func get_ledger_revision() -> int:
	return RevisionBus.revision(RevisionBus.CRYPTO_LEDGER)

static func _touch() -> void:
	RevisionBus.bump(RevisionBus.CRYPTO_MARKET)

static func _touch_ledger() -> void:
	RevisionBus.bump(RevisionBus.CRYPTO_LEDGER)
	RevisionBus.bump(RevisionBus.CRYPTO_MARKET)

static func _clean(device_id: String) -> String:
	var clean:= device_id.strip_edges()
	return str(CryptoState.SECOND_LINE_OWNER.get(clean, clean))

static func _log_trade(device_id: String, coin_id: String, side: String, quantity: float, price: float, value: float, fee: float, realized: float) -> void:
	var state:= CryptoState._device_state(device_id)
	if state.is_empty():
		return

	var trades: Array = state.get("trades", [])
	trades.push_front({
		"id": CryptoState._make_id("trade"),
		"coin_id": coin_id,
		"side": side,
		"quantity": quantity,
		"price": price,
		"value": value,
		"fee": fee,
		"realized": realized,
		"time": Time.get_unix_time_from_system(),
	})
	while trades.size() > CryptoState.MAX_TRADES:
		trades.pop_back()
	state["trades"] = trades
	CryptoState._state_by_device[CryptoState._clean(device_id)] = state
	AchievementsScript.bump("crypto_trades")
	AchievementsScript.bump("crypto_fees_paid", fee)
	if side == "sell":
		AchievementsScript.record_max("crypto_best_trade_profit", realized)
		AchievementsScript.record_max("crypto_worst_trade_loss", - realized)
