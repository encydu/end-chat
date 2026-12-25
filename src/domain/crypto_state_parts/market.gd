extends RefCounted
# R4: pembentukan market/candle, RNG, dan statistik candle milik CryptoState,
# dipisah verbatim dari crypto_state.gd. Konstanta & static var (_rng) tetap di
# CryptoState dan dibaca lewat prefiks CryptoState.; CryptoState mendelegasikan.

const CryptoState = preload("res://src/domain/crypto_state.gd")

static func _get_market(device_id: String, coin_id: String) -> Dictionary:
	var markets: Dictionary = CryptoState._device_state(device_id).get("markets", {})
	var market = markets.get(coin_id, null)
	if typeof(market) == TYPE_DICTIONARY:
		return market

	return {
		"price": float(CryptoState.COINS.get(coin_id, {}).get("start_price", 0.0)),
		"candles": [],
		"candle_progress": 0,
	}

static func _make_initial_market(coin_id: String) -> Dictionary:
	var start_price:= float(CryptoState.COINS.get(coin_id, {}).get("start_price", 1.0))
	var volatility:= float(CryptoState.COINS.get(coin_id, {}).get("volatility", 0.008))
	var drift:= CryptoState.DRIFT_RATIO * volatility

	var market:= {
		"price": start_price,
		"candles": [],
		"candle_progress": 0,
		"bias": 0.0,
		"bias_ticks": 0,
	}
	var price:= start_price
	for step in range(CryptoState.SEED_CANDLES * CryptoState.CANDLE_TICKS):
		price = maxf(price * exp(drift + volatility * _random_normal()), 0.0001)
		_push_price(market, price, volatility)
	market["price"] = price
	return market

static func _make_market_at(coin_id: String, end_price: float) -> Dictionary:
	var market:= _make_initial_market(coin_id)
	var simulated_end:= float(market.get("price", 0.0))
	if simulated_end <= 0.0 or end_price <= 0.0:
		return market

	var factor:= end_price / simulated_end
	var candles: Array = market.get("candles", [])
	for index in range(candles.size()):
		var candle: Dictionary = candles[index]
		for key in ["o", "h", "l", "c"]:
			candle[key] = float(candle.get(key, 0.0)) * factor
		candles[index] = candle
	market["candles"] = candles
	market["price"] = end_price
	return market

static func _push_price(market: Dictionary, price: float, volatility: float) -> void:
	var raw_candles = market.get("candles", [])
	var candles: Array = raw_candles if typeof(raw_candles) == TYPE_ARRAY else []
	var progress:= int(market.get("candle_progress", 0))

	if candles.is_empty() or progress >= CryptoState.CANDLE_TICKS:
		candles.append({"o": price, "h": price, "l": price, "c": price, "v": 0.0})
		progress = 0

	var candle: Dictionary = candles[candles.size() - 1]
	candle["h"] = maxf(float(candle.get("h", price)), price)
	candle["l"] = minf(float(candle.get("l", price)), price)
	var previous_close:= float(candle.get("c", price))
	candle["c"] = price
	var move:= absf(price - previous_close) / maxf(previous_close, 0.0001)
	var intensity:= 1.0 + move / maxf(volatility, 0.0001)
	candle["v"] = float(candle.get("v", 0.0)) + intensity * (0.6 + _random_unit() * 0.8)
	candles[candles.size() - 1] = candle

	while candles.size() > CryptoState.CANDLE_COUNT:
		candles.pop_front()

	market["candles"] = candles
	market["candle_progress"] = progress + 1

static func _merge_candles(candles: Array, from_index: int, to_index: int) -> Dictionary:
	var merged:= {}
	for index in range(from_index, to_index):
		var candle = candles[index]
		if typeof(candle) != TYPE_DICTIONARY:
			continue

		if merged.is_empty():
			merged = {
				"o": float(candle.get("o", 0.0)),
				"h": float(candle.get("h", 0.0)),
				"l": float(candle.get("l", 0.0)),
				"c": float(candle.get("c", 0.0)),
				"v": float(candle.get("v", 0.0)),
			}
			continue

		merged["h"] = maxf(float(merged["h"]), float(candle.get("h", 0.0)))
		merged["l"] = minf(float(merged["l"]), float(candle.get("l", 0.0)))
		merged["c"] = float(candle.get("c", merged["c"]))
		merged["v"] = float(merged["v"]) + float(candle.get("v", 0.0))
	return merged

static func _random_normal() -> float:
	_ensure_rng()
	var u1:= maxf(CryptoState._rng.randf(), 1e-06)
	var u2:= CryptoState._rng.randf()
	return sqrt( - 2.0 * log(u1)) * cos(TAU * u2)

static func _random_unit() -> float:
	_ensure_rng()
	return CryptoState._rng.randf()

static func _random_index(size: int) -> int:
	_ensure_rng()
	return 0 if size <= 0 else CryptoState._rng.randi_range(0, size - 1)

static func _ensure_rng() -> void:
	if CryptoState._rng == null:
		CryptoState._rng = RandomNumberGenerator.new()
		CryptoState._rng.randomize()

static func _make_id(prefix: String) -> String:
	_ensure_rng()
	return "%s_%d_%d" % [prefix, int(Time.get_unix_time_from_system()), CryptoState._rng.randi_range(1000, 9999)]

static func get_change_percent_over(device_id: String, coin_id: String, candle_count: int) -> float:
	var candles:= CryptoState.get_candles(device_id, coin_id)
	if candles.size() < 2:
		return 0.0

	var start:= maxi(candles.size() - maxi(candle_count, 2), 0)
	var first_open:= float(candles[start].get("o", 0.0))
	if first_open <= 0.0:
		return 0.0

	return (float(candles[candles.size() - 1].get("c", first_open)) / first_open - 1.0) * 100.0

static func get_session_high(device_id: String, coin_id: String, candle_count: int = CryptoState.CANDLE_COUNT) -> float:
	var candles:= CryptoState.get_candles(device_id, coin_id)
	var highest:= 0.0
	for index in range(maxi(candles.size() - candle_count, 0), candles.size()):
		highest = maxf(highest, float(candles[index].get("h", 0.0)))
	return highest

static func get_session_low(device_id: String, coin_id: String, candle_count: int = CryptoState.CANDLE_COUNT) -> float:
	var candles:= CryptoState.get_candles(device_id, coin_id)
	var lowest:= INF
	for index in range(maxi(candles.size() - candle_count, 0), candles.size()):
		lowest = minf(lowest, float(candles[index].get("l", INF)))
	return 0.0 if lowest == INF else lowest

static func get_session_volume(device_id: String, coin_id: String, candle_count: int = CryptoState.CANDLE_COUNT) -> float:
	var candles:= CryptoState.get_candles(device_id, coin_id)
	var total:= 0.0
	for index in range(maxi(candles.size() - candle_count, 0), candles.size()):
		total += float(candles[index].get("v", 0.0))
	return total

static func get_market_cap(device_id: String, coin_id: String) -> float:
	return CryptoState.get_price(device_id, coin_id) * float(CryptoState.COINS.get(coin_id, {}).get("supply", 0.0))

static func get_realized_volatility(device_id: String, coin_id: String, candle_count: int = 60) -> float:
	var candles:= CryptoState.get_candles(device_id, coin_id)
	var start:= maxi(candles.size() - candle_count, 1)
	if candles.size() - start < 2:
		return 0.0

	var returns:= []
	for index in range(start, candles.size()):
		var previous_close:= float(candles[index - 1].get("c", 0.0))
		var close:= float(candles[index].get("c", 0.0))
		if previous_close > 0.0 and close > 0.0:
			returns.append(log(close / previous_close))
	if returns.size() < 2:
		return 0.0

	var mean:= 0.0
	for value in returns:
		mean += float(value)
	mean /= float(returns.size())

	var variance:= 0.0
	for value in returns:
		variance += pow(float(value) - mean, 2.0)
	variance /= float(returns.size() - 1)
	return sqrt(variance) * 100.0
