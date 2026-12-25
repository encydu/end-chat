extends RefCounted
# R4: pembacaan state Crypto (watchlist, holding/portofolio, posisi, order, trade,
# berita) yang murni read-only, dipisah verbatim dari crypto_state.gd. Semua
# mutasi state (toggle_watched, buy/sell, place_order, alert, tick) tetap di
# crypto_state.gd.

const CryptoState = preload("res://src/domain/crypto_state.gd")

static func get_watchlist(device_id: String) -> Array:
	var raw = CryptoState._device_state(device_id).get("watchlist", [])
	return raw.duplicate(true) if typeof(raw) == TYPE_ARRAY else []

static func is_watched(device_id: String, coin_id: String) -> bool:
	return get_watchlist(device_id).has(coin_id)

static func get_holding(device_id: String, coin_id: String) -> float:
	var holdings: Dictionary = CryptoState._device_state(device_id).get("holdings", {})
	return float(holdings.get(coin_id, 0.0))

static func get_average_cost(device_id: String, coin_id: String) -> float:
	var costs: Dictionary = CryptoState._device_state(device_id).get("average_costs", {})
	return float(costs.get(coin_id, 0.0))

static func get_holding_value(device_id: String, coin_id: String) -> float:
	return get_holding(device_id, coin_id) * CryptoState.get_price(device_id, coin_id)

static func get_portfolio_value(device_id: String) -> float:
	var total:= 0.0
	for coin_id in CryptoState.COINS.keys():
		total += get_holding_value(device_id, str(coin_id))
	return total

static func get_invested_value(device_id: String) -> float:
	var total:= 0.0
	for coin_id in CryptoState.COINS.keys():
		total += get_holding(device_id, str(coin_id)) * get_average_cost(device_id, str(coin_id))
	return total

static func get_profit_loss(device_id: String, coin_id: String) -> float:
	var quantity:= get_holding(device_id, coin_id)
	if quantity <= 0.0:
		return 0.0
	return quantity * (CryptoState.get_price(device_id, coin_id) - get_average_cost(device_id, coin_id))

static func get_profit_loss_percent(device_id: String, coin_id: String) -> float:
	var cost:= get_average_cost(device_id, coin_id)
	if cost <= 0.0:
		return 0.0
	return (CryptoState.get_price(device_id, coin_id) / cost - 1.0) * 100.0

static func get_total_profit_loss(device_id: String) -> float:
	var total:= 0.0
	for coin_id in CryptoState.COINS.keys():
		total += get_profit_loss(device_id, str(coin_id))
	return total

static func get_realized_profit_loss(device_id: String) -> float:
	return float(CryptoState._device_state(device_id).get("realized_pnl", 0.0))

static func get_fees_paid(device_id: String) -> float:
	return float(CryptoState._device_state(device_id).get("fees_paid", 0.0))

static func get_positions(device_id: String) -> Array:
	var positions:= []
	for raw_coin_id in CryptoState.COINS.keys():
		var coin_id:= str(raw_coin_id)
		var quantity:= get_holding(device_id, coin_id)
		if quantity <= 0.0:
			continue

		positions.append({
			"coin_id": coin_id,
			"quantity": quantity,
			"average_cost": get_average_cost(device_id, coin_id),
			"price": CryptoState.get_price(device_id, coin_id),
			"value": get_holding_value(device_id, coin_id),
			"profit": get_profit_loss(device_id, coin_id),
			"profit_percent": get_profit_loss_percent(device_id, coin_id),
		})
	positions.sort_custom( func(left, right) -> bool:
		return float(left.get("value", 0.0)) > float(right.get("value", 0.0))
	)
	return positions

static func get_trades(device_id: String) -> Array:
	var raw = CryptoState._device_state(device_id).get("trades", [])
	return raw.duplicate(true) if typeof(raw) == TYPE_ARRAY else []

static func get_news(device_id: String) -> Array:
	var raw = CryptoState._device_state(device_id).get("news", [])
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

static func get_orders(device_id: String, only_open: bool = true) -> Array:
	var raw = CryptoState._device_state(device_id).get("orders", [])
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
