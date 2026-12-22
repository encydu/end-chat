extends Control






const WalletStateScript = preload("res://src/domain/wallet_state.gd")
const CryptoStateScript = preload("res://src/domain/crypto_state.gd")
const EndChatTheme = preload("res://src/presentation/endchat_theme.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")
const StoryContext = preload("res://src/services/story_context.gd")

const REFRESH_INTERVAL: = 1.0
const NARROW_WIDTH: = 1080.0
const PAGE_MIN_WIDTH: = 640.0
const PAGE_MAX_WIDTH: = 1320.0
const CARD_HEIGHT: = 300.0

const WALLET_ACCENT: = Color(0.38, 0.45, 1.0, 1.0)
const WALLET_ACCENT_DARK: = Color(0.105, 0.12, 0.25, 1.0)
const CRYPTO_ACCENT: = Color(0.18, 0.79, 0.61, 1.0)
const CRYPTO_ACCENT_DARK: = Color(0.06, 0.19, 0.17, 1.0)
const POSITIVE: = Color(0.22, 0.82, 0.5, 1.0)
const NEGATIVE: = Color(1.0, 0.39, 0.43, 1.0)

@onready var root: VBoxContainer = %Root

var _built: = false
var _refresh_timer: = 0.0
var _last_wallet_revision: = -1
var _active_device_id: = ""

var _summary_row: BoxContainer
var _card_balance_label: Label
var _crypto_balance_label: Label
var _card_meta_label: Label
var _history_count_label: Label
var _history_list: VBoxContainer
var _scroll: ScrollContainer
var _page_margin: MarginContainer

func get_max_logical_width() -> float:
	return 3200.0

func _ready() -> void :
	resized.connect(_apply_responsive_layout)
	EndChatTheme.paint_screen(self, "wallet")

func _process(delta: float) -> void :
	if not is_visible_in_tree() or not _built:
		return

	_refresh_timer -= delta
	if _refresh_timer > 0.0:
		return
	_refresh_timer = REFRESH_INTERVAL

	var device_id: = DeviceDirectory.current_device_id()
	WalletStateScript.process_due_payments(device_id)
	if device_id != _active_device_id:
		refresh()
		return

	_update_balances(device_id)
	var revision: = WalletStateScript.get_revision()
	if revision != _last_wallet_revision:
		_last_wallet_revision = revision
		_rebuild_history(device_id)

func refresh() -> void :
	EndChatTheme.paint_screen(self, "wallet")
	if not _built:
		_build()
		_built = true

	_active_device_id = DeviceDirectory.current_device_id()
	_last_wallet_revision = WalletStateScript.get_revision()
	_update_identity(_active_device_id)
	_update_balances(_active_device_id)
	_rebuild_history(_active_device_id)
	_apply_responsive_layout()

func on_back() -> bool:
	return false

func _build() -> void :
	UiKit.clear(root)

	root.add_child(_build_header())
	root.add_child(_make_rule())

	_scroll = ScrollContainer.new()
	DragScroll.attach(_scroll)
	_scroll.name = "WalletScroll"
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(_scroll)

	var center: = CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.add_child(center)

	_page_margin = MarginContainer.new()
	_page_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_margin.add_theme_constant_override("margin_left", 34)
	_page_margin.add_theme_constant_override("margin_right", 34)
	_page_margin.add_theme_constant_override("margin_top", 30)
	_page_margin.add_theme_constant_override("margin_bottom", 42)
	center.add_child(_page_margin)

	var page: = VBoxContainer.new()
	page.name = "WalletPage"
	page.custom_minimum_size.x = PAGE_MIN_WIDTH
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 30)
	_page_margin.add_child(page)

	_summary_row = BoxContainer.new()
	_summary_row.name = "Balances"
	_summary_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_summary_row.add_theme_constant_override("separation", 24)
	page.add_child(_summary_row)
	_summary_row.add_child(_build_balance_card(false))
	_summary_row.add_child(_build_balance_card(true))

	page.add_child(_build_history_header())

	var history_card: = PanelContainer.new()
	history_card.name = "HistoryCard"
	history_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	history_card.add_theme_stylebox_override("panel", _surface_style())
	page.add_child(history_card)

	_history_list = VBoxContainer.new()
	_history_list.name = "History"
	_history_list.add_theme_constant_override("separation", 0)
	history_card.add_child(_history_list)

	EndChatTheme.style_scroll_bars(self)

func _build_header() -> Control:
	var header: = PanelContainer.new()
	header.name = "Header"
	header.custom_minimum_size = Vector2(0.0, 116.0)
	header.add_theme_stylebox_override("panel", _header_style())

	var margin: = UiKit.pad(header, 38, 18, 38, 18)

	var row: = UiKit.row(margin, 18)

	var mark: = PanelContainer.new()
	mark.custom_minimum_size = Vector2(62.0, 62.0)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var mark_style: = StyleBoxFlat.new()
	mark_style.bg_color = WALLET_ACCENT
	mark_style.set_corner_radius_all(18)
	mark.add_theme_stylebox_override("panel", mark_style)
	row.add_child(mark)

	var mark_label: = _label("W", 30, Color.WHITE)
	mark_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.add_child(mark_label)

	var identity: = UiKit.column(row, 1, true, true)

	var title: = _label(_text("wallet.simple_title", "Wallet"), 34, EndChatTheme.text_primary())
	title.name = "Title"
	identity.add_child(title)

	_card_meta_label = _label("", 22, EndChatTheme.LABEL_TERTIARY)
	_card_meta_label.name = "SubtitleLabel"
	_card_meta_label.clip_text = true
	_card_meta_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	identity.add_child(_card_meta_label)

	return header

func _build_balance_card(crypto: bool) -> Control:
	var card: = PanelContainer.new()
	card.custom_minimum_size = Vector2(0.0, CARD_HEIGHT)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_stretch_ratio = 1.0
	card.add_theme_stylebox_override("panel", _balance_style(crypto))

	var content: = UiKit.column(card, 10, false)
	var top: = UiKit.row(content, 12)

	var icon: = PanelContainer.new()
	icon.custom_minimum_size = Vector2(48.0, 48.0)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var icon_style: = StyleBoxFlat.new()
	icon_style.bg_color = Color(1.0, 1.0, 1.0, 0.13)
	icon_style.set_corner_radius_all(14)
	icon.add_theme_stylebox_override("panel", icon_style)
	top.add_child(icon)

	var symbol: = _label("◇" if crypto else "▭", 27, Color.WHITE)
	symbol.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	symbol.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon.add_child(symbol)

	var caption: = _label(
		_text("wallet.crypto_value", "Crypto") if crypto else _text("wallet.card_balance", "Card balance"), 
		24, 
		Color(1.0, 1.0, 1.0, 0.72)
	)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(caption)

	var spacer: = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(spacer)

	var amount: = _label("—", 50, Color.WHITE)
	amount.clip_text = true
	amount.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	content.add_child(amount)
	if crypto:
		_crypto_balance_label = amount
	else:
		_card_balance_label = amount

	var footer: = _label(
		_text("wallet.crypto_balance_hint", "Current portfolio value") if crypto else _text("wallet.card_balance_hint", "Available on your card"), 
		22, 
		Color(1.0, 1.0, 1.0, 0.55)
	)
	content.add_child(footer)
	return card

func _build_history_header() -> Control:
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)

	var texts: = UiKit.column(row, 2)
	texts.add_child(_label(_text("wallet.history", "History"), 34, EndChatTheme.text_primary()))
	texts.add_child(_label(_text("wallet.history_hint", "Your latest card activity"), 22, EndChatTheme.LABEL_TERTIARY))

	_history_count_label = _label("", 22, EndChatTheme.LABEL_TERTIARY)
	_history_count_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_history_count_label)
	return row

func _update_identity(device_id: String) -> void :
	if _card_meta_label == null:
		return
	var digits: = WalletStateScript.get_card_number(device_id)
	var suffix: = digits.right(4) if not digits.is_empty() else "••••"
	_card_meta_label.text = "%s  ·  %s •••• %s" % [
		_holder_name(device_id), 
		_text("wallet.card_short", "Card"), 
		suffix, 
	]

func _update_balances(device_id: String) -> void :
	if _card_balance_label == null or _crypto_balance_label == null:
		return
	var currency: = WalletStateScript.get_currency(device_id)
	_card_balance_label.text = WalletStateScript.format_amount(WalletStateScript.get_balance(device_id), currency)
	_crypto_balance_label.text = WalletStateScript.format_amount(CryptoStateScript.get_portfolio_value(device_id), currency)

func _rebuild_history(device_id: String) -> void :
	if _history_list == null:
		return
	var previous_scroll: = _scroll.scroll_vertical if _scroll != null else 0
	for child in _history_list.get_children():
		_history_list.remove_child(child)
		child.queue_free()

	var transactions: = WalletStateScript.get_transactions(device_id)
	_history_count_label.text = _text("wallet.history_count", "%d operations") % transactions.size()
	if transactions.is_empty():
		var empty: = _label(_text("wallet.no_transactions", "No transactions yet"), 25, EndChatTheme.LABEL_TERTIARY)
		empty.custom_minimum_size = Vector2(0.0, 150.0)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_history_list.add_child(empty)
		return

	var currency: = WalletStateScript.get_currency(device_id)
	for index in range(transactions.size()):
		if index > 0:
			_history_list.add_child(_make_rule())
		_history_list.add_child(_build_transaction_row(transactions[index], currency))

	if _scroll != null:
		_scroll.set_deferred("scroll_vertical", previous_scroll)

func _build_transaction_row(transaction: Dictionary, currency: String) -> Control:
	var row: = HBoxContainer.new()
	row.custom_minimum_size = Vector2(0.0, 106.0)
	row.add_theme_constant_override("separation", 18)

	var amount: = float(transaction.get("amount", 0.0))
	var transaction_color: = POSITIVE if amount >= 0.0 else NEGATIVE
	var badge: = PanelContainer.new()
	badge.custom_minimum_size = Vector2(54.0, 54.0)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var badge_style: = StyleBoxFlat.new()
	badge_style.bg_color = Color(transaction_color.r, transaction_color.g, transaction_color.b, 0.14)
	badge_style.set_corner_radius_all(17)
	badge.add_theme_stylebox_override("panel", badge_style)
	row.add_child(badge)

	var sign_label: = _label("+" if amount >= 0.0 else "−", 28, transaction_color)
	sign_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sign_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(sign_label)

	var texts: = UiKit.column(row, 3, true, true)

	var label_text: = _tr_term(str(transaction.get("label", "")))
	var counterparty: = _tr_term(str(transaction.get("counterparty", "")))
	var title_text: = counterparty if not counterparty.is_empty() else label_text
	var title: = _label(title_text if not title_text.is_empty() else _text("wallet.transaction", "Transaction"), 26, EndChatTheme.text_primary())
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	texts.add_child(title)

	var detail_parts: Array[String] = []
	if not counterparty.is_empty() and not label_text.is_empty() and label_text != counterparty:
		detail_parts.append(label_text)
	var time_label: = _tr_term(str(transaction.get("time", "")))
	if not time_label.is_empty():
		detail_parts.append(time_label)
	var details: = _label(" · ".join(detail_parts), 21, EndChatTheme.LABEL_TERTIARY)
	details.clip_text = true
	details.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	texts.add_child(details)

	var value: = _label(WalletStateScript.format_signed_amount(amount, currency), 27, transaction_color if amount >= 0.0 else EndChatTheme.text_primary())
	value.custom_minimum_size.x = 210.0
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(value)
	return row

func _apply_responsive_layout() -> void :
	if _summary_row == null:
		return
	_summary_row.vertical = size.x < NARROW_WIDTH
	if _page_margin != null:
		_page_margin.custom_minimum_size.x = clampf(size.x - 96.0, PAGE_MIN_WIDTH, PAGE_MAX_WIDTH)

func _holder_name(device_id: String) -> String:
	if DeviceDirectory.is_player_device(device_id):
		var player_name: = StoryContext.get_player_display_name().strip_edges()
		if not player_name.is_empty():
			return player_name
	var holder: = WalletStateScript.get_holder_name(device_id).strip_edges()
	if not holder.is_empty():
		return holder
	var phone: = DeviceDirectory.find_device(device_id)
	return str(phone.get("holder_name", phone.get("name", _text("wallet.card_holder", "Card holder"))))

func _label(text: String, font_size: int, color: Color) -> Label:
	var label: = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _make_rule() -> Control:
	var rule: = ColorRect.new()
	rule.color = EndChatTheme.hairline()
	rule.custom_minimum_size = Vector2(0.0, 1.0)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule

func _header_style() -> StyleBoxFlat:
	var style: = StyleBoxFlat.new()
	style.bg_color = EndChatTheme.surface()
	return style

func _surface_style() -> StyleBoxFlat:
	var style: = StyleBoxFlat.new()
	style.bg_color = EndChatTheme.surface(true)
	style.border_color = Color(1.0, 1.0, 1.0, 0.08)
	style.set_border_width_all(1)
	style.set_corner_radius_all(EndChatTheme.CORNER_LARGE)
	style.set_content_margin_all(22)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.18)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0.0, 3.0)
	return style

func _balance_style(crypto: bool) -> StyleBoxFlat:
	var style: = StyleBoxFlat.new()
	style.bg_color = CRYPTO_ACCENT_DARK if crypto else WALLET_ACCENT_DARK
	style.border_color = Color(CRYPTO_ACCENT if crypto else WALLET_ACCENT, 0.48)
	style.set_border_width_all(1)
	style.set_corner_radius_all(28)
	style.set_content_margin_all(30)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.24)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0.0, 4.0)
	return style

func _tr_term(text: String) -> String:
	var clean_text: = text.strip_edges()
	if clean_text.is_empty():
		return clean_text
	var slug: = clean_text.to_lower()
	var out: = ""
	for index in slug.length():
		var character: = slug[index]
		out += character if (character >= "a" and character <= "z") or (character >= "0" and character <= "9") else "_"
	while out.contains("__"):
		out = out.replace("__", "_")
	out = out.lstrip("_").rstrip("_")
	return _text("wallet.term.%s" % out, clean_text) if not out.is_empty() else clean_text

func _text(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)
