extends RefCounted
# BrowserScreen parts C: Ghostlink/Fivurr renderers and shared UI builders. Extracted from browser_screen.gd (R5).

const WalletStateScript = preload("res://src/domain/wallet_state.gd")
const FreelanceStateScript = preload("res://src/domain/freelance_state.gd")
const FreelanceDataScript = preload("res://src/domain/freelance_data.gd")
const EndChatTheme = preload("res://src/presentation/endchat_theme.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")

static func _ghostlink_mono(host) -> SystemFont:
	var font:= SystemFont.new()
	font.font_names = PackedStringArray(["Menlo", "Consolas", "DejaVu Sans Mono", "monospace"])
	return font

static func _ghostlink_label(host, text: String, font_size: int, color: Color) -> Label:
	var label:= Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", host._ghostlink_mono())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

static func _render_ghostlink(host) -> void:
	if not host._ghostlink_access_granted():
		host._render_not_found()
		return

	if host._ghostlink_stage > 0 and not host._ghostlink_running\
	and not host._ghostlink_installed():
		host._ghostlink_stage = 0
	var night:= Color(0.024, 0.051, 0.035, 1.0)
	var phosphor:= Color(0.325, 0.949, 0.573, 1.0)
	var dim:= Color(0.18, 0.48, 0.31, 1.0)

	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", host._panel_style(night, EndChatTheme.CORNER_LARGE, 40))
	host._page_root.add_child(card)

	var column:= UiKit.column(card, 14, false)
	column.alignment = BoxContainer.ALIGNMENT_CENTER

	column.add_child(host._ghostlink_label(host.GHOSTLINK_ART, 20, dim))
	column.add_child(host._ghostlink_label("GHOSTLINK", 52, phosphor))
	column.add_child(host._ghostlink_label("PRIVATE BUILD", 22, dim))
	column.add_child(host._ghostlink_label("ACCESS GRANTED", 22, phosphor))

	var gap:= Control.new()
	gap.custom_minimum_size = Vector2(0, 26)
	column.add_child(gap)

	if host._ghostlink_installed():
		column.add_child(host._ghostlink_label("INSTALLATION COMPLETE", 26, phosphor))
		column.add_child(host._ghostlink_label("build already present on this device", 18, dim))
		return

	if host._ghostlink_stage == 0:
		var button:= UiKit.sized_button("[ DOWNLOAD ]", Vector2(360, 84), 28)
		button.add_theme_font_override("font", host._ghostlink_mono())
		EndChatTheme.apply_accent_button(button, phosphor)
		button.pressed.connect(host._ghostlink_download)
		column.add_child(button)
		return

	for index in mini(host._ghostlink_stage, host.GHOSTLINK_LINES.size()):
		column.add_child(host._ghostlink_label("> " + str(host.GHOSTLINK_LINES[index]), 18, dim))
	var bar:= ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(420, 14)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.max_value = float(host.GHOSTLINK_LINES.size())
	bar.value = float(mini(host._ghostlink_stage, host.GHOSTLINK_LINES.size()))
	bar.add_theme_stylebox_override("background", host._panel_style(Color(1, 1, 1, 0.06), 7))
	bar.add_theme_stylebox_override("fill", host._panel_style(phosphor, 7))
	column.add_child(bar)
	if host._ghostlink_stage > host.GHOSTLINK_LINES.size():
		column.add_child(host._ghostlink_label("INSTALLATION COMPLETE", 26, phosphor))

static func _render_fivurr(host) -> void:

	if Engine.has_meta("ec_nova_hint"):
		var hint: Callable = Engine.get_meta("ec_nova_hint")
		if hint.is_valid(): hint.call("fivurr")

	var device_id:= DeviceDirectory.current_device_id()
	var accent: Color = host.BrowserStateScript.SITES["fivurr.com"]["accent"]
	var published:= FreelanceStateScript.is_published(device_id)

	host._page_root.add_child(host._make_fivurr_masthead(accent, published))
	host._page_root.add_child(host._make_fivurr_gig_card(device_id, accent, published))
	if published:
		host._page_root.add_child(host._make_fivurr_stats(device_id, accent))
	host._page_root.add_child(host._make_fivurr_how(device_id, accent))
	host._page_root.add_child(host._make_fivurr_categories())

static func _make_fivurr_masthead(host, accent: Color, published: bool) -> Control:
	var row:= HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 18)

	var brand:= UiKit.column(row, 1, true, true)
	brand.add_child(host._make_label("Fivurr", 40, accent))
	var tagline: Label = host._make_label(
		host._text("browser.fivurr.tagline", "Put your skills online and let the briefs come to you."),
		21,
		host.TEXT_MUTED
	)
	tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	brand.add_child(tagline)

	var pill:= PanelContainer.new()
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tint: Color = accent if published else host.TEXT_MUTED
	pill.add_theme_stylebox_override("panel", host._panel_style(Color(tint, 0.16), 18, 0))
	var pill_row:= UiKit.pad(pill, 18, 9, 18, 9)
	var pill_box:= UiKit.row(pill_row, 10)

	var dot:= Panel.new()
	dot.custom_minimum_size = Vector2(10, 10)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.add_theme_stylebox_override("panel", host._panel_style(tint, 5, 0))
	pill_box.add_child(dot)
	pill_box.add_child(host._make_label(
		host._text("browser.fivurr.status_live", "Online") if published else host._text("browser.fivurr.status_off", "Offline"),
		21,
		tint
	))
	row.add_child(pill)

	return row

static func _make_fivurr_gig_card(host, device_id: String, accent: Color, published: bool) -> Control:
	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", host._panel_style(host.FIVURR_SURFACE, EndChatTheme.CORNER_LARGE, 30))

	var column:= UiKit.column(card, 22)
	var seller:= UiKit.row(column, 16)

	var avatar:= PanelContainer.new()
	avatar.custom_minimum_size = Vector2(64, 64)
	avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	avatar.add_theme_stylebox_override("panel", host._panel_style(Color(accent, 0.22), 32, 0))
	seller.add_child(avatar)
	var seller_name:= DeviceDirectory.device_display_name(device_id)
	var initial: Label = host._make_label(seller_name.substr(0, 1).to_upper() if not seller_name.is_empty() else "?", 27, accent)
	initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	avatar.add_child(initial)

	var seller_text:= UiKit.column(seller, 1, true, true)
	seller_text.add_child(host._make_label(seller_name, 25, host.FIVURR_INK))

	var meta:= UiKit.row(seller_text, 10)
	meta.add_child(host._make_label("@%s" % FreelanceStateScript.player_handle(seller_name), 20, Color(accent, 0.9)))
	var ratings:= FreelanceStateScript.rating_count(device_id)
	if ratings <= 0:
		meta.add_child(host._make_label(host._text("browser.fivurr.seller_level", "New seller"), 20, host.TEXT_MUTED))
	else:
		var average:= FreelanceStateScript.average_stars(device_id)
		meta.add_child(host._make_label("★ %.1f" % average, 20, accent))
		meta.add_child(host._make_label(host._text("browser.fivurr.reviews", "%d reviews") % ratings, 20, host.TEXT_MUTED))

	var title: Label = host._make_label(host._text("browser.fivurr.gig_title", FreelanceStateScript.AD_TITLE), 31, host.FIVURR_INK)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(title)

	var body: Label = host._make_label(
		host._text(
			"browser.fivurr.gig_body",
			"Tell me your trade, your two colours and the shape of the page. You get a site that loads before anyone loses patience."
		),
		22,
		host.TEXT_SECONDARY
	)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(body)

	var footer:= UiKit.row(column, 24)
	var price_box:= UiKit.column(footer, 1, true, true)
	var currency:= WalletStateScript.get_currency(device_id)
	var band:= FreelanceStateScript.budget_range(device_id)
	price_box.add_child(host._make_label(host._text("browser.fivurr.price_from", "Starting at"), 20, host.TEXT_MUTED))
	var price_row:= UiKit.row(price_box, 10)
	price_row.add_child(host._make_label(
		WalletStateScript.format_amount(FreelanceStateScript.ad_price_from(device_id), currency),
		32,
		host.FIVURR_INK
	))
	price_row.add_child(host._make_label(
		host._text("browser.fivurr.price_up_to", "up to %s") % WalletStateScript.format_amount(float(band[1]), currency),
		20,
		host.TEXT_MUTED
	))

	var action:= Button.new()
	action.custom_minimum_size = Vector2(280, 66)
	action.add_theme_font_size_override("font_size", 23)
	action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if published:
		action.text = host._text("browser.fivurr.pause", "Take the listing down")
		EndChatTheme.apply_control_button(action)
		action.pressed.connect(host._on_fivurr_unpublish)
	else:
		action.text = host._text("browser.fivurr.publish", "Publish the listing")
		EndChatTheme.apply_accent_button(action, accent)
		action.pressed.connect(host._on_fivurr_publish)
	footer.add_child(action)

	return card

static func _make_fivurr_stats(host, device_id: String, accent: Color) -> Control:
	var stats:= FreelanceStateScript.get_stats(device_id)
	var currency:= WalletStateScript.get_currency(device_id)

	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", host._panel_style(host.FIVURR_SURFACE, EndChatTheme.CORNER_LARGE, 24))

	var row:= UiKit.row(card, 0)

	var entries:= [
		[host._text("browser.fivurr.stat_open", "Open briefs"), str(int(stats.get("pending", 0)))],
		[host._text("browser.fivurr.stat_done", "Delivered"), str(int(stats.get("completed", 0)))],
		[
			host._text("browser.fivurr.stat_earned", "Earned"),
			WalletStateScript.format_amount(float(stats.get("earned", 0.0)), currency),
		],
		[
			host._text("browser.fivurr.stat_rating", "Rating"),
			("★ %.1f" % float(stats.get("average_stars", 0.0))) if int(stats.get("ratings", 0)) > 0 else "—",
		],
	]

	for index in range(entries.size()):
		if index > 0:
			var divider:= ColorRect.new()
			divider.color = host.FIVURR_HAIR
			divider.custom_minimum_size = Vector2(1, 46)
			divider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(divider)

		var cell:= UiKit.column(row, 3, true, true)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var value: Label = host._make_label(str(entries[index][1]), 29, accent)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(value)
		var caption: Label = host._make_label(str(entries[index][0]), 19, host.TEXT_MUTED)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(caption)

	return card

static func _make_fivurr_how(host, device_id: String, accent: Color) -> Control:
	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", host._panel_style(host.FIVURR_SURFACE, EndChatTheme.CORNER_LARGE, 28))

	var column:= UiKit.column(card, 18)
	column.add_child(host._make_label(host._text("browser.fivurr.how", "How it works"), 25, host.FIVURR_INK))

	var steps:= [
		host._text("browser.fivurr.step_1", "Publish once. One or two clients write to Mail every day."),
		host._text("browser.fivurr.step_2", "Accept a brief. One project at a time, and the offer expires after %d days.") % FreelanceStateScript.EMAIL_LIFETIME_DAYS,
		host._text("browser.fivurr.step_3", "Build it in Wixel against a %d second clock.") % int(FreelanceStateScript.BUILD_SECONDS),
		host._text("browser.fivurr.step_4", "Deliver once. No mistake pays in full, each one costs you."),
	]

	for index in range(steps.size()):
		var line:= UiKit.row(column, 16)

		var badge:= PanelContainer.new()
		badge.custom_minimum_size = Vector2(34, 34)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge.add_theme_stylebox_override("panel", host._panel_style(Color(accent, 0.18), 17, 0))
		var number: Label = host._make_label(str(index + 1), 20, accent)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.add_child(number)
		line.add_child(badge)

		var text: Label = host._make_label(str(steps[index]), 22, host.TEXT_SECONDARY)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(text)

	return card

static func _make_fivurr_categories(host) -> Control:
	var column:= UiKit.column(null, 14)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(host._make_label(host._text("browser.fivurr.demand", "Who is hiring"), 25, host.FIVURR_INK))

	var flow:= HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 10)
	column.add_child(flow)

	for category_id in FreelanceDataScript.CATEGORY_ORDER:
		flow.add_child(host._make_fivurr_category_chip(str(category_id)))

	return column

static func _make_fivurr_category_chip(host, category_id: String) -> Control:
	var accent:= FreelanceDataScript.category_accent(category_id)

	var chip:= PanelContainer.new()
	chip.add_theme_stylebox_override("panel", host._panel_style(Color(accent, 0.14), 18, 0))

	var row:= UiKit.row(UiKit.pad(chip, 16, 9, 18, 9), 10)

	var dot:= Panel.new()
	dot.custom_minimum_size = Vector2(11, 11)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.add_theme_stylebox_override("panel", host._panel_style(accent, 6, 0))
	row.add_child(dot)
	row.add_child(host._make_label(FreelanceDataScript.category_label(category_id), 21, host.FIVURR_INK))

	return chip

static func _make_round_button(host, glyph: String, tooltip: String) -> Button:
	var button:= Button.new()
	button.text = glyph
	button.tooltip_text = tooltip
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(66, 66)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 30)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, host.TEXT_SECONDARY)
	button.add_theme_color_override("font_disabled_color", EndChatTheme.LABEL_QUATERNARY)
	button.add_theme_stylebox_override("normal", host._round_style(Color(1, 1, 1, 0)))
	button.add_theme_stylebox_override("hover", host._round_style(Color(1, 1, 1, 0.08)))
	button.add_theme_stylebox_override("pressed", host._round_style(Color(1, 1, 1, 0.12)))
	button.add_theme_stylebox_override("disabled", host._round_style(Color(1, 1, 1, 0)))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return button

static func _round_style(host, color: Color) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(33)
	style.anti_aliasing = true
	return style

static func _style_flat_button(host, button: Button, active: bool) -> void:
	var background:= Color(1, 1, 1, 0.09) if active else Color(1, 1, 1, 0)
	button.add_theme_stylebox_override("normal", host._panel_style(background, EndChatTheme.CORNER_SMALL, 0))
	button.add_theme_stylebox_override("hover", host._panel_style(Color(1, 1, 1, 0.12), EndChatTheme.CORNER_SMALL, 0))
	button.add_theme_stylebox_override("pressed", host._panel_style(Color(1, 1, 1, 0.16), EndChatTheme.CORNER_SMALL, 0))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, host.TEXT_PRIMARY if active else host.TEXT_SECONDARY)

static func _make_empty_card(host, title: String, body: String) -> Control:
	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 240)
	card.add_theme_stylebox_override("panel", host._panel_style(host.CARD_BG, EndChatTheme.CORNER_LARGE, 30))

	var column:= VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 10)
	card.add_child(column)

	var title_label: Label = host._make_label(title, 30, host.TEXT_PRIMARY)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title_label)

	var body_label: Label = host._make_label(body, 24, host.TEXT_MUTED)
	body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(body_label)
	return card

static func _fit_label_width(host, label: Label, minimum: float = 0.0) -> Label:
	# P1-09/P1-12: clip_text pada Label menjatuhkan lebar minimum ke 1 px sehingga judul dapat
	# diremuk oleh row; lebar teks nyata dipakai sebagai minimum agar judul tidak pernah kolaps.
	if label == null:
		return label
	var font: Font = label.get_theme_font("font")
	var font_size: int = label.get_theme_font_size("font_size")
	var text_width:= font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x if font != null else 0.0
	label.custom_minimum_size.x = maxf(minimum, ceilf(text_width))
	return label

static func _make_label(host, text: String, font_size: int, color: Color) -> Label:
	var label:= Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

static func _panel_style(host, background: Color, radius: int = 0, padding: int = 0) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = background
	style.set_corner_radius_all(radius)
	if padding > 0:
		style.set_content_margin_all(padding)
	return style

static func _make_rule(host) -> Control:
	var rule:= ColorRect.new()
	rule.color = host.RULE
	rule.custom_minimum_size = Vector2(0, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule

static func _text(host, key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)
