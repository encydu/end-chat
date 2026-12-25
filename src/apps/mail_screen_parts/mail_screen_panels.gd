extends RefCounted

# Builder header, baris inbox & panel detail MailScreen (dipindah dari mail_screen.gd, perilaku sama).
# Semua fungsi statis menerima host (MailScreen) sebagai parameter pertama bila perlu.

const EndChatTheme = preload("res://src/presentation/endchat_theme.gd")
const FreelanceStateScript = preload("res://src/domain/freelance_state.gd")
const FreelanceDataScript = preload("res://src/domain/freelance_data.gd")

static func _build_header(host) -> Control:
	var panel:= PanelContainer.new()
	panel.add_theme_stylebox_override("panel", host._panel_style(EndChatTheme.SURFACE, 0))

	var margin:= UiKit.pad(panel, 40, 28, 40, 28)

	var row:= UiKit.row(margin, 25)

	host._back_button = host._make_button("‹", host.ACCENT, false)
	host._back_button.custom_minimum_size = Vector2(80.6, PhoneTheme.TOUCH_MIN)
	host._back_button.visible = false
	host._back_button.pressed.connect(host._on_back_pressed)
	row.add_child(host._back_button)

	row.add_child(host._make_app_icon())

	var titles:= UiKit.column(row, 3)

	host._title_label = host._make_label(host._text("mail.title", "Mail"), 26, EndChatTheme.LABEL)
	titles.add_child(host._title_label)

	host._subtitle_label = host._make_label("", 15, EndChatTheme.LABEL_TERTIARY)
	host._subtitle_label.clip_text = true
	host._subtitle_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	titles.add_child(host._subtitle_label)

	var right:= UiKit.column(row, 3, false, true)
	right.alignment = BoxContainer.ALIGNMENT_CENTER

	host._count_label = host._make_label("", 15, EndChatTheme.LABEL_SECONDARY)
	host._count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(host._count_label)

	host._rating_label = host._make_label("", 15, host.WARN)
	host._rating_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(host._rating_label)

	return panel

static func _empty_inbox_notice(host) -> Control:
	if not FreelanceStateScript.is_published(host._active_device_id):
		return host._make_notice(
			host._text("mail.empty_unpublished_title", "No listing online"),
			host._text("mail.empty_unpublished_body", "Publish your Fivurr listing in the browser and clients start writing.")
		)
	return host._make_notice(
		host._text("mail.empty_title", "Nothing yet"),
		host._text("mail.empty_body", "Your listing is online. The first brief usually lands within the day.")
	)

static func _make_row(host, job: Dictionary) -> Control:
	var job_id:= int(job.get("id", -1))
	var status:= str(job.get("status", "new"))
	var unread:= not bool(job.get("read", false))
	var selected = job_id == host._selected_id
	var category:= str(job.get("category", ""))
	var accent = FreelanceDataScript.category_accent(category)

	var panel:= PanelContainer.new()
	panel.name = "Mail%d" % job_id
	panel.custom_minimum_size.y = host.ROW_HEIGHT
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	panel.add_theme_stylebox_override("panel", host._row_style(selected, accent))
	panel.gui_input.connect(host._on_row_input.bind(job_id))
	panel.mouse_entered.connect( func() -> void:
		if job_id != host._selected_id:
			panel.add_theme_stylebox_override("panel", host._row_style_hover(accent))
	)
	panel.mouse_exited.connect( func() -> void:
		panel.add_theme_stylebox_override("panel", host._row_style(job_id == host._selected_id, accent))
	)

	var margin:= MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 19)
	margin.add_theme_constant_override("margin_bottom", 19)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(margin)

	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", 19)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)

	row.add_child(host._make_avatar(
		FreelanceDataScript.initials(str(job.get("first_name", "")), str(job.get("last_name", ""))),
		accent
	))

	var text:= UiKit.column(row, 5, true, true)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var top:= HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(top)

	var sender = host._make_label(FreelanceStateScript.client_name(job), 16, EndChatTheme.LABEL)
	sender.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sender.clip_text = true
	sender.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if unread:
		sender.add_theme_font_override("font", host._bold_font())
	top.add_child(sender)

	if unread:
		var dot:= Panel.new()
		dot.custom_minimum_size = Vector2(21.7, 21.7)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.add_theme_stylebox_override("panel", host._panel_style(host.ACCENT, 5))
		top.add_child(dot)

	var subject = host._make_label(
		host._text("mail.subject", "Website for %s") % str(job.get("company", "")),
		14,
		EndChatTheme.LABEL_SECONDARY
	)
	subject.clip_text = true
	subject.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.add_child(subject)

	var meta:= HBoxContainer.new()
	meta.add_theme_constant_override("separation", 12)
	meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(meta)

	var amount = host._make_label(host._money(float(job.get("amount", 0.0))), 14, host.POSITIVE)
	amount.add_theme_font_override("font", host._bold_font())
	meta.add_child(amount)

	if status != "new":
		meta.add_child(host._make_chip(host._status_text(status), host._status_color(status)))

	return panel

static func _build_detail_head(host, job: Dictionary, accent: Color) -> Control:
	var column:= VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 22)

	var subject = host._make_label(
		host._text("mail.subject", "Website for %s") % str(job.get("company", "")),
		27,
		EndChatTheme.LABEL
	)
	subject.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subject.add_theme_font_override("font", host._bold_font())
	column.add_child(subject)

	var sender_row:= UiKit.row(column, 22)

	sender_row.add_child(host._make_avatar(
		FreelanceDataScript.initials(str(job.get("first_name", "")), str(job.get("last_name", ""))),
		accent,
		81.0
	))

	var who:= UiKit.column(sender_row, 5, true, true)

	var name_label = host._make_label(FreelanceStateScript.client_name(job), 18, EndChatTheme.LABEL)
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	who.add_child(name_label)

	var address = host._make_label(FreelanceStateScript.client_email(job), 14, EndChatTheme.LABEL_TERTIARY)
	address.clip_text = true
	address.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	who.add_child(address)

	var amount = host._make_label(host._money(float(job.get("amount", 0.0))), 26, host.POSITIVE)
	amount.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	amount.add_theme_font_override("font", host._bold_font())
	sender_row.add_child(amount)

	return column

static func _build_detail_body(host, job: Dictionary) -> Control:
	var column:= VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 22)

	var greeting = host._make_label(
		host._text("mail.greeting", "Hello,"),
		16,
		EndChatTheme.LABEL_SOFT
	)
	column.add_child(greeting)

	var body = host._make_label(FreelanceStateScript.brief_of(job), 16, EndChatTheme.LABEL_SOFT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(body)

	var signature = host._make_label(
		"%s\n%s" % [FreelanceStateScript.client_name(job), str(job.get("company", ""))],
		15,
		EndChatTheme.LABEL_TERTIARY
	)
	column.add_child(signature)

	return column

static func _build_requirements(host, job: Dictionary, accent: Color) -> Control:
	var category:= str(job.get("category", ""))
	var raw_wants: Variant = job.get("wants", {})
	var wants: Dictionary = raw_wants if typeof(raw_wants) == TYPE_DICTIONARY else {}

	var panel:= PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", host._card_style(accent))

	var margin:= UiKit.pad(panel, 31, 28, 31, 31)
	var column:= UiKit.column(margin, 22)

	var head:= UiKit.row(column, 16)

	var title = host._make_label(host._text("mail.spec_title", "What I need"), 17, EndChatTheme.LABEL)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", host._bold_font())
	head.add_child(title)
	head.add_child(host._make_chip(FreelanceDataScript.category_label(category), accent, true))

	var grid:= UiKit.grid(column, 2, 28, 16)

	for slot in FreelanceDataScript.SLOT_ORDER:
		grid.add_child(host._make_label(host._slot_label(slot), 15, EndChatTheme.LABEL_TERTIARY))
		var value = host._make_label(
			FreelanceDataScript.component_name(category, slot, str(wants.get(slot, ""))),
			15,
			EndChatTheme.LABEL
		)
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		value.clip_text = true
		value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		grid.add_child(value)

	grid.add_child(host._make_label(host._text("mail.spec_colors", "Colours"), 15, EndChatTheme.LABEL_TERTIARY))

	var swatches:= UiKit.row(grid, 16, true)

	var raw_colors: Variant = job.get("colors", [])
	var colors: Array = raw_colors if typeof(raw_colors) == TYPE_ARRAY else []
	for color_id in colors:
		swatches.add_child(host._make_swatch(str(color_id)))

	return panel

static func _build_deadline_notice(host, job: Dictionary) -> Control:
	var days = FreelanceStateScript.days_left(job)
	var life = host._text("mail.expires_today", "This offer disappears at the end of the day.") if days <= 1\
	else host._text("mail.expires_in", "This offer disappears in %d days.") % days
	return host._build_banner(
		host._text("mail.offer_title", "Still open"),
		"%s\n%s" % [
			life,
			host._text(
				"mail.offer_rules",
				"Once accepted you get %d seconds in Wixel, and a single delivery."
			) % int(FreelanceStateScript.BUILD_SECONDS),
		],
		host.WARN
	)

static func _build_banner(host, title: String, body: String, tint: Color, stars: int = 0) -> Control:
	var panel:= PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", host._card_style(tint, 0.14))

	var margin:= UiKit.pad(panel, 28, 22, 28, 25)
	var column:= UiKit.column(margin, 9)

	var heading = host._make_label(title, 16, tint)
	heading.add_theme_font_override("font", host._bold_font())
	column.add_child(heading)

	var text = host._make_label(body, 15, EndChatTheme.LABEL_SECONDARY)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(text)

	if stars > 0:
		column.add_child(host._build_stars_row(stars, tint))

	return panel

static func _build_stars_row(host, stars: int, tint: Color) -> Control:
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)

	var glyphs = host._make_label(FreelanceStateScript.star_glyphs(stars), 22, tint)
	glyphs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(glyphs)

	var caption = host._make_label(
		host._text("mail.rating_line", "%d out of 5 from this client") % stars,
		14,
		EndChatTheme.LABEL_TERTIARY
	)
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(caption)

	return row

static func _build_actions(host, job: Dictionary, accent: Color) -> Control:
	var row:= HFlowContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("h_separation", 19)
	row.add_theme_constant_override("v_separation", 19)

	var job_id:= int(job.get("id", -1))
	var status:= str(job.get("status", "new"))

	match status:
		"new":
			var busy = FreelanceStateScript.get_accepted_jobs(host._active_device_id).size() >= FreelanceStateScript.MAX_ACCEPTED_JOBS
			var accept = host._make_button(host._text("mail.accept", "Accept"), host.POSITIVE, true)
			accept.disabled = busy
			accept.tooltip_text = host._text("mail.accept_busy", "Finish an open project first.") if busy else ""
			accept.pressed.connect(host._on_accept.bind(job_id))
			row.add_child(accept)

			var refuse = host._make_button(host._text("mail.refuse", "Decline"), host.NEGATIVE, false)
			refuse.pressed.connect(host._on_refuse.bind(job_id))
			row.add_child(refuse)
		"accepted":
			var open = host._make_button(host._text("mail.open_studio", "Open in Wixel"), accent, true)
			open.pressed.connect(host._on_open_studio.bind(job_id))
			row.add_child(open)
		_:
			var archive = host._make_button(host._text("mail.archive", "Archive"), EndChatTheme.LABEL_TERTIARY, false)
			archive.pressed.connect(host._on_archive.bind(job_id))
			row.add_child(archive)

	return row
