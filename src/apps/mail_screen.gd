extends Control

signal studio_requested(job_id: int)

const FreelanceStateScript = preload("res://src/domain/freelance_state.gd")
const FreelanceDataScript = preload("res://src/domain/freelance_data.gd")
const WalletStateScript = preload("res://src/domain/wallet_state.gd")
const EndChatTheme = preload("res://src/presentation/endchat_theme.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")

const NARROW_WIDTH:= 1520.0
const LIST_RATIO:= 0.32
const LIST_MIN_WIDTH:= 496.0
const LIST_MAX_WIDTH:= 713.0
const ROW_HEIGHT:= 133.0
const AVATAR_SIZE:= 71.0
const DETAIL_MAX_WIDTH:= 1395.0
const REFRESH_INTERVAL:= 1.0

const ACCENT:= Color(0.376, 0.804, 1.0, 1.0)
const POSITIVE:= Color(0.204, 0.78, 0.451, 1.0)
const NEGATIVE:= Color(1.0, 0.42, 0.42, 1.0)
const WARN:= Color(1.0, 0.706, 0.329, 1.0)

@onready var root: VBoxContainer = %Root

var _built:= false
var _refresh_timer:= 0.0
var _last_revision:= -1
var _active_device_id:= ""
var _selected_id:= -1
var _narrow:= false

var _split: HBoxContainer
var _list_panel: PanelContainer
var _list_column: VBoxContainer
var _detail_panel: PanelContainer
var _detail_column: VBoxContainer
var _detail_filler: Control
var _detail_scroll: ScrollContainer
var _title_label: Label
var _subtitle_label: Label
var _count_label: Label
var _rating_label: Label
var _back_button: Button

func get_max_logical_width() -> float:
	return 3200.0

func _ready() -> void:
	EndChatTheme.paint_screen(self, "mail")
	resized.connect(_apply_layout)

func _process(delta: float) -> void:
	if not is_visible_in_tree() or not _built:
		return

	_refresh_timer -= delta
	if _refresh_timer > 0.0:
		return
	_refresh_timer = REFRESH_INTERVAL

	var device_id:= DeviceDirectory.current_device_id()
	if device_id != _active_device_id:
		refresh()
		return

	FreelanceStateScript.advance(device_id, 0.0)
	var revision:= FreelanceStateScript.get_revision()
	if revision != _last_revision:
		_last_revision = revision
		_rebuild_list()
		_rebuild_detail()

func refresh() -> void:
	EndChatTheme.paint_screen(self, "mail")
	if not _built:
		_build()
		_built = true

	_active_device_id = DeviceDirectory.current_device_id()
	FreelanceStateScript.advance(_active_device_id, 0.0)
	_last_revision = FreelanceStateScript.get_revision()
	_rebuild_list()
	_rebuild_detail()
	_apply_layout()

func handle_back() -> bool:
	if _narrow and _selected_id >= 0:
		_on_back_pressed()
		return true
	return false

# os_window_manager desktop masih memanggil on_back (di luar lingkup file ini).
func on_back() -> bool:
	return handle_back()

func _build() -> void:
	UiKit.clear(root)

	root.add_child(_build_header())
	root.add_child(_make_rule())

	_split = HBoxContainer.new()
	_split.name = "MailSplit"
	_split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_split.add_theme_constant_override("separation", 0)
	root.add_child(_split)

	_list_panel = PanelContainer.new()
	_list_panel.name = "MailList"
	_list_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list_panel.add_theme_stylebox_override("panel", _panel_style(EndChatTheme.SURFACE, 0))
	_split.add_child(_list_panel)

	var list_scroll:= ScrollContainer.new()
	DragScroll.attach(list_scroll)
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list_panel.add_child(list_scroll)

	var list_margin:= MarginContainer.new()
	list_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_margin.add_theme_constant_override("margin_left", 22)
	list_margin.add_theme_constant_override("margin_right", 22)
	list_margin.add_theme_constant_override("margin_top", 22)
	list_margin.add_theme_constant_override("margin_bottom", 31)
	list_scroll.add_child(list_margin)

	_list_column = VBoxContainer.new()
	_list_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_column.add_theme_constant_override("separation", 12)
	list_margin.add_child(_list_column)

	_detail_panel = PanelContainer.new()
	_detail_panel.name = "MailDetail"
	_detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_panel.add_theme_stylebox_override("panel", _panel_style(EndChatTheme.SURFACE_GROUPED, 0))
	_split.add_child(_detail_panel)

	_detail_scroll = ScrollContainer.new()
	DragScroll.attach(_detail_scroll)
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_panel.add_child(_detail_scroll)

	var detail_margin:= MarginContainer.new()
	detail_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_margin.add_theme_constant_override("margin_left", 46)
	detail_margin.add_theme_constant_override("margin_right", 46)
	detail_margin.add_theme_constant_override("margin_top", 40)
	detail_margin.add_theme_constant_override("margin_bottom", 53)
	_detail_scroll.add_child(detail_margin)

	var detail_row:= UiKit.row(detail_margin, 0, true)

	_detail_column = VBoxContainer.new()
	_detail_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_column.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_detail_column.add_theme_constant_override("separation", 31)
	detail_row.add_child(_detail_column)

	_detail_filler = Control.new()
	_detail_filler.visible = false
	_detail_filler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_row.add_child(_detail_filler)

func _build_header() -> Control:
	var panel:= PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style(EndChatTheme.SURFACE, 0))

	var margin:= UiKit.pad(panel, 40, 28, 40, 28)

	var row:= UiKit.row(margin, 25)

	_back_button = _make_button("‹", ACCENT, false)
	_back_button.custom_minimum_size = Vector2(80.6, PhoneTheme.TOUCH_MIN)
	_back_button.visible = false
	_back_button.pressed.connect(_on_back_pressed)
	row.add_child(_back_button)

	row.add_child(_make_app_icon())

	var titles:= UiKit.column(row, 3)

	_title_label = _make_label(_text("mail.title", "Mail"), 26, EndChatTheme.LABEL)
	titles.add_child(_title_label)

	_subtitle_label = _make_label("", 15, EndChatTheme.LABEL_TERTIARY)
	_subtitle_label.clip_text = true
	_subtitle_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	titles.add_child(_subtitle_label)

	var right:= UiKit.column(row, 3, false, true)
	right.alignment = BoxContainer.ALIGNMENT_CENTER

	_count_label = _make_label("", 15, EndChatTheme.LABEL_SECONDARY)
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(_count_label)

	_rating_label = _make_label("", 15, WARN)
	_rating_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(_rating_label)

	return panel

func _rebuild_list() -> void:
	if _list_column == null:
		return

	UiKit.clear(_list_column)

	var device_id:= _active_device_id
	var inbox:= FreelanceStateScript.get_inbox(device_id)
	var stats:= FreelanceStateScript.get_stats(device_id)

	if _title_label != null:
		_title_label.text = _text("mail.title", "Mail")
	if _subtitle_label != null:
		_subtitle_label.text = "%s@fivurr.com" % _mailbox_name(device_id)
	if not _narrow and _selected_id < 0 and not inbox.is_empty():
		var auto_id:= int(inbox[0].get("id", -1))
		if auto_id >= 0:
			_selected_id = auto_id
			FreelanceStateScript.mark_read(device_id, auto_id)
			_last_revision = FreelanceStateScript.get_revision()
	if _count_label != null:
		var unread:= FreelanceStateScript.get_unread_count(device_id)

		if inbox.is_empty():
			_count_label.text = ""
		elif unread > 0:
			_count_label.text = _text("mail.unread_count", "%d unread") % unread
		else:
			_count_label.text = _text("mail.all_read", "All read")
	if _rating_label != null:
		var ratings:= int(stats.get("ratings", 0))
		if ratings <= 0:
			_rating_label.text = ""
		else:
			_rating_label.text = "%s %.1f" % [
				FreelanceStateScript.star_glyphs(int(round(float(stats.get("average_stars", 0.0))))),
				float(stats.get("average_stars", 0.0)),
			]

	if inbox.is_empty():
		if _narrow:
			_list_column.add_child(_empty_inbox_notice())
		return

	for job in inbox:
		_list_column.add_child(_make_row(job))

	if stats.get("accepted", 0) >= FreelanceStateScript.MAX_ACCEPTED_JOBS:
		_list_column.add_child(_make_notice(
			_text("mail.busy_title", "Your desk is full"),
			_text("mail.busy_body", "Deliver one of your open projects before taking another brief.")
		))

func _empty_inbox_notice() -> Control:
	if not FreelanceStateScript.is_published(_active_device_id):
		return _make_notice(
			_text("mail.empty_unpublished_title", "No listing online"),
			_text("mail.empty_unpublished_body", "Publish your Fivurr listing in the browser and clients start writing.")
		)
	return _make_notice(
		_text("mail.empty_title", "Nothing yet"),
		_text("mail.empty_body", "Your listing is online. The first brief usually lands within the day.")
	)

func _slot_label(slot: String) -> String:
	match slot:
		"header":
			return _text("studio.slot_header", "Header")
		"section":
			return _text("studio.slot_section", "Main section")
		"footer":
			return _text("studio.slot_footer", "Footer")
		"logo":
			return _text("studio.slot_logo", "Logo")
		"colors":
			return _text("studio.slot_colors", "Colours")
	return slot

func _make_row(job: Dictionary) -> Control:
	var job_id:= int(job.get("id", -1))
	var status:= str(job.get("status", "new"))
	var unread:= not bool(job.get("read", false))
	var selected:= job_id == _selected_id
	var category:= str(job.get("category", ""))
	var accent:= FreelanceDataScript.category_accent(category)

	var panel:= PanelContainer.new()
	panel.name = "Mail%d" % job_id
	panel.custom_minimum_size.y = ROW_HEIGHT
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	panel.add_theme_stylebox_override("panel", _row_style(selected, accent))
	panel.gui_input.connect(_on_row_input.bind(job_id))
	panel.mouse_entered.connect( func() -> void:
		if job_id != _selected_id:
			panel.add_theme_stylebox_override("panel", _row_style_hover(accent))
	)
	panel.mouse_exited.connect( func() -> void:
		panel.add_theme_stylebox_override("panel", _row_style(job_id == _selected_id, accent))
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

	row.add_child(_make_avatar(
		FreelanceDataScript.initials(str(job.get("first_name", "")), str(job.get("last_name", ""))),
		accent
	))

	var text:= UiKit.column(row, 5, true, true)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var top:= HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(top)

	var sender:= _make_label(FreelanceStateScript.client_name(job), 16, EndChatTheme.LABEL)
	sender.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sender.clip_text = true
	sender.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if unread:
		sender.add_theme_font_override("font", _bold_font())
	top.add_child(sender)

	if unread:
		var dot:= Panel.new()
		dot.custom_minimum_size = Vector2(21.7, 21.7)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.add_theme_stylebox_override("panel", _panel_style(ACCENT, 5))
		top.add_child(dot)

	var subject:= _make_label(
		_text("mail.subject", "Website for %s") % str(job.get("company", "")),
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

	var amount:= _make_label(_money(float(job.get("amount", 0.0))), 14, POSITIVE)
	amount.add_theme_font_override("font", _bold_font())
	meta.add_child(amount)

	if status != "new":
		meta.add_child(_make_chip(_status_text(status), _status_color(status)))

	return panel

func _on_row_input(event: InputEvent, job_id: int) -> void:
	if UiKit.is_tap(event):
		_select(job_id)

func _select(job_id: int) -> void:
	_selected_id = job_id
	FreelanceStateScript.mark_read(_active_device_id, job_id)
	_last_revision = FreelanceStateScript.get_revision()
	_rebuild_list()
	_rebuild_detail()
	_apply_layout()

func _on_back_pressed() -> void:
	_selected_id = -1
	_rebuild_list()
	_rebuild_detail()
	_apply_layout()

func _rebuild_detail() -> void:
	if _detail_column == null:
		return

	UiKit.clear(_detail_column)

	var job:= FreelanceStateScript.get_job(_active_device_id, _selected_id)
	if job.is_empty():

		if FreelanceStateScript.get_inbox(_active_device_id).is_empty():
			_detail_column.add_child(_empty_inbox_notice())
		else:
			_detail_column.add_child(_make_notice(
				_text("mail.pick_title", "No message open"),
				_text("mail.pick_body", "Pick a brief on the left to read what the client wants.")
			))
		return

	var category:= str(job.get("category", ""))
	var accent:= FreelanceDataScript.category_accent(category)
	var status:= str(job.get("status", "new"))

	_detail_column.add_child(_build_detail_head(job, accent))
	_detail_column.add_child(_make_rule())
	_detail_column.add_child(_build_detail_body(job))
	_detail_column.add_child(_build_requirements(job, accent))

	if status == "new":
		_detail_column.add_child(_build_deadline_notice(job))
	elif status == "accepted":
		_detail_column.add_child(_build_banner(
			_text("mail.accepted_title", "Yours to build"),
			_text("mail.accepted_body", "Open it in Wixel when you are ready. The countdown starts the moment you do."),
			ACCENT
		))
	if status == "paid":
		_detail_column.add_child(_build_banner(
			_text("mail.paid_title", "Delivered and paid"),
			_text("mail.paid_body", "%s landed in your wallet.") % _money(float(job.get("paid", job.get("amount", 0.0)))),
			POSITIVE,
			int(job.get("stars", 0))
		))
	elif status == "cancelled":
		_detail_column.add_child(_build_banner(
			_text("mail.cancelled_title", "The client walked away"),
			_text("mail.cancelled_body", "Too many things were wrong. Nothing was paid."),
			NEGATIVE,
			int(job.get("stars", 0))
		))
	elif status == "expired":
		_detail_column.add_child(_build_banner(
			_text("mail.expired_title", "Out of time"),
			_text("mail.expired_body", "The countdown ran out before the site was delivered."),
			NEGATIVE,
			int(job.get("stars", 0))
		))
	elif status == "refused":
		_detail_column.add_child(_build_banner(
			_text("mail.refused_title", "You turned this down"),
			_text("mail.refused_body", "No hard feelings. Another brief will come."),
			EndChatTheme.LABEL_TERTIARY
		))

	_detail_column.add_child(_build_actions(job, accent))

func _build_detail_head(job: Dictionary, accent: Color) -> Control:
	var column:= VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 22)

	var subject:= _make_label(
		_text("mail.subject", "Website for %s") % str(job.get("company", "")),
		27,
		EndChatTheme.LABEL
	)
	subject.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subject.add_theme_font_override("font", _bold_font())
	column.add_child(subject)

	var sender_row:= UiKit.row(column, 22)

	sender_row.add_child(_make_avatar(
		FreelanceDataScript.initials(str(job.get("first_name", "")), str(job.get("last_name", ""))),
		accent,
		81.0
	))

	var who:= UiKit.column(sender_row, 5, true, true)

	var name_label:= _make_label(FreelanceStateScript.client_name(job), 18, EndChatTheme.LABEL)
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	who.add_child(name_label)

	var address:= _make_label(FreelanceStateScript.client_email(job), 14, EndChatTheme.LABEL_TERTIARY)
	address.clip_text = true
	address.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	who.add_child(address)

	var amount:= _make_label(_money(float(job.get("amount", 0.0))), 26, POSITIVE)
	amount.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	amount.add_theme_font_override("font", _bold_font())
	sender_row.add_child(amount)

	return column

func _build_detail_body(job: Dictionary) -> Control:
	var column:= VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 22)

	var greeting:= _make_label(
		_text("mail.greeting", "Hello,"),
		16,
		EndChatTheme.LABEL_SOFT
	)
	column.add_child(greeting)

	var body:= _make_label(FreelanceStateScript.brief_of(job), 16, EndChatTheme.LABEL_SOFT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(body)

	var signature:= _make_label(
		"%s\n%s" % [FreelanceStateScript.client_name(job), str(job.get("company", ""))],
		15,
		EndChatTheme.LABEL_TERTIARY
	)
	column.add_child(signature)

	return column

func _build_requirements(job: Dictionary, accent: Color) -> Control:
	var category:= str(job.get("category", ""))
	var raw_wants: Variant = job.get("wants", {})
	var wants: Dictionary = raw_wants if typeof(raw_wants) == TYPE_DICTIONARY else {}

	var panel:= PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _card_style(accent))

	var margin:= UiKit.pad(panel, 31, 28, 31, 31)
	var column:= UiKit.column(margin, 22)

	var head:= UiKit.row(column, 16)

	var title:= _make_label(_text("mail.spec_title", "What I need"), 17, EndChatTheme.LABEL)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", _bold_font())
	head.add_child(title)
	head.add_child(_make_chip(FreelanceDataScript.category_label(category), accent, true))

	var grid:= UiKit.grid(column, 2, 28, 16)

	for slot in FreelanceDataScript.SLOT_ORDER:
		grid.add_child(_make_label(_slot_label(slot), 15, EndChatTheme.LABEL_TERTIARY))
		var value:= _make_label(
			FreelanceDataScript.component_name(category, slot, str(wants.get(slot, ""))),
			15,
			EndChatTheme.LABEL
		)
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		value.clip_text = true
		value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		grid.add_child(value)

	grid.add_child(_make_label(_text("mail.spec_colors", "Colours"), 15, EndChatTheme.LABEL_TERTIARY))

	var swatches:= UiKit.row(grid, 16, true)

	var raw_colors: Variant = job.get("colors", [])
	var colors: Array = raw_colors if typeof(raw_colors) == TYPE_ARRAY else []
	for color_id in colors:
		swatches.add_child(_make_swatch(str(color_id)))

	return panel

func _build_deadline_notice(job: Dictionary) -> Control:
	var days:= FreelanceStateScript.days_left(job)
	var life:= _text("mail.expires_today", "This offer disappears at the end of the day.") if days <= 1\
	else _text("mail.expires_in", "This offer disappears in %d days.") % days
	return _build_banner(
		_text("mail.offer_title", "Still open"),
		"%s\n%s" % [
			life,
			_text(
				"mail.offer_rules",
				"Once accepted you get %d seconds in Wixel, and a single delivery."
			) % int(FreelanceStateScript.BUILD_SECONDS),
		],
		WARN
	)

func _build_banner(title: String, body: String, tint: Color, stars: int = 0) -> Control:
	var panel:= PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _card_style(tint, 0.14))

	var margin:= UiKit.pad(panel, 28, 22, 28, 25)
	var column:= UiKit.column(margin, 9)

	var heading:= _make_label(title, 16, tint)
	heading.add_theme_font_override("font", _bold_font())
	column.add_child(heading)

	var text:= _make_label(body, 15, EndChatTheme.LABEL_SECONDARY)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(text)

	if stars > 0:
		column.add_child(_build_stars_row(stars, tint))

	return panel

func _build_stars_row(stars: int, tint: Color) -> Control:
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)

	var glyphs:= _make_label(FreelanceStateScript.star_glyphs(stars), 22, tint)
	glyphs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(glyphs)

	var caption:= _make_label(
		_text("mail.rating_line", "%d out of 5 from this client") % stars,
		14,
		EndChatTheme.LABEL_TERTIARY
	)
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(caption)

	return row

func _build_actions(job: Dictionary, accent: Color) -> Control:
	var row:= HFlowContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("h_separation", 19)
	row.add_theme_constant_override("v_separation", 19)

	var job_id:= int(job.get("id", -1))
	var status:= str(job.get("status", "new"))

	match status:
		"new":
			var busy:= FreelanceStateScript.get_accepted_jobs(_active_device_id).size() >= FreelanceStateScript.MAX_ACCEPTED_JOBS
			var accept:= _make_button(_text("mail.accept", "Accept"), POSITIVE, true)
			accept.disabled = busy
			accept.tooltip_text = _text("mail.accept_busy", "Finish an open project first.") if busy else ""
			accept.pressed.connect(_on_accept.bind(job_id))
			row.add_child(accept)

			var refuse:= _make_button(_text("mail.refuse", "Decline"), NEGATIVE, false)
			refuse.pressed.connect(_on_refuse.bind(job_id))
			row.add_child(refuse)
		"accepted":
			var open:= _make_button(_text("mail.open_studio", "Open in Wixel"), accent, true)
			open.pressed.connect(_on_open_studio.bind(job_id))
			row.add_child(open)
		_:
			var archive:= _make_button(_text("mail.archive", "Archive"), EndChatTheme.LABEL_TERTIARY, false)
			archive.pressed.connect(_on_archive.bind(job_id))
			row.add_child(archive)

	return row

func _on_accept(job_id: int) -> void:
	if FreelanceStateScript.accept(_active_device_id, job_id):
		_selected_id = job_id
		_rebuild_list()
		_rebuild_detail()

func _on_refuse(job_id: int) -> void:
	if FreelanceStateScript.refuse(_active_device_id, job_id):
		_rebuild_list()
		_rebuild_detail()

func _on_archive(job_id: int) -> void:
	FreelanceStateScript.archive(_active_device_id, job_id)
	_selected_id = -1
	_rebuild_list()
	_rebuild_detail()
	_apply_layout()

func _on_open_studio(job_id: int) -> void:
	studio_requested.emit(job_id)

func _apply_layout() -> void:
	if _split == null:
		return

	_narrow = size.x < NARROW_WIDTH
	if _back_button != null:
		_back_button.visible = _narrow and _selected_id >= 0

	if _narrow:
		var showing_detail:= _selected_id >= 0
		_list_panel.visible = not showing_detail
		_detail_panel.visible = showing_detail
		_list_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_list_panel.custom_minimum_size.x = 0.0
		_apply_detail_width(size.x)
		return

	_list_panel.visible = true
	_detail_panel.visible = true
	_list_panel.size_flags_horizontal = Control.SIZE_FILL
	_list_panel.custom_minimum_size.x = clampf(size.x * LIST_RATIO, LIST_MIN_WIDTH, LIST_MAX_WIDTH)
	_apply_detail_width(size.x - _list_panel.custom_minimum_size.x)

func _apply_detail_width(available: float) -> void:
	if _detail_column == null or _detail_filler == null:
		return

	var usable:= maxf(available - 93.0, 403.0)
	if usable <= DETAIL_MAX_WIDTH:
		_detail_filler.visible = false
		_detail_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_detail_column.custom_minimum_size.x = 0.0
		return

	_detail_filler.visible = true
	_detail_column.size_flags_horizontal = Control.SIZE_FILL
	_detail_column.custom_minimum_size.x = DETAIL_MAX_WIDTH

func _make_avatar(text: String, tint: Color, side: float = AVATAR_SIZE) -> Control:
	var panel:= PanelContainer.new()
	panel.custom_minimum_size = Vector2(side, side)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _panel_style(Color(tint, 0.22), int(side * 0.5), tint))

	var label:= _make_label(text, int(side * 0.36 / TEXT_SCALE), tint)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", _bold_font())
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)

	return panel

func _make_app_icon() -> Control:
	var icon:= TextureRect.new()
	icon.custom_minimum_size = Vector2(110.5, 110.5)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = load("res://assets/app_icons/mail.png")
	return icon

func _make_dot(tint: Color, side: float = 17.0) -> Control:
	var dot:= Panel.new()
	dot.custom_minimum_size = Vector2(side, side)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.add_theme_stylebox_override("panel", _panel_style(tint, int(side * 0.5)))
	return dot

func _make_swatch(color_id: String) -> Control:
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", 11)

	var chip:= Panel.new()
	chip.custom_minimum_size = Vector2(52.9, 52.9)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_theme_stylebox_override("panel", _panel_style(
		FreelanceDataScript.color_of(color_id),
		6,
		Color(1.0, 1.0, 1.0, 0.22)
	))
	row.add_child(chip)

	row.add_child(_make_label(FreelanceDataScript.color_label(color_id), 15, EndChatTheme.LABEL))
	return row

func _make_chip(text: String, tint: Color, with_dot: bool = false) -> Control:
	var panel:= PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _panel_style(Color(tint, 0.18), 9, Color(tint, 0.4)))

	var margin:= MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 5)
	margin.add_theme_constant_override("margin_bottom", 6)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(margin)

	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", 11)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)

	if with_dot:
		row.add_child(_make_dot(tint, 14.0))

	# Caption floor for the 0.64 shell group: 14 design px -> 22 px -> 14.08 px on screen.
	# (13 design px was 20 px -> 12.80 px, the only caption role below the 13 px target in the audit.)
	var label:= _make_label(text, 14, tint)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)

	return panel

func _make_notice(title: String, body: String) -> Control:
	var panel:= PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _panel_style(EndChatTheme.SURFACE_RAISED, 12))

	var margin:= UiKit.pad(panel, 28, 28, 28, 31)
	var column:= UiKit.column(margin, 9)

	var heading:= _make_label(title, 16, EndChatTheme.LABEL)
	heading.add_theme_font_override("font", _bold_font())
	column.add_child(heading)

	var text:= _make_label(body, 15, EndChatTheme.LABEL_TERTIARY)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(text)

	return panel

func _make_button(text: String, tint: Color, primary: bool) -> Button:
	var button:= Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = maxf(71.3, PhoneTheme.TOUCH_MIN)
	button.add_theme_font_size_override("font_size", _font_size(16))
	button.add_theme_constant_override("h_separation", 12)

	if primary:
		button.add_theme_stylebox_override("normal", _button_style(tint, tint, 0))
		button.add_theme_stylebox_override("hover", _button_style(tint.lightened(0.1), tint, 0))
		button.add_theme_stylebox_override("pressed", _button_style(tint.darkened(0.14), tint, 0))
		button.add_theme_stylebox_override("disabled", _button_style(Color(tint, 0.28), Color(tint, 0.3), 1))
		var ink:= Color(0.06, 0.07, 0.09, 1.0) if tint.get_luminance() > 0.55 else Color(1, 1, 1, 1)
		button.add_theme_color_override("font_color", ink)
		button.add_theme_color_override("font_hover_color", ink)
		button.add_theme_color_override("font_pressed_color", ink)
		button.add_theme_color_override("font_disabled_color", Color(ink, 0.45))
	else:
		button.add_theme_stylebox_override("normal", _button_style(Color(tint, 0.12), Color(tint, 0.4), 1))
		button.add_theme_stylebox_override("hover", _button_style(Color(tint, 0.2), Color(tint, 0.55), 1))
		button.add_theme_stylebox_override("pressed", _button_style(Color(tint, 0.28), Color(tint, 0.7), 1))
		button.add_theme_stylebox_override("disabled", _button_style(Color(tint, 0.06), Color(tint, 0.18), 1))
		button.add_theme_color_override("font_color", tint)
		button.add_theme_color_override("font_hover_color", tint.lightened(0.2))
		button.add_theme_color_override("font_pressed_color", tint)
		button.add_theme_color_override("font_disabled_color", Color(tint, 0.4))

	return button

const TEXT_SCALE:= 1.55

func _radius(design_radius: int) -> int:
	return int(round(design_radius * TEXT_SCALE))

func _font_size(design_size: int) -> int:
	return int(round(design_size * TEXT_SCALE))

func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label:= Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", _font_size(font_size))
	label.add_theme_color_override("font_color", color)
	return label

func _make_rule() -> Control:
	var rule:= ColorRect.new()
	rule.color = EndChatTheme.SEPARATOR
	rule.custom_minimum_size.y = 1.6
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return rule

func _bold_font() -> Font:
	var font:= get_theme_default_font()
	if font == null:
		return null
	var variation:= FontVariation.new()
	variation.base_font = font
	variation.variation_embolden = 0.5
	return variation

func _panel_style(color: Color, radius: int, border: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(_radius(radius))
	if border.a > 0.0:
		style.set_border_width_all(1)
		style.border_color = border
	return style

func _button_style(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = bg
	style.set_corner_radius_all(_radius(11))
	style.content_margin_left = 31.0
	style.content_margin_right = 31.0
	style.content_margin_top = 15.5
	style.content_margin_bottom = 15.5
	if width > 0:
		style.set_border_width_all(width)
		style.border_color = border
	return style

func _card_style(tint: Color, fill: float = 0.0) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = EndChatTheme.SURFACE_RAISED if fill <= 0.0 else Color(tint, fill)
	style.set_corner_radius_all(_radius(14))
	style.set_border_width_all(1)
	style.border_color = Color(tint, 0.35)
	return style

func _row_style(selected: bool, tint: Color) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = Color(tint, 0.16) if selected else EndChatTheme.SURFACE_RAISED
	style.set_corner_radius_all(_radius(12))
	if selected:
		style.set_border_width_all(1)
		style.border_color = Color(tint, 0.55)
	return style

func _row_style_hover(tint: Color) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = EndChatTheme.SURFACE_HOVER
	style.set_corner_radius_all(_radius(12))
	style.set_border_width_all(1)
	style.border_color = Color(tint, 0.28)
	return style

func _status_text(status: String) -> String:
	match status:
		"accepted":
			return _text("mail.status_accepted", "In progress")
		"refused":
			return _text("mail.status_refused", "Declined")
		"paid":
			return _text("mail.status_paid", "Paid")
		"cancelled":
			return _text("mail.status_cancelled", "Cancelled")
		"expired":
			return _text("mail.status_expired", "Out of time")
	return FreelanceStateScript.status_label(status)

func _status_color(status: String) -> Color:
	match status:
		"accepted":
			return ACCENT
		"paid":
			return POSITIVE
		"cancelled":
			return NEGATIVE
	return EndChatTheme.LABEL_TERTIARY

func _mailbox_name(device_id: String) -> String:
	var name:= ""
	if DeviceDirectory.is_player_device(device_id):
		name = DeviceDirectory.device_display_name(device_id)
	if name.strip_edges().is_empty():
		name = WalletStateScript.get_holder_name(device_id)
	if name.strip_edges().is_empty():
		name = DeviceDirectory.device_display_name(device_id)
	return FreelanceStateScript.player_handle(name)

func _money(amount: float) -> String:
	var currency:= WalletStateScript.get_currency(_active_device_id)
	var digits:= str(int(round(absf(amount))))
	var grouped:= ""
	var count:= 0
	for index in range(digits.length() - 1, -1, -1):
		grouped = digits[index] + grouped
		count += 1
		if count % 3 == 0 and index > 0:
			grouped = " " + grouped
	return "%s%s" % [currency, grouped]

func _text(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)
