extends RefCounted
# R4: pembangun panel layar Crypto (toolbar, panel pasar, panel tengah/chart header,
# panel bawah/tab, tiket order, status bar) dipisah verbatim dari crypto_screen.gd.
# Layar tetap punya method bernama sama yang mendelegasikan ke sini; seluruh state
# (host) dibaca/ditulis lewat parameter host.

const EndChatTheme = preload("res://src/presentation/endchat_theme.gd")
const CryptoStateScript = preload("res://src/domain/crypto_state.gd")
const ChartScript = preload("res://src/apps/crypto_chart.gd")
const DisplayMode = preload("res://src/services/display_mode.gd")

static func build_toolbar(host) -> Control:
	var bar:= PanelContainer.new()
	bar.add_theme_stylebox_override("panel", host._panel_style(host.PANEL_BG, 0))
	bar.custom_minimum_size = Vector2(0, 96)

	var margin:= UiKit.pad(bar, 22, 10, 22, 10)

	var row:= HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 20)
	row.add_theme_constant_override("v_separation", 8)
	margin.add_child(row)

	var identity:= UiKit.column(row, 0, false, true)
	identity.add_child(host._make_label(host._text("crypto.terminal", "Crypto"), 32, host.TEXT_PRIMARY))
	host._clock_label = host._make_label("", 20, host.TEXT_MUTED)
	identity.add_child(host._clock_label)

	row.add_child(host._make_vertical_rule())

	host._portfolio_label = host._make_label("", 27, host.TEXT_PRIMARY)
	row.add_child(host._make_metric(host._text("crypto.portfolio", "Portfolio"), host._portfolio_label, 19))
	host._cash_label = host._make_label("", 27, host.TEXT_PRIMARY)
	row.add_child(host._make_metric(host._text("crypto.cash", "Cash"), host._cash_label, 19))
	host._total_label = host._make_label("", 27, host.TEXT_PRIMARY)
	row.add_child(host._make_metric(host._text("crypto.net_worth", "Total"), host._total_label, 19))
	host._unrealized_label = host._make_label("", 27, host.TEXT_PRIMARY)
	row.add_child(host._make_metric(host._text("crypto.unrealized", "P/L"), host._unrealized_label, 19))

	var spacer:= Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	if not DisplayMode.is_phone():
		host._widget_button = host._make_segment_button("")
		host._widget_button.custom_minimum_size.x = 245.0
		host._widget_button.add_theme_font_size_override("font_size", 21)
		host._widget_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		host._widget_button.pressed.connect(host._on_widget_pressed)
		row.add_child(host._widget_button)
		host._refresh_widget_button()

	return bar

static func build_market_panel(host) -> Control:
	var panel:= PanelContainer.new()
	panel.custom_minimum_size = Vector2(host._market_panel_width(), 0)
	panel.add_theme_stylebox_override("panel", host._panel_style(host.PANEL_BG, 0))

	var column:= UiKit.column(panel, 12, false)

	var header:= MarginContainer.new()
	header.add_theme_constant_override("margin_left", 18)
	header.add_theme_constant_override("margin_right", 18)
	header.add_theme_constant_override("margin_top", 14)
	column.add_child(header)

	var header_row:= UiKit.column(header, 12, false)
	header_row.add_child(host._make_label(host._text("crypto.markets", "Markets"), 26, host.TEXT_PRIMARY))

	host._market_search_field = LineEdit.new()
	host._market_search_field.placeholder_text = host._text("crypto.search", "Search a coin")
	host._market_search_field.add_theme_font_size_override("font_size", 22)
	EndChatTheme.apply_line_edit(host._market_search_field)
	host._market_search_field.text_changed.connect(host._on_market_search_changed)
	header_row.add_child(host._market_search_field)

	var filters:= HFlowContainer.new()
	filters.add_theme_constant_override("h_separation", 8)
	filters.add_theme_constant_override("v_separation", 8)
	header_row.add_child(filters)
	host._filter_buttons.clear()
	for filter in host.MARKET_FILTERS:
		var filter_id:= str(filter.get("id", ""))
		var button: Button = host._make_segment_button(host._text(str(filter.get("key", "")), str(filter.get("label", ""))))
		button.add_theme_font_size_override("font_size", 22)

		match filter_id:
			"all":
				button.custom_minimum_size.x = 100.0
			"watchlist":
				button.custom_minimum_size.x = 124.0
			_:
				button.custom_minimum_size.x = 140.0
		button.pressed.connect(host._on_market_filter_pressed.bind(filter_id))
		filters.add_child(button)
		host._filter_buttons[filter_id] = button

	var columns_row:= MarginContainer.new()
	columns_row.add_theme_constant_override("margin_left", 18)
	columns_row.add_theme_constant_override("margin_right", 18)
	column.add_child(columns_row)

	var legend:= UiKit.row(columns_row, 10)
	var legend_name: Label = host._make_label(host._text("crypto.column_market", "Market"), 20, host.TEXT_MUTED)
	legend_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	legend.add_child(legend_name)

	var legend_values: Label = host._make_label("%s · %s" % [
		host._text("crypto.column_price", "Price"),
		host._text("crypto.column_change", "Chg."),
	], 20, host.TEXT_MUTED)
	legend_values.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	legend_values.custom_minimum_size = Vector2(host.MARKET_VALUES_WIDTH, 0)
	host._market_legend_values = legend_values
	legend.add_child(legend_values)

	column.add_child(host._make_rule())

	var scroll:= UiKit.scroll(column)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._market_list = UiKit.column(scroll, 0)

	host._build_market_rows()
	return panel

static func build_market_rows(host) -> void:
	host._market_rows.clear()
	UiKit.clear(host._market_list)

	for raw_coin_id in CryptoStateScript.get_coin_ids():
		var coin_id:= str(raw_coin_id)
		var button:= Button.new()
		button.custom_minimum_size = Vector2(0, 108)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(host._select_coin.bind(coin_id))
		host._market_list.add_child(button)

		var content:= UiKit.row(button, 12)
		content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		content.offset_left = 18.0
		content.offset_right = -18.0
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var badge: Control = host._make_coin_badge(coin_id)
		content.add_child(badge)

		var names:= VBoxContainer.new()
		names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		names.custom_minimum_size = Vector2(host.MARKET_NAME_MIN_WIDTH, 0)
		names.add_theme_constant_override("separation", 2)
		names.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(names)
		var name_label: Label = host._make_label(CryptoStateScript.get_coin_name(coin_id), 24, host.TEXT_PRIMARY)
		name_label.clip_text = true
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		names.add_child(name_label)
		# B6: saldo koin (mis. "515.6579 DGX") tidak boleh dipotong elipsis saat kolom nama
		# menyempit di desktop_min; label membungkus ke baris kedua agar teks utuh.
		var holding_label: Label = host._make_label("", 21, host.TEXT_MUTED)
		holding_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		names.add_child(holding_label)

		var spark:= Control.new()
		spark.custom_minimum_size = Vector2(host.MARKET_SPARK_WIDTH, 46)
		spark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spark.draw.connect(host._draw_sparkline.bind(spark, coin_id))
		content.add_child(spark)

		var values:= VBoxContainer.new()
		values.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		values.custom_minimum_size = Vector2(host.MARKET_VALUES_WIDTH, 0)
		values.add_theme_constant_override("separation", 2)
		values.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(values)
		var price_label: Label = host._make_label("", 24, host.TEXT_PRIMARY)
		price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		values.add_child(price_label)
		var change_label: Label = host._make_label("", 22, host.TEXT_MUTED)
		change_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		values.add_child(change_label)

		host._market_rows[coin_id] = {
			"button": button,
			"price": price_label,
			"change": change_label,
			"holding": holding_label,
			"spark": spark,
			"values": values,
			"names": names,
			"badge": badge,
		}

	host._apply_market_metrics()

static func build_center_panel(host) -> Control:
	var column:= VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 0)

	column.add_child(host._build_chart_header())
	column.add_child(host._make_rule())

	var chart_holder:= MarginContainer.new()
	chart_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chart_holder.add_theme_constant_override("margin_left", 22)
	chart_holder.add_theme_constant_override("margin_right", 14)
	chart_holder.add_theme_constant_override("margin_top", 16)
	chart_holder.add_theme_constant_override("margin_bottom", 8)
	column.add_child(chart_holder)

	host._chart = ChartScript.new()
	host._chart.custom_minimum_size = Vector2(0, host._chart_height())
	host._chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chart_holder.add_child(host._chart)

	column.add_child(host._make_rule())
	host._center_column = column
	host._bottom_panel = host._build_bottom_panel()
	column.add_child(host._bottom_panel)
	return column

static func build_chart_header(host) -> Control:
	var margin:= MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 14)

	var column:= UiKit.column(margin, 14, false)

	var title_row:= UiKit.flow(column, 18, 12)
	var identity:= UiKit.column(title_row, 0, false, true)
	host._coin_name_label = host._make_label("", 36, host.TEXT_PRIMARY)
	identity.add_child(host._coin_name_label)
	host._coin_symbol_label = host._make_label("", 25, host.TEXT_MUTED)
	identity.add_child(host._coin_symbol_label)

	var prices:= UiKit.column(title_row, 0, false, true)
	host._price_label = host._make_label("", 44, host.TEXT_PRIMARY)
	prices.add_child(host._price_label)
	host._change_label = host._make_label("", 24, host.UP_GREEN)
	prices.add_child(host._change_label)

	var stats:= HFlowContainer.new()
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stats.add_theme_constant_override("h_separation", 26)
	stats.add_theme_constant_override("v_separation", 10)
	title_row.add_child(stats)
	for stat in [
		{"id": "high", "label": host._text("crypto.stat_high", "High")},
		{"id": "low", "label": host._text("crypto.stat_low", "Low")},
	]:
		var value_label: Label = host._make_label("", 26, host.TEXT_PRIMARY)
		stats.add_child(host._make_metric(str(stat["label"]), value_label, 23))
		host._stat_labels[str(stat["id"])] = value_label

	host._watch_button = host._make_segment_button(host._text("crypto.watch", "Watch"))
	host._watch_button.custom_minimum_size.x = 104.0
	host._watch_button.add_theme_font_size_override("font_size", 22)
	host._watch_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host._watch_button.pressed.connect(host._on_watch_pressed)
	title_row.add_child(host._watch_button)

	var controls:= HFlowContainer.new()
	controls.add_theme_constant_override("h_separation", 10)
	controls.add_theme_constant_override("v_separation", 10)
	column.add_child(controls)

	host._timeframe_buttons.clear()
	for timeframe in CryptoStateScript.get_timeframes():
		var timeframe_id:= str(timeframe.get("id", ""))
		var button: Button = host._make_segment_button(str(timeframe.get("label", timeframe_id)))
		button.custom_minimum_size.x = 68.0
		button.add_theme_font_size_override("font_size", 22)
		button.pressed.connect(host._select_timeframe.bind(timeframe_id))
		controls.add_child(button)
		host._timeframe_buttons[timeframe_id] = button

	var spacer:= Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(spacer)

	return margin

static func build_bottom_panel(host) -> Control:
	var panel:= VBoxContainer.new()
	panel.custom_minimum_size = Vector2(0, host._bottom_panel_height())
	panel.add_theme_constant_override("separation", 0)

	var tabs_margin:= UiKit.pad(panel, 22, 12, 22, 8)

	var tabs:= HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 8)
	tabs.add_theme_constant_override("v_separation", 8)
	tabs_margin.add_child(tabs)

	host._bottom_tab_buttons.clear()
	for tab in host.BOTTOM_TABS:
		var tab_id:= str(tab.get("id", ""))
		var button: Button = host._make_segment_button(host._text(str(tab.get("key", "")), str(tab.get("label", ""))))
		button.custom_minimum_size.x = maxf(84.0, float(button.text.length()) * 12.0 + 28.0)
		button.pressed.connect(host._select_bottom_tab.bind(tab_id))
		tabs.add_child(button)
		host._bottom_tab_buttons[tab_id] = button

	var scroll:= ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL

	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	panel.add_child(scroll)
	DragScroll.attach(scroll)
	DragScroll.attach(scroll, Callable(), true)

	var content_margin:= MarginContainer.new()
	content_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_margin.add_theme_constant_override("margin_left", 22)
	content_margin.add_theme_constant_override("margin_right", 22)
	content_margin.add_theme_constant_override("margin_bottom", 18)
	scroll.add_child(content_margin)

	host._bottom_content = VBoxContainer.new()
	host._bottom_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._bottom_content.add_theme_constant_override("separation", 0)
	content_margin.add_child(host._bottom_content)

	return panel

static func build_ticket_panel(host) -> Control:
	var panel:= PanelContainer.new()
	panel.custom_minimum_size = Vector2(host._ticket_panel_width(), 0)
	panel.add_theme_stylebox_override("panel", host._panel_style(host.PANEL_BG, 0))

	var scroll:= ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	DragScroll.attach(scroll)
	panel.add_child(scroll)

	var margin:= MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	scroll.add_child(margin)
	host._ticket_content = margin

	var column:= UiKit.column(margin, 16)

	column.add_child(host._make_label(host._text("crypto.order_ticket", "Place an order"), 30, host.TEXT_PRIMARY))

	var sides:= UiKit.row(column, 10)
	host._side_buttons.clear()
	for side in [
		{"id": "buy", "label": host._text("crypto.buy", "Buy")},
		{"id": "sell", "label": host._text("crypto.sell", "Sell")},
	]:
		var button: Button = host._make_segment_button(str(side["label"]))
		button.custom_minimum_size = Vector2(0, 74)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 27)
		button.pressed.connect(host._select_side.bind(str(side["id"])))
		sides.add_child(button)
		host._side_buttons[str(side["id"])] = button

	var types:= UiKit.row(column, 8)
	host._type_buttons.clear()
	for order_type in [
		{"id": "market", "label": host._text("crypto.order_market", "Market")},
		{"id": "limit", "label": host._text("crypto.order_limit", "Limit")},
		{"id": "stop", "label": host._text("crypto.order_stop", "Stop")},
	]:
		var button: Button = host._make_segment_button(str(order_type["label"]))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(host._select_order_type.bind(str(order_type["id"])))
		types.add_child(button)
		host._type_buttons[str(order_type["id"])] = button

	host._amount_caption = host._make_label("", 25, host.TEXT_MUTED)
	host._amount_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(host._amount_caption)

	host._amount_field = LineEdit.new()

	host._amount_field.placeholder_text = host._text("crypto.amount_hint", "0.00  or  25%")
	host._amount_field.add_theme_font_size_override("font_size", 30)
	EndChatTheme.apply_line_edit(host._amount_field)
	host._amount_field.text_changed.connect(host._on_amount_changed)
	host._amount_field.text_submitted.connect(host._on_amount_submitted)
	column.add_child(host._amount_field)

	var percents:= UiKit.row(column, 8)
	for step in host.PERCENT_STEPS:
		var label: String = host._text("crypto.max", "Max") if float(step) >= 1.0 else "%d%%" % int(round(float(step) * 100.0))
		var button: Button = host._make_segment_button(label)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(host._apply_percent.bind(float(step)))
		percents.add_child(button)

	host._trigger_row = VBoxContainer.new()
	host._trigger_row.add_theme_constant_override("separation", 8)
	column.add_child(host._trigger_row)
	host._trigger_row.add_child(host._make_label(host._text("crypto.trigger_price", "Trigger price"), 25, host.TEXT_MUTED))
	host._trigger_field = LineEdit.new()
	host._trigger_field.placeholder_text = "0"
	host._trigger_field.add_theme_font_size_override("font_size", 28)
	EndChatTheme.apply_line_edit(host._trigger_field)
	host._trigger_field.text_changed.connect(host._on_trigger_changed)
	host._trigger_row.add_child(host._trigger_field)

	var summary_card:= PanelContainer.new()
	summary_card.add_theme_stylebox_override("panel", host._panel_style(host.CARD_BG, EndChatTheme.CORNER_MEDIUM, 18))
	column.add_child(summary_card)

	var summary:= UiKit.column(summary_card, 8, false)
	for entry in [
		{"id": "price", "label": host._text("crypto.summary_price", "Price used")},
		{"id": "quantity", "label": host._text("crypto.summary_quantity", "Estimated quantity")},
		{"id": "fee", "label": host._text("crypto.summary_fee", "Fee")},
		{"id": "total", "label": host._text("crypto.summary_total", "Total")},
	]:
		var row:= UiKit.row(summary, 12)
		var caption: Label = host._make_label(str(entry["label"]), 25, host.TEXT_MUTED)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# P1-08: label ringkasan membungkus baris, bukan dipotong elipsis.
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(caption)

		var value: Label = host._make_label("—", 24, host.TEXT_PRIMARY)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.size_flags_horizontal = Control.SIZE_SHRINK_END
		row.add_child(value)
		host._summary_labels[str(entry["id"])] = value

	host._confirm_button = Button.new()
	host._confirm_button.custom_minimum_size = Vector2(0, 84)
	host._confirm_button.add_theme_font_size_override("font_size", 28)
	host._confirm_button.pressed.connect(host._on_confirm_pressed)
	EndChatTheme.apply_accent_button(host._confirm_button, host.BUY_COLOR)
	column.add_child(host._confirm_button)

	host._status_label = host._make_label("", 25, host.ACCENT)
	host._status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(host._status_label)

	column.add_child(host._make_rule())

	column.add_child(host._make_label(host._text("crypto.your_position", "Your position"), 26, host.TEXT_PRIMARY))
	host._position_summary = host._make_label("", 25, host.TEXT_MUTED)
	host._position_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(host._position_summary)

	return panel

static func build_status_bar(host) -> Control:
	var bar:= PanelContainer.new()
	bar.custom_minimum_size = Vector2(0, 54)
	bar.add_theme_stylebox_override("panel", host._panel_style(host.PANEL_BG, 0))

	var margin:= MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 26)
	margin.add_theme_constant_override("margin_right", 26)
	bar.add_child(margin)

	host._status_bar_label = host._make_label("", 24, host.TEXT_MUTED)
	host._status_bar_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	margin.add_child(host._status_bar_label)
	return bar
