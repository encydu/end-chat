class_name CryptoState

const StoryContext = preload("res://src/services/story_context.gd")
const AchievementsScript = preload("res://src/services/achievements.gd")
const TextCatalogScript = preload("res://src/services/text_catalog.gd")

const TICK_SECONDS:= 1.0
const CATCH_UP_MAX_TICKS:= 900

const CANDLE_TICKS:= 5
const CANDLE_COUNT:= 360

const SEED_CANDLES:= 360

const DRIFT_RATIO:= 0.00375

const TRADE_FEE_RATE:= 0.002

const SECOND_LINE_OWNER:= {"mc_second": "mc_main"}

const MAX_TRADES:= 120
const MAX_NEWS:= 30
const MAX_ORDERS:= 40
const MAX_ALERTS:= 40

const TIMEFRAMES:= [
	{"id": "s5", "label": "5s", "group": 1, "span": 72},
	{"id": "s15", "label": "15s", "group": 3, "span": 216},
	{"id": "s30", "label": "30s", "group": 6, "span": 360},
	{"id": "m1", "label": "1m", "group": 12, "span": 360},
]
const DEFAULT_TIMEFRAME:= "s15"

const COINS:= {
	"bitqoin": {
		"symbol": "BTQ",
		"name": "Bitqoin",
		"start_price": 24680.0,
		"volatility": 0.004,
		"color": Color(0.96, 0.62, 0.11, 1.0),
		"supply": 21000000.0,
		"tagline": "The market safe haven.",
	},
	"ethera": {
		"symbol": "ETR",
		"name": "Ethera",
		"start_price": 1584.0,
		"volatility": 0.008,
		"color": Color(0.42, 0.51, 0.93, 1.0),
		"supply": 120000000.0,
		"tagline": "Smart contracts, modest fees.",
	},
	"solara": {
		"symbol": "SLR",
		"name": "Solara",
		"start_price": 42.5,
		"volatility": 0.012,
		"color": Color(0.2, 0.8, 0.6, 1.0),
		"supply": 410000000.0,
		"tagline": "Fast, young, unpredictable.",
	},
	"dogex": {
		"symbol": "DGX",
		"name": "Dogex",
		"start_price": 0.184,
		"volatility": 0.019,
		"color": Color(0.85, 0.33, 0.72, 1.0),
		"supply": 140000000000.0,
		"tagline": "A joke that became a market.",
	},
	"nimbus": {
		"symbol": "NMB",
		"name": "Nimbus",
		"start_price": 6.94,
		"volatility": 0.015,
		"color": Color(0.35, 0.72, 1.0, 1.0),
		"supply": 900000000.0,
		"tagline": "Decentralised storage of the moment.",
	},
	"vertex": {
		"symbol": "VTX",
		"name": "Vertex",
		"start_price": 318.0,
		"volatility": 0.009,
		"color": Color(0.78, 0.45, 1.0, 1.0),
		"supply": 24000000.0,
		"tagline": "Exchange token, backed by fees.",
	},
}

const NEWS_TEMPLATES:= [
	{"key": "crypto.news.listing", "text": "%s lands on a major exchange", "bias": 1.0},
	{"key": "crypto.news.partnership", "text": "Surprise partnership announced for %s", "bias": 0.8},
	{"key": "crypto.news.upgrade", "text": "The %s network upgrade is approved", "bias": 0.7},
	{"key": "crypto.news.whale", "text": "A whale wallet is stacking %s", "bias": 0.6},
	{"key": "crypto.news.outage", "text": "Network outage reported on %s", "bias": -0.8},
	{"key": "crypto.news.regulator", "text": "A regulator opens an inquiry into %s", "bias": -1.0},
	{"key": "crypto.news.selloff", "text": "Sell-off on %s after a report", "bias": -0.7},
	{"key": "crypto.news.rumor", "text": "Takeover rumour around %s", "bias": 0.5},
]

const NEWS_CHANCE_PER_TICK:= 0.005
const NEWS_BIAS_TICKS:= 120
const NEWS_BIAS_STRENGTH:= 0.55

static var _state_by_device: Dictionary = {}
static var _rng: RandomNumberGenerator = null

static func get_coin_ids() -> Array:
	return COINS.keys()

static func get_coin(coin_id: String) -> Dictionary:
	var coin: Dictionary = COINS.get(coin_id, {}).duplicate(true)
	if not coin.is_empty():
		coin["id"] = coin_id
	return coin

static func get_coin_color(coin_id: String) -> Color:
	return COINS.get(coin_id, {}).get("color", Color(0.322, 0.729, 0.353, 1.0))

static func get_coin_symbol(coin_id: String) -> String:
	return str(COINS.get(coin_id, {}).get("symbol", coin_id.to_upper()))

static func get_coin_name(coin_id: String) -> String:
	return str(COINS.get(coin_id, {}).get("name", coin_id.capitalize()))

static func get_revision() -> int:
	return RevisionBus.revision(RevisionBus.CRYPTO_MARKET)

static func get_ledger_revision() -> int:
	return RevisionBus.revision(RevisionBus.CRYPTO_LEDGER)

static func _touch() -> void:
	RevisionBus.bump(RevisionBus.CRYPTO_MARKET)

static func _touch_ledger() -> void:
	RevisionBus.bump(RevisionBus.CRYPTO_LEDGER)
	RevisionBus.bump(RevisionBus.CRYPTO_MARKET)

static func advance_market(device_id: String) -> void:
	var state:= _device_state(device_id)
	if state.is_empty():
		return

	var now:= Time.get_unix_time_from_system()
	var last_tick:= float(state.get("last_tick", 0.0))
	if last_tick <= 0.0:
		state["last_tick"] = now
		_state_by_device[_clean(device_id)] = state
		return

	if now < last_tick:
		state["last_tick"] = now
		_state_by_device[_clean(device_id)] = state
		_touch()
		return

	var steps:= int(floor((now - last_tick) / TICK_SECONDS))
	if steps <= 0:
		return

	var applied_steps:= mini(steps, CATCH_UP_MAX_TICKS)

	# Catch-up berjalan per chunk: last_tick hanya maju sebesar tick yang benar-benar disimulasikan,
	# sehingga sisa tick tetap diproses (harga, berita, order, alert) pada panggilan berikutnya.
	state["last_tick"] = last_tick + applied_steps * TICK_SECONDS

	var markets: Dictionary = state.get("markets", {})
	for coin_id in COINS.keys():
		var market: Dictionary = markets.get(coin_id, _make_initial_market(str(coin_id)))
		var volatility:= float(COINS[coin_id].get("volatility", 0.008))
		var base_drift:= DRIFT_RATIO * volatility
		var price:= float(market.get("price", 1.0))
		var bias_ticks:= int(market.get("bias_ticks", 0))
		var bias:= float(market.get("bias", 0.0))

		for step in range(applied_steps):
			var drift:= base_drift
			if bias_ticks > 0:
				drift += bias * volatility * NEWS_BIAS_STRENGTH
				bias_ticks -= 1
			price = maxf(price * exp(drift + volatility * _random_normal()), 0.0001)
			_push_price(market, price, volatility)

		market["price"] = price
		market["bias_ticks"] = bias_ticks
		markets[coin_id] = market

	state["markets"] = markets
	_state_by_device[_clean(device_id)] = state

	_roll_news(device_id, state, applied_steps)
	_process_orders(device_id)
	_process_alerts(device_id)
	_touch()

static func get_price(device_id: String, coin_id: String) -> float:
	return float(_get_market(device_id, coin_id).get("price", 0.0))

static func get_candles(device_id: String, coin_id: String) -> Array:
	var raw_candles = _get_market(device_id, coin_id).get("candles", [])
	return raw_candles.duplicate(true) if typeof(raw_candles) == TYPE_ARRAY else []

static func get_timeframe_candles(device_id: String, coin_id: String, timeframe_id: String) -> Array:
	var timeframe:= get_timeframe(timeframe_id)
	var group:= maxi(int(timeframe.get("group", 1)), 1)
	var span:= maxi(int(timeframe.get("span", CANDLE_COUNT)), group)
	var base_candles:= get_candles(device_id, coin_id)
	if base_candles.is_empty():
		return []

	var start:= maxi(base_candles.size() - span, 0)

	var remainder:= (base_candles.size() - start) % group
	start += remainder if remainder > 0 and base_candles.size() - start > group else 0

	var aggregated:= []
	var index:= start
	while index < base_candles.size():
		var slice_end:= mini(index + group, base_candles.size())
		var merged:= _merge_candles(base_candles, index, slice_end)
		if not merged.is_empty():
			aggregated.append(merged)
		index = slice_end
	return aggregated

static func get_timeframes() -> Array:
	return TIMEFRAMES.duplicate(true)

static func get_timeframe(timeframe_id: String) -> Dictionary:
	for timeframe in TIMEFRAMES:
		if str(timeframe.get("id", "")) == timeframe_id:
			return timeframe.duplicate(true)
	for timeframe in TIMEFRAMES:
		if str(timeframe.get("id", "")) == DEFAULT_TIMEFRAME:
			return timeframe.duplicate(true)
	return TIMEFRAMES[0].duplicate(true)

static func get_change_percent(device_id: String, coin_id: String) -> float:
	return get_change_percent_over(device_id, coin_id, CANDLE_COUNT)

static func get_change_percent_over(device_id: String, coin_id: String, candle_count: int) -> float:
	var candles:= get_candles(device_id, coin_id)
	if candles.size() < 2:
		return 0.0

	var start:= maxi(candles.size() - maxi(candle_count, 2), 0)
	var first_open:= float(candles[start].get("o", 0.0))
	if first_open <= 0.0:
		return 0.0

	return (float(candles[candles.size() - 1].get("c", first_open)) / first_open - 1.0) * 100.0

static func get_session_high(device_id: String, coin_id: String, candle_count: int = CANDLE_COUNT) -> float:
	var candles:= get_candles(device_id, coin_id)
	var highest:= 0.0
	for index in range(maxi(candles.size() - candle_count, 0), candles.size()):
		highest = maxf(highest, float(candles[index].get("h", 0.0)))
	return highest

static func get_session_low(device_id: String, coin_id: String, candle_count: int = CANDLE_COUNT) -> float:
	var candles:= get_candles(device_id, coin_id)
	var lowest:= INF
	for index in range(maxi(candles.size() - candle_count, 0), candles.size()):
		lowest = minf(lowest, float(candles[index].get("l", INF)))
	return 0.0 if lowest == INF else lowest

static func get_session_volume(device_id: String, coin_id: String, candle_count: int = CANDLE_COUNT) -> float:
	var candles:= get_candles(device_id, coin_id)
	var total:= 0.0
	for index in range(maxi(candles.size() - candle_count, 0), candles.size()):
		total += float(candles[index].get("v", 0.0))
	return total

static func get_market_cap(device_id: String, coin_id: String) -> float:
	return get_price(device_id, coin_id) * float(COINS.get(coin_id, {}).get("supply", 0.0))

static func get_realized_volatility(device_id: String, coin_id: String, candle_count: int = 60) -> float:
	var candles:= get_candles(device_id, coin_id)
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

static func get_watchlist(device_id: String) -> Array:
	var raw = _device_state(device_id).get("watchlist", [])
	return raw.duplicate(true) if typeof(raw) == TYPE_ARRAY else []

static func is_watched(device_id: String, coin_id: String) -> bool:
	return get_watchlist(device_id).has(coin_id)

static func toggle_watched(device_id: String, coin_id: String) -> bool:
	var state:= _device_state(device_id)
	if state.is_empty() or not COINS.has(coin_id):
		return false

	var watchlist: Array = state.get("watchlist", [])
	if watchlist.has(coin_id):
		watchlist.erase(coin_id)
	else:
		watchlist.append(coin_id)
	state["watchlist"] = watchlist
	_state_by_device[_clean(device_id)] = state
	_touch_ledger()
	return watchlist.has(coin_id)

static func get_holding(device_id: String, coin_id: String) -> float:
	var holdings: Dictionary = _device_state(device_id).get("holdings", {})
	return float(holdings.get(coin_id, 0.0))

static func get_average_cost(device_id: String, coin_id: String) -> float:
	var costs: Dictionary = _device_state(device_id).get("average_costs", {})
	return float(costs.get(coin_id, 0.0))

static func get_holding_value(device_id: String, coin_id: String) -> float:
	return get_holding(device_id, coin_id) * get_price(device_id, coin_id)

static func get_portfolio_value(device_id: String) -> float:
	var total:= 0.0
	for coin_id in COINS.keys():
		total += get_holding_value(device_id, str(coin_id))
	return total

static func get_invested_value(device_id: String) -> float:
	var total:= 0.0
	for coin_id in COINS.keys():
		total += get_holding(device_id, str(coin_id)) * get_average_cost(device_id, str(coin_id))
	return total

static func get_profit_loss(device_id: String, coin_id: String) -> float:
	var quantity:= get_holding(device_id, coin_id)
	if quantity <= 0.0:
		return 0.0
	return quantity * (get_price(device_id, coin_id) - get_average_cost(device_id, coin_id))

static func get_profit_loss_percent(device_id: String, coin_id: String) -> float:
	var cost:= get_average_cost(device_id, coin_id)
	if cost <= 0.0:
		return 0.0
	return (get_price(device_id, coin_id) / cost - 1.0) * 100.0

static func get_total_profit_loss(device_id: String) -> float:
	var total:= 0.0
	for coin_id in COINS.keys():
		total += get_profit_loss(device_id, str(coin_id))
	return total

static func get_realized_profit_loss(device_id: String) -> float:
	return float(_device_state(device_id).get("realized_pnl", 0.0))

static func get_fees_paid(device_id: String) -> float:
	return float(_device_state(device_id).get("fees_paid", 0.0))

static func get_positions(device_id: String) -> Array:
	var positions:= []
	for raw_coin_id in COINS.keys():
		var coin_id:= str(raw_coin_id)
		var quantity:= get_holding(device_id, coin_id)
		if quantity <= 0.0:
			continue

		positions.append({
			"coin_id": coin_id,
			"quantity": quantity,
			"average_cost": get_average_cost(device_id, coin_id),
			"price": get_price(device_id, coin_id),
			"value": get_holding_value(device_id, coin_id),
			"profit": get_profit_loss(device_id, coin_id),
			"profit_percent": get_profit_loss_percent(device_id, coin_id),
		})
	positions.sort_custom( func(left, right) -> bool:
		return float(left.get("value", 0.0)) > float(right.get("value", 0.0))
	)
	return positions

static func get_fee(amount: float) -> float:
	return snappedf(absf(amount) * TRADE_FEE_RATE, 0.01)

static func buy(device_id: String, coin_id: String, amount: float) -> float:
	if amount <= 0.0 or not COINS.has(coin_id):
		return 0.0

	var price:= get_price(device_id, coin_id)
	if price <= 0.0:
		return 0.0

	var fee:= get_fee(amount)
	var invested:= maxf(amount - fee, 0.0)
	if invested <= 0.0:
		return 0.0

	var quantity:= invested / price
	var state:= _device_state(device_id)
	var holdings: Dictionary = state.get("holdings", {})
	var costs: Dictionary = state.get("average_costs", {})

	var previous_quantity:= float(holdings.get(coin_id, 0.0))
	var previous_cost:= float(costs.get(coin_id, 0.0))
	var new_quantity:= previous_quantity + quantity

	costs[coin_id] = ((previous_quantity * previous_cost) + amount) / new_quantity if new_quantity > 0.0 else 0.0
	holdings[coin_id] = new_quantity

	state["holdings"] = holdings
	state["average_costs"] = costs
	state["fees_paid"] = float(state.get("fees_paid", 0.0)) + fee
	_state_by_device[_clean(device_id)] = state
	_log_trade(device_id, coin_id, "buy", quantity, price, amount, fee, 0.0)
	_touch_ledger()

	var held:= 0
	for held_id in holdings:
		if float(holdings[held_id]) > 0.0:
			held += 1
	AchievementsScript.record_max("crypto_max_coins_held", held)
	AchievementsScript.record_max("crypto_max_dgx_held", float(holdings.get("dogex", 0.0)))
	return quantity

static func sell(device_id: String, coin_id: String, quantity: float) -> float:
	if quantity <= 0.0 or not COINS.has(coin_id):
		return 0.0

	var held:= get_holding(device_id, coin_id)
	if quantity > held + 1e-06:
		return 0.0
	var sold:= quantity
	if sold <= 0.0:
		return 0.0

	var price:= get_price(device_id, coin_id)
	var gross:= sold * price
	var fee:= get_fee(gross)
	var net:= maxf(gross - fee, 0.0)
	var average_cost:= get_average_cost(device_id, coin_id)
	var realized:= gross - sold * average_cost - fee

	var state:= _device_state(device_id)
	var holdings: Dictionary = state.get("holdings", {})
	var remaining:= held - sold
	if remaining <= 1e-06:
		holdings.erase(coin_id)
		var costs: Dictionary = state.get("average_costs", {})
		costs.erase(coin_id)
		state["average_costs"] = costs
	else:
		holdings[coin_id] = remaining

	state["holdings"] = holdings
	state["fees_paid"] = float(state.get("fees_paid", 0.0)) + fee
	state["realized_pnl"] = float(state.get("realized_pnl", 0.0)) + realized
	_state_by_device[_clean(device_id)] = state
	_log_trade(device_id, coin_id, "sell", sold, price, net, fee, realized)
	_touch_ledger()
	return net

static func get_orders(device_id: String, only_open: bool = true) -> Array:
	var raw = _device_state(device_id).get("orders", [])
	if typeof(raw) != TYPE_ARRAY:
		return []

	var orders:= []
	for raw_order in raw:
		if typeof(raw_order) != TYPE_DICTIONARY:
			continue
		if only_open and str(raw_order.get("status", "open")) != "open":
			continue
		orders.append(raw_order.duplicate(true))
	return orders

static func get_open_order_count(device_id: String) -> int:
	return get_orders(device_id, true).size()

static func get_reserved_sell_quantity(device_id: String, coin_id: String) -> float:
	var reserved:= 0.0
	for order in get_orders(device_id, true):
		if str(order.get("side", "")) == "sell" and str(order.get("coin_id", "")) == coin_id:
			reserved += maxf(float(order.get("size", 0.0)), 0.0)
	return reserved

static func get_available_holding(device_id: String, coin_id: String) -> float:
	return maxf(get_holding(device_id, coin_id) - get_reserved_sell_quantity(device_id, coin_id), 0.0)

static func place_order(device_id: String, coin_id: String, side: String, order_type: String, trigger_price: float, size: float) -> Dictionary:
	var state:= _device_state(device_id)
	if state.is_empty() or not COINS.has(coin_id):
		return {}
	if trigger_price <= 0.0 or size <= 0.0:
		return {}
	if not ["buy", "sell"].has(side) or not ["limit", "stop"].has(order_type):
		return {}
	if side == "sell" and size > get_available_holding(device_id, coin_id) + 1e-06:
		return {}

	var order:= {
		"id": _make_id("order"),
		"coin_id": coin_id,
		"side": side,
		"type": order_type,
		"trigger_price": trigger_price,

		"size": size,
		"status": "open",
		"created_at": Time.get_unix_time_from_system(),
		"reference_price": get_price(device_id, coin_id),
	}

	var orders: Array = state.get("orders", [])
	orders.push_front(order)
	while orders.size() > MAX_ORDERS:
		orders.pop_back()
	state["orders"] = orders
	_state_by_device[_clean(device_id)] = state
	_touch_ledger()
	return order.duplicate(true)

static func cancel_order(device_id: String, order_id: String) -> bool:
	var state:= _device_state(device_id)
	if state.is_empty():
		return false

	var orders: Array = state.get("orders", [])
	for index in range(orders.size()):
		var order: Dictionary = orders[index]
		if str(order.get("id", "")) != order_id or str(order.get("status", "")) != "open":
			continue

		order["status"] = "cancelled"
		order["closed_at"] = Time.get_unix_time_from_system()
		orders[index] = order
		state["orders"] = orders
		_state_by_device[_clean(device_id)] = state
		_touch_ledger()
		return true
	return false

static func cancel_all_orders(device_id: String) -> int:
	var cancelled:= 0
	for order in get_orders(device_id, true):
		if cancel_order(device_id, str(order.get("id", ""))):
			cancelled += 1
	return cancelled

static func cancel_sell_orders_for_coin(device_id: String, coin_id: String) -> int:
	var cancelled:= 0
	for order in get_orders(device_id, true):
		if str(order.get("side", "")) != "sell" or str(order.get("coin_id", "")) != coin_id:
			continue
		if cancel_order(device_id, str(order.get("id", ""))):
			cancelled += 1
	return cancelled

static func get_alerts(device_id: String, only_armed: bool = true) -> Array:
	var raw = _device_state(device_id).get("alerts", [])
	if typeof(raw) != TYPE_ARRAY:
		return []

	var alerts:= []
	for raw_alert in raw:
		if typeof(raw_alert) != TYPE_DICTIONARY:
			continue
		if only_armed and bool(raw_alert.get("triggered", false)):
			continue
		alerts.append(raw_alert.duplicate(true))
	return alerts

static func add_alert(device_id: String, coin_id: String, price: float) -> Dictionary:
	var state:= _device_state(device_id)
	if state.is_empty() or not COINS.has(coin_id) or price <= 0.0:
		return {}

	var alert:= {
		"id": _make_id("alert"),
		"coin_id": coin_id,
		"price": price,

		"direction": "above" if price >= get_price(device_id, coin_id) else "below",
		"triggered": false,
		"created_at": Time.get_unix_time_from_system(),
	}

	var alerts: Array = state.get("alerts", [])
	alerts.push_front(alert)
	while alerts.size() > MAX_ALERTS:
		alerts.pop_back()
	state["alerts"] = alerts
	_state_by_device[_clean(device_id)] = state
	_touch_ledger()
	AchievementsScript.bump("crypto_alerts_set")
	return alert.duplicate(true)

static func remove_alert(device_id: String, alert_id: String) -> bool:
	var state:= _device_state(device_id)
	if state.is_empty():
		return false

	var alerts: Array = state.get("alerts", [])
	for index in range(alerts.size() - 1, -1, -1):
		var alert: Dictionary = alerts[index]
		if str(alert.get("id", "")) != alert_id:
			continue

		alerts.remove_at(index)
		state["alerts"] = alerts
		_state_by_device[_clean(device_id)] = state
		_touch_ledger()
		return true
	return false

static func get_trades(device_id: String) -> Array:
	var raw = _device_state(device_id).get("trades", [])
	return raw.duplicate(true) if typeof(raw) == TYPE_ARRAY else []

static func get_news(device_id: String) -> Array:
	var raw = _device_state(device_id).get("news", [])
	return raw.duplicate(true) if typeof(raw) == TYPE_ARRAY else []

static func get_trade_count(device_id: String) -> int:
	return get_trades(device_id).size()

static func get_best_trade(device_id: String) -> Dictionary:
	var best:= {}
	for trade in get_trades(device_id):
		if str(trade.get("side", "")) != "sell":
			continue
		if best.is_empty() or float(trade.get("realized", 0.0)) > float(best.get("realized", 0.0)):
			best = trade
	return best

static func get_worst_trade(device_id: String) -> Dictionary:
	var worst:= {}
	for trade in get_trades(device_id):
		if str(trade.get("side", "")) != "sell":
			continue
		if worst.is_empty() or float(trade.get("realized", 0.0)) < float(worst.get("realized", 0.0)):
			worst = trade
	return worst

static func get_win_rate(device_id: String) -> float:
	var wins:= 0
	var closed:= 0
	for trade in get_trades(device_id):
		if str(trade.get("side", "")) != "sell":
			continue
		closed += 1
		if float(trade.get("realized", 0.0)) > 0.0:
			wins += 1
	return 0.0 if closed == 0 else float(wins) / float(closed) * 100.0

static func format_price(price: float) -> String:

	if price >= 1000.0:
		return "%.0f" % price
	if price >= 1.0:
		return "%.2f" % price
	return "%.4f" % price

static func format_quantity(quantity: float) -> String:
	if quantity >= 1000.0:
		return "%.2f" % quantity
	if quantity >= 1.0:
		return "%.4f" % quantity
	return "%.6f" % quantity

static func format_compact(value: float) -> String:
	var magnitude:= absf(value)
	if magnitude >= 1000000000.0:
		return "%.2fB" % (value / 1000000000.0)
	if magnitude >= 1000000.0:
		return "%.2fM" % (value / 1000000.0)
	if magnitude >= 1000.0:
		return "%.1fK" % (value / 1000.0)
	return "%.2f" % value

const GROUP_SPACE_CHARS:= [" ", "\u00a0", "\u202f"]

# Parser nominal ramah locale untuk input pengguna (layar Crypto).
# - Dua jenis pemisah (mis. 1,240.60 / 1.240,60): pemisah terakhir = desimal, lainnya = ribuan.
# - Satu jenis pemisah: pola grup ribuan (1.000 / 1,000 / 24,680 / 1.234.567) = ribuan;
#   1-2 digit di belakang (0,5 / 24,68) = desimal; spasi selalu pemisah ribuan.
# - Input tidak valid (huruf, tanda minus, pemisah menggantung/ganda) menghasilkan 0.0.
static func parse_amount_text(text: String, language_id: String = "") -> float:
	var compact:= text.strip_edges()
	for space_char in GROUP_SPACE_CHARS:
		compact = compact.replace(str(space_char), "")
	if compact.is_empty():
		return 0.0

	for index in range(compact.length()):
		if "0123456789.,".find(compact[index]) < 0:
			return 0.0
	if compact.contains("..") or compact.contains(",,") or compact.contains(".,") or compact.contains(",."):
		return 0.0

	var dots:= compact.count(".")
	var commas:= compact.count(",")
	if dots == 0 and commas == 0:
		return compact.to_float()

	var locale_separators:= _locale_separators(language_id)
	var decimal_separator:= str(locale_separators[0])
	var group_separator:= str(locale_separators[1])

	if dots > 0 and commas > 0:
		var last_index:= maxi(compact.rfind("."), compact.rfind(","))
		var decimal_char:= compact[last_index]
		var group_char:= "," if decimal_char == "." else "."
		var integer_text:= compact.substr(0, last_index)
		var fraction_text:= compact.substr(last_index + 1)
		if fraction_text.is_empty() or not _has_valid_grouping(integer_text, group_char):
			return 0.0
		return ("%s.%s" % [integer_text.replace(group_char, ""), fraction_text]).to_float()

	var separator:= "." if dots > 0 else ","
	var count:= dots + commas
	if count > 1:
		if not _has_valid_grouping(compact, separator):
			return 0.0
		return compact.replace(separator, "").to_float()

	var split_index:= compact.rfind(separator)
	var integer_part:= compact.substr(0, split_index)
	var fraction_part:= compact.substr(split_index + 1)
	if fraction_part.is_empty():
		return 0.0
	var leading_zero:= integer_part.is_empty() or integer_part.lstrip("0").is_empty()
	if leading_zero or fraction_part.length() <= 2:
		var whole:= "0" if integer_part.is_empty() else integer_part
		return ("%s.%s" % [whole, fraction_part]).to_float()
	if fraction_part.length() == 3 and _has_valid_grouping(compact, separator):
		return compact.replace(separator, "").to_float()
	if separator == group_separator:
		return 0.0
	if separator == decimal_separator:
		return ("%s.%s" % [integer_part, fraction_part]).to_float()
	return 0.0

static func _locale_separators(language_id: String) -> Array:
	var language:= language_id.strip_edges().to_lower().replace("-", "_")
	if language == "id" or language.begins_with("es") or language.begins_with("pt"):
		return [",", "."]
	if language.begins_with("fr"):
		return [",", " "]
	return [".", ","]

static func _has_valid_grouping(text: String, separator: String) -> bool:
	var groups:= text.split(separator)
	if groups.size() < 2:
		return false
	if groups[0].is_empty() or groups[0].length() > 3:
		return false
	for index in range(1, groups.size()):
		if groups[index].length() != 3:
			return false
	return true

static func get_save_data() -> Dictionary:
	var data:= _state_by_device.duplicate(true)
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
	_state_by_device = _absorb_second_lines(DeviceStateStore.import_table(data))
	_touch_ledger()

static func restore_devices(device_ids: Array, state_by_phone: Dictionary) -> void:
	_state_by_device = _absorb_second_lines(
		DeviceStateStore.restore_devices(_state_by_device, device_ids, state_by_phone))
	_touch_ledger()

static func forget_devices(device_ids: Array) -> void:
	_state_by_device = DeviceStateStore.forget_devices(_state_by_device, device_ids)
	_touch_ledger()

static func _absorb_second_lines(table: Dictionary) -> Dictionary:
	var merged:= table.duplicate(true)
	for raw_line in SECOND_LINE_OWNER.keys():
		var line:= str(raw_line)
		if not merged.has(line):
			continue

		var stray: Variant = merged.get(line, null)
		merged.erase(line)
		if typeof(stray) != TYPE_DICTIONARY:
			continue

		var owner:= str(SECOND_LINE_OWNER[line])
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

	result["trades"] = _merge_log(result.get("trades", []), extra.get("trades", []), MAX_TRADES)
	result["news"] = _merge_log(result.get("news", []), extra.get("news", []), MAX_NEWS)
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

static func _get_market(device_id: String, coin_id: String) -> Dictionary:
	var markets: Dictionary = _device_state(device_id).get("markets", {})
	var market = markets.get(coin_id, null)
	if typeof(market) == TYPE_DICTIONARY:
		return market

	return {
		"price": float(COINS.get(coin_id, {}).get("start_price", 0.0)),
		"candles": [],
		"candle_progress": 0,
	}

static func _make_initial_market(coin_id: String) -> Dictionary:
	var start_price:= float(COINS.get(coin_id, {}).get("start_price", 1.0))
	var volatility:= float(COINS.get(coin_id, {}).get("volatility", 0.008))
	var drift:= DRIFT_RATIO * volatility

	var market:= {
		"price": start_price,
		"candles": [],
		"candle_progress": 0,
		"bias": 0.0,
		"bias_ticks": 0,
	}
	var price:= start_price
	for step in range(SEED_CANDLES * CANDLE_TICKS):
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

	if candles.is_empty() or progress >= CANDLE_TICKS:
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

	while candles.size() > CANDLE_COUNT:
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

static func _process_orders(device_id: String) -> void:
	var state:= _device_state(device_id)
	var orders: Array = state.get("orders", [])
	if orders.is_empty():
		return

	var changed:= false
	for index in range(orders.size()):
		var order: Dictionary = orders[index]
		if str(order.get("status", "")) != "open":
			continue

		var coin_id:= str(order.get("coin_id", ""))
		var price:= get_price(device_id, coin_id)
		if price <= 0.0 or not _order_triggers(order, price):
			continue

		var side:= str(order.get("side", ""))
		var size:= float(order.get("size", 0.0))
		var symbol:= get_coin_symbol(coin_id)
		if side == "buy":
			var spend:= snappedf(size, 0.01)
			if spend <= 0.0 or not WalletState.can_afford(device_id, spend):
				order["status"] = "rejected"
				order["closed_at"] = Time.get_unix_time_from_system()
				orders[index] = order
				changed = true
				_notify(TextCatalogScript.ui_text("crypto.notify.order_rejected", "Order rejected"), TextCatalogScript.ui_text("crypto.notify.no_funds", "Not enough money for %s.") % symbol)
				continue

			var quantity:= buy(device_id, coin_id, spend)
			if quantity <= 0.0:
				continue

			WalletState.debit(device_id, spend, "Crypto buy", symbol, "auto order")
			order["status"] = "filled"
			AchievementsScript.bump("crypto_orders_filled")
			order["filled_price"] = price
			order["filled_quantity"] = quantity
			order["closed_at"] = Time.get_unix_time_from_system()
			orders[index] = order
			changed = true
			_notify(TextCatalogScript.ui_text("crypto.notify.order_filled", "Order filled"), TextCatalogScript.ui_text("crypto.notify.bought_body", "Bought %s %s at %s.") % [format_quantity(quantity), symbol, format_price(price)])
		else:
			var held:= get_holding(device_id, coin_id)
			var quantity_to_sell:= minf(size, held)
			if quantity_to_sell <= 0.0:
				order["status"] = "rejected"
				order["closed_at"] = Time.get_unix_time_from_system()
				orders[index] = order
				changed = true
				_notify(TextCatalogScript.ui_text("crypto.notify.order_rejected", "Order rejected"), TextCatalogScript.ui_text("crypto.notify.no_position", "No position left on %s.") % symbol)
				continue

			var proceeds:= snappedf(sell(device_id, coin_id, quantity_to_sell), 0.01)
			if proceeds <= 0.0:
				continue

			WalletState.credit(device_id, proceeds, "Crypto sell", symbol, "auto order")
			order["status"] = "filled" if quantity_to_sell + 1e-06 >= size else "partially_filled"
			AchievementsScript.bump("crypto_orders_filled")
			order["filled_price"] = price
			order["filled_quantity"] = quantity_to_sell
			order["closed_at"] = Time.get_unix_time_from_system()
			orders[index] = order
			changed = true
			if str(order["status"]) == "filled":
				_notify(TextCatalogScript.ui_text("crypto.notify.order_filled", "Order filled"), TextCatalogScript.ui_text("crypto.notify.sold_body", "Sold %s %s at %s.") % [format_quantity(quantity_to_sell), symbol, format_price(price)])
			else:
				_notify(TextCatalogScript.ui_text("crypto.notify.order_partial", "Order partially filled"), TextCatalogScript.ui_text("crypto.notify.partial_body", "Only %s %s remained available.") % [format_quantity(quantity_to_sell), symbol])

	if changed:
		state["orders"] = orders
		_state_by_device[_clean(device_id)] = state
		_touch_ledger()

static func _order_triggers(order: Dictionary, price: float) -> bool:
	var trigger:= float(order.get("trigger_price", 0.0))
	var side:= str(order.get("side", ""))
	var order_type:= str(order.get("type", "limit"))
	if order_type == "limit":
		return price <= trigger if side == "buy" else price >= trigger

	return price >= trigger if side == "buy" else price <= trigger

static func _process_alerts(device_id: String) -> void:
	var state:= _device_state(device_id)
	var alerts: Array = state.get("alerts", [])
	if alerts.is_empty():
		return

	var changed:= false
	for index in range(alerts.size()):
		var alert: Dictionary = alerts[index]
		if bool(alert.get("triggered", false)):
			continue

		var coin_id:= str(alert.get("coin_id", ""))
		var price:= get_price(device_id, coin_id)
		var target:= float(alert.get("price", 0.0))
		var reached:= price >= target if str(alert.get("direction", "above")) == "above" else price <= target
		if not reached:
			continue

		alert["triggered"] = true
		alert["triggered_at"] = Time.get_unix_time_from_system()
		alerts[index] = alert
		changed = true
		_notify(TextCatalogScript.ui_text("crypto.notify.price_alert", "Price alert"), TextCatalogScript.ui_text("crypto.notify.price_alert_body", "%s reached %s.") % [get_coin_symbol(coin_id), format_price(price)])

	if changed:
		state["alerts"] = alerts
		_state_by_device[_clean(device_id)] = state
		_touch_ledger()

static func _roll_news(device_id: String, state: Dictionary, steps: int) -> void:

	var chance:= 1.0 - pow(1.0 - NEWS_CHANCE_PER_TICK, float(maxi(steps, 1)))
	if _random_unit() > chance:
		return

	var coin_ids:= COINS.keys()
	var coin_id:= str(coin_ids[_random_index(coin_ids.size())])
	var template: Dictionary = NEWS_TEMPLATES[_random_index(NEWS_TEMPLATES.size())]

	var markets: Dictionary = state.get("markets", {})
	var market: Dictionary = markets.get(coin_id, _make_initial_market(coin_id))
	market["bias"] = float(template.get("bias", 0.0))
	market["bias_ticks"] = NEWS_BIAS_TICKS
	markets[coin_id] = market
	state["markets"] = markets

	var news: Array = state.get("news", [])
	news.push_front({
		"id": _make_id("news"),
		"coin_id": coin_id,
		"key": str(template.get("key", "")),
		"text": str(template.get("text", "%s")) % get_coin_name(coin_id),
		"bias": float(template.get("bias", 0.0)),
		"time": Time.get_unix_time_from_system(),
	})
	while news.size() > MAX_NEWS:
		news.pop_back()
	state["news"] = news
	_state_by_device[_clean(device_id)] = state
	_touch_ledger()

static func _log_trade(device_id: String, coin_id: String, side: String, quantity: float, price: float, value: float, fee: float, realized: float) -> void:
	var state:= _device_state(device_id)
	if state.is_empty():
		return

	var trades: Array = state.get("trades", [])
	trades.push_front({
		"id": _make_id("trade"),
		"coin_id": coin_id,
		"side": side,
		"quantity": quantity,
		"price": price,
		"value": value,
		"fee": fee,
		"realized": realized,
		"time": Time.get_unix_time_from_system(),
	})
	while trades.size() > MAX_TRADES:
		trades.pop_back()
	state["trades"] = trades
	_state_by_device[_clean(device_id)] = state
	AchievementsScript.bump("crypto_trades")
	AchievementsScript.bump("crypto_fees_paid", fee)
	if side == "sell":
		AchievementsScript.record_max("crypto_best_trade_profit", realized)
		AchievementsScript.record_max("crypto_worst_trade_loss", - realized)

static func _notify(title: String, body: String) -> void:
	StoryContext.push_notification({
		"title": title,
		"body": body,
		"app_id": "crypto",
	})

static func _device_state(device_id: String) -> Dictionary:
	var clean_device_id:= _clean(device_id)
	if clean_device_id.is_empty():
		return {}

	if not _state_by_device.has(clean_device_id):
		_state_by_device[clean_device_id] = {}

	var state: Dictionary = _state_by_device.get(clean_device_id, {})
	if not state.has("markets") or typeof(state.get("markets")) != TYPE_DICTIONARY:
		var markets:= {}
		for coin_id in COINS.keys():
			markets[coin_id] = _make_initial_market(str(coin_id))
		state["markets"] = markets
	else:

		var markets: Dictionary = state.get("markets", {})
		for coin_id in COINS.keys():
			var market = markets.get(coin_id, null)
			if typeof(market) != TYPE_DICTIONARY:
				markets[coin_id] = _make_initial_market(str(coin_id))
				continue

			var candles = market.get("candles", [])
			if typeof(candles) == TYPE_ARRAY and not candles.is_empty():
				continue

			var restored:= _make_market_at(str(coin_id), float(market.get("price", 0.0)))
			restored["bias"] = float(market.get("bias", 0.0))
			restored["bias_ticks"] = int(market.get("bias_ticks", 0))
			markets[coin_id] = restored
		state["markets"] = markets
	if not state.has("holdings") or typeof(state.get("holdings")) != TYPE_DICTIONARY:
		state["holdings"] = {}
	if not state.has("average_costs") or typeof(state.get("average_costs")) != TYPE_DICTIONARY:
		state["average_costs"] = {}
	if not state.has("orders") or typeof(state.get("orders")) != TYPE_ARRAY:
		state["orders"] = []
	if not state.has("alerts") or typeof(state.get("alerts")) != TYPE_ARRAY:
		state["alerts"] = []
	if not state.has("trades") or typeof(state.get("trades")) != TYPE_ARRAY:
		state["trades"] = []
	if not state.has("news") or typeof(state.get("news")) != TYPE_ARRAY:
		state["news"] = []
	if not state.has("watchlist") or typeof(state.get("watchlist")) != TYPE_ARRAY:
		state["watchlist"] = []
	if not state.has("realized_pnl"):
		state["realized_pnl"] = 0.0
	if not state.has("fees_paid"):
		state["fees_paid"] = 0.0
	if not state.has("last_tick"):
		state["last_tick"] = 0.0

	_state_by_device[clean_device_id] = state
	return state

static func _random_normal() -> float:
	_ensure_rng()
	var u1:= maxf(_rng.randf(), 1e-06)
	var u2:= _rng.randf()
	return sqrt( - 2.0 * log(u1)) * cos(TAU * u2)

static func _random_unit() -> float:
	_ensure_rng()
	return _rng.randf()

static func _random_index(size: int) -> int:
	_ensure_rng()
	return 0 if size <= 0 else _rng.randi_range(0, size - 1)

static func _ensure_rng() -> void:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.randomize()

static func _make_id(prefix: String) -> String:
	_ensure_rng()
	return "%s_%d_%d" % [prefix, int(Time.get_unix_time_from_system()), _rng.randi_range(1000, 9999)]

static func _clean(device_id: String) -> String:
	var clean:= device_id.strip_edges()
	return str(SECOND_LINE_OWNER.get(clean, clean))
