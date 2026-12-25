extends RefCounted
# R4: panel bawah layar Crypto (tabel posisi/order/riwayat, panel alert, feed berita)
# dipisah verbatim dari crypto_screen.gd. Layar tetap punya method bernama sama
# yang mendelegasikan ke sini; seluruh state (host) dibaca/ditulis lewat parameter host.

const EndChatTheme = preload("res://src/presentation/endchat_theme.gd")
const CryptoStateScript = preload("res://src/domain/crypto_state.gd")
const WalletStateScript = preload("res://src/domain/wallet_state.gd")

static func build_positions_table(host, device_id: String, currency: String) -> void:
	var positions:= CryptoStateScript.get_positions(device_id)
	if positions.is_empty():
		host._bottom_content.add_child(host._make_empty_label(host._text("crypto.empty_positions", "No open position. Buy a coin to see it here.")))
		return

	host._bottom_content.add_child(host._make_table_header([
		{"text": host._text("crypto.column_market", "Market"), "expand": true},
		{"text": host._text("crypto.column_quantity", "Quantity"), "width": 200.0},
		{"text": host._text("crypto.column_value", "Value"), "width": 200.0},
		{"text": host._text("crypto.column_result", "Result"), "width": 230.0},
		{"text": "", "width": 130.0},
	]))

	for position in positions:
		var coin_id:= str(position.get("coin_id", ""))
		var profit:= float(position.get("profit", 0.0))
		var row: HBoxContainer = host._make_table_row()
		host._bottom_content.add_child(row)
		row.add_child(host._make_cell(CryptoStateScript.get_coin_name(coin_id), 0.0, host.TEXT_PRIMARY, true))
		row.add_child(host._make_cell(CryptoStateScript.format_quantity(float(position.get("quantity", 0.0))), 200.0))
		row.add_child(host._make_cell(WalletStateScript.format_amount(float(position.get("value", 0.0)), currency), 200.0))
		row.add_child(host._make_cell(
			"%s (%s%.2f%%)" % [
				WalletStateScript.format_signed_amount(profit, currency),
				"+" if float(position.get("profit_percent", 0.0)) >= 0.0 else "",
				float(position.get("profit_percent", 0.0)),
			],
			230.0,
			host.UP_GREEN if profit >= 0.0 else host.DOWN_RED
		))

		var actions:= HBoxContainer.new()
		host._track_table_width(actions, 130.0)
		row.add_child(actions)
		var close_button: Button = host._make_segment_button(host._text("crypto.close_position", "Close"))
		host._fit_button_width(close_button)
		close_button.pressed.connect(host._close_position.bind(coin_id))
		actions.add_child(close_button)

static func build_orders_table(host, device_id: String, currency: String) -> void:
	var orders:= CryptoStateScript.get_orders(device_id, false)
	if orders.is_empty():
		host._bottom_content.add_child(host._make_empty_label(host._text("crypto.empty_orders", "No order yet. Pick “Limit” or “Stop” in the ticket to place one.")))
		return

	var header:= UiKit.row(host._bottom_content, 12)
	var cancel_all: Button = host._make_segment_button(host._text("crypto.cancel_all", "Cancel all"))
	host._fit_button_width(cancel_all)
	cancel_all.pressed.connect(host._on_cancel_all_orders)
	header.add_child(cancel_all)
	var spacer:= Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)

	host._bottom_content.add_child(host._make_table_header([
		{"text": host._text("crypto.column_market", "Market"), "expand": true},
		{"text": host._text("crypto.column_side", "Side"), "width": 240.0},
		{"text": host._text("crypto.column_trigger", "Trigger"), "width": 220.0},
		{"text": host._text("crypto.column_size", "Size"), "width": 220.0},
		{"text": host._text("crypto.column_status", "Status"), "width": 200.0},
		{"text": "", "width": 150.0},
	]))

	for order in orders:
		var coin_id:= str(order.get("coin_id", ""))
		var side:= str(order.get("side", ""))
		var status:= str(order.get("status", "open"))
		var row: HBoxContainer = host._make_table_row()
		host._bottom_content.add_child(row)
		row.add_child(host._make_cell(CryptoStateScript.get_coin_name(coin_id), 0.0, host.TEXT_PRIMARY, true))
		row.add_child(host._make_cell(
			"%s · %s" % [
				host._text("crypto.buy", "Buy") if side == "buy" else host._text("crypto.sell", "Sell"),
				host._text("crypto.order_limit", "Limit") if str(order.get("type", "")) == "limit" else host._text("crypto.order_stop", "Stop"),
			],
			240.0,
			host.UP_GREEN if side == "buy" else host.DOWN_RED
		))
		row.add_child(host._make_cell(CryptoStateScript.format_price(float(order.get("trigger_price", 0.0))), 220.0))
		row.add_child(host._make_cell(
			WalletStateScript.format_amount(float(order.get("size", 0.0)), currency) if side == "buy"\
			else "%s %s" % [CryptoStateScript.format_quantity(float(order.get("size", 0.0))), CryptoStateScript.get_coin_symbol(coin_id)],
			220.0
		))
		row.add_child(host._make_cell(host._order_status_label(status), 200.0, host._order_status_color(status)))

		var actions:= HBoxContainer.new()
		host._track_table_width(actions, 150.0)
		row.add_child(actions)
		if status == "open":
			var cancel: Button = host._make_segment_button(host._text("common.cancel", "Cancel"))
			host._fit_button_width(cancel)
			cancel.pressed.connect(host._on_cancel_order.bind(str(order.get("id", ""))))
			actions.add_child(cancel)

static func build_history_table(host, device_id: String, currency: String) -> void:
	var trades:= CryptoStateScript.get_trades(device_id)
	if trades.is_empty():
		host._bottom_content.add_child(host._make_empty_label(host._text("crypto.empty_history", "No trade yet.")))
		return

	host._bottom_content.add_child(host._make_table_header([
		{"text": host._text("crypto.column_market", "Market"), "expand": true},
		{"text": host._text("crypto.column_side", "Side"), "width": 160.0},
		{"text": host._text("crypto.column_quantity", "Quantity"), "width": 220.0},
		{"text": host._text("crypto.column_value", "Value"), "width": 200.0},
		{"text": host._text("crypto.column_result", "Result"), "width": 200.0},
	]))

	for trade in trades:
		var coin_id:= str(trade.get("coin_id", ""))
		var side:= str(trade.get("side", ""))
		var realized:= float(trade.get("realized", 0.0))
		var row: HBoxContainer = host._make_table_row()
		host._bottom_content.add_child(row)
		row.add_child(host._make_cell(CryptoStateScript.get_coin_name(coin_id), 0.0, host.TEXT_PRIMARY, true))
		row.add_child(host._make_cell(
			host._text("crypto.buy", "Buy") if side == "buy" else host._text("crypto.sell", "Sell"),
			160.0,
			host.UP_GREEN if side == "buy" else host.DOWN_RED
		))
		row.add_child(host._make_cell("%s %s" % [
			CryptoStateScript.format_quantity(float(trade.get("quantity", 0.0))),
			CryptoStateScript.get_coin_symbol(coin_id),
		], 220.0))
		row.add_child(host._make_cell(WalletStateScript.format_amount(float(trade.get("value", 0.0)), currency), 200.0))
		row.add_child(host._make_cell(
			"—" if side == "buy" else WalletStateScript.format_signed_amount(realized, currency),
			200.0,
			host.TEXT_MUTED if side == "buy" else (host.UP_GREEN if realized >= 0.0 else host.DOWN_RED)
		))

static func build_alerts_panel(host, device_id: String, currency: String) -> void:
	# P0-01..05: HFlowContainer membungkus tombol ke baris berikutnya saat kolom tengah
	# sempit (desktop_min), jadi tombol selebar teksnya tidak mendorong scroll horizontal.
	var form:= UiKit.flow(host._bottom_content, 12, 8)

	var caption: Label = host._make_label("%s %s" % [
		host._text("crypto.alert_on", "Alert on"),
		CryptoStateScript.get_coin_symbol(host._selected_coin_id),
	], 24, host.TEXT_PRIMARY)
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	form.add_child(caption)

	host._alert_field = LineEdit.new()
	host._track_table_width(host._alert_field, 280.0)
	host._alert_field.placeholder_text = CryptoStateScript.format_price(CryptoStateScript.get_price(device_id, host._selected_coin_id))
	host._alert_field.add_theme_font_size_override("font_size", 24)
	EndChatTheme.apply_line_edit(host._alert_field)
	host._alert_field.text_submitted.connect(host._on_alert_submitted)
	form.add_child(host._alert_field)

	var add_button: Button = host._make_segment_button(host._text("crypto.add_alert", "Add the alert"))
	host._fit_button_width(add_button)
	add_button.pressed.connect(host._on_add_alert)
	form.add_child(add_button)

	var spacer:= Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(spacer)

	var alerts:= CryptoStateScript.get_alerts(device_id, false)
	if alerts.is_empty():
		host._bottom_content.add_child(host._make_empty_label(host._text("crypto.empty_alerts", "No alert. The game warns you as soon as the target price is hit, even with the app closed.")))
		return

	host._bottom_content.add_child(host._make_table_header([
		{"text": host._text("crypto.column_market", "Market"), "expand": true},
		{"text": host._text("crypto.column_direction", "Direction"), "width": 200.0},
		{"text": host._text("crypto.column_price", "Price"), "width": 220.0},
		{"text": host._text("crypto.column_status", "Status"), "width": 220.0},
		{"text": "", "width": 190.0},
	]))

	for alert in alerts:
		var coin_id:= str(alert.get("coin_id", ""))
		var triggered:= bool(alert.get("triggered", false))
		var row: HBoxContainer = host._make_table_row()
		host._bottom_content.add_child(row)
		row.add_child(host._make_cell(CryptoStateScript.get_coin_name(coin_id), 0.0, host.TEXT_PRIMARY, true))
		row.add_child(host._make_cell(
			host._text("crypto.above", "Above") if str(alert.get("direction", "")) == "above" else host._text("crypto.below", "Below"),
			200.0
		))
		row.add_child(host._make_cell(CryptoStateScript.format_price(float(alert.get("price", 0.0))), 220.0))
		row.add_child(host._make_cell(
			host._text("crypto.alert_triggered", "Triggered") if triggered else host._text("crypto.alert_armed", "Armed"),
			220.0,
			host.TEXT_MUTED if triggered else EndChatTheme.YELLOW
		))

		var actions:= HBoxContainer.new()
		host._track_table_width(actions, 190.0)
		row.add_child(actions)
		var remove: Button = host._make_segment_button(host._text("crypto.remove", "Remove"))
		host._fit_button_width(remove)
		remove.pressed.connect(host._on_remove_alert.bind(str(alert.get("id", ""))))
		actions.add_child(remove)

static func build_news_panel(host, device_id: String) -> void:
	var news:= CryptoStateScript.get_news(device_id)
	if news.is_empty():
		host._bottom_content.add_child(host._make_empty_label(host._text("crypto.empty_news", "The feed is quiet. Headlines arrive on their own and push the market for a few minutes.")))
		return

	for item in news:
		var coin_id:= str(item.get("coin_id", ""))
		var bias:= float(item.get("bias", 0.0))
		var row: HBoxContainer = host._make_table_row()
		host._bottom_content.add_child(row)

		var badge: Label = host._make_label(CryptoStateScript.get_coin_symbol(coin_id), 25, CryptoStateScript.get_coin_color(coin_id))
		host._track_table_width(badge, 120.0)
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(badge)

		var text: Label = host._make_label(host._news_text(item), 24, host.TEXT_PRIMARY)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(text)

		row.add_child(host._make_cell(
			host._text("crypto.news_bullish", "Bullish") if bias >= 0.0 else host._text("crypto.news_bearish", "Bearish"),
			200.0,
			host.UP_GREEN if bias >= 0.0 else host.DOWN_RED
		))

static func news_text(host, item: Dictionary) -> String:
	var pattern: String = host._text(str(item.get("key", "")), "")
	if not pattern.contains("%s"):
		return str(item.get("text", ""))
	return pattern % CryptoStateScript.get_coin_name(str(item.get("coin_id", "")))

static func order_status_label(host, status: String) -> String:
	match status:
		"open":
			return host._text("crypto.status_open", "Pending")
		"filled":
			return host._text("crypto.status_filled", "Filled")
		"partially_filled":
			return host._text("crypto.status_partially_filled", "Partially filled")
		"cancelled":
			return host._text("crypto.status_cancelled", "Cancelled")
		_:
			return host._text("crypto.status_rejected", "Rejected")

static func order_status_color(host, status: String) -> Color:
	match status:
		"open":
			return EndChatTheme.YELLOW
		"filled":
			return host.UP_GREEN
		"partially_filled":
			return EndChatTheme.YELLOW
		"cancelled":
			return host.TEXT_MUTED
		_:
			return host.DOWN_RED
