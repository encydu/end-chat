extends RefCounted
# BrowserScreen parts A: Lustfit, KittyCoffee, Gogole renderers. Extracted from browser_screen.gd (R5).

const EndChatTheme = preload("res://src/presentation/endchat_theme.gd")
const StoryContextScript = preload("res://src/services/story_context.gd")

static func _render_lustfit(host) -> void:
	var accent: Color = host.BrowserStateScript.SITES["lustfit.club"]["accent"]

	var banner:= PanelContainer.new()
	banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner.add_theme_stylebox_override("panel", host._panel_style(Color(0.16, 0.09, 0.08, 1.0), EndChatTheme.CORNER_LARGE, 26))
	host._page_root.add_child(banner)
	var identity:= UiKit.column(banner, 4, false)
	identity.add_child(host._make_label("LUSTFIT CLUB", 46, accent))
	identity.add_child(host._make_label(host._text("browser.lustfit.tagline", "Train. Sweat. Repeat."), 24, host.TEXT_MUTED))

	var photo_path:= "res://assets/sites/lustfit_gym.png"
	if ResourceLoader.exists(photo_path):
		var photo:= TextureRect.new()
		photo.texture = load(photo_path)
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		photo.custom_minimum_size = Vector2(0, 320)
		photo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		host._page_root.add_child(photo)

	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", host._panel_style(host.CARD_BG, EndChatTheme.CORNER_LARGE, 30))
	host._page_root.add_child(card)
	var column:= UiKit.column(card, 14, false)
	var pitch: Label = host._make_label(host._text("browser.lustfit.pitch", "A gym built to let you progress at your own pace."), 30, host.TEXT_PRIMARY)
	pitch.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(pitch)
	for line in [
		host._text("browser.lustfit.item_weights", "Weight training"),
		host._text("browser.lustfit.item_cardio", "Cardio"),
		host._text("browser.lustfit.item_functional", "Functional training area"),
		host._text("browser.lustfit.item_lockers", "Locker rooms"),
		host._text("browser.lustfit.item_coaching", "Coaching"),
		host._text("browser.lustfit.item_open", "Open 7 days a week"),
	]:
		column.add_child(host._make_label("•  " + str(line), 23, host.TEXT_SECONDARY))
	column.add_child(host._make_label(host._text("browser.lustfit.free_visit", "First visit is free"), 24, accent))
	column.add_child(host._make_label("38 avenue des Ormes", 22, host.TEXT_MUTED))
	var button:= UiKit.sized_button(host._text("browser.lustfit.discover", "Discover the gym"), Vector2(320, 72), 26)
	EndChatTheme.apply_accent_button(button, accent)
	button.pressed.connect( func() -> void:
		host._show_status(host._text("browser.lustfit.discover_status", "Come by any afternoon. The first visit is on us.")))
	column.add_child(button)

static func _render_kittycoffee(host) -> void:
	var accent: Color = host.BrowserStateScript.SITES[host.KITTY_URL]["accent"]

	var sheet:= PanelContainer.new()
	sheet.name = "KittySheet"
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.add_theme_stylebox_override("panel", host._panel_style(host.KITTY_PAPER, EndChatTheme.CORNER_LARGE, 0))
	host._page_root.add_child(sheet)
	var page:= UiKit.column(sheet, 0, false)

	var hero: Texture2D = host._site_image(host.KITTY_BANNER)
	if hero != null:
		var photo:= TextureRect.new()
		photo.name = "KittyBanner"
		photo.texture = hero
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		photo.custom_minimum_size = Vector2(0, 460)
		photo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.add_child(photo)
	else:
		var band:= PanelContainer.new()
		band.add_theme_stylebox_override("panel", host._panel_style(host.KITTY_CREAM, 0, 70))
		var mark: Label = host._make_label("☕  🐈  ☕", 52, accent)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		band.add_child(mark)
		page.add_child(band)

	var header:= PanelContainer.new()
	header.add_theme_stylebox_override("panel", host._panel_style(host.KITTY_PAPER, 0, 28))
	page.add_child(header)
	var head_row:= UiKit.row(header, 30)
	var logo: Texture2D = host._site_image(host.KITTY_LOGO)
	if logo != null:
		var picture:= TextureRect.new()
		picture.name = "KittyLogo"
		picture.texture = logo
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2(170, 170)
		picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head_row.add_child(picture)
	else:
		var mark: Label = host._make_label("🐱", 88, accent)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head_row.add_child(mark)
	var identity:= UiKit.column(head_row, 8)
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	identity.add_child(host._make_label("KittyCoffee", 58, host.KITTY_INK))
	identity.add_child(host._make_label(host._text("browser.kittycoffee.tagline", "café · cats · all white"), 25, host.KITTY_SOFT))
	var pills:= HBoxContainer.new()
	pills.add_theme_constant_override("separation", 10)
	identity.add_child(pills)
	pills.add_child(host._kitty_pill(host._text("browser.kittycoffee.hiring_pill", "We're hiring!"), host.KITTY_PINK))
	pills.add_child(host._kitty_pill("📍 " + host.KITTY_ADDRESS, host.KITTY_CREAM))
	pills.add_child(host._kitty_pill("🕗 " + host._text("browser.kittycoffee.hours", "8am – 7pm, 7 days a week"), host.KITTY_CREAM))

	var about: VBoxContainer = host._kitty_card(page, host.KITTY_PAPER)
	about.add_child(host._make_label(host._text("browser.kittycoffee.about_title", "The café"), 32, host.KITTY_INK))
	var pitch: Label = host._make_label(host._text("browser.kittycoffee.pitch", "An all-white room, hanging plants, paw-shaped cushions, and a cat asleep on the windowsill. You come for the latte with the foam heart, you stay for the quiet."), 23, host.KITTY_SOFT)
	pitch.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.add_child(pitch)
	for line in [
		host._text("browser.kittycoffee.item_latte", "Latte art, a heart in every cup"),
		host._text("browser.kittycoffee.item_pastry", "Homemade pastries, cheesecake of the day"),
		host._text("browser.kittycoffee.item_cats", "A cat corner, with real ones"),
		host._text("browser.kittycoffee.item_plants", "Plants everywhere, light everywhere"),
		host._text("browser.kittycoffee.item_quiet", "Quiet, even on Saturdays"),
	]:
		about.add_child(host._make_label("•  " + str(line), 22, host.KITTY_INK))

	var menu: VBoxContainer = host._kitty_card(page, host.KITTY_CREAM)
	menu.add_child(host._make_label(host._text("browser.kittycoffee.menu_title", "The menu"), 32, host.KITTY_INK))
	for pair in [
		[host._text("browser.kittycoffee.menu_latte", "Heart latte"), "4,50 €"],
		[host._text("browser.kittycoffee.menu_cappuccino", "Cappuccino"), "4,20 €"],
		[host._text("browser.kittycoffee.menu_matcha", "Matcha latte"), "5,00 €"],
		[host._text("browser.kittycoffee.menu_chocolate", "Hot chocolate"), "4,00 €"],
		[host._text("browser.kittycoffee.menu_cheesecake", "Cheesecake of the day"), "5,50 €"],
		[host._text("browser.kittycoffee.menu_cookie", "Cat-paw cookie"), "2,50 €"],
	]:
		var line:= HBoxContainer.new()
		line.add_theme_constant_override("separation", 16)
		var item_name: Label = host._make_label(str(pair[0]), 23, host.KITTY_INK)
		item_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(item_name)
		var price: Label = host._make_label(str(pair[1]), 23, host.KITTY_GOLD)
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(price)
		menu.add_child(line)

	var cats: VBoxContainer = host._kitty_card(page, host.KITTY_PAPER)
	cats.add_child(host._make_label(host._text("browser.kittycoffee.cats_title", "The house cats"), 32, host.KITTY_INK))
	for line in [
		host._text("browser.kittycoffee.cat_mochi", "Mochi — sleeps on the windowsill, wakes up for no one"),
		host._text("browser.kittycoffee.cat_latte", "Latte — keeps an eye on the pastry case"),
		host._text("browser.kittycoffee.cat_nuage", "Nuage — picks her lap, not the other way round"),
	]:
		var cat: Label = host._make_label("🐾  " + str(line), 22, host.KITTY_SOFT)
		cat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cats.add_child(cat)

	var info: VBoxContainer = host._kitty_card(page, host.KITTY_CREAM)
	info.add_child(host._make_label(host._text("browser.kittycoffee.info_title", "Practical info"), 30, host.KITTY_INK))
	info.add_child(host._make_label("📍  " + host.KITTY_ADDRESS, 23, host.KITTY_INK))
	info.add_child(host._make_label("📞  " + host.KITTY_PHONE, 23, host.KITTY_INK))
	info.add_child(host._make_label("🕗  " + host._text("browser.kittycoffee.hours", "8am – 7pm, 7 days a week"), 23, host.KITTY_INK))
	info.add_child(host._make_label("🚏  " + host._text("browser.kittycoffee.transit", "Ten minutes from the centre, Lanternes stop"), 22, host.KITTY_SOFT))

	var hiring: VBoxContainer = host._kitty_card(page, host.KITTY_PAPER)
	hiring.add_child(host._make_label(host._text("browser.kittycoffee.hiring_pill", "We're hiring!"), 32, accent))
	var body: Label = host._make_label(host._text("browser.kittycoffee.hiring_body", "Waiter or barista, beginners welcome, part-time possible. Drop by with a CV, or without one: we'll make the coffee together."), 23, host.KITTY_SOFT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hiring.add_child(body)
	var share:= UiKit.sized_button("", Vector2(360, 74), 26)
	share.name = "ShareKitty"
	EndChatTheme.apply_accent_button(share, accent)
	if StoryContextScript.story_flag(host.KITTY_FLAG_SHARED):
		share.text = host._text("browser.kittycoffee.shared", "Sent to Lucia ✓")
		share.disabled = true
	elif StoryContextScript.story_flag(host.KITTY_FLAG_SEARCH):
		share.text = host._text("browser.kittycoffee.share_lina", "Share with Lucia")
		share.pressed.connect(host._share_kittycoffee)
	else:
		share.text = host._text("browser.kittycoffee.share", "Share")
		share.pressed.connect( func() -> void:
			host._show_status(host._text("browser.kittycoffee.copied_status", "Link copied: kittycoffee.fr")))
	hiring.add_child(share)

	var foot: Label = host._make_label("KittyCoffee · " + host.KITTY_ADDRESS + " · " + host.KITTY_PHONE, 18, host.KITTY_SOFT)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var foot_box:= PanelContainer.new()
	foot_box.add_theme_stylebox_override("panel", host._panel_style(host.KITTY_CREAM, 0, 18))
	foot_box.add_child(foot)
	page.add_child(foot_box)

static func _kitty_pill(host, text: String, background: Color) -> Control:
	var pill:= PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pill.add_theme_stylebox_override("panel", host._panel_style(background, 18, 9))
	pill.add_child(host._make_label("  " + text + "  ", 19, host.KITTY_INK))
	return pill

static func _kitty_card(host, parent: Control, background: Color) -> VBoxContainer:
	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", host._panel_style(background, 0, 28))
	parent.add_child(card)
	return UiKit.column(card, 12, false)

static func _render_gogole_home(host) -> void:
	var spacer:= Control.new()
	spacer.custom_minimum_size = Vector2(0, 90)
	host._page_root.add_child(spacer)

	var logo: Control = host._make_gogole_logo(96)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	host._page_root.add_child(logo)

	var search_row:= HBoxContainer.new()
	search_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	search_row.add_theme_constant_override("separation", 12)
	host._page_root.add_child(search_row)
	host._register_width_capped(search_row, 1100.0)

	var field:= LineEdit.new()
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.placeholder_text = host._text("browser.gogole.search_placeholder", "Search for an app, a site, anything")
	field.add_theme_font_size_override("font_size", 28)
	EndChatTheme.apply_line_edit(field)
	field.text_submitted.connect(host._on_search_submitted)
	search_row.add_child(field)

	var button:= Button.new()
	button.text = host._text("browser.gogole.search", "Search")
	button.custom_minimum_size = Vector2(200, 72)
	button.add_theme_font_size_override("font_size", 26)
	EndChatTheme.apply_accent_button(button, host.BrowserStateScript.SITES["gogole.com"]["accent"])
	button.pressed.connect( func() -> void: host._on_search_submitted(field.text))
	search_row.add_child(button)

	var hint: Label = host._make_label(host._text("browser.gogole.hint", "Downloads install straight onto this phone."), 23, host.TEXT_MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host._page_root.add_child(hint)

	var section_spacer:= Control.new()
	section_spacer.custom_minimum_size = Vector2(0, 40)
	host._page_root.add_child(section_spacer)

	host._page_root.add_child(host._make_label(host._text("browser.gogole.useful", "Useful links"), 30, host.TEXT_PRIMARY))

	var featured: Array = host.BrowserStateScript.get_featured_results()
	for result in featured:
		host._page_root.add_child(host._make_result_card(result))

static func _render_gogole_results(host) -> void:
	var header:= UiKit.row(host._page_root, 20)
	header.add_child(host._make_gogole_logo(34))

	var field:= LineEdit.new()
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	field.text = host._query
	field.add_theme_font_size_override("font_size", 26)
	EndChatTheme.apply_line_edit(field)
	field.text_submitted.connect(host._on_search_submitted)
	header.add_child(field)

	host._page_root.add_child(host._make_rule())

	var results: Array = host.BrowserStateScript.search(host._query)
	host._page_root.add_child(host._make_label(
		host._text("browser.gogole.result_count", "%d results for “%s”") % [results.size(), host._query],
		23,
		host.TEXT_MUTED
	))

	if results.is_empty():
		host._page_root.add_child(host._make_empty_card(
			host._text("browser.gogole.no_result_title", "Nothing found"),
			host._text("browser.gogole.no_result_body", "Try a site name, like onezone.")
		))
		return

	for result in results:
		host._page_root.add_child(host._make_result_card(result))

static func _make_result_card(host, result: Dictionary) -> Control:
	var kind:= str(result.get("kind", "note"))
	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", host._panel_style(host.CARD_BG, EndChatTheme.CORNER_MEDIUM, 22))

	var row:= UiKit.row(card, 20)
	var texts:= UiKit.column(row, 4)

	texts.add_child(host._make_label(str(result.get("url", "")), 21, host.TEXT_MUTED))
	var title: Label = host._make_label(str(result.get("title", "")), 28, host.ACCENT)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(title)
	var snippet: Label = host._make_label(str(result.get("snippet", "")), 23, host.TEXT_SECONDARY)
	snippet.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(snippet)

	if kind == "app":
		texts.add_child(host._make_label("%s · %.1f ★ · %.1f MB" % [
			str(result.get("developer", "")),
			float(result.get("rating", 0.0)),
			float(result.get("size_mb", 0.0)),
		], 21, host.TEXT_MUTED))

	var action:= VBoxContainer.new()
	action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	action.custom_minimum_size = Vector2(260, 0)
	row.add_child(action)

	match kind:
		"app":
			action.add_child(host._make_download_control(result))
		"link":
			var open_button:= Button.new()
			open_button.text = host._text("browser.open", "Open")
			open_button.custom_minimum_size = Vector2(0, 66)
			open_button.add_theme_font_size_override("font_size", 24)
			EndChatTheme.apply_control_button(open_button)
			open_button.pressed.connect(host._navigate.bind(str(result.get("url", "")), true))
			action.add_child(open_button)

	return card

static func _make_gogole_logo(host, font_size: int) -> Control:
	const LETTER_COLORS:= [
		Color(0.259, 0.522, 0.957, 1.0),
		Color(0.918, 0.263, 0.208, 1.0),
		Color(0.984, 0.737, 0.02, 1.0),
		Color(0.259, 0.522, 0.957, 1.0),
		Color(0.204, 0.659, 0.325, 1.0),
		Color(0.918, 0.263, 0.208, 1.0),
	]
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	var letters:= "Gogole"
	for index in range(letters.length()):
		row.add_child(host._make_label(letters[index], font_size, LETTER_COLORS[index % LETTER_COLORS.size()]))
	return row
