extends RefCounted
# BrowserScreen parts B: Onezone, Lamazone, DoubleLine, not-found renderers. Extracted from browser_screen.gd (R5).

const SecondLineProfile = preload("res://src/domain/second_line_profile.gd")
const WalletStateScript = preload("res://src/domain/wallet_state.gd")
const EndChatTheme = preload("res://src/presentation/endchat_theme.gd")

static func _render_onezone(host) -> void:
	var device_id:= DeviceDirectory.current_device_id()
	var accent: Color = host.BrowserStateScript.SITES["onezone.com"]["accent"]

	var banner:= PanelContainer.new()
	banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner.add_theme_stylebox_override("panel", host._panel_style(Color(0.106, 0.129, 0.161, 1.0), EndChatTheme.CORNER_LARGE, 26))
	host._page_root.add_child(banner)

	var banner_row:= UiKit.row(banner, 22)
	var identity:= UiKit.column(banner_row, 2, true, true)
	identity.add_child(host._make_label("Onezone", 46, accent))
	identity.add_child(host._make_label(host._text("browser.onezone.tagline", "Buy something for the people who matter."), 24, host.TEXT_MUTED))

	var wallet_box:= UiKit.column(banner_row, 2, false, true)
	var balance_caption: Label = host._make_label(host._text("browser.onezone.balance", "Your balance"), 21, host.TEXT_MUTED)
	balance_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	wallet_box.add_child(balance_caption)
	var balance: Label = host._make_label(
		WalletStateScript.format_amount(WalletStateScript.get_balance(device_id), WalletStateScript.get_currency(device_id)),
		32,
		host.TEXT_PRIMARY
	)
	balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	wallet_box.add_child(balance)

	var departments:= UiKit.row(host._page_root, 10)
	for department in host.BrowserStateScript.get_departments():
		var department_id:= str(department.get("id", ""))
		var chip:= Button.new()
		chip.text = host._text(str(department.get("key", "")), str(department.get("label", "")))
		chip.focus_mode = Control.FOCUS_NONE
		chip.custom_minimum_size = Vector2(0, 58)
		chip.add_theme_font_size_override("font_size", 23)
		if department_id == host._onezone_department:
			EndChatTheme.apply_accent_button(chip, accent)
		else:
			EndChatTheme.apply_control_button(chip)
		chip.pressed.connect(host._select_onezone_department.bind(department_id))
		departments.add_child(chip)

	var items: Array = host.BrowserStateScript.get_items(host._onezone_department)
	if items.is_empty():
		if host._onezone_department.is_empty():
			host._page_root.add_child(host._make_empty_card(
				host._text("browser.onezone.empty_title", "The shelves are empty"),
				host._text("browser.onezone.empty_body", "Onezone has not stocked anything yet. Come back when the story gives you something to buy.")
			))
		else:
			host._page_root.add_child(host._make_empty_card(
				host._text("browser.onezone.empty_department", "This department is empty for now."),
				""
			))
	else:
		for item in items:
			host._page_root.add_child(host._make_item_card(item))

	var orders: Array = host.BrowserStateScript.get_orders(device_id)
	if orders.is_empty():
		return

	host._page_root.add_child(host._make_label(host._text("browser.onezone.orders", "Your orders"), 30, host.TEXT_PRIMARY))
	for order in orders:
		var row:= HBoxContainer.new()
		row.custom_minimum_size = Vector2(0, 66)
		row.add_theme_constant_override("separation", 16)
		host._page_root.add_child(row)
		var title: Label = host._make_label(str(order.get("title", "")), 24, host.TEXT_SECONDARY)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(title)
		row.add_child(host._make_label(
			WalletStateScript.format_amount(float(order.get("price", 0.0)), WalletStateScript.get_currency(device_id)),
			24,
			host.TEXT_PRIMARY
		))

static func _make_item_card(host, item: Dictionary) -> Control:
	var device_id:= DeviceDirectory.current_device_id()
	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", host._panel_style(host.CARD_BG, EndChatTheme.CORNER_MEDIUM, 22))

	var row:= UiKit.row(card, 20)
	var texts:= UiKit.column(row, 4)
	texts.add_child(host._make_label(str(item.get("title", "")), 28, host.TEXT_PRIMARY))
	var description: Label = host._make_label(str(item.get("description", "")), 23, host.TEXT_MUTED)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(description)

	var action:= VBoxContainer.new()
	action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	action.custom_minimum_size = Vector2(240, 0)
	action.add_theme_constant_override("separation", 8)
	row.add_child(action)
	var price: Label = host._make_label(
		WalletStateScript.format_amount(float(item.get("price", 0.0)), WalletStateScript.get_currency(device_id)),
		28,
		host.TEXT_PRIMARY
	)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	action.add_child(price)

	var buy:= Button.new()
	buy.text = host._text("browser.onezone.buy", "Buy")
	buy.custom_minimum_size = Vector2(0, 62)
	buy.add_theme_font_size_override("font_size", 24)
	EndChatTheme.apply_accent_button(buy, host.BrowserStateScript.SITES["onezone.com"]["accent"])
	buy.pressed.connect(host._buy_item.bind(str(item.get("id", ""))))
	action.add_child(buy)

	return card

static func _render_lamazone(host) -> void:
	var accent: Color = host.BrowserStateScript.SITES["lamazone.com"]["accent"]

	var banner:= PanelContainer.new()
	banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner.add_theme_stylebox_override("panel", host._panel_style(Color(0.075, 0.098, 0.129, 1.0), EndChatTheme.CORNER_LARGE, 22))
	host._page_root.add_child(banner)
	var banner_row:= UiKit.row(banner, 26, false, true)
	var logo:= VBoxContainer.new()
	logo.add_theme_constant_override("separation", -16)
	logo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	banner_row.add_child(logo)
	logo.add_child(host._make_label("Lamazone", 40, host.TEXT_PRIMARY))
	var smile: Label = host._make_label("⌣", 30, accent)
	smile.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.add_child(smile)

	var search_field:= LineEdit.new()
	search_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search_field.placeholder_text = host._text("browser.lamazone.search_placeholder", "Search Lamazone")
	search_field.add_theme_font_size_override("font_size", 24)
	EndChatTheme.apply_line_edit(search_field)
	search_field.text_submitted.connect( func(_query: String) -> void:
		host._show_status(host._text("browser.lamazone.no_results", "No other items match.")))
	banner_row.add_child(search_field)

	var orders_hint: Label = host._make_label(host._text("browser.lamazone.orders_hint", "Returns & Orders"), 20, host.TEXT_MUTED)
	orders_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner_row.add_child(orders_hint)
	banner_row.add_child(host._make_label("🛒 " + host._text("browser.lamazone.cart", "Cart"), 24, host.TEXT_PRIMARY))

	host._page_root.add_child(host._make_label(
		host._text("browser.lamazone.breadcrumb", "Clothing › Cosplay & Costumes › Maid outfits"), 21, host.TEXT_MUTED))

	var sheet:= PanelContainer.new()
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.add_theme_stylebox_override("panel", host._panel_style(host.CARD_BG, EndChatTheme.CORNER_LARGE, 26))
	host._page_root.add_child(sheet)
	var sheet_row:= UiKit.row(sheet, 30)

	var photo:= TextureRect.new()
	photo.texture = load("res://assets/sites/lamazone_article.png")
	photo.custom_minimum_size = Vector2(420, 620)
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	photo.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	sheet_row.add_child(photo)

	var details:= UiKit.column(sheet_row, 10, true)
	var title: Label = host._make_label(host._text("browser.lamazone.product_title",
		"Complete French Maid Outfit — satin dress, lace apron, fishnet stockings & headpiece — Night Edition"), 29, host.TEXT_PRIMARY)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(title)
	details.add_child(host._make_label(host._text("browser.lamazone.brand", "Brand: MaidCouture"), 21, host.ACCENT))
	var stars:= UiKit.row(details, 10)
	stars.add_child(host._make_label("★★★★☆", 24, EndChatTheme.YELLOW))
	var rating: Label = host._make_label(host._text("browser.lamazone.rating", "4.3 · 1,284 ratings"), 21, host.TEXT_MUTED)
	rating.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stars.add_child(rating)
	details.add_child(host._make_rule())
	details.add_child(host._make_label(WalletStateScript.format_amount(167.0, "€"), 42, host.TEXT_PRIMARY))
	details.add_child(host._make_label(host._text("browser.lamazone.delivery", "FREE delivery tomorrow before 10 pm"), 22, EndChatTheme.GREEN))
	details.add_child(host._make_rule())
	for bullet_key in ["bullet_1", "bullet_2", "bullet_3", "bullet_4", "bullet_5"]:
		var bullet: Label = host._make_label("•  " + host._text("browser.lamazone." + bullet_key, ""), 22, host.TEXT_SECONDARY)
		bullet.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		details.add_child(bullet)

	var buy_box:= PanelContainer.new()
	buy_box.custom_minimum_size = Vector2(300, 0)
	buy_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	buy_box.add_theme_stylebox_override("panel", host._panel_style(Color(1, 1, 1, 0.04), EndChatTheme.CORNER_MEDIUM, 20))
	sheet_row.add_child(buy_box)
	var buy_column:= UiKit.column(buy_box, 12, false)
	buy_column.add_child(host._make_label(WalletStateScript.format_amount(167.0, "€"), 30, host.TEXT_PRIMARY))
	buy_column.add_child(host._make_label(host._text("browser.lamazone.stock", "In stock"), 22, EndChatTheme.GREEN))
	buy_column.add_child(host._make_label(host._text("browser.lamazone.quantity", "Quantity: 1"), 21, host.TEXT_MUTED))
	var add_cart:= Button.new()
	add_cart.text = host._text("browser.lamazone.add_cart", "Add to cart")
	add_cart.custom_minimum_size = Vector2(0, 58)
	add_cart.add_theme_font_size_override("font_size", 22)
	EndChatTheme.apply_accent_button(add_cart, Color(1.0, 0.83, 0.25, 1.0))
	add_cart.pressed.connect(host._show_status.bind(host._text("browser.lamazone.added", "Added to cart.")))
	buy_column.add_child(add_cart)
	var buy_now:= Button.new()
	buy_now.text = host._text("browser.lamazone.buy_now", "Buy now")
	buy_now.custom_minimum_size = Vector2(0, 58)
	buy_now.add_theme_font_size_override("font_size", 22)
	EndChatTheme.apply_accent_button(buy_now, accent)
	buy_now.pressed.connect(host._show_status.bind(host._text("browser.lamazone.ordered", "Order reserved — settle the transfer in Messages.")))
	buy_column.add_child(buy_now)
	var sold_by: Label = host._make_label(host._text("browser.lamazone.sold_by", "Sold by MaidCouture — Shipped by Lamazone"), 19, host.TEXT_MUTED)
	sold_by.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	buy_column.add_child(sold_by)

	host._page_root.add_child(host._make_label(host._text("browser.lamazone.reviews", "Customer reviews"), 28, host.TEXT_PRIMARY))
	for review in [
		["★★★★★", host._text("browser.lamazone.review_1", "“Great quality, arrived in one day. My girlfriend refuses to take it off.”"), host._text("browser.lamazone.review_1_author", "Kevin — Verified purchase")],
		["★★★★☆", host._text("browser.lamazone.review_2", "“The headpiece is fragile but the dress is gorgeous. Order one size up.”"), host._text("browser.lamazone.review_2_author", "Élodie — Verified purchase")],
	]:
		var card:= PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", host._panel_style(host.CARD_BG, EndChatTheme.CORNER_MEDIUM, 20))
		host._page_root.add_child(card)
		var review_column:= UiKit.column(card, 6, false)
		review_column.add_child(host._make_label(str(review[0]), 20, EndChatTheme.YELLOW))
		var review_body: Label = host._make_label(str(review[1]), 22, host.TEXT_SECONDARY)
		review_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		review_column.add_child(review_body)
		review_column.add_child(host._make_label(str(review[2]), 19, host.TEXT_MUTED))

static func _render_doubleline(host) -> void:
	var device_id:= DeviceDirectory.current_device_id()
	var accent: Color = host.BrowserStateScript.SITES["doubleline.app"]["accent"]

	var banner:= PanelContainer.new()
	banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner.add_theme_stylebox_override("panel", host._panel_style(Color(0.098, 0.141, 0.118, 1.0), EndChatTheme.CORNER_LARGE, 26))
	host._page_root.add_child(banner)

	var identity:= UiKit.column(banner, 4, false)
	identity.add_child(host._make_label("DoubleLine", 46, accent))
	var tagline: Label = host._make_label(
		host._text("browser.doubleline.tagline", "One phone, two numbers. Nobody has to know about the second one."),
		24,
		host.TEXT_MUTED
	)
	tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	identity.add_child(tagline)
	identity.add_child(host._make_label(host._text("browser.doubleline.author", "Made by NieR. Version 1.0. No licence, no support, no refunds."), 21, host.TEXT_MUTED))

	if SecondLineProfile.is_configured(device_id):
		host._render_doubleline_summary(device_id)
		return

	if SecondLineProfile.is_installed(device_id):
		host._render_doubleline_form(device_id, accent)
		return

	host._render_doubleline_install(accent)

static func _render_doubleline_install(host, accent: Color) -> void:
	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", host._panel_style(host.CARD_BG, EndChatTheme.CORNER_LARGE, 30))
	host._page_root.add_child(card)

	var column:= UiKit.column(card, 16, false)

	column.add_child(host._make_label(host._text("browser.doubleline.install_title", "Install DoubleLine"), 32, host.TEXT_PRIMARY))
	var body: Label = host._make_label(
		host._text("browser.doubleline.install_body", "The app opens a second line on this phone. You keep your number, you get another one, and you switch between them whenever you want. Nothing is shared between the two."),
		24,
		host.TEXT_SECONDARY
	)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(body)

	var button:= UiKit.sized_button(host._text("browser.doubleline.install", "Install"), Vector2(300, 72), 26)
	EndChatTheme.apply_accent_button(button, accent)
	button.pressed.connect(host._install_doubleline)
	column.add_child(button)

static func _render_doubleline_form(host, device_id: String, accent: Color) -> void:
	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", host._panel_style(host.CARD_BG, EndChatTheme.CORNER_LARGE, 30))
	host._page_root.add_child(card)

	var column:= UiKit.column(card, 14, false)

	column.add_child(host._make_label(host._text("browser.doubleline.form_title", "Set up your second number"), 32, host.TEXT_PRIMARY))
	var body: Label = host._make_label(
		host._text("browser.doubleline.form_body", "The operator needs a name and a date of birth to open a line. The password locks the second account so nobody opens it but you."),
		23,
		host.TEXT_MUTED
	)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(body)

	for field in SecondLineProfile.FIELDS:
		var field_id:= str(field.get("id", ""))
		var row:= UiKit.column(column, 6, false)
		row.add_child(host._make_label(host._text(str(field.get("key", "")), str(field.get("label", ""))), 22, host.TEXT_SECONDARY))

		var edit: LineEdit = host._doubleline_fields.get(field_id)
		if edit == null or not is_instance_valid(edit):
			edit = LineEdit.new()
			edit.add_theme_font_size_override("font_size", 26)
			edit.secret = bool(field.get("secret", false))
			edit.placeholder_text = host._doubleline_placeholder(field_id)
			EndChatTheme.apply_line_edit(edit)
			edit.text_submitted.connect( func(_text: String) -> void: host._submit_doubleline_form())
			host._doubleline_fields[field_id] = edit
		elif edit.get_parent() != null:
			edit.get_parent().remove_child(edit)

		edit.custom_minimum_size = Vector2(0, 68)
		row.add_child(edit)

	if not host._doubleline_error.is_empty():
		column.add_child(host._make_label(host._doubleline_error, 22, EndChatTheme.RED))

	var submit:= Button.new()
	submit.text = host._text("browser.doubleline.open_line", "Open the line")
	submit.custom_minimum_size = Vector2(320, 72)
	submit.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	submit.add_theme_font_size_override("font_size", 26)
	EndChatTheme.apply_accent_button(submit, accent)
	submit.pressed.connect(host._submit_doubleline_form)
	column.add_child(submit)

static func _doubleline_placeholder(host, field_id: String) -> String:
	match field_id:
		"birth_date":
			return host._text("browser.doubleline.birth_hint", "DD/MM/YYYY")
		"password":
			return host._text("browser.doubleline.password_hint", "At least 4 characters")
		_:
			return ""

static func _doubleline_error_label(host, reason: String) -> String:
	match reason:
		"missing_field":
			return host._text("browser.doubleline.error_missing", "Fill in every field.")
		"weak_password":
			return host._text("browser.doubleline.error_password", "The password is too short.")
		"bad_birth_date":
			return host._text("browser.doubleline.error_birth", "Write the date of birth as DD/MM/YYYY.")
		"not_installed":
			return host._text("browser.doubleline.error_install", "Install DoubleLine first.")
		_:
			return host._text("wallet.error_generic", "Operation refused.")

static func _render_doubleline_summary(host, device_id: String) -> void:
	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", host._panel_style(host.CARD_BG, EndChatTheme.CORNER_LARGE, 30))
	host._page_root.add_child(card)

	var column:= UiKit.column(card, 12, false)

	column.add_child(host._make_label(host._text("browser.doubleline.live_title", "Your second line is live"), 32, EndChatTheme.GREEN))
	column.add_child(host._make_label(SecondLineProfile.get_number(device_id), 40, host.TEXT_PRIMARY))
	column.add_child(host._make_label(SecondLineProfile.get_display_name(device_id), 25, host.TEXT_SECONDARY))
	column.add_child(host._make_label(
		host._text("browser.doubleline.born", "Date of birth: %s") % SecondLineProfile.get_field(device_id, "birth_date"),
		22,
		host.TEXT_MUTED
	))

	var hint: Label = host._make_label(
		host._text("browser.doubleline.switch_hint", "Switch between your two numbers from the phone button at the top of the screen."),
		23,
		host.TEXT_MUTED
	)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(hint)

static func _render_not_found(host) -> void:
	var spacer:= Control.new()
	spacer.custom_minimum_size = Vector2(0, 120)
	host._page_root.add_child(spacer)

	var icon: Label = host._make_label("⚠", 96, host.TEXT_MUTED)
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host._page_root.add_child(icon)

	var title: Label = host._make_label(host._text("browser.not_found_title", "Site not found"), 38, host.TEXT_PRIMARY)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host._page_root.add_child(title)

	var body: Label = host._make_label(
		host._text("browser.not_found_body", "%s does not answer. Only Onezone and Gogole exist in this game.") % host._url,
		24,
		host.TEXT_MUTED
	)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host._page_root.add_child(body)

	var button:= UiKit.sized_button(host._text("browser.search_instead", "Search on Gogole instead"), Vector2(420, 68), 24, Control.SIZE_SHRINK_CENTER)
	EndChatTheme.apply_control_button(button)
	button.pressed.connect( func() -> void: host._navigate(host._url, true))
	host._page_root.add_child(button)
