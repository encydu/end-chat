extends Control

signal studio_requested(job_id: int)

const FreelanceStateScript = preload("res://src/domain/freelance_state.gd")
const FreelanceDataScript = preload("res://src/domain/freelance_data.gd")
const WalletStateScript = preload("res://src/domain/wallet_state.gd")
const EndChatTheme = preload("res://src/presentation/endchat_theme.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const MailWidgets = preload("res://src/apps/mail_screen_parts/mail_screen_widgets.gd")
const MailPanels = preload("res://src/apps/mail_screen_parts/mail_screen_panels.gd")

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
	return MailPanels._build_header(self)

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
	return MailPanels._empty_inbox_notice(self)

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
	return MailPanels._make_row(self, job)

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
	return MailPanels._build_detail_head(self, job, accent)

func _build_detail_body(job: Dictionary) -> Control:
	return MailPanels._build_detail_body(self, job)

func _build_requirements(job: Dictionary, accent: Color) -> Control:
	return MailPanels._build_requirements(self, job, accent)

func _build_deadline_notice(job: Dictionary) -> Control:
	return MailPanels._build_deadline_notice(self, job)

func _build_banner(title: String, body: String, tint: Color, stars: int = 0) -> Control:
	return MailPanels._build_banner(self, title, body, tint, stars)

func _build_stars_row(stars: int, tint: Color) -> Control:
	return MailPanels._build_stars_row(self, stars, tint)

func _build_actions(job: Dictionary, accent: Color) -> Control:
	return MailPanels._build_actions(self, job, accent)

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
	return MailWidgets._make_avatar(self, text, tint, side)

func _make_app_icon() -> Control:
	return MailWidgets._make_app_icon()

func _make_dot(tint: Color, side: float = 17.0) -> Control:
	return MailWidgets._make_dot(self, tint, side)

func _make_swatch(color_id: String) -> Control:
	return MailWidgets._make_swatch(self, color_id)

func _make_chip(text: String, tint: Color, with_dot: bool = false) -> Control:
	return MailWidgets._make_chip(self, text, tint, with_dot)

func _make_notice(title: String, body: String) -> Control:
	return MailWidgets._make_notice(self, title, body)

func _make_button(text: String, tint: Color, primary: bool) -> Button:
	return MailWidgets._make_button(self, text, tint, primary)

const TEXT_SCALE:= 1.55

func _radius(design_radius: int) -> int:
	return MailWidgets._radius(self, design_radius)

func _font_size(design_size: int) -> int:
	return MailWidgets._font_size(self, design_size)

func _make_label(text: String, font_size: int, color: Color) -> Label:
	return MailWidgets._make_label(self, text, font_size, color)

func _make_rule() -> Control:
	return MailWidgets._make_rule()

func _bold_font() -> Font:
	return MailWidgets._bold_font(self)

func _panel_style(color: Color, radius: int, border: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	return MailWidgets._panel_style(self, color, radius, border)

func _button_style(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	return MailWidgets._button_style(self, bg, border, width)

func _card_style(tint: Color, fill: float = 0.0) -> StyleBoxFlat:
	return MailWidgets._card_style(self, tint, fill)

func _row_style(selected: bool, tint: Color) -> StyleBoxFlat:
	return MailWidgets._row_style(self, selected, tint)

func _row_style_hover(tint: Color) -> StyleBoxFlat:
	return MailWidgets._row_style_hover(self, tint)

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
