extends Control

const ChevronScript = preload("res://src/presentation/chevron.gd")

const CryptoStateScript = preload("res://src/domain/crypto_state.gd")
const WalletStateScript = preload("res://src/domain/wallet_state.gd")
const EndChatTheme = preload("res://src/presentation/endchat_theme.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")
const DisplayMode = preload("res://src/services/display_mode.gd")
const ChartScript = preload("res://src/apps/crypto_chart.gd")

const TEXT_PRIMARY:= EndChatTheme.LABEL
const TEXT_SECONDARY:= EndChatTheme.LABEL_SECONDARY
const TEXT_MUTED:= EndChatTheme.LABEL_TERTIARY
const PANEL_BG:= EndChatTheme.SURFACE
const CARD_BG:= EndChatTheme.SURFACE_RAISED
const RULE:= EndChatTheme.SEPARATOR
const UP_GREEN:= EndChatTheme.GREEN
const DOWN_RED:= EndChatTheme.RED
const BUY_COLOR:= Color(0.153, 0.502, 0.235, 1.0)
const SELL_COLOR:= EndChatTheme.RED_FILL
const ACCENT:= EndChatTheme.BLUE_TEXT

const REFRESH_INTERVAL:= 0.25
const STATUS_SECONDS:= 4.0
const PERCENT_STEPS:= [0.25, 0.5, 0.75, 1.0]

const SIDE_PANEL_RATIO:= 0.15
const SIDE_PANEL_MIN_WIDTH:= 320.0
const SIDE_PANEL_MAX_WIDTH:= 1050.0
const TICKET_PANEL_RATIO:= 0.21
const TICKET_PANEL_MIN_WIDTH:= 340.0
const TICKET_PANEL_MAX_WIDTH:= 1050.0

const CENTER_PANEL_MIN_WIDTH:= 720.0

const MEDIUM_TICKET_FACTOR:= 0.86

const SPLITTER_GRAB_WIDTH:= 34.0

const SPLITTER_GRIP_DOTS:= 3
const SPLITTER_GRIP_SPACING:= 16.0
const SPLITTER_GRIP_LENGTH:= 9.0

const WIDE_LAYOUT_WIDTH:= 1700.0

const MEDIUM_LAYOUT_WIDTH:= 1400.0

const CHROME_HEIGHT:= 480.0
const CHART_FREE_SHARE:= 0.55
const CHART_MIN_HEIGHT:= 150.0
const CHART_MAX_HEIGHT:= 460.0
const BOTTOM_FREE_SHARE:= 0.45
const BOTTOM_PANEL_MIN_HEIGHT:= 140.0
const BOTTOM_PANEL_MAX_HEIGHT:= 560.0

const TABLE_SCALE_MIN:= 0.52
const TABLE_SEPARATION:= 12.0

const TABLE_NAME_WIDTH:= 230.0

const SCROLLBAR_WIDTH:= 20.0

const DESIGN_FORM_WIDTH:= 900.0

const TABLE_FONT_SCALE_MIN:= 0.90
const TABLE_FIT_FONT_FLOOR:= 18

const DESIGN_MARKET_WIDTH:= 540.0
const MARKET_SCALE_MIN:= 0.62

const MARKET_SPARK_MIN_WIDTH:= 455.0

const MARKET_VALUES_WIDTH:= 152.0
const MARKET_SPARK_WIDTH:= 104.0

const MARKET_NAME_MIN_WIDTH:= 150.0
const MARKET_BADGE_WIDTH:= 62.0
const MARKET_BADGE_MIN_WIDTH:= 46.0

const BOTTOM_TABS:= [
	{"id": "positions", "key": "crypto.tab.positions", "label": "Positions"},
	{"id": "orders", "key": "crypto.tab.orders", "label": "Orders"},
	{"id": "history", "key": "crypto.tab.history", "label": "History"},
	{"id": "alerts", "key": "crypto.tab.alerts", "label": "Alerts"},
	{"id": "news", "key": "crypto.tab.news", "label": "News"},
]

const MARKET_FILTERS:= [
	{"id": "all", "key": "crypto.filter.all", "label": "All"},
	{"id": "watchlist", "key": "crypto.filter.watchlist", "label": "Watched"},
	{"id": "positions", "key": "crypto.filter.positions", "label": "Positions"},
]

@onready var root: VBoxContainer = %Root

var _selected_coin_id:= ""
var _timeframe_id:= CryptoStateScript.DEFAULT_TIMEFRAME
var _order_side:= "buy"
var _order_type:= "market"
var _bottom_tab:= "positions"
var _market_filter:= "all"
var _market_search:= ""
var _built:= false
var _refresh_timer:= 0.0
var _status_timer:= 0.0

const DRAWER_SECTIONS:= [
	{"id": "markets", "key": "crypto.phone_tab.markets", "label": "Markets"},
	{"id": "book", "key": "crypto.phone_tab.book", "label": "Portfolio"},
]
const DRAWER_WIDTH_RATIO:= 0.86
const DRAWER_HANDLE_WIDTH:= 56.0

var _phone_stack: Control
var _phone_scroll: ScrollContainer
var _phone_column: VBoxContainer
var _drawer: PanelContainer
var _drawer_host: VBoxContainer
var _drawer_scrim: ColorRect
var _drawer_handle: Button
var _drawer_arrow: Control
var _drawer_buttons: Dictionary = {}
var _drawer_tween: Tween
var _drawer_section:= "markets"
var _drawer_open:= false
var _ticket_content: Control
var _bottom_panel: Control
var _center_column: VBoxContainer
var _last_layout_mode:= ""
var _dragged_splitter:= ""
var _last_revision:= -1
var _last_ledger_revision:= -1
var _last_bottom_signature:= ""

var _columns: VBoxContainer
var _desktop_market_split: HSplitContainer
var _desktop_content_split: HSplitContainer
var _market_panel: Control
var _center_panel: Control
var _ticket_panel: Control

var _portfolio_label: Label
var _cash_label: Label
var _total_label: Label
var _unrealized_label: Label
var _status_bar_label: Label
var _clock_label: Label

var _market_search_field: LineEdit
var _market_rows: Dictionary = {}
var _market_list: VBoxContainer
var _market_legend_values: Label
var _filter_buttons: Dictionary = {}

var _table_widths: Array = []

var _table_design_width:= 0.0
var _table_column_count:= 0

var _coin_name_label: Label
var _coin_symbol_label: Label
var _price_label: Label
var _change_label: Label
var _stat_labels: Dictionary = {}
var _chart: Control
var _timeframe_buttons: Dictionary = {}
var _watch_button: Button
var _widget_button: Button

var _side_buttons: Dictionary = {}
var _type_buttons: Dictionary = {}
var _amount_field: LineEdit
var _amount_caption: Label
var _trigger_row: Control
var _trigger_field: LineEdit
var _summary_labels: Dictionary = {}
var _confirm_button: Button
var _status_label: Label
var _position_summary: Label

var _bottom_tab_buttons: Dictionary = {}
var _bottom_content: VBoxContainer
var _alert_field: LineEdit

func get_max_logical_width() -> float:
	return 3600.0

func _ready() -> void:
	EndChatTheme.paint_screen(self, "crypto")
	var coin_ids:= CryptoStateScript.get_coin_ids()
	if not coin_ids.is_empty():
		_selected_coin_id = str(coin_ids[0])
	resized.connect(_apply_layout)

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return

	if _status_timer > 0.0:
		_status_timer -= delta
		if _status_timer <= 0.0 and _status_label != null:
			_status_label.text = ""

	_refresh_timer -= delta
	if _refresh_timer > 0.0:
		return
	_refresh_timer = REFRESH_INTERVAL

	CryptoStateScript.advance_market(DeviceDirectory.current_device_id())
	_update_values()

func refresh() -> void:
	EndChatTheme.paint_screen(self, "crypto")
	CryptoStateScript.advance_market(DeviceDirectory.current_device_id())
	if not _built:
		_build()
		_built = true
	_apply_layout()
	_update_values()
	_refresh_toggle_styles()
	_rebuild_bottom_panel()

func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.ctrl_pressed or event.alt_pressed or event.meta_pressed or event.shift_pressed:
		return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return

	var timeframes:= CryptoStateScript.get_timeframes()
	match event.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4:
			var index: int = int(event.keycode) - int(KEY_1)
			if index < timeframes.size():
				_select_timeframe(str(timeframes[index].get("id", "")))
				get_viewport().set_input_as_handled()
		KEY_B:
			_select_side("buy")
			get_viewport().set_input_as_handled()
		KEY_S:
			_select_side("sell")
			get_viewport().set_input_as_handled()

func _input(event: InputEvent) -> void:
	if _dragged_splitter.is_empty():
		return

	if event is InputEventMouseMotion:

		var local_event: InputEventMouseMotion = make_input_local(event) as InputEventMouseMotion
		if local_event != null:
			_drag_splitter_to(_dragged_splitter, local_event.position.x)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_dragged_splitter = ""
		_redraw_splitters()
		get_viewport().set_input_as_handled()

func _build() -> void:
	UiKit.clear(root)

	root.add_child(_build_toolbar())
	root.add_child(_make_rule())

	_columns = VBoxContainer.new()
	_columns.name = "CryptoBody"
	_columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_columns.add_theme_constant_override("separation", 0)
	root.add_child(_columns)

	_build_phone_stack()

	_market_panel = _build_market_panel()
	_center_panel = _build_center_panel()
	_ticket_panel = _build_ticket_panel()

	root.add_child(_make_rule())
	root.add_child(_build_status_bar())

	_last_layout_mode = ""

func _build_toolbar() -> Control:
	var bar:= PanelContainer.new()
	bar.add_theme_stylebox_override("panel", _panel_style(PANEL_BG, 0))
	bar.custom_minimum_size = Vector2(0, 96)

	var margin:= UiKit.pad(bar, 22, 10, 22, 10)

	var row:= HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 20)
	row.add_theme_constant_override("v_separation", 8)
	margin.add_child(row)

	var identity:= UiKit.column(row, 0, false, true)
	identity.add_child(_make_label(_text("crypto.terminal", "Crypto"), 32, TEXT_PRIMARY))
	_clock_label = _make_label("", 20, TEXT_MUTED)
	identity.add_child(_clock_label)

	row.add_child(_make_vertical_rule())

	_portfolio_label = _make_label("", 27, TEXT_PRIMARY)
	row.add_child(_make_metric(_text("crypto.portfolio", "Portfolio"), _portfolio_label, 19))
	_cash_label = _make_label("", 27, TEXT_PRIMARY)
	row.add_child(_make_metric(_text("crypto.cash", "Cash"), _cash_label, 19))
	_total_label = _make_label("", 27, TEXT_PRIMARY)
	row.add_child(_make_metric(_text("crypto.net_worth", "Total"), _total_label, 19))
	_unrealized_label = _make_label("", 27, TEXT_PRIMARY)
	row.add_child(_make_metric(_text("crypto.unrealized", "P/L"), _unrealized_label, 19))

	var spacer:= Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	if not DisplayMode.is_phone():
		_widget_button = _make_segment_button("")
		_widget_button.custom_minimum_size.x = 245.0
		_widget_button.add_theme_font_size_override("font_size", 21)
		_widget_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_widget_button.pressed.connect(_on_widget_pressed)
		row.add_child(_widget_button)
		_refresh_widget_button()

	return bar

func _on_widget_pressed() -> void:
	UiPreferences.set_crypto_widget_shown( not UiPreferences.get_crypto_widget_shown())
	_refresh_widget_button()
	_apply_widget_preference()

func _refresh_widget_button() -> void:
	if _widget_button == null or not is_instance_valid(_widget_button):
		return
	var shown:= UiPreferences.get_crypto_widget_shown()
	_widget_button.text = _text("crypto.widget_on", "★ Widget on desktop") if shown\
	else _text("crypto.widget_off", "Widget hidden")
	_widget_button.tooltip_text = _text("crypto.widget_help_hide", "Take the widget off the desktop") if shown\
	else _text("crypto.widget_help_show", "Put the widget on the desktop")
	_style_segment(_widget_button, shown)

func _apply_widget_preference() -> void:
	var tree:= get_tree()
	if tree == null or tree.root == null:
		return
	for node in tree.root.find_children("*", "Control", true, false):
		if node.has_method("apply_widget_preference"):
			node.call("apply_widget_preference")

func _build_market_panel() -> Control:
	var panel:= PanelContainer.new()
	panel.custom_minimum_size = Vector2(_market_panel_width(), 0)
	panel.add_theme_stylebox_override("panel", _panel_style(PANEL_BG, 0))

	var column:= UiKit.column(panel, 12, false)

	var header:= MarginContainer.new()
	header.add_theme_constant_override("margin_left", 18)
	header.add_theme_constant_override("margin_right", 18)
	header.add_theme_constant_override("margin_top", 14)
	column.add_child(header)

	var header_row:= UiKit.column(header, 12, false)
	header_row.add_child(_make_label(_text("crypto.markets", "Markets"), 26, TEXT_PRIMARY))

	_market_search_field = LineEdit.new()
	_market_search_field.placeholder_text = _text("crypto.search", "Search a coin")
	_market_search_field.add_theme_font_size_override("font_size", 22)
	EndChatTheme.apply_line_edit(_market_search_field)
	_market_search_field.text_changed.connect(_on_market_search_changed)
	header_row.add_child(_market_search_field)

	var filters:= HFlowContainer.new()
	filters.add_theme_constant_override("h_separation", 8)
	filters.add_theme_constant_override("v_separation", 8)
	header_row.add_child(filters)
	_filter_buttons.clear()
	for filter in MARKET_FILTERS:
		var filter_id:= str(filter.get("id", ""))
		var button:= _make_segment_button(_text(str(filter.get("key", "")), str(filter.get("label", ""))))
		button.add_theme_font_size_override("font_size", 22)

		match filter_id:
			"all":
				button.custom_minimum_size.x = 100.0
			"watchlist":
				button.custom_minimum_size.x = 124.0
			_:
				button.custom_minimum_size.x = 140.0
		button.pressed.connect(_on_market_filter_pressed.bind(filter_id))
		filters.add_child(button)
		_filter_buttons[filter_id] = button

	var columns_row:= MarginContainer.new()
	columns_row.add_theme_constant_override("margin_left", 18)
	columns_row.add_theme_constant_override("margin_right", 18)
	column.add_child(columns_row)

	var legend:= UiKit.row(columns_row, 10)
	var legend_name:= _make_label(_text("crypto.column_market", "Market"), 20, TEXT_MUTED)
	legend_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	legend.add_child(legend_name)

	var legend_values:= _make_label("%s · %s" % [
		_text("crypto.column_price", "Price"),
		_text("crypto.column_change", "Chg."),
	], 20, TEXT_MUTED)
	legend_values.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	legend_values.custom_minimum_size = Vector2(MARKET_VALUES_WIDTH, 0)
	_market_legend_values = legend_values
	legend.add_child(legend_values)

	column.add_child(_make_rule())

	var scroll:= UiKit.scroll(column)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_market_list = UiKit.column(scroll, 0)

	_build_market_rows()
	return panel

func _build_market_rows() -> void:
	_market_rows.clear()
	UiKit.clear(_market_list)

	for raw_coin_id in CryptoStateScript.get_coin_ids():
		var coin_id:= str(raw_coin_id)
		var button:= Button.new()
		button.custom_minimum_size = Vector2(0, 108)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_select_coin.bind(coin_id))
		_market_list.add_child(button)

		var content:= UiKit.row(button, 12)
		content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		content.offset_left = 18.0
		content.offset_right = -18.0
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var badge:= _make_coin_badge(coin_id)
		content.add_child(badge)

		var names:= VBoxContainer.new()
		names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		names.custom_minimum_size = Vector2(MARKET_NAME_MIN_WIDTH, 0)
		names.add_theme_constant_override("separation", 2)
		names.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(names)
		var name_label:= _make_label(CryptoStateScript.get_coin_name(coin_id), 24, TEXT_PRIMARY)
		name_label.clip_text = true
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		names.add_child(name_label)
		# B6: saldo koin (mis. "515.6579 DGX") tidak boleh dipotong elipsis saat kolom nama
		# menyempit di desktop_min; label membungkus ke baris kedua agar teks utuh.
		var holding_label:= _make_label("", 21, TEXT_MUTED)
		holding_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		names.add_child(holding_label)

		var spark:= Control.new()
		spark.custom_minimum_size = Vector2(MARKET_SPARK_WIDTH, 46)
		spark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spark.draw.connect(_draw_sparkline.bind(spark, coin_id))
		content.add_child(spark)

		var values:= VBoxContainer.new()
		values.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		values.custom_minimum_size = Vector2(MARKET_VALUES_WIDTH, 0)
		values.add_theme_constant_override("separation", 2)
		values.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(values)
		var price_label:= _make_label("", 24, TEXT_PRIMARY)
		price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		values.add_child(price_label)
		var change_label:= _make_label("", 22, TEXT_MUTED)
		change_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		values.add_child(change_label)

		_market_rows[coin_id] = {
			"button": button,
			"price": price_label,
			"change": change_label,
			"holding": holding_label,
			"spark": spark,
			"values": values,
			"names": names,
			"badge": badge,
		}

	_apply_market_metrics()

func _build_center_panel() -> Control:
	var column:= VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 0)

	column.add_child(_build_chart_header())
	column.add_child(_make_rule())

	var chart_holder:= MarginContainer.new()
	chart_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chart_holder.add_theme_constant_override("margin_left", 22)
	chart_holder.add_theme_constant_override("margin_right", 14)
	chart_holder.add_theme_constant_override("margin_top", 16)
	chart_holder.add_theme_constant_override("margin_bottom", 8)
	column.add_child(chart_holder)

	_chart = ChartScript.new()
	_chart.custom_minimum_size = Vector2(0, _chart_height())
	_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chart_holder.add_child(_chart)

	column.add_child(_make_rule())
	_center_column = column
	_bottom_panel = _build_bottom_panel()
	column.add_child(_bottom_panel)
	return column

func _build_chart_header() -> Control:
	var margin:= MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 14)

	var column:= UiKit.column(margin, 14, false)

	var title_row:= UiKit.flow(column, 18, 12)
	var identity:= UiKit.column(title_row, 0, false, true)
	_coin_name_label = _make_label("", 36, TEXT_PRIMARY)
	identity.add_child(_coin_name_label)
	_coin_symbol_label = _make_label("", 25, TEXT_MUTED)
	identity.add_child(_coin_symbol_label)

	var prices:= UiKit.column(title_row, 0, false, true)
	_price_label = _make_label("", 44, TEXT_PRIMARY)
	prices.add_child(_price_label)
	_change_label = _make_label("", 24, UP_GREEN)
	prices.add_child(_change_label)

	var stats:= HFlowContainer.new()
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stats.add_theme_constant_override("h_separation", 26)
	stats.add_theme_constant_override("v_separation", 10)
	title_row.add_child(stats)
	for stat in [
		{"id": "high", "label": _text("crypto.stat_high", "High")},
		{"id": "low", "label": _text("crypto.stat_low", "Low")},
	]:
		var value_label:= _make_label("", 26, TEXT_PRIMARY)
		stats.add_child(_make_metric(str(stat["label"]), value_label, 23))
		_stat_labels[str(stat["id"])] = value_label

	_watch_button = _make_segment_button(_text("crypto.watch", "Watch"))
	_watch_button.custom_minimum_size.x = 104.0
	_watch_button.add_theme_font_size_override("font_size", 22)
	_watch_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_watch_button.pressed.connect(_on_watch_pressed)
	title_row.add_child(_watch_button)

	var controls:= HFlowContainer.new()
	controls.add_theme_constant_override("h_separation", 10)
	controls.add_theme_constant_override("v_separation", 10)
	column.add_child(controls)

	_timeframe_buttons.clear()
	for timeframe in CryptoStateScript.get_timeframes():
		var timeframe_id:= str(timeframe.get("id", ""))
		var button:= _make_segment_button(str(timeframe.get("label", timeframe_id)))
		button.custom_minimum_size.x = 68.0
		button.add_theme_font_size_override("font_size", 22)
		button.pressed.connect(_select_timeframe.bind(timeframe_id))
		controls.add_child(button)
		_timeframe_buttons[timeframe_id] = button

	var spacer:= Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(spacer)

	return margin

func _build_bottom_panel() -> Control:
	var panel:= VBoxContainer.new()
	panel.custom_minimum_size = Vector2(0, _bottom_panel_height())
	panel.add_theme_constant_override("separation", 0)

	var tabs_margin:= UiKit.pad(panel, 22, 12, 22, 8)

	var tabs:= HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 8)
	tabs.add_theme_constant_override("v_separation", 8)
	tabs_margin.add_child(tabs)

	_bottom_tab_buttons.clear()
	for tab in BOTTOM_TABS:
		var tab_id:= str(tab.get("id", ""))
		var button:= _make_segment_button(_text(str(tab.get("key", "")), str(tab.get("label", ""))))
		button.custom_minimum_size.x = maxf(84.0, float(button.text.length()) * 12.0 + 28.0)
		button.pressed.connect(_select_bottom_tab.bind(tab_id))
		tabs.add_child(button)
		_bottom_tab_buttons[tab_id] = button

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

	_bottom_content = VBoxContainer.new()
	_bottom_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bottom_content.add_theme_constant_override("separation", 0)
	content_margin.add_child(_bottom_content)

	return panel

func _build_ticket_panel() -> Control:
	var panel:= PanelContainer.new()
	panel.custom_minimum_size = Vector2(_ticket_panel_width(), 0)
	panel.add_theme_stylebox_override("panel", _panel_style(PANEL_BG, 0))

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
	_ticket_content = margin

	var column:= UiKit.column(margin, 16)

	column.add_child(_make_label(_text("crypto.order_ticket", "Place an order"), 30, TEXT_PRIMARY))

	var sides:= UiKit.row(column, 10)
	_side_buttons.clear()
	for side in [
		{"id": "buy", "label": _text("crypto.buy", "Buy")},
		{"id": "sell", "label": _text("crypto.sell", "Sell")},
	]:
		var button:= _make_segment_button(str(side["label"]))
		button.custom_minimum_size = Vector2(0, 74)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 27)
		button.pressed.connect(_select_side.bind(str(side["id"])))
		sides.add_child(button)
		_side_buttons[str(side["id"])] = button

	var types:= UiKit.row(column, 8)
	_type_buttons.clear()
	for order_type in [
		{"id": "market", "label": _text("crypto.order_market", "Market")},
		{"id": "limit", "label": _text("crypto.order_limit", "Limit")},
		{"id": "stop", "label": _text("crypto.order_stop", "Stop")},
	]:
		var button:= _make_segment_button(str(order_type["label"]))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_select_order_type.bind(str(order_type["id"])))
		types.add_child(button)
		_type_buttons[str(order_type["id"])] = button

	_amount_caption = _make_label("", 25, TEXT_MUTED)
	_amount_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_amount_caption)

	_amount_field = LineEdit.new()

	_amount_field.placeholder_text = _text("crypto.amount_hint", "0.00  or  25%")
	_amount_field.add_theme_font_size_override("font_size", 30)
	EndChatTheme.apply_line_edit(_amount_field)
	_amount_field.text_changed.connect(_on_amount_changed)
	_amount_field.text_submitted.connect(_on_amount_submitted)
	column.add_child(_amount_field)

	var percents:= UiKit.row(column, 8)
	for step in PERCENT_STEPS:
		var label:= _text("crypto.max", "Max") if float(step) >= 1.0 else "%d%%" % int(round(float(step) * 100.0))
		var button:= _make_segment_button(label)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_apply_percent.bind(float(step)))
		percents.add_child(button)

	_trigger_row = VBoxContainer.new()
	_trigger_row.add_theme_constant_override("separation", 8)
	column.add_child(_trigger_row)
	_trigger_row.add_child(_make_label(_text("crypto.trigger_price", "Trigger price"), 25, TEXT_MUTED))
	_trigger_field = LineEdit.new()
	_trigger_field.placeholder_text = "0"
	_trigger_field.add_theme_font_size_override("font_size", 28)
	EndChatTheme.apply_line_edit(_trigger_field)
	_trigger_field.text_changed.connect(_on_trigger_changed)
	_trigger_row.add_child(_trigger_field)

	var summary_card:= PanelContainer.new()
	summary_card.add_theme_stylebox_override("panel", _panel_style(CARD_BG, EndChatTheme.CORNER_MEDIUM, 18))
	column.add_child(summary_card)

	var summary:= UiKit.column(summary_card, 8, false)
	for entry in [
		{"id": "price", "label": _text("crypto.summary_price", "Price used")},
		{"id": "quantity", "label": _text("crypto.summary_quantity", "Estimated quantity")},
		{"id": "fee", "label": _text("crypto.summary_fee", "Fee")},
		{"id": "total", "label": _text("crypto.summary_total", "Total")},
	]:
		var row:= UiKit.row(summary, 12)
		var caption:= _make_label(str(entry["label"]), 25, TEXT_MUTED)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# P1-08: label ringkasan membungkus baris, bukan dipotong elipsis.
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(caption)

		var value:= _make_label("—", 24, TEXT_PRIMARY)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.size_flags_horizontal = Control.SIZE_SHRINK_END
		row.add_child(value)
		_summary_labels[str(entry["id"])] = value

	_confirm_button = Button.new()
	_confirm_button.custom_minimum_size = Vector2(0, 84)
	_confirm_button.add_theme_font_size_override("font_size", 28)
	_confirm_button.pressed.connect(_on_confirm_pressed)
	EndChatTheme.apply_accent_button(_confirm_button, BUY_COLOR)
	column.add_child(_confirm_button)

	_status_label = _make_label("", 25, ACCENT)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_status_label)

	column.add_child(_make_rule())

	column.add_child(_make_label(_text("crypto.your_position", "Your position"), 26, TEXT_PRIMARY))
	_position_summary = _make_label("", 25, TEXT_MUTED)
	_position_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_position_summary)

	return panel

func _build_status_bar() -> Control:
	var bar:= PanelContainer.new()
	bar.custom_minimum_size = Vector2(0, 54)
	bar.add_theme_stylebox_override("panel", _panel_style(PANEL_BG, 0))

	var margin:= MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 26)
	margin.add_theme_constant_override("margin_right", 26)
	bar.add_child(margin)

	_status_bar_label = _make_label("", 24, TEXT_MUTED)
	_status_bar_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	margin.add_child(_status_bar_label)
	return bar

func _apply_layout() -> void:
	if not _built or _columns == null:
		return

	var mode:= "narrow" if DisplayMode.is_phone() else "desktop"
	if mode == _last_layout_mode:
		_apply_metrics()
		return
	_last_layout_mode = mode
	_dragged_splitter = ""

	var movable:= [_market_panel, _center_panel, _ticket_panel, _bottom_panel, _phone_stack]
	for panel in movable:
		if panel != null and panel.get_parent() != null:
			panel.get_parent().remove_child(panel)
	for container in [_columns, _phone_column, _drawer_host]:
		for child in container.get_children():
			container.remove_child(child)
			if not movable.has(child):
				child.queue_free()
	_desktop_market_split = null
	_desktop_content_split = null

	match mode:
		"desktop":
			_restore_desktop_panels()
			_build_desktop_split_layout()
		_:

			_columns.add_child(_phone_stack)
			_bottom_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL

			_center_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			_ticket_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			_refresh_ticket_height()
			_phone_column.add_child(_center_panel)
			_phone_column.add_child(_make_rule())
			_phone_column.add_child(_ticket_panel)

			for panel in [_market_panel, _bottom_panel]:
				panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
				_drawer_host.add_child(panel)
			_apply_drawer_section()
			_close_drawer(true)

	_apply_metrics()
	if mode == "desktop":
		call_deferred("_restore_desktop_split_widths")

func _build_desktop_split_layout() -> void:
	_desktop_market_split = _make_desktop_split("MarketsSplit")
	_columns.add_child(_desktop_market_split)

	_market_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_center_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ticket_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_market_panel.size_flags_stretch_ratio = SIDE_PANEL_RATIO
	_desktop_market_split.size_flags_stretch_ratio = 1.0
	_center_panel.size_flags_stretch_ratio = 1.0 - TICKET_PANEL_RATIO
	_ticket_panel.size_flags_stretch_ratio = TICKET_PANEL_RATIO

	_desktop_market_split.add_child(_market_panel)
	_desktop_content_split = _make_desktop_split("ContentSplit")
	_desktop_market_split.add_child(_desktop_content_split)
	_desktop_content_split.add_child(_center_panel)
	_desktop_content_split.add_child(_ticket_panel)

	_desktop_market_split.dragged.connect(_on_desktop_split_dragged)
	_desktop_content_split.dragged.connect(_on_desktop_split_dragged)

func _make_desktop_split(node_name: String) -> HSplitContainer:
	var split:= HSplitContainer.new()
	split.name = node_name
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 18)
	split.dragger_visibility = SplitContainer.DRAGGER_VISIBLE
	split.add_theme_icon_override("grabber", _make_split_grabber(EndChatTheme.SEPARATOR_STRONG))
	split.add_theme_icon_override("grabber_highlight", _make_split_grabber(ACCENT))
	return split

func _make_split_grabber(color: Color) -> Texture2D:
	var image:= Image.create(12, 48, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	for dot_y in [8, 21, 34]:
		for x in range(4, 8):
			for y in range(dot_y, dot_y + 6):
				image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)

func _restore_desktop_split_widths() -> void:
	if _last_layout_mode != "desktop" or _desktop_market_split == null or _desktop_content_split == null:
		return
	var preferred:= _preferred_desktop_panel_widths()

	_desktop_market_split.split_offset += int(round(preferred.x - _market_panel.size.x))
	_desktop_content_split.split_offset -= int(round(preferred.y - _ticket_panel.size.x))
	call_deferred("_remember_desktop_split_widths")

func _on_desktop_split_dragged(_offset: int) -> void:
	call_deferred("_remember_desktop_split_widths")

func _remember_desktop_split_widths() -> void:
	if _last_layout_mode != "desktop" or size.x <= 1.0:
		return
	UiPreferences.set_crypto_market_ratio(_market_panel.size.x / size.x)
	UiPreferences.set_crypto_ticket_ratio(_ticket_panel.size.x / size.x)
	_apply_market_metrics()
	_apply_table_widths()

func _make_splitter(id: String) -> Control:
	var handle:= Control.new()
	handle.name = "Splitter_%s" % id
	handle.custom_minimum_size = Vector2(SPLITTER_GRAB_WIDTH, 0)
	handle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	handle.mouse_filter = Control.MOUSE_FILTER_STOP
	handle.mouse_default_cursor_shape = Control.CURSOR_HSIZE
	handle.draw.connect(_draw_splitter.bind(handle))
	handle.gui_input.connect(_on_splitter_input.bind(id))
	handle.mouse_entered.connect(handle.queue_redraw)
	handle.mouse_exited.connect(handle.queue_redraw)
	return handle

func _draw_splitter(handle: Control) -> void:
	var middle:= floorf(handle.size.x * 0.5)

	var active:= _dragged_splitter != "" or Rect2(Vector2.ZERO, handle.size).has_point(handle.get_local_mouse_position())
	if active:
		handle.draw_rect(Rect2(0.0, 0.0, handle.size.x, handle.size.y), Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.18), true)
	handle.draw_rect(Rect2(middle, 0.0, 1.0, handle.size.y), ACCENT if active else RULE, true)

	var grip_color:= ACCENT if active else EndChatTheme.SEPARATOR_STRONG
	var center_y:= handle.size.y * 0.5
	var first:= center_y - SPLITTER_GRIP_SPACING * float(SPLITTER_GRIP_DOTS - 1) * 0.5
	for index in range(SPLITTER_GRIP_DOTS):
		handle.draw_rect(
			Rect2(middle - 1.0, first + SPLITTER_GRIP_SPACING * float(index), 3.0, SPLITTER_GRIP_LENGTH),
			grip_color,
			true
		)

func _on_splitter_input(event: InputEvent, id: String) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.double_click:

			if id == "market":
				UiPreferences.set_crypto_market_ratio(SIDE_PANEL_RATIO)
			else:
				UiPreferences.set_crypto_ticket_ratio(TICKET_PANEL_RATIO)
			_apply_metrics()
			_redraw_splitters()
			accept_event()
			return
		_dragged_splitter = id if event.pressed else ""
		_redraw_splitters()
		accept_event()

func _drag_splitter_to(id: String, local_x: float) -> void:
	if size.x <= 1.0:
		return

	if id == "market":
		var max_width:= minf(
			SIDE_PANEL_MAX_WIDTH,
			maxf(size.x - _ticket_panel_width() - SPLITTER_GRAB_WIDTH * 2.0 - CENTER_PANEL_MIN_WIDTH, SIDE_PANEL_MIN_WIDTH)
		)
		var width:= clampf(local_x, SIDE_PANEL_MIN_WIDTH, max_width)
		UiPreferences.set_crypto_market_ratio(width / size.x)
	else:

		var max_width:= minf(
			TICKET_PANEL_MAX_WIDTH,
			maxf(size.x - _market_panel_width() - SPLITTER_GRAB_WIDTH * 2.0 - CENTER_PANEL_MIN_WIDTH, TICKET_PANEL_MIN_WIDTH)
		)
		var width:= clampf(size.x - local_x, TICKET_PANEL_MIN_WIDTH, max_width)
		if _last_layout_mode == "medium":
			width /= MEDIUM_TICKET_FACTOR
		UiPreferences.set_crypto_ticket_ratio(width / size.x)
	_apply_metrics()

func _redraw_splitters() -> void:
	if _columns == null:
		return
	for child in _columns.get_children():
		if str(child.name).begins_with("Splitter_"):
			(child as Control).queue_redraw()

func _restore_desktop_panels() -> void:
	for panel in [_market_panel, _center_panel, _ticket_panel, _bottom_panel]:
		panel.visible = true
		panel.size_flags_vertical = Control.SIZE_FILL
	if _bottom_panel.get_parent() != _center_column:
		if _bottom_panel.get_parent() != null:
			_bottom_panel.get_parent().remove_child(_bottom_panel)
		_center_column.add_child(_bottom_panel)

func _market_panel_width() -> float:
	if _last_layout_mode == "desktop" and _market_panel != null and _market_panel.size.x > 1.0:
		return _market_panel.size.x
	return _preferred_desktop_panel_widths().x

func _ticket_panel_width() -> float:
	if _last_layout_mode == "desktop" and _ticket_panel != null and _ticket_panel.size.x > 1.0:
		return _ticket_panel.size.x
	return _preferred_desktop_panel_widths().y

func _preferred_desktop_panel_widths() -> Vector2:
	var market_width:= clampf(
		size.x * UiPreferences.get_crypto_market_ratio(),
		SIDE_PANEL_MIN_WIDTH,
		SIDE_PANEL_MAX_WIDTH
	)
	var ticket_width:= clampf(
		size.x * UiPreferences.get_crypto_ticket_ratio(),
		TICKET_PANEL_MIN_WIDTH,
		TICKET_PANEL_MAX_WIDTH
	)
	if _last_layout_mode == "medium":
		ticket_width = maxf(ticket_width * MEDIUM_TICKET_FACTOR, TICKET_PANEL_MIN_WIDTH)

	var side_room:= maxf(
		size.x - SPLITTER_GRAB_WIDTH * 2.0 - CENTER_PANEL_MIN_WIDTH,
		SIDE_PANEL_MIN_WIDTH + TICKET_PANEL_MIN_WIDTH
	)
	var overflow:= market_width + ticket_width - side_room
	if overflow > 0.0:
		var market_flex:= market_width - SIDE_PANEL_MIN_WIDTH
		var ticket_flex:= ticket_width - TICKET_PANEL_MIN_WIDTH
		var total_flex:= market_flex + ticket_flex
		if total_flex > 0.0:
			market_width -= overflow * market_flex / total_flex
			ticket_width -= overflow * ticket_flex / total_flex

	return Vector2(market_width, ticket_width)

func _free_height() -> float:
	return maxf(size.y - CHROME_HEIGHT, 300.0)

func _chart_height() -> float:
	return clampf(_free_height() * CHART_FREE_SHARE, CHART_MIN_HEIGHT, CHART_MAX_HEIGHT)

func _bottom_panel_height() -> float:
	return clampf(_free_height() * BOTTOM_FREE_SHARE, BOTTOM_PANEL_MIN_HEIGHT, BOTTOM_PANEL_MAX_HEIGHT)

func _bottom_content_width() -> float:

	if _last_layout_mode == "narrow":
		return maxf(size.x * DRAWER_WIDTH_RATIO - 44.0 - SCROLLBAR_WIDTH, 320.0)
	return maxf(
		size.x - _market_panel_width() - _ticket_panel_width() - SPLITTER_GRAB_WIDTH * 2.0 - SCROLLBAR_WIDTH,
		320.0
	)

func _table_scale() -> float:
	if _table_design_width <= 0.0:

		return clampf(_bottom_content_width() / DESIGN_FORM_WIDTH, TABLE_SCALE_MIN, 1.0)
	var room:= _bottom_content_width() - TABLE_NAME_WIDTH - TABLE_SEPARATION * float(_table_column_count)
	return clampf(room / _table_design_width, TABLE_SCALE_MIN, 1.0)

func _market_scale() -> float:
	var width:= size.x if _last_layout_mode == "narrow" else _market_panel_width()
	return clampf(width / DESIGN_MARKET_WIDTH, MARKET_SCALE_MIN, 1.0)

func _set_min_width(control: Control, width: float) -> void:
	if control == null or not is_instance_valid(control):
		return
	if not is_equal_approx(control.custom_minimum_size.x, width):
		control.custom_minimum_size.x = width

func _set_min_height(control: Control, height: float) -> void:
	if control == null or not is_instance_valid(control):
		return
	if not is_equal_approx(control.custom_minimum_size.y, height):
		control.custom_minimum_size.y = height

func _track_table_width(control: Control, design_width: float, design_font: int = 0, min_font: int = 0, fit_text: bool = false, text_width: float = 0.0) -> void:
	if control == null or (design_width <= 0.0 and design_font <= 0):
		return
	_table_widths.append({"node": control, "width": design_width, "font": design_font, "min_font": min_font, "fit_text": fit_text, "text_width": text_width})
	_apply_table_entry(_table_widths[-1], _table_scale())

func _apply_table_entry(entry: Dictionary, scale: float, width_override: float = 0.0) -> void:
	var node: Control = entry.get("node", null)
	if node == null or not is_instance_valid(node):
		return
	var width:= float(entry.get("width", 0.0))
	var resolved_width:= width * scale
	if width > 0.0 and width_override > resolved_width:
		resolved_width = width_override
	if width > 0.0:
		_set_min_width(node, resolved_width)
	var font: int = int(entry.get("font", 0))
	if font > 0:
		# P1-15/P1-16: lantai TABLE_FONT_SCALE_MIN (0.90) + lantai per-entri
		# (judul kolom tabel tidak boleh turun di bawah 25 x 0.64 = 16 px).
		var min_font: int = int(entry.get("min_font", 0))
		var scaled: int = int(round(float(font) * maxf(scale, TABLE_FONT_SCALE_MIN)))
		var resolved: int = maxi(min_font, scaled)
		var text_width: float = float(entry.get("text_width", 0.0))
		if bool(entry.get("fit_text", false)) and text_width > 0.0 and width > 0.0:
			# P1-15/P1-16: di kolom sempit (desktop_min) judul kolom tidak boleh terpotong elipsis;
			# font diturunkan seperlunya, tidak di bawah lantai 18 (18 x 0.64 = 11.52 px >= target caption).
			var avail:= maxf(resolved_width - 0.5, 1.0)
			resolved = clampi(int(floor(float(font) * avail / text_width)), TABLE_FIT_FONT_FLOOR, resolved)
		node.add_theme_font_size_override("font_size", resolved)

func _apply_table_widths() -> void:
	var scale:= _table_scale()
	for index in range(_table_widths.size() - 1, -1, -1):
		var entry: Dictionary = _table_widths[index]
		var node: Control = entry.get("node", null)
		if node == null or not is_instance_valid(node):
			_table_widths.remove_at(index)
			continue
	# B6: nilai uang/kuantitas tidak boleh terpotong elipsis di desktop_min. Bila lebar kolom
	# hasil skala lebih sempit daripada teks pada lantai font 18, kolom dilebarkan seperlunya
	# (header dan sel berbagi lebar desain yang sama supaya tetap sejajar); scroll horizontal
	# panel bawah sudah tersedia bila totalnya melebihi viewport.
	var required_by_width:= {}
	for entry in _table_widths:
		var node: Control = entry.get("node", null)
		if node == null or (node.size_flags_horizontal & Control.SIZE_EXPAND) != 0:
			continue
		var width:= float(entry.get("width", 0.0))
		if width <= 0.0 or not bool(entry.get("fit_text", false)):
			continue
		var text_width:= float(entry.get("text_width", 0.0))
		var font: int = int(entry.get("font", 0))
		if text_width <= 0.0 or font <= 0:
			continue
		var needed:= ceilf(text_width * float(TABLE_FIT_FONT_FLOOR) / float(font)) + 2.0
		if needed > float(required_by_width.get(width, 0.0)):
			required_by_width[width] = needed
	for entry in _table_widths:
		var node: Control = entry.get("node", null)
		var width:= float(entry.get("width", 0.0))
		var expand_column:= node != null and (node.size_flags_horizontal & Control.SIZE_EXPAND) != 0
		var width_override:= float(required_by_width.get(width, 0.0)) if width > 0.0 and not expand_column else 0.0
		_apply_table_entry(entry, scale, width_override)

func _apply_market_metrics() -> void:
	var scale:= _market_scale()

	var show_spark:= _last_layout_mode == "narrow"
	_set_min_width(_market_legend_values, MARKET_VALUES_WIDTH * scale)
	for key in _market_rows.keys():
		var row: Dictionary = _market_rows[key]
		_set_min_width(row.get("values", null), MARKET_VALUES_WIDTH * scale)
		_set_min_width(row.get("names", null), MARKET_NAME_MIN_WIDTH * scale)
		_fit_market_holding(row.get("holding", null))
		var badge: Control = row.get("badge", null)
		if badge != null and is_instance_valid(badge):
			var diameter:= maxf(MARKET_BADGE_WIDTH * scale, MARKET_BADGE_MIN_WIDTH)
			if not is_equal_approx(badge.custom_minimum_size.x, diameter):
				badge.custom_minimum_size = Vector2(diameter, diameter)
		var spark: Control = row.get("spark", null)
		if spark != null and is_instance_valid(spark):
			spark.visible = show_spark
			_set_min_width(spark, MARKET_SPARK_WIDTH * scale)

func _fit_market_holding(control: Control) -> void:
	var label:= control as Label
	if label == null or not is_instance_valid(label):
		return
	var avail:= maxf(MARKET_NAME_MIN_WIDTH * _market_scale() - 2.0, 1.0)
	var text_width:= _label_text_width(label, 21)
	var resolved:= 21
	if text_width > avail:
		resolved = clampi(int(floor(21.0 * avail / text_width)), TABLE_FIT_FONT_FLOOR, 21)
	label.add_theme_font_size_override("font_size", resolved)

func _apply_metrics() -> void:
	if not _built:
		return

	var narrow:= _last_layout_mode == "narrow"
	if narrow:

		_set_min_width(_market_panel, 0.0)
		_set_min_width(_center_panel, 0.0)
		_set_min_width(_ticket_panel, 0.0)
		_set_min_height(_bottom_panel, 0.0)
	else:

		_set_min_width(_market_panel, SIDE_PANEL_MIN_WIDTH)
		_set_min_width(_center_panel, CENTER_PANEL_MIN_WIDTH)
		_set_min_width(_ticket_panel, TICKET_PANEL_MIN_WIDTH)

		_set_min_height(_ticket_panel, 0.0)
		_set_min_height(_bottom_panel, _bottom_panel_height())
	_set_min_height(_chart, _chart_height())

	_apply_market_metrics()
	_apply_table_widths()

func _build_phone_stack() -> void:
	_phone_stack = Control.new()
	_phone_stack.name = "PhoneStack"
	_phone_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_phone_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_phone_stack.clip_contents = true
	_phone_stack.resized.connect(_layout_drawer)

	_phone_scroll = ScrollContainer.new()
	DragScroll.attach(_phone_scroll)
	_phone_scroll.name = "PhoneScroll"
	_phone_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_phone_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_phone_scroll.offset_left = 0.0
	_phone_scroll.offset_top = 0.0

	_phone_scroll.offset_right = - DRAWER_HANDLE_WIDTH
	_phone_scroll.offset_bottom = 0.0
	_phone_stack.add_child(_phone_scroll)

	_phone_column = VBoxContainer.new()
	_phone_column.name = "PhoneColumn"
	_phone_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_phone_column.add_theme_constant_override("separation", 0)
	_phone_scroll.add_child(_phone_column)

	_drawer_scrim = ColorRect.new()
	_drawer_scrim.name = "DrawerScrim"
	_drawer_scrim.color = Color(0.02, 0.03, 0.06, 0.55)
	_drawer_scrim.visible = false
	_drawer_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_drawer_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_drawer_scrim.offset_left = 0.0
	_drawer_scrim.offset_top = 0.0
	_drawer_scrim.offset_right = 0.0
	_drawer_scrim.offset_bottom = 0.0
	_drawer_scrim.gui_input.connect(_on_scrim_input)
	_phone_stack.add_child(_drawer_scrim)

	_drawer = PanelContainer.new()
	_drawer.name = "Drawer"
	_drawer.add_theme_stylebox_override("panel", _panel_style(PANEL_BG, EndChatTheme.CORNER_LARGE, 0))
	_phone_stack.add_child(_drawer)

	var drawer_column:= UiKit.column(_drawer, 0, false)

	var switch_margin:= UiKit.pad(drawer_column, 18, 16, 18, 12)

	var switch_row:= UiKit.row(switch_margin, 8)

	_drawer_buttons.clear()
	for section in DRAWER_SECTIONS:
		var section_id:= str(section.get("id", ""))
		var button:= _make_segment_button(_text(str(section.get("key", "")), str(section.get("label", ""))))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0, 84)
		button.pressed.connect(_select_drawer_section.bind(section_id))
		switch_row.add_child(button)
		_drawer_buttons[section_id] = button

	var close_button:= _make_segment_button(_text("crypto.drawer_close", "Close"))
	close_button.custom_minimum_size = Vector2(150, 84)
	close_button.pressed.connect(_close_drawer)
	switch_row.add_child(close_button)

	drawer_column.add_child(_make_rule())

	_drawer_host = VBoxContainer.new()
	_drawer_host.name = "DrawerHost"
	_drawer_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_drawer_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_drawer_host.add_theme_constant_override("separation", 0)
	drawer_column.add_child(_drawer_host)

	_drawer_handle = Button.new()
	_drawer_handle.name = "DrawerHandle"
	_drawer_handle.focus_mode = Control.FOCUS_NONE
	_drawer_handle.tooltip_text = _text("crypto.drawer_open", "Markets and portfolio")
	_style_segment(_drawer_handle, false)
	_drawer_handle.pressed.connect(_toggle_drawer)
	_phone_stack.add_child(_drawer_handle)

	_drawer_arrow = ChevronScript.new()
	_drawer_arrow.kind = "back"
	_drawer_arrow.color = TEXT_PRIMARY
	_drawer_arrow.thickness = 0.1
	_drawer_arrow.set_anchors_preset(Control.PRESET_FULL_RECT)
	_drawer_arrow.offset_left = 8.0
	_drawer_arrow.offset_top = 0.0
	_drawer_arrow.offset_right = -8.0
	_drawer_arrow.offset_bottom = 0.0
	_drawer_handle.add_child(_drawer_arrow)

func _layout_drawer() -> void:
	if _phone_stack == null or _drawer == null:
		return

	var box:= _phone_stack.size
	if box.x <= 1.0 or box.y <= 1.0:
		return

	var width:= clampf(box.x * DRAWER_WIDTH_RATIO, 320.0, box.x)
	_drawer.size = Vector2(width, box.y)
	_drawer.position = Vector2(box.x - width if _drawer_open else box.x, 0.0)

	var handle_height:= clampf(box.y * 0.24, 180.0, 420.0)
	_drawer_handle.size = Vector2(DRAWER_HANDLE_WIDTH, handle_height)
	_drawer_handle.position = Vector2(
		box.x - DRAWER_HANDLE_WIDTH - (width if _drawer_open else 0.0),
		(box.y - handle_height) * 0.5
	)

func _toggle_drawer() -> void:
	if _drawer_open:
		_close_drawer()
	else:
		_open_drawer()

func _open_drawer() -> void:
	if _drawer_open:
		return

	_drawer_open = true
	_drawer_scrim.visible = true
	_drawer_arrow.kind = "forward"
	_animate_drawer()

func _close_drawer(immediate: bool = false) -> void:
	_drawer_open = false
	if _drawer_scrim != null:
		_drawer_scrim.visible = false
	if _drawer_arrow != null:
		_drawer_arrow.kind = "back"
	if immediate:
		_layout_drawer()
		return
	_animate_drawer()

func _animate_drawer() -> void:
	if _drawer == null or _phone_stack == null:
		return

	var box:= _phone_stack.size
	var width:= clampf(box.x * DRAWER_WIDTH_RATIO, 320.0, box.x)
	var target_x:= box.x - width if _drawer_open else box.x
	var handle_x:= box.x - DRAWER_HANDLE_WIDTH - (width if _drawer_open else 0.0)

	if _drawer_tween != null and _drawer_tween.is_valid():
		_drawer_tween.kill()
	_drawer_tween = UiKit.slide_tween(self)
	_drawer_tween.tween_property(_drawer, "position:x", target_x, 0.22)
	_drawer_tween.tween_property(_drawer_handle, "position:x", handle_x, 0.22)

func _on_scrim_input(event: InputEvent) -> void:
	var button_event:= event as InputEventMouseButton
	if button_event != null and button_event.pressed:
		_close_drawer()

func _select_drawer_section(section_id: String) -> void:
	if _drawer_section == section_id:
		return

	_drawer_section = section_id
	_apply_drawer_section()

func _apply_drawer_section() -> void:
	var panels:= {"markets": _market_panel, "book": _bottom_panel}
	for section_id in panels:
		var panel: Control = panels[section_id]
		if panel != null:
			panel.visible = section_id == _drawer_section
	for section_id in _drawer_buttons:
		_style_segment(_drawer_buttons[section_id], section_id == _drawer_section)

func _update_values() -> void:
	if not _built:
		return

	var device_id:= DeviceDirectory.current_device_id()
	var currency:= _currency()

	var portfolio:= CryptoStateScript.get_portfolio_value(device_id)
	var cash:= WalletStateScript.get_balance(device_id)
	_portfolio_label.text = WalletStateScript.format_amount(portfolio, currency)
	_cash_label.text = WalletStateScript.format_amount(cash, currency)
	_total_label.text = WalletStateScript.format_amount(portfolio + cash, currency)

	var unrealized:= CryptoStateScript.get_total_profit_loss(device_id)
	_unrealized_label.text = WalletStateScript.format_signed_amount(unrealized, currency)
	_unrealized_label.add_theme_color_override("font_color", UP_GREEN if unrealized >= 0.0 else DOWN_RED)

	_clock_label.text = "%s · %s" % [
		Time.get_time_string_from_system().substr(0, 5),
		_text("crypto.live", "live market"),
	]

	_update_market_rows(device_id, currency)
	_update_chart(device_id, currency)
	_update_ticket(device_id, currency)
	_update_status_bar(device_id, currency)

	var ledger_revision:= CryptoStateScript.get_ledger_revision()
	var revision:= CryptoStateScript.get_revision()
	if ledger_revision != _last_ledger_revision:
		_last_ledger_revision = ledger_revision
		_last_revision = revision
		_rebuild_bottom_panel()
	elif revision != _last_revision:
		_last_revision = revision
		if ["positions", "stats"].has(_bottom_tab):
			_rebuild_bottom_panel()

func _update_market_rows(device_id: String, currency: String) -> void:
	for raw_coin_id in _market_rows.keys():
		var coin_id:= str(raw_coin_id)
		var row: Dictionary = _market_rows[coin_id]
		var button: Button = row["button"]
		button.visible = _market_row_visible(device_id, coin_id)
		if not button.visible:
			continue

		var price:= CryptoStateScript.get_price(device_id, coin_id)
		var change:= CryptoStateScript.get_change_percent(device_id, coin_id)
		row["price"].text = "%s%s" % [currency, CryptoStateScript.format_price(price)]
		row["change"].text = "%s%.2f%%" % ["+" if change >= 0.0 else "", change]
		row["change"].add_theme_color_override("font_color", UP_GREEN if change >= 0.0 else DOWN_RED)

		var quantity:= CryptoStateScript.get_holding(device_id, coin_id)
		var watched:= CryptoStateScript.is_watched(device_id, coin_id)
		var parts:= []
		if watched:
			parts.append("★")
		if quantity > 0.0:
			parts.append("%s %s" % [CryptoStateScript.format_quantity(quantity), CryptoStateScript.get_coin_symbol(coin_id)])
		else:
			parts.append(CryptoStateScript.get_coin_symbol(coin_id))
		row["holding"].text = " · ".join(parts)
		_fit_market_holding(row["holding"])

		row["spark"].queue_redraw()

func _market_row_visible(device_id: String, coin_id: String) -> bool:
	if not _market_search.is_empty():
		var haystack:= "%s %s" % [CryptoStateScript.get_coin_name(coin_id), CryptoStateScript.get_coin_symbol(coin_id)]
		if not haystack.to_lower().contains(_market_search):
			return false

	match _market_filter:
		"watchlist":
			return CryptoStateScript.is_watched(device_id, coin_id)
		"positions":
			return CryptoStateScript.get_holding(device_id, coin_id) > 0.0
		_:
			return true

func _update_chart(device_id: String, currency: String) -> void:
	var coin:= CryptoStateScript.get_coin(_selected_coin_id)
	if coin.is_empty():
		return

	_coin_name_label.text = str(coin.get("name", ""))

	var tagline:= _text("crypto.coin.%s" % _selected_coin_id, str(coin.get("tagline", "")))
	_coin_symbol_label.text = "%s · %s" % [str(coin.get("symbol", "")), tagline]

	var price:= CryptoStateScript.get_price(device_id, _selected_coin_id)
	_price_label.text = "%s%s" % [currency, CryptoStateScript.format_price(price)]

	var change:= CryptoStateScript.get_change_percent(device_id, _selected_coin_id)
	_change_label.text = "%s%.2f%% %s" % [
		"+" if change >= 0.0 else "",
		change,
		_text("crypto.on_session", "this session"),
	]
	_change_label.add_theme_color_override("font_color", UP_GREEN if change >= 0.0 else DOWN_RED)

	_stat_labels["high"].text = CryptoStateScript.format_price(CryptoStateScript.get_session_high(device_id, _selected_coin_id))
	_stat_labels["low"].text = CryptoStateScript.format_price(CryptoStateScript.get_session_low(device_id, _selected_coin_id))

	var timeframe:= CryptoStateScript.get_timeframe(_timeframe_id)
	_chart.set_display_options({
		"seconds_per_candle": float(timeframe.get("group", 1)) * float(CryptoStateScript.CANDLE_TICKS),
		"symbol": str(coin.get("symbol", "")),
		"now_label": _text("crypto.now_axis", "now"),
	})
	_chart.set_markers(_build_chart_markers(device_id))
	_chart.set_candles(CryptoStateScript.get_timeframe_candles(device_id, _selected_coin_id, _timeframe_id))

func _refresh_toggle_styles() -> void:
	if not _built:
		return

	var device_id:= DeviceDirectory.current_device_id()
	for timeframe_id in _timeframe_buttons.keys():
		_style_segment(_timeframe_buttons[timeframe_id], str(timeframe_id) == _timeframe_id)
	for filter_id in _filter_buttons.keys():
		_style_segment(_filter_buttons[filter_id], str(filter_id) == _market_filter)
	for side in _side_buttons.keys():
		_style_segment(_side_buttons[side], str(side) == _order_side)
	for order_type in _type_buttons.keys():
		_style_segment(_type_buttons[order_type], str(order_type) == _order_type)
	for tab_id in _bottom_tab_buttons.keys():
		_style_segment(_bottom_tab_buttons[tab_id], str(tab_id) == _bottom_tab)

	var watched:= CryptoStateScript.is_watched(device_id, _selected_coin_id)
	_watch_button.text = _text("crypto.watched", "★ Watched") if watched else _text("crypto.watch", "Watch")
	_style_segment(_watch_button, watched)

	for coin_id in _market_rows.keys():
		_style_list_row(_market_rows[coin_id]["button"], str(coin_id) == _selected_coin_id)

	EndChatTheme.apply_accent_button(_confirm_button, BUY_COLOR if _order_side == "buy" else SELL_COLOR)

func _build_chart_markers(device_id: String) -> Array:
	var markers:= []
	var average_cost:= CryptoStateScript.get_average_cost(device_id, _selected_coin_id)
	if average_cost > 0.0:
		markers.append({
			"price": average_cost,
			"color": EndChatTheme.LABEL_SECONDARY,
			"label": "%s %s" % [_text("crypto.break_even", "Break even"), CryptoStateScript.format_price(average_cost)],
		})

	for order in CryptoStateScript.get_orders(device_id, true):
		if str(order.get("coin_id", "")) != _selected_coin_id:
			continue
		markers.append({
			"price": float(order.get("trigger_price", 0.0)),
			"color": UP_GREEN if str(order.get("side", "")) == "buy" else DOWN_RED,
			"label": "%s %s" % [
				_text("crypto.buy", "Buy") if str(order.get("side", "")) == "buy" else _text("crypto.sell", "Sell"),
				CryptoStateScript.format_price(float(order.get("trigger_price", 0.0))),
			],
		})

	for alert in CryptoStateScript.get_alerts(device_id, true):
		if str(alert.get("coin_id", "")) != _selected_coin_id:
			continue
		markers.append({
			"price": float(alert.get("price", 0.0)),
			"color": EndChatTheme.YELLOW,
			"label": "%s %s" % [_text("crypto.alert", "Alert"), CryptoStateScript.format_price(float(alert.get("price", 0.0)))],
		})
	return markers

func _refresh_ticket_height() -> void:
	if _ticket_panel == null or _ticket_content == null:
		return
	if _last_layout_mode != "narrow":
		return

	var needed:= _ticket_content.get_combined_minimum_size().y
	if needed > 0.0 and not is_equal_approx(_ticket_panel.custom_minimum_size.y, needed):
		_ticket_panel.custom_minimum_size = Vector2(0.0, needed)

func _update_ticket(device_id: String, currency: String) -> void:
	var symbol:= CryptoStateScript.get_coin_symbol(_selected_coin_id)
	_amount_caption.text = "%s (%s)" % [
		_text("crypto.amount_spend", "Amount to invest") if _order_side == "buy" else _text("crypto.amount_withdraw", "Amount to withdraw"),
		currency,
	]
	_trigger_row.visible = _order_type != "market"

	var price:= _effective_price(device_id)
	var amount:= _parse_amount(_amount_field.text, _amount_reference(device_id))
	var quantity:= 0.0
	var total:= 0.0
	var fee:= 0.0
	if _order_side == "buy":
		total = amount
		fee = CryptoStateScript.get_fee(amount)
		quantity = maxf(amount - fee, 0.0) / price if price > 0.0 else 0.0
	else:
		var plan:= _withdrawal_plan(device_id, amount, price)
		quantity = float(plan["quantity"])
		fee = float(plan["fee"])
		total = float(plan["net"])

	_summary_labels["price"].text = "%s%s" % [currency, CryptoStateScript.format_price(price)]
	_summary_labels["quantity"].text = "%s %s" % [CryptoStateScript.format_quantity(quantity), symbol]
	_summary_labels["fee"].text = WalletStateScript.format_amount(fee, currency)
	_summary_labels["total"].text = WalletStateScript.format_amount(total, currency)

	var action_label:= "%s %s" % [
		_text("crypto.buy", "Buy") if _order_side == "buy" else _text("crypto.sell", "Sell"),
		symbol,
	]
	if _order_type != "market":
		action_label = "%s · %s" % [
			action_label,
			_text("crypto.order_limit", "Limit") if _order_type == "limit" else _text("crypto.order_stop", "Stop"),
		]
	_confirm_button.text = action_label

	var held:= CryptoStateScript.get_holding(device_id, _selected_coin_id)
	if held <= 0.0:
		_position_summary.text = _text("crypto.no_position", "No position on this market.")
	else:
		var profit:= CryptoStateScript.get_profit_loss(device_id, _selected_coin_id)
		_position_summary.text = "%s %s · %s\n%s %s (%s%.2f%%)" % [
			CryptoStateScript.format_quantity(held),
			symbol,
			WalletStateScript.format_amount(CryptoStateScript.get_holding_value(device_id, _selected_coin_id), currency),
			_text("crypto.result", "Result"),
			WalletStateScript.format_signed_amount(profit, currency),
			"+" if profit >= 0.0 else "",
			CryptoStateScript.get_profit_loss_percent(device_id, _selected_coin_id),
		]
		_position_summary.add_theme_color_override("font_color", UP_GREEN if profit >= 0.0 else DOWN_RED)

	_refresh_ticket_height()

func _update_status_bar(device_id: String, currency: String) -> void:
	_status_bar_label.text = "%s %.2f %% · %s %d" % [
		_text("crypto.status_fee", "Fee"),
		CryptoStateScript.TRADE_FEE_RATE * 100.0,
		_text("crypto.status_orders", "Pending orders"),
		CryptoStateScript.get_open_order_count(device_id),
	]

func _rebuild_bottom_panel() -> void:
	if _bottom_content == null:
		return

	_table_widths.clear()
	_table_design_width = 0.0
	_table_column_count = 0
	for child in _bottom_content.get_children():
		_bottom_content.remove_child(child)
		child.queue_free()

	_last_ledger_revision = CryptoStateScript.get_ledger_revision()
	_last_revision = CryptoStateScript.get_revision()

	var device_id:= DeviceDirectory.current_device_id()
	var currency:= _currency()
	match _bottom_tab:
		"positions":
			_build_positions_table(device_id, currency)
		"orders":
			_build_orders_table(device_id, currency)
		"history":
			_build_history_table(device_id, currency)
		"alerts":
			_build_alerts_panel(device_id, currency)
		"news":
			_build_news_panel(device_id)

	_apply_table_widths()

func _build_positions_table(device_id: String, currency: String) -> void:
	var positions:= CryptoStateScript.get_positions(device_id)
	if positions.is_empty():
		_bottom_content.add_child(_make_empty_label(_text("crypto.empty_positions", "No open position. Buy a coin to see it here.")))
		return

	_bottom_content.add_child(_make_table_header([
		{"text": _text("crypto.column_market", "Market"), "expand": true},
		{"text": _text("crypto.column_quantity", "Quantity"), "width": 200.0},
		{"text": _text("crypto.column_value", "Value"), "width": 200.0},
		{"text": _text("crypto.column_result", "Result"), "width": 230.0},
		{"text": "", "width": 130.0},
	]))

	for position in positions:
		var coin_id:= str(position.get("coin_id", ""))
		var profit:= float(position.get("profit", 0.0))
		var row:= _make_table_row()
		_bottom_content.add_child(row)
		row.add_child(_make_cell(CryptoStateScript.get_coin_name(coin_id), 0.0, TEXT_PRIMARY, true))
		row.add_child(_make_cell(CryptoStateScript.format_quantity(float(position.get("quantity", 0.0))), 200.0))
		row.add_child(_make_cell(WalletStateScript.format_amount(float(position.get("value", 0.0)), currency), 200.0))
		row.add_child(_make_cell(
			"%s (%s%.2f%%)" % [
				WalletStateScript.format_signed_amount(profit, currency),
				"+" if float(position.get("profit_percent", 0.0)) >= 0.0 else "",
				float(position.get("profit_percent", 0.0)),
			],
			230.0,
			UP_GREEN if profit >= 0.0 else DOWN_RED
		))

		var actions:= HBoxContainer.new()
		_track_table_width(actions, 130.0)
		row.add_child(actions)
		var close_button:= _make_segment_button(_text("crypto.close_position", "Close"))
		_fit_button_width(close_button)
		close_button.pressed.connect(_close_position.bind(coin_id))
		actions.add_child(close_button)

func _build_orders_table(device_id: String, currency: String) -> void:
	var orders:= CryptoStateScript.get_orders(device_id, false)
	if orders.is_empty():
		_bottom_content.add_child(_make_empty_label(_text("crypto.empty_orders", "No order yet. Pick “Limit” or “Stop” in the ticket to place one.")))
		return

	var header:= UiKit.row(_bottom_content, 12)
	var cancel_all:= _make_segment_button(_text("crypto.cancel_all", "Cancel all"))
	_fit_button_width(cancel_all)
	cancel_all.pressed.connect(_on_cancel_all_orders)
	header.add_child(cancel_all)
	var spacer:= Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)

	_bottom_content.add_child(_make_table_header([
		{"text": _text("crypto.column_market", "Market"), "expand": true},
		{"text": _text("crypto.column_side", "Side"), "width": 240.0},
		{"text": _text("crypto.column_trigger", "Trigger"), "width": 220.0},
		{"text": _text("crypto.column_size", "Size"), "width": 220.0},
		{"text": _text("crypto.column_status", "Status"), "width": 200.0},
		{"text": "", "width": 150.0},
	]))

	for order in orders:
		var coin_id:= str(order.get("coin_id", ""))
		var side:= str(order.get("side", ""))
		var status:= str(order.get("status", "open"))
		var row:= _make_table_row()
		_bottom_content.add_child(row)
		row.add_child(_make_cell(CryptoStateScript.get_coin_name(coin_id), 0.0, TEXT_PRIMARY, true))
		row.add_child(_make_cell(
			"%s · %s" % [
				_text("crypto.buy", "Buy") if side == "buy" else _text("crypto.sell", "Sell"),
				_text("crypto.order_limit", "Limit") if str(order.get("type", "")) == "limit" else _text("crypto.order_stop", "Stop"),
			],
			240.0,
			UP_GREEN if side == "buy" else DOWN_RED
		))
		row.add_child(_make_cell(CryptoStateScript.format_price(float(order.get("trigger_price", 0.0))), 220.0))
		row.add_child(_make_cell(
			WalletStateScript.format_amount(float(order.get("size", 0.0)), currency) if side == "buy"\
			else "%s %s" % [CryptoStateScript.format_quantity(float(order.get("size", 0.0))), CryptoStateScript.get_coin_symbol(coin_id)],
			220.0
		))
		row.add_child(_make_cell(_order_status_label(status), 200.0, _order_status_color(status)))

		var actions:= HBoxContainer.new()
		_track_table_width(actions, 150.0)
		row.add_child(actions)
		if status == "open":
			var cancel:= _make_segment_button(_text("common.cancel", "Cancel"))
			_fit_button_width(cancel)
			cancel.pressed.connect(_on_cancel_order.bind(str(order.get("id", ""))))
			actions.add_child(cancel)

func _build_history_table(device_id: String, currency: String) -> void:
	var trades:= CryptoStateScript.get_trades(device_id)
	if trades.is_empty():
		_bottom_content.add_child(_make_empty_label(_text("crypto.empty_history", "No trade yet.")))
		return

	_bottom_content.add_child(_make_table_header([
		{"text": _text("crypto.column_market", "Market"), "expand": true},
		{"text": _text("crypto.column_side", "Side"), "width": 160.0},
		{"text": _text("crypto.column_quantity", "Quantity"), "width": 220.0},
		{"text": _text("crypto.column_value", "Value"), "width": 200.0},
		{"text": _text("crypto.column_result", "Result"), "width": 200.0},
	]))

	for trade in trades:
		var coin_id:= str(trade.get("coin_id", ""))
		var side:= str(trade.get("side", ""))
		var realized:= float(trade.get("realized", 0.0))
		var row:= _make_table_row()
		_bottom_content.add_child(row)
		row.add_child(_make_cell(CryptoStateScript.get_coin_name(coin_id), 0.0, TEXT_PRIMARY, true))
		row.add_child(_make_cell(
			_text("crypto.buy", "Buy") if side == "buy" else _text("crypto.sell", "Sell"),
			160.0,
			UP_GREEN if side == "buy" else DOWN_RED
		))
		row.add_child(_make_cell("%s %s" % [
			CryptoStateScript.format_quantity(float(trade.get("quantity", 0.0))),
			CryptoStateScript.get_coin_symbol(coin_id),
		], 220.0))
		row.add_child(_make_cell(WalletStateScript.format_amount(float(trade.get("value", 0.0)), currency), 200.0))
		row.add_child(_make_cell(
			"—" if side == "buy" else WalletStateScript.format_signed_amount(realized, currency),
			200.0,
			TEXT_MUTED if side == "buy" else (UP_GREEN if realized >= 0.0 else DOWN_RED)
		))

func _build_alerts_panel(device_id: String, currency: String) -> void:
	# P0-01..05: HFlowContainer membungkus tombol ke baris berikutnya saat kolom tengah
	# sempit (desktop_min), jadi tombol selebar teksnya tidak mendorong scroll horizontal.
	var form:= UiKit.flow(_bottom_content, 12, 8)

	var caption:= _make_label("%s %s" % [
		_text("crypto.alert_on", "Alert on"),
		CryptoStateScript.get_coin_symbol(_selected_coin_id),
	], 24, TEXT_PRIMARY)
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	form.add_child(caption)

	_alert_field = LineEdit.new()
	_track_table_width(_alert_field, 280.0)
	_alert_field.placeholder_text = CryptoStateScript.format_price(CryptoStateScript.get_price(device_id, _selected_coin_id))
	_alert_field.add_theme_font_size_override("font_size", 24)
	EndChatTheme.apply_line_edit(_alert_field)
	_alert_field.text_submitted.connect(_on_alert_submitted)
	form.add_child(_alert_field)

	var add_button:= _make_segment_button(_text("crypto.add_alert", "Add the alert"))
	_fit_button_width(add_button)
	add_button.pressed.connect(_on_add_alert)
	form.add_child(add_button)

	var spacer:= Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(spacer)

	var alerts:= CryptoStateScript.get_alerts(device_id, false)
	if alerts.is_empty():
		_bottom_content.add_child(_make_empty_label(_text("crypto.empty_alerts", "No alert. The game warns you as soon as the target price is hit, even with the app closed.")))
		return

	_bottom_content.add_child(_make_table_header([
		{"text": _text("crypto.column_market", "Market"), "expand": true},
		{"text": _text("crypto.column_direction", "Direction"), "width": 200.0},
		{"text": _text("crypto.column_price", "Price"), "width": 220.0},
		{"text": _text("crypto.column_status", "Status"), "width": 220.0},
		{"text": "", "width": 190.0},
	]))

	for alert in alerts:
		var coin_id:= str(alert.get("coin_id", ""))
		var triggered:= bool(alert.get("triggered", false))
		var row:= _make_table_row()
		_bottom_content.add_child(row)
		row.add_child(_make_cell(CryptoStateScript.get_coin_name(coin_id), 0.0, TEXT_PRIMARY, true))
		row.add_child(_make_cell(
			_text("crypto.above", "Above") if str(alert.get("direction", "")) == "above" else _text("crypto.below", "Below"),
			200.0
		))
		row.add_child(_make_cell(CryptoStateScript.format_price(float(alert.get("price", 0.0))), 220.0))
		row.add_child(_make_cell(
			_text("crypto.alert_triggered", "Triggered") if triggered else _text("crypto.alert_armed", "Armed"),
			220.0,
			TEXT_MUTED if triggered else EndChatTheme.YELLOW
		))

		var actions:= HBoxContainer.new()
		_track_table_width(actions, 190.0)
		row.add_child(actions)
		var remove:= _make_segment_button(_text("crypto.remove", "Remove"))
		_fit_button_width(remove)
		remove.pressed.connect(_on_remove_alert.bind(str(alert.get("id", ""))))
		actions.add_child(remove)

func _build_news_panel(device_id: String) -> void:
	var news:= CryptoStateScript.get_news(device_id)
	if news.is_empty():
		_bottom_content.add_child(_make_empty_label(_text("crypto.empty_news", "The feed is quiet. Headlines arrive on their own and push the market for a few minutes.")))
		return

	for item in news:
		var coin_id:= str(item.get("coin_id", ""))
		var bias:= float(item.get("bias", 0.0))
		var row:= _make_table_row()
		_bottom_content.add_child(row)

		var badge:= _make_label(CryptoStateScript.get_coin_symbol(coin_id), 25, CryptoStateScript.get_coin_color(coin_id))
		_track_table_width(badge, 120.0)
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(badge)

		var text:= _make_label(_news_text(item), 24, TEXT_PRIMARY)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(text)

		row.add_child(_make_cell(
			_text("crypto.news_bullish", "Bullish") if bias >= 0.0 else _text("crypto.news_bearish", "Bearish"),
			200.0,
			UP_GREEN if bias >= 0.0 else DOWN_RED
		))

func _select_coin(coin_id: String) -> void:
	if _selected_coin_id == coin_id:
		return

	_selected_coin_id = coin_id
	_amount_field.text = ""
	_trigger_field.text = CryptoStateScript.format_price(CryptoStateScript.get_price(DeviceDirectory.current_device_id(), coin_id))
	_update_values()
	_refresh_toggle_styles()
	if ["positions", "alerts"].has(_bottom_tab):
		_rebuild_bottom_panel()

	if _last_layout_mode == "narrow" and _drawer_open:
		_close_drawer()

func _select_timeframe(timeframe_id: String) -> void:
	if timeframe_id.is_empty() or _timeframe_id == timeframe_id:
		return
	_timeframe_id = timeframe_id
	_update_values()
	_refresh_toggle_styles()

func _select_side(side: String) -> void:
	if _order_side == side:
		return
	_order_side = side
	_amount_field.text = ""
	_update_values()
	_refresh_toggle_styles()

func _select_order_type(order_type: String) -> void:
	if _order_type == order_type:
		return

	_order_type = order_type
	if _order_type != "market" and _parse_number(_trigger_field.text) <= 0.0:
		_trigger_field.text = CryptoStateScript.format_price(CryptoStateScript.get_price(DeviceDirectory.current_device_id(), _selected_coin_id))
	_update_values()
	_refresh_toggle_styles()

func _select_bottom_tab(tab_id: String) -> void:
	_bottom_tab = tab_id
	_refresh_toggle_styles()
	_rebuild_bottom_panel()

func _on_market_search_changed(new_text: String) -> void:
	_market_search = new_text.strip_edges().to_lower()
	_update_values()

func _on_market_filter_pressed(filter_id: String) -> void:
	_market_filter = filter_id
	_update_values()
	_refresh_toggle_styles()

func _on_watch_pressed() -> void:
	CryptoStateScript.toggle_watched(DeviceDirectory.current_device_id(), _selected_coin_id)
	_update_values()
	_refresh_toggle_styles()

func _on_amount_changed(_new_text: String) -> void:
	_update_ticket(DeviceDirectory.current_device_id(), _currency())

func _on_amount_submitted(_new_text: String) -> void:
	_on_confirm_pressed()

func _on_trigger_changed(_new_text: String) -> void:
	_update_ticket(DeviceDirectory.current_device_id(), _currency())

func _apply_percent(fraction: float) -> void:
	var device_id:= DeviceDirectory.current_device_id()
	_amount_field.text = "%.2f" % snappedf(_amount_reference(device_id) * fraction, 0.01)
	_update_ticket(device_id, _currency())

func _amount_reference(device_id: String) -> float:
	return WalletStateScript.get_balance(device_id) if _order_side == "buy"\
	else CryptoStateScript.get_holding_value(device_id, _selected_coin_id)

func _parse_amount(text: String, reference: float) -> float:
	var clean:= text.strip_edges()
	if clean.ends_with("%"):
		var percent_text:= clean.substr(0, clean.length() - 1)
		var percent:= clampf(CryptoStateScript.parse_amount_text(percent_text, UiPreferences.get_language_id()), 0.0, 100.0)
		return snappedf(reference * percent / 100.0, 0.01)

	return snappedf(CryptoStateScript.parse_amount_text(clean, UiPreferences.get_language_id()), 0.01)

func _withdrawal_plan(device_id: String, net: float, price: float) -> Dictionary:
	if net <= 0.0 or price <= 0.0:
		return {"quantity": 0.0, "fee": 0.0, "net": 0.0}

	var available:= CryptoStateScript.get_available_holding(device_id, _selected_coin_id)
	var gross:= net / maxf(1.0 - CryptoStateScript.TRADE_FEE_RATE, 0.0001)
	var quantity:= gross / price
	if quantity >= available:
		quantity = available
		gross = quantity * price
	var fee:= CryptoStateScript.get_fee(gross)
	return {"quantity": quantity, "fee": fee, "net": snappedf(maxf(gross - fee, 0.0), 0.01)}

func _on_confirm_pressed() -> void:
	var device_id:= DeviceDirectory.current_device_id()
	var amount:= _parse_amount(_amount_field.text, _amount_reference(device_id))
	if amount <= 0.0:
		_show_status(_text("crypto.enter_amount", "Enter an amount."))
		return

	_amount_field.text = "%.2f" % amount

	if _order_type == "market":
		if _order_side == "buy":
			_execute_buy(device_id, amount)
		else:
			_execute_sell(device_id, amount)
		return

	var trigger:= _parse_number(_trigger_field.text)
	if trigger <= 0.0:
		_show_status(_text("crypto.enter_trigger", "Enter a trigger price."))
		return

	var size:= amount
	if _order_side == "sell":
		size = float(_withdrawal_plan(device_id, amount, trigger)["quantity"])
		if size <= 0.0:
			_show_status(_text("crypto.not_enough_coins", "Amount larger than your position."))
			return

	var order:= CryptoStateScript.place_order(device_id, _selected_coin_id, _order_side, _order_type, trigger, size)
	if order.is_empty():
		_show_status(_text("crypto.order_failed", "Order refused."))
		return

	_amount_field.text = ""
	_show_status(_text("crypto.order_placed", "Order stored. It will trigger on its own."))
	_rebuild_bottom_panel()
	_update_values()

func _execute_buy(device_id: String, amount: float) -> void:
	var balance:= WalletStateScript.get_balance(device_id)

	var spend:= snappedf(amount, 0.01)
	if spend <= 0.0 or spend > balance:
		_show_status(_text("crypto.insufficient_funds", "Not enough money."))
		return

	CryptoStateScript.advance_market(device_id)
	var symbol:= CryptoStateScript.get_coin_symbol(_selected_coin_id)
	var quantity:= CryptoStateScript.buy(device_id, _selected_coin_id, spend)
	if quantity <= 0.0:
		_show_status(_text("crypto.trade_failed", "Trade failed."))
		return

	WalletStateScript.debit(device_id, spend, _text("crypto.buy", "Buy"), symbol, _text("crypto.now", "just now"))
	_amount_field.text = ""
	_show_status("%s %s %s" % [_text("crypto.bought", "Bought"), CryptoStateScript.format_quantity(quantity), symbol])
	_update_values()
	_rebuild_bottom_panel()

func _execute_sell(device_id: String, amount: float) -> void:
	CryptoStateScript.advance_market(device_id)
	var held:= CryptoStateScript.get_holding(device_id, _selected_coin_id)
	if held <= 0.0:
		_show_status(_text("crypto.no_position", "No position on this market."))
		return

	var quantity:= float(_withdrawal_plan(device_id, amount, CryptoStateScript.get_price(device_id, _selected_coin_id))["quantity"])
	if quantity <= 0.0:
		_show_status(_text("crypto.not_enough_coins", "Amount larger than your position."))
		return

	var symbol:= CryptoStateScript.get_coin_symbol(_selected_coin_id)
	var proceeds:= snappedf(CryptoStateScript.sell(device_id, _selected_coin_id, quantity), 0.01)
	if proceeds <= 0.0:
		_show_status(_text("crypto.trade_failed", "Trade failed."))
		return

	WalletStateScript.credit(device_id, proceeds, _text("crypto.sell", "Sell"), symbol, _text("crypto.now", "just now"))
	_amount_field.text = ""
	_show_status("%s %s" % [_text("crypto.sold", "Sold"), WalletStateScript.format_amount(proceeds, _currency())])
	_update_values()
	_rebuild_bottom_panel()

func _close_position(coin_id: String) -> void:
	var device_id:= DeviceDirectory.current_device_id()
	CryptoStateScript.cancel_sell_orders_for_coin(device_id, coin_id)
	var previous_selection:= _selected_coin_id
	_selected_coin_id = coin_id
	_execute_sell(device_id, CryptoStateScript.get_holding(device_id, coin_id))
	_selected_coin_id = previous_selection
	_update_values()

func _on_cancel_order(order_id: String) -> void:
	if CryptoStateScript.cancel_order(DeviceDirectory.current_device_id(), order_id):
		_show_status(_text("crypto.order_cancelled", "Order cancelled."))
	_rebuild_bottom_panel()

func _on_cancel_all_orders() -> void:
	var cancelled:= CryptoStateScript.cancel_all_orders(DeviceDirectory.current_device_id())
	_show_status("%s %d" % [_text("crypto.orders_cancelled", "Orders cancelled:"), cancelled])
	_rebuild_bottom_panel()

func _on_add_alert() -> void:
	var device_id:= DeviceDirectory.current_device_id()
	var price:= _parse_number(_alert_field.text)
	if price <= 0.0:
		price = CryptoStateScript.get_price(device_id, _selected_coin_id)

	if CryptoStateScript.add_alert(device_id, _selected_coin_id, price).is_empty():
		_show_status(_text("crypto.alert_failed", "Alert refused."))
		return

	_show_status(_text("crypto.alert_added", "Alert stored."))
	_rebuild_bottom_panel()

func _on_alert_submitted(_new_text: String) -> void:
	_on_add_alert()

func _on_remove_alert(alert_id: String) -> void:
	CryptoStateScript.remove_alert(DeviceDirectory.current_device_id(), alert_id)
	_rebuild_bottom_panel()

func _show_status(message: String) -> void:
	if _status_label == null:
		return
	_status_label.text = message
	_status_timer = STATUS_SECONDS

func _effective_price(device_id: String) -> float:
	if _order_type != "market":
		var trigger:= _parse_number(_trigger_field.text)
		if trigger > 0.0:
			return trigger
	return CryptoStateScript.get_price(device_id, _selected_coin_id)

func _parse_number(text: String) -> float:
	return CryptoStateScript.parse_amount_text(text, UiPreferences.get_language_id())

func _currency() -> String:
	return WalletStateScript.get_currency(DeviceDirectory.current_device_id())

func _draw_sparkline(spark: Control, coin_id: String) -> void:
	var candles:= CryptoStateScript.get_timeframe_candles(DeviceDirectory.current_device_id(), coin_id, "s30")
	if candles.size() < 2:
		return

	var lowest:= INF
	var highest:= - INF
	for candle in candles:
		lowest = minf(lowest, float(candle.get("c", 0.0)))
		highest = maxf(highest, float(candle.get("c", 0.0)))
	var span:= maxf(highest - lowest, 1e-06)

	var points:= PackedVector2Array()
	for index in range(candles.size()):
		points.append(Vector2(
			spark.size.x * float(index) / float(candles.size() - 1),
			spark.size.y - ((float(candles[index].get("c", 0.0)) - lowest) / span) * spark.size.y
		))

	var rising:= float(candles[candles.size() - 1].get("c", 0.0)) >= float(candles[0].get("c", 0.0))
	spark.draw_polyline(points, UP_GREEN if rising else DOWN_RED, 1.8, true)

func _news_text(item: Dictionary) -> String:
	var pattern:= _text(str(item.get("key", "")), "")
	if not pattern.contains("%s"):
		return str(item.get("text", ""))
	return pattern % CryptoStateScript.get_coin_name(str(item.get("coin_id", "")))

func _make_metric(caption: String, value_label: Label, caption_size: int = 24) -> Control:
	var column:= VBoxContainer.new()
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.add_theme_constant_override("separation", 2)
	column.add_child(_make_label(caption, caption_size, TEXT_MUTED))
	column.add_child(value_label)
	return column

func _make_label(text: String, font_size: int, color: Color) -> Label:
	return UiKit.plain_label(text, font_size, color)

func _make_empty_label(text: String) -> Label:
	var label:= _make_label(text, 24, TEXT_MUTED)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(0, 120)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label

func _make_table_header(columns: Array) -> Control:
	var row:= HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 54)
	row.add_theme_constant_override("separation", int(TABLE_SEPARATION))

	_table_design_width = 0.0
	_table_column_count = columns.size()
	for column in columns:
		if not bool(column.get("expand", false)):
			_table_design_width += float(column.get("width", 160.0))

	for column in columns:
		var label:= _make_label(str(column.get("text", "")), 25, TEXT_MUTED)
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var text_width:= _label_text_width(label, 25)
		if bool(column.get("expand", false)):
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_track_table_width(label, TABLE_NAME_WIDTH, 25, 25, true, text_width)
		else:
			_track_table_width(label, float(column.get("width", 160.0)), 25, 25, true, text_width)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(label)
	return row

func _label_text_width(label: Label, font_size: int) -> float:
	if label == null:
		return 0.0
	var font: Font = label.get_theme_font("font")
	if font == null:
		return 0.0
	return font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x

func _make_table_row() -> HBoxContainer:
	var row:= HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 76)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	return row

func _make_cell(text: String, width: float, color: Color = TEXT_SECONDARY, expand: bool = false) -> Label:
	var label:= _make_label(text, 26, color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if expand:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_track_table_width(label, TABLE_NAME_WIDTH, 26)
	else:
		# P1-15/P1-16: sel tabel yang tidak muat di kolom sempit (desktop_min/1366) diturunkan
		# fontnya sampai lantai 18 (11.52 px >= target caption 11) daripada dipotong elipsis.
		var text_width:= _label_text_width(label, 26)
		_track_table_width(label, width, 26, 18, true, text_width)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return label

func _make_coin_badge(coin_id: String) -> Control:
	var badge:= PanelContainer.new()
	badge.custom_minimum_size = Vector2(62, 62)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style:= StyleBoxFlat.new()
	style.bg_color = CryptoStateScript.get_coin_color(coin_id)
	style.set_corner_radius_all(31)
	badge.add_theme_stylebox_override("panel", style)

	var initial:= UiKit.centered_label(CryptoStateScript.get_coin_symbol(coin_id).substr(0, 1), 30, Color(1, 1, 1, 1))
	badge.add_child(initial)
	return badge

func _make_segment_button(label: String) -> Button:
	var button:= Button.new()
	button.text = label

	# P0-01..06/P1-05..07: clip_text membuat lebar minimum tombol jatuh ke padding stylebox (~24 px).
	# Dengan clip_text = false, lebar teks + padding menjadi minimum tombol (label tidak pernah remuk).
	button.clip_text = false
	button.custom_minimum_size = Vector2(0, 58)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 22)
	_style_segment(button, false)
	return button

func _fit_button_width(button: Button, minimum: float = 0.0) -> Button:
	# P0-01..06: lebar minimum tombol diturunkan dari lebar teks + padding stylebox
	# (bukan dari padding clip_text yang membuat tombol remuk jadi ~24 px).
	if button == null:
		return button
	var style: StyleBox = button.get_theme_stylebox("normal")
	var padding:= style.get_minimum_size().x if style != null else 0.0
	var font: Font = button.get_theme_font("font")
	var font_size: int = button.get_theme_font_size("font_size")
	var text_width:= font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x if font != null else 0.0
	button.custom_minimum_size.x = maxf(minimum, ceilf(text_width + padding))
	return button

func _style_segment(button: Button, active: bool) -> void:
	if button == null:
		return

	var background:= Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.22) if active else EndChatTheme.FILL
	var border:= ACCENT if active else EndChatTheme.SEPARATOR_STRONG
	button.add_theme_stylebox_override("normal", _segment_style(background, border))
	button.add_theme_stylebox_override("hover", _segment_style(EndChatTheme.SURFACE_HOVER if not active else background.lightened(0.06), border))
	button.add_theme_stylebox_override("pressed", _segment_style(EndChatTheme.SURFACE_PRESSED, border))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, TEXT_PRIMARY if active else TEXT_SECONDARY)

func _segment_style(background: Color, border: Color) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(EndChatTheme.CORNER_SMALL)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	style.anti_aliasing = true
	return style

func _style_list_row(button: Button, selected: bool) -> void:
	var background:= Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.16) if selected else Color(1, 1, 1, 0)
	var style:= StyleBoxFlat.new()
	style.bg_color = background
	if selected:
		style.border_width_left = 5
		style.border_color = ACCENT
	button.add_theme_stylebox_override("normal", style)

	var hover:= style.duplicate()
	hover.bg_color = background if selected else Color(1, 1, 1, 0.05)
	button.add_theme_stylebox_override("hover", hover)

	var pressed:= style.duplicate()
	pressed.bg_color = Color(1, 1, 1, 0.08)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

func _panel_style(background: Color, radius: int, padding: int = 0) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = background
	style.set_corner_radius_all(radius)
	if padding > 0:
		style.set_content_margin_all(padding)
	return style

func _make_rule() -> Control:
	var rule:= ColorRect.new()
	rule.color = RULE
	rule.custom_minimum_size = Vector2(0, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule

func _make_vertical_rule() -> Control:
	var rule:= ColorRect.new()
	rule.color = RULE
	rule.custom_minimum_size = Vector2(1, 56)
	rule.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule

func _order_status_label(status: String) -> String:
	match status:
		"open":
			return _text("crypto.status_open", "Pending")
		"filled":
			return _text("crypto.status_filled", "Filled")
		"partially_filled":
			return _text("crypto.status_partially_filled", "Partially filled")
		"cancelled":
			return _text("crypto.status_cancelled", "Cancelled")
		_:
			return _text("crypto.status_rejected", "Rejected")

func _order_status_color(status: String) -> Color:
	match status:
		"open":
			return EndChatTheme.YELLOW
		"filled":
			return UP_GREEN
		"partially_filled":
			return EndChatTheme.YELLOW
		"cancelled":
			return TEXT_MUTED
		_:
			return DOWN_RED

func _text(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)
