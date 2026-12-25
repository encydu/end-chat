extends Control

const ChevronScript = preload("res://src/presentation/chevron.gd")

const CryptoStateScript = preload("res://src/domain/crypto_state.gd")
const WalletStateScript = preload("res://src/domain/wallet_state.gd")
const EndChatTheme = preload("res://src/presentation/endchat_theme.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")
const DisplayMode = preload("res://src/services/display_mode.gd")
const ChartScript = preload("res://src/apps/crypto_chart.gd")
const CryptoWidgets = preload("res://src/apps/crypto_screen_parts/widgets.gd")
const CryptoTables = preload("res://src/apps/crypto_screen_parts/tables.gd")
const CryptoPanels = preload("res://src/apps/crypto_screen_parts/panels.gd")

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

func _build_toolbar() -> Control: return CryptoPanels.build_toolbar(self)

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

func _build_market_panel() -> Control: return CryptoPanels.build_market_panel(self)

func _build_market_rows() -> void: CryptoPanels.build_market_rows(self)

func _build_center_panel() -> Control: return CryptoPanels.build_center_panel(self)

func _build_chart_header() -> Control: return CryptoPanels.build_chart_header(self)

func _build_bottom_panel() -> Control: return CryptoPanels.build_bottom_panel(self)

func _build_ticket_panel() -> Control: return CryptoPanels.build_ticket_panel(self)

func _build_status_bar() -> Control: return CryptoPanels.build_status_bar(self)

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

func _build_positions_table(device_id: String, currency: String) -> void: CryptoTables.build_positions_table(self, device_id, currency)

func _build_orders_table(device_id: String, currency: String) -> void: CryptoTables.build_orders_table(self, device_id, currency)

func _build_history_table(device_id: String, currency: String) -> void: CryptoTables.build_history_table(self, device_id, currency)

func _build_alerts_panel(device_id: String, currency: String) -> void: CryptoTables.build_alerts_panel(self, device_id, currency)

func _build_news_panel(device_id: String) -> void: CryptoTables.build_news_panel(self, device_id)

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

func _news_text(item: Dictionary) -> String: return CryptoTables.news_text(self, item)

func _make_metric(caption: String, value_label: Label, caption_size: int = 24) -> Control: return CryptoWidgets.make_metric(self, caption, value_label, caption_size)

func _make_label(text: String, font_size: int, color: Color) -> Label: return CryptoWidgets.make_label(text, font_size, color)

func _make_empty_label(text: String) -> Label: return CryptoWidgets.make_empty_label(self, text)

func _make_table_header(columns: Array) -> Control: return CryptoWidgets.make_table_header(self, columns)

func _label_text_width(label: Label, font_size: int) -> float: return CryptoWidgets.label_text_width(label, font_size)

func _make_table_row() -> HBoxContainer: return CryptoWidgets.make_table_row()

func _make_cell(text: String, width: float, color: Color = TEXT_SECONDARY, expand: bool = false) -> Label: return CryptoWidgets.make_cell(self, text, width, color, expand)

func _make_coin_badge(coin_id: String) -> Control: return CryptoWidgets.make_coin_badge(coin_id)

func _make_segment_button(label: String) -> Button: return CryptoWidgets.make_segment_button(self, label)

func _fit_button_width(button: Button, minimum: float = 0.0) -> Button: return CryptoWidgets.fit_button_width(button, minimum)

func _style_segment(button: Button, active: bool) -> void: CryptoWidgets.style_segment(self, button, active)

func _segment_style(background: Color, border: Color) -> StyleBoxFlat: return CryptoWidgets.segment_style(background, border)

func _style_list_row(button: Button, selected: bool) -> void: CryptoWidgets.style_list_row(self, button, selected)

func _panel_style(background: Color, radius: int, padding: int = 0) -> StyleBoxFlat: return CryptoWidgets.panel_style(background, radius, padding)

func _make_rule() -> Control: return CryptoWidgets.make_rule(self)

func _make_vertical_rule() -> Control: return CryptoWidgets.make_vertical_rule(self)

func _order_status_label(status: String) -> String: return CryptoTables.order_status_label(self, status)

func _order_status_color(status: String) -> Color: return CryptoTables.order_status_color(self, status)

func _text(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)
