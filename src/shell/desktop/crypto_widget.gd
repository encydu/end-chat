class_name CryptoWidget
extends PanelContainer
















const CryptoStateScript = preload("res://src/domain/crypto_state.gd")
const WalletStateScript = preload("res://src/domain/wallet_state.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const EndChatTheme = preload("res://src/presentation/endchat_theme.gd")



const UP: = EndChatTheme.GREEN
const DOWN: = EndChatTheme.RED



const QUICK_BUYS: Array[float] = [50.0, 100.0]

const WIDTH: = 268.0
const ROW_LIMIT: = 4
const DRAG_THRESHOLD: = 4.0

signal open_requested





var device_id: = "mc_main"

var _body: VBoxContainer
var _rows: VBoxContainer
var _total_label: Label
var _profit_label: Label
var _fold_button: Button

var _market_revision: = -1
var _ledger_revision: = -1
var _wallet_revision: = -1

var _dragging: = false
var _pressed: = false
var _press_at: = Vector2.ZERO
var _grab: = Vector2.ZERO

func _ready() -> void :
	custom_minimum_size.x = WIDTH
	size.x = WIDTH
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", OsTheme.elevated(OsTheme.FLYOUT, OsTheme.RADIUS_CARD, 22))
	gui_input.connect(_on_frame_input)
	_build()
	_restore_placement()
	refresh()

func _build() -> void :
	var margin: = UiKit.pad(self, 14, 12, 14, 12)
	_body = UiKit.column(margin, 10)

	var head: = UiKit.row(_body, 8)
	var title: = OsTheme.label(TextCatalog.ui_text("app.crypto", "Crypto"), OsTheme.FONT_BODY, OsTheme.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(title)

	var open_button: = _chip(TextCatalog.ui_text("widget.open", "Open"), OsTheme.ACCENT)
	open_button.pressed.connect(open_requested.emit)
	head.add_child(open_button)

	_fold_button = _chip("–", OsTheme.CARD)
	_fold_button.custom_minimum_size.x = 30.0
	_fold_button.pressed.connect(_toggle_folded)
	head.add_child(_fold_button)

	var totals: = UiKit.row(_body, 8)
	_total_label = OsTheme.label("", OsTheme.FONT_TITLE, OsTheme.TEXT)
	_total_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_total_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	totals.add_child(_total_label)
	_profit_label = OsTheme.label("", OsTheme.FONT_SMALL, OsTheme.TEXT_DIM)
	_profit_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	totals.add_child(_profit_label)

	_rows = UiKit.column(_body, 8)

func _chip(text: String, background: Color) -> Button:
	var button: = Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0.0, 26.0)
	button.add_theme_font_size_override("font_size", OsTheme.FONT_SMALL)
	button.add_theme_color_override("font_color", OsTheme.TEXT)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color(OsTheme.TEXT_DIM, 0.5))
	button.add_theme_stylebox_override("normal", OsTheme.flat(background, OsTheme.RADIUS_CTRL, 0, OsTheme.STROKE, 8.0))
	button.add_theme_stylebox_override("hover", OsTheme.flat(background.lightened(0.16), OsTheme.RADIUS_CTRL, 0, OsTheme.STROKE, 8.0))
	button.add_theme_stylebox_override("pressed", OsTheme.flat(background.darkened(0.14), OsTheme.RADIUS_CTRL, 0, OsTheme.STROKE, 8.0))
	button.add_theme_stylebox_override("disabled", OsTheme.flat(Color(background, 0.35), OsTheme.RADIUS_CTRL, 0, OsTheme.STROKE, 8.0))
	return button



func _process(_delta: float) -> void :


	if _current_line() == device_id\
	and CryptoStateScript.get_revision() == _market_revision\
	and CryptoStateScript.get_ledger_revision() == _ledger_revision\
	and WalletStateScript.get_revision() == _wallet_revision:
		return
	refresh()




func _current_line() -> String:
	var tree: = get_tree()
	var directory: Node = tree.root.get_node_or_null("DeviceDirectory") if tree != null else null
	if directory == null or not directory.has_method("current_device_id"):
		return device_id
	var line: = str(directory.call("current_device_id")).strip_edges()
	return line if not line.is_empty() else device_id

func refresh() -> void :
	if _rows == null: return
	device_id = _current_line()
	_market_revision = CryptoStateScript.get_revision()
	_ledger_revision = CryptoStateScript.get_ledger_revision()
	_wallet_revision = WalletStateScript.get_revision()

	var currency: = WalletStateScript.get_currency(device_id)
	var value: = CryptoStateScript.get_portfolio_value(device_id)
	var profit: = CryptoStateScript.get_total_profit_loss(device_id)
	_total_label.text = WalletStateScript.format_amount(value, currency)
	_profit_label.text = "%s%s" % ["+" if profit >= 0.0 else "", WalletStateScript.format_amount(profit, currency)]
	_profit_label.add_theme_color_override("font_color", UP if profit >= 0.0 else DOWN)

	for child in _rows.get_children(): child.queue_free()
	for coin_id in _visible_coins():
		_rows.add_child(_make_row(str(coin_id), currency))




func _visible_coins() -> Array:
	var ordered: Array = []
	for position in CryptoStateScript.get_positions(device_id):
		ordered.append(str(position.get("coin_id", "")))
	for coin_id in CryptoStateScript.get_watchlist(device_id):
		if not ordered.has(str(coin_id)): ordered.append(str(coin_id))
	for coin_id in CryptoStateScript.get_coin_ids():
		if ordered.size() >= ROW_LIMIT: break
		if not ordered.has(str(coin_id)): ordered.append(str(coin_id))
	return ordered.slice(0, ROW_LIMIT)

func _make_row(coin_id: String, currency: String) -> Control:
	var card: = PanelContainer.new()
	card.add_theme_stylebox_override("panel", OsTheme.flat(OsTheme.CARD, OsTheme.RADIUS_CTRL, 1, OsTheme.STROKE))
	var column: = UiKit.column(UiKit.pad(card, 10, 8, 10, 8), 7)

	var head: = UiKit.row(column, 8)
	var symbol: = OsTheme.label(CryptoStateScript.get_coin_symbol(coin_id), OsTheme.FONT_SMALL, 
		CryptoStateScript.get_coin_color(coin_id))
	symbol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(symbol)
	var price: = OsTheme.label(WalletStateScript.format_amount(
		CryptoStateScript.get_price(device_id, coin_id), currency), OsTheme.FONT_SMALL, OsTheme.TEXT)
	price.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(price)
	var change: = CryptoStateScript.get_change_percent(device_id, coin_id)
	var change_label: = OsTheme.label("%s%.1f%%" % ["+" if change >= 0.0 else "", change], 
		OsTheme.FONT_SMALL, UP if change >= 0.0 else DOWN)
	change_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(change_label)

	var holding: = CryptoStateScript.get_available_holding(device_id, coin_id)
	if holding > 0.0:
		var held: = OsTheme.label(WalletStateScript.format_amount(
			CryptoStateScript.get_holding_value(device_id, coin_id), currency), 
			OsTheme.FONT_SMALL, OsTheme.TEXT_DIM)
		held.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(held)

	var actions: = UiKit.row(column, 6)
	for amount in QUICK_BUYS:
		var buy: = _chip("+%s" % WalletStateScript.format_amount(amount, currency), OsTheme.CARD_HOVER)
		buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buy.disabled = not WalletStateScript.can_afford(device_id, amount)
		buy.tooltip_text = TextCatalog.ui_text("widget.buy_help", "Buy %s worth") %\
		WalletStateScript.format_amount(amount, currency)
		buy.pressed.connect(_buy.bind(coin_id, amount))
		actions.add_child(buy)
	var sell: = _chip(TextCatalog.ui_text("widget.sell_all", "Sell all"), OsTheme.CARD_HOVER)
	sell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sell.disabled = holding <= 0.0
	sell.tooltip_text = TextCatalog.ui_text("widget.sell_help", "Sell the whole position")
	sell.pressed.connect(_sell_all.bind(coin_id))
	actions.add_child(sell)
	return card







func _buy(coin_id: String, amount: float) -> void :
	var spend: = snappedf(amount, 0.01)
	if spend <= 0.0 or not WalletStateScript.can_afford(device_id, spend):
		return
	CryptoStateScript.advance_market(device_id)
	var quantity: = CryptoStateScript.buy(device_id, coin_id, spend)
	if quantity <= 0.0:
		return
	WalletStateScript.debit(device_id, spend, 
		TextCatalog.ui_text("crypto.buy", "Buy"), 
		CryptoStateScript.get_coin_symbol(coin_id), 
		TextCatalog.ui_text("crypto.now", "just now"), "crypto")
	refresh()

func _sell_all(coin_id: String) -> void :
	var quantity: = CryptoStateScript.get_available_holding(device_id, coin_id)
	if quantity <= 0.0:
		return
	CryptoStateScript.advance_market(device_id)
	var proceeds: = snappedf(CryptoStateScript.sell(device_id, coin_id, quantity), 0.01)
	if proceeds <= 0.0:
		return
	WalletStateScript.credit(device_id, proceeds, 
		TextCatalog.ui_text("crypto.sell", "Sell"), 
		CryptoStateScript.get_coin_symbol(coin_id), 
		TextCatalog.ui_text("crypto.now", "just now"), "crypto")
	refresh()



func _toggle_folded() -> void :
	var folded: = not _rows.visible
	_set_folded( not folded)
	_save_placement()

func _set_folded(folded: bool) -> void :
	_rows.visible = not folded
	_total_label.get_parent().visible = not folded
	_fold_button.text = "+" if folded else "–"
	reset_size()

func is_folded() -> bool:
	return not _rows.visible



func _on_frame_input(event: InputEvent) -> void :
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var button: = event as InputEventMouseButton
		if button.pressed:
			_pressed = true
			_dragging = false
			_press_at = button.global_position
			_grab = button.global_position - global_position
		else:
			if _dragging: _save_placement()
			_pressed = false
			_dragging = false
		accept_event()
	elif event is InputEventMouseMotion and _pressed:
		var motion: = event as InputEventMouseMotion
		if not _dragging and motion.global_position.distance_to(_press_at) < DRAG_THRESHOLD:
			return
		_dragging = true
		position = _clamped(motion.global_position - _grab - _parent_origin())
		accept_event()

func _parent_origin() -> Vector2:
	var parent: = get_parent_control()
	return parent.global_position if parent != null else Vector2.ZERO



func _clamped(where: Vector2) -> Vector2:
	var parent: = get_parent_control()
	if parent == null: return where
	return Vector2(
		clampf(where.x, 0.0, maxf(0.0, parent.size.x - size.x)), 
		clampf(where.y, DesktopAppearanceSettings.top_height(), maxf(0.0, parent.size.y - size.y)))

func clamp_into_view() -> void :
	position = _clamped(position)




func apply_saved_state() -> void :
	_restore_placement()
	refresh()

func _save_placement() -> void :
	UiPreferences.set_crypto_widget({"x": position.x, "y": position.y, "folded": is_folded()})

func _restore_placement() -> void :
	var saved: = UiPreferences.get_crypto_widget()
	_set_folded(bool(saved.get("folded", false)))
	if saved.has("x") and saved.has("y"):
		position = Vector2(float(saved.get("x", 0.0)), float(saved.get("y", 0.0)))
	else:

		position = Vector2(maxf(0.0, get_parent_area_size().x - WIDTH - 20.0), DesktopAppearanceSettings.top_height() + 14.0)
	call_deferred("clamp_into_view")
