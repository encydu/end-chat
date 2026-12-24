extends Control

const FreelanceStateScript = preload("res://src/domain/freelance_state.gd")
const FreelanceDataScript = preload("res://src/domain/freelance_data.gd")
const WalletStateScript = preload("res://src/domain/wallet_state.gd")
const EndChatTheme = preload("res://src/presentation/endchat_theme.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")
const SitePreviewScene = preload("res://src/apps/site_preview.gd")

# P0-08: harus di atas lebar logis terkecil app (windows min 980x640 -> host 964 -> 1506.25 logis).
const NARROW_WIDTH:= 1560.0
const BRIEF_RATIO:= 0.22
const BRIEF_MIN_WIDTH:= 340.0
const BRIEF_MAX_WIDTH:= 560.0
const PICKER_RATIO:= 0.28
const PICKER_MIN_WIDTH:= 400.0
const PICKER_MAX_WIDTH:= 720.0
const PAGE_RATIO:= 1.55
const THUMB_RATIO:= 2.6
const THUMB_SECTION_RATIO:= 1.7
const REFRESH_INTERVAL:= 1.0

const STAGE_CHROME_WIDTH:= 130.0
const STAGE_CHROME_HEIGHT:= 180.0
const PICKER_INNER_MARGIN:= 130.0

const ACCENT:= Color(0.588, 0.365, 0.898, 1.0)
const POSITIVE:= Color(0.204, 0.78, 0.451, 1.0)
const NEGATIVE:= Color(1.0, 0.42, 0.42, 1.0)

const PANES:= ["stage", "picker", "brief"]

@onready var root: VBoxContainer = %Root

var _built:= false
var _refresh_timer:= 0.0
var _last_revision:= -1
var _active_device_id:= ""
var _job_id:= -1
var _slot:= "header"
var _pane:= "stage"
var _narrow:= false

var _project_row: HFlowContainer
var _pane_row: HBoxContainer
var _pane_buttons: Dictionary = {}
var _body: HBoxContainer
var _brief_panel: PanelContainer
var _brief_column: VBoxContainer
var _stage_panel: PanelContainer
var _stage_frame: VBoxContainer
var _thumb_width:= 0.0
var _address_label: Label
var _preview: Control
var _picker_panel: PanelContainer
var _slot_row: HFlowContainer
var _slot_buttons: Dictionary = {}
var _choice_column: VBoxContainer
var _deliver_button: Button
var _overlay: Control

var _timer_label: Label
var _start_button: Button
var _timer_panel: PanelContainer
var _timer_dial: Control

var _timer_ratio:= 1.0

var _nova_teaching:= false

func get_max_logical_width() -> float:
	return 3600.0

func _ready() -> void:
	EndChatTheme.paint_screen(self, "freelance_studio")
	resized.connect(_apply_layout)

func _process(delta: float) -> void:
	if not is_visible_in_tree() or not _built:
		return

	_tick_countdown(delta)

	_refresh_timer -= delta
	if _refresh_timer > 0.0:
		return
	_refresh_timer = REFRESH_INTERVAL

	var device_id:= DeviceDirectory.current_device_id()
	if device_id != _active_device_id:
		refresh()
		return

	var revision:= FreelanceStateScript.get_revision()
	if revision != _last_revision:
		_last_revision = revision
		_rebuild_projects()
		_rebuild_brief()

func refresh() -> void:
	EndChatTheme.paint_screen(self, "freelance_studio")
	if not _built:
		_build()
		_built = true

	_active_device_id = DeviceDirectory.current_device_id()
	_last_revision = FreelanceStateScript.get_revision()
	_ensure_valid_job()
	_rebuild_all()
	_apply_layout()
	if _job_id >= 0:
		_ask_nova()

func start_job(job_id: int) -> void:

	var teaching:= _ask_nova()
	open_job(job_id)
	if teaching:
		return
	FreelanceStateScript.start_timer(DeviceDirectory.current_device_id(), job_id)
	_last_revision = FreelanceStateScript.get_revision()
	_rebuild_all()

func _ask_nova() -> bool:
	if not Engine.has_meta("ec_nova_hint"):
		return _nova_teaching
	var hint: Callable = Engine.get_meta("ec_nova_hint")
	if hint.is_valid() and bool(hint.call("wixel")):
		_nova_teaching = true
	return _nova_teaching

func _on_start_pressed() -> void:
	if _job_id < 0:
		return

	_nova_teaching = false
	FreelanceStateScript.start_timer(_active_device_id, _job_id)
	_last_revision = FreelanceStateScript.get_revision()
	_rebuild_all()

func open_job(job_id: int) -> void:
	refresh()
	var job:= FreelanceStateScript.get_job(DeviceDirectory.current_device_id(), job_id)
	if job.is_empty() or str(job.get("status", "")) != "accepted":
		return
	_job_id = job_id
	_slot = "header"
	_pane = "stage"
	_rebuild_all()
	_apply_layout()
	_ask_nova()

func on_back() -> bool:
	if _overlay != null and is_instance_valid(_overlay):
		_close_overlay()
		return true
	return false

func _ensure_valid_job() -> void:
	var jobs:= FreelanceStateScript.get_accepted_jobs(_active_device_id)
	if jobs.is_empty():
		_job_id = -1
		return
	for job in jobs:
		if int(job.get("id", -1)) == _job_id:
			return
	_job_id = int(jobs[0].get("id", -1))

func _current_job() -> Dictionary:
	return FreelanceStateScript.get_job(_active_device_id, _job_id)

func _tick_countdown(_delta: float) -> void:
	var job:= _current_job()
	if job.is_empty() or str(job.get("status", "")) != "accepted":
		_show_timer("")
		if _start_button != null: _start_button.visible = false
		return

	if not FreelanceStateScript.timer_started(job):
		_show_timer("")
		if _start_button != null: _start_button.visible = true
		_refresh_deliver_button(job)
		return
	if _start_button != null: _start_button.visible = false

	# Timer di-tick oleh FreelanceState.advance berbasis jam nyata (juga dipanggil main.gd
	# tiap BACKGROUND_TICK), jadi menutup jendela studio tidak lagi mem-pause countdown.
	# Layar hanya memanggil advance yang sama dan membaca sisa waktunya (tanpa double-decrement).
	FreelanceStateScript.advance(_active_device_id)
	var current:= _current_job()
	if str(current.get("status", "")) == "accepted":
		_show_timer(_format_countdown(FreelanceStateScript.time_left(current)))
		return

	_last_revision = FreelanceStateScript.get_revision()
	_show_timer("")
	if str(current.get("status", "")) == "expired":
		_show_expired()
	_ensure_valid_job()
	_rebuild_all()
	_apply_layout()

func _show_timer(text: String) -> void:
	if _timer_panel != null:
		_timer_panel.visible = not text.is_empty()
	if _timer_label != null:
		_timer_label.text = text

func _format_countdown(seconds: float) -> String:
	_timer_ratio = clampf(seconds / FreelanceStateScript.BUILD_SECONDS, 0.0, 1.0)
	var tint:= NEGATIVE if seconds <= 10.0 else ACCENT
	if _timer_label != null:
		_timer_label.add_theme_color_override("font_color", tint)
	if _timer_panel != null:
		_timer_panel.add_theme_stylebox_override("panel", _panel_style(Color(tint, 0.14), 14, Color(tint, 0.55)))
	if _timer_dial != null:
		_timer_dial.queue_redraw()
	return "%0.1f s" % seconds

func _draw_timer_dial() -> void:
	if _timer_dial == null:
		return
	var centre:= _timer_dial.size * 0.5
	var radius:= minf(_timer_dial.size.x, _timer_dial.size.y) * 0.5 - 2.0
	if radius <= 0.0:
		return
	var tint:= NEGATIVE if _timer_ratio * FreelanceStateScript.BUILD_SECONDS <= 10.0 else ACCENT
	_timer_dial.draw_arc(centre, radius, 0.0, TAU, 32, Color(tint, 0.22), 3.0, true)
	if _timer_ratio > 0.0:
		_timer_dial.draw_arc(
			centre,
			radius,
			- PI * 0.5,
			- PI * 0.5 + TAU * _timer_ratio,
			32,
			tint,
			3.0,
			true
		)

func _rebuild_all() -> void:
	_rebuild_projects()
	_rebuild_brief()
	_rebuild_slots()
	_rebuild_choices()
	_update_preview()

func _build() -> void:
	UiKit.clear(root)

	root.add_child(_build_header())
	root.add_child(_make_rule())

	_body = HBoxContainer.new()
	_body.name = "StudioBody"
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 0)
	root.add_child(_body)

	_body.add_child(_build_brief_panel())
	_body.add_child(_build_stage_panel())
	_body.add_child(_build_picker_panel())

func _build_header() -> Control:
	var panel:= PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style(EndChatTheme.SURFACE, 0))

	var margin:= UiKit.pad(panel, 37, 25, 37, 25)

	var column:= UiKit.column(margin, 22, false)

	var top:= UiKit.row(column, 22)

	top.add_child(_make_app_icon())

	var titles:= UiKit.column(top, 3, true, true)

	var title:= _make_label("Wixel", 25, EndChatTheme.LABEL)
	title.add_theme_font_override("font", _bold_font())
	titles.add_child(title)
	titles.add_child(_make_label(
		_text("studio.subtitle", "Assemble the site, then send it over"),
		14,
		EndChatTheme.LABEL_TERTIARY
	))

	_start_button = _make_button(_text("studio.start", "Start the build"), ACCENT, true)
	_start_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_start_button.name = "StudioStart"
	_start_button.visible = false
	_start_button.pressed.connect(_on_start_pressed)
	top.add_child(_start_button)

	_timer_panel = PanelContainer.new()

	_timer_panel.name = "StudioTimer"
	_timer_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_timer_panel.visible = false
	top.add_child(_timer_panel)

	var timer_box:= UiKit.row(UiKit.pad(_timer_panel, 22, 12, 22, 12), 12)

	_timer_dial = Control.new()
	_timer_dial.custom_minimum_size = Vector2(26, 26)
	_timer_dial.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_timer_dial.draw.connect(_draw_timer_dial)
	timer_box.add_child(_timer_dial)

	var timer_text:= UiKit.column(timer_box, 0, true, true)
	timer_text.add_child(_make_label(
		_text("studio.time_left", "TIME LEFT"),
		11,
		EndChatTheme.LABEL_TERTIARY
	))
	_timer_label = _make_label("", 27, ACCENT)
	_timer_label.add_theme_font_override("font", _bold_font())
	timer_text.add_child(_timer_label)

	_deliver_button = _make_button(_text("studio.deliver", "Deliver to client"), POSITIVE, true)
	_deliver_button.name = "StudioDeliver"
	_deliver_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_deliver_button.pressed.connect(_on_deliver_pressed)
	top.add_child(_deliver_button)

	_project_row = HFlowContainer.new()
	_project_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_project_row.add_theme_constant_override("h_separation", 12)
	_project_row.add_theme_constant_override("v_separation", 12)
	column.add_child(_project_row)

	_pane_row = HBoxContainer.new()
	_pane_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pane_row.add_theme_constant_override("separation", 12)
	_pane_row.visible = false
	column.add_child(_pane_row)

	for pane in PANES:
		var button:= _make_segment(_pane_label(pane))
		button.pressed.connect(_on_pane_pressed.bind(pane))
		_pane_buttons[pane] = button
		_pane_row.add_child(button)

	return panel

func _build_brief_panel() -> Control:
	_brief_panel = PanelContainer.new()
	_brief_panel.name = "StudioBrief"
	_brief_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_brief_panel.add_theme_stylebox_override("panel", _panel_style(EndChatTheme.SURFACE, 0))

	var scroll:= ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	DragScroll.attach(scroll)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_brief_panel.add_child(scroll)

	var margin:= MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 31)
	margin.add_theme_constant_override("margin_right", 31)
	margin.add_theme_constant_override("margin_top", 31)
	margin.add_theme_constant_override("margin_bottom", 40)
	scroll.add_child(margin)

	_brief_column = VBoxContainer.new()
	_brief_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_brief_column.add_theme_constant_override("separation", 28)
	margin.add_child(_brief_column)

	return _brief_panel

func _build_stage_panel() -> Control:
	_stage_panel = PanelContainer.new()
	_stage_panel.name = "StudioStage"
	_stage_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage_panel.add_theme_stylebox_override("panel", _panel_style(EndChatTheme.SURFACE_GROUPED, 0))

	var margin:= UiKit.pad(_stage_panel, 40, 37, 40, 40)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var column:= UiKit.column(margin, 0)
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var row:= UiKit.row(column, 0, true)

	var left_gap:= Control.new()
	left_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left_gap)

	var chrome:= PanelContainer.new()
	chrome.add_theme_stylebox_override("panel", _chrome_style())
	row.add_child(chrome)

	var right_gap:= Control.new()
	right_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right_gap)

	var bottom_gap:= Control.new()
	bottom_gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(bottom_gap)

	_stage_frame = VBoxContainer.new()
	_stage_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage_frame.add_theme_constant_override("separation", 0)
	chrome.add_child(_stage_frame)

	_stage_frame.add_child(_build_chrome_bar())

	_preview = SitePreviewScene.new()
	_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage_frame.add_child(_preview)

	return _stage_panel

func _build_chrome_bar() -> Control:
	var bar:= MarginContainer.new()
	bar.add_theme_constant_override("margin_left", 22)
	bar.add_theme_constant_override("margin_right", 22)
	bar.add_theme_constant_override("margin_top", 16)
	bar.add_theme_constant_override("margin_bottom", 16)

	var row:= UiKit.row(bar, 19)

	var dots:= UiKit.row(row, 9, false, true)

	for tint in [Color(1.0, 0.37, 0.35), Color(1.0, 0.74, 0.2), Color(0.16, 0.79, 0.25)]:
		var dot:= Panel.new()
		dot.custom_minimum_size = Vector2(26.5, 26.5)
		dot.add_theme_stylebox_override("panel", _panel_style(Color(tint, 0.85), 6))
		dots.add_child(dot)

	var pill:= PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_theme_stylebox_override("panel", _panel_style(Color(1.0, 1.0, 1.0, 0.07), 9))
	row.add_child(pill)

	var pill_margin:= UiKit.pad(pill, 19, 6, 19, 8)

	_address_label = _make_label("", 13, EndChatTheme.LABEL_TERTIARY)
	_address_label.clip_text = true
	_address_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	# B6 P2-02: elipsis URL pratinjau disengaja; tooltip menampilkan alamat lengkap.
	_address_label.mouse_filter = Control.MOUSE_FILTER_STOP
	pill_margin.add_child(_address_label)

	return bar

func _build_picker_panel() -> Control:
	_picker_panel = PanelContainer.new()
	_picker_panel.name = "StudioPicker"
	_picker_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_picker_panel.add_theme_stylebox_override("panel", _panel_style(EndChatTheme.SURFACE, 0))

	var column:= VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 0)
	_picker_panel.add_child(column)

	var slot_margin:= UiKit.pad(column, 28, 28, 28, 22)

	_slot_row = HFlowContainer.new()
	_slot_row.name = "StudioSlots"
	_slot_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# B6: jarak 12 px membuat baris chip meluber ~1 px di desktop_default pt_br ("Rodapé");
	# 8 px memberi ruang agar HFlowContainer membungkus rapi tanpa keluar layar.
	_slot_row.add_theme_constant_override("h_separation", 8)
	_slot_row.add_theme_constant_override("v_separation", 12)
	slot_margin.add_child(_slot_row)

	column.add_child(_make_rule())

	var scroll:= ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	DragScroll.attach(scroll)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)

	var margin:= MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 25)
	margin.add_theme_constant_override("margin_bottom", 37)
	scroll.add_child(margin)

	_choice_column = VBoxContainer.new()
	_choice_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choice_column.add_theme_constant_override("separation", 19)
	margin.add_child(_choice_column)

	return _picker_panel

func _rebuild_projects() -> void:
	if _project_row == null:
		return

	UiKit.clear(_project_row)

	var jobs:= FreelanceStateScript.get_accepted_jobs(_active_device_id)
	_project_row.visible = jobs.size() > 1
	if jobs.size() < 2:
		return

	for job in jobs:
		var job_id:= int(job.get("id", -1))
		var chip:= _make_segment(str(job.get("company", "")))
		_style_segment(chip, job_id == _job_id, FreelanceDataScript.category_accent(str(job.get("category", ""))))
		chip.pressed.connect(_on_project_pressed.bind(job_id))
		_project_row.add_child(chip)

func _on_project_pressed(job_id: int) -> void:
	if _job_id == job_id:
		return
	_job_id = job_id
	_slot = "header"
	_rebuild_all()

func _rebuild_brief() -> void:
	if _brief_column == null:
		return

	UiKit.clear(_brief_column)

	var job:= _current_job()
	if job.is_empty():
		_brief_column.add_child(_make_notice(
			_text("studio.empty_title", "No open project"),
			_text("studio.empty_body", "Accept a brief in Mail and it appears here, ready to build.")
		))
		if _deliver_button != null:
			_deliver_button.disabled = true
		return

	var category:= str(job.get("category", ""))
	var accent:= FreelanceDataScript.category_accent(category)

	var head:= UiKit.column(_brief_column, 9)

	var company:= _make_label(str(job.get("company", "")), 20, EndChatTheme.LABEL)
	company.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	company.add_theme_font_override("font", _bold_font())
	head.add_child(company)
	head.add_child(_make_label(FreelanceStateScript.client_name(job), 14, EndChatTheme.LABEL_TERTIARY))

	var chips:= HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 12)
	chips.add_theme_constant_override("v_separation", 12)
	_brief_column.add_child(chips)
	chips.add_child(_make_chip(FreelanceDataScript.category_label(category), accent, true))
	chips.add_child(_make_chip(_money(float(job.get("amount", 0.0))), POSITIVE))

	_brief_column.add_child(_make_rule())

	var checklist_title:= _make_label(_text("studio.checklist", "Client's checklist"), 16, EndChatTheme.LABEL)
	checklist_title.add_theme_font_override("font", _bold_font())
	_brief_column.add_child(checklist_title)

	var checks:= FreelanceStateScript.review(job)
	var list:= UiKit.column(_brief_column, 16)

	for check in checks:
		list.add_child(_make_check_row(check))

	if not FreelanceStateScript.timer_started(job):
		_brief_column.add_child(_make_notice(
			_text("studio.not_started", "Not started yet"),
			_text("studio.not_started_body", "Read the checklist, then hit Start. You get %d seconds from that moment.") % int(FreelanceStateScript.BUILD_SECONDS)
		))
	_brief_column.add_child(_make_notice(
		_text("studio.one_shot", "One delivery only"),
		_text("studio.one_shot_body", "No error pays in full, one costs 20%, two cost half, three or more and the client walks away.")
	))

	_refresh_deliver_button(job)

func _refresh_deliver_button(job: Dictionary) -> void:
	if _deliver_button == null:
		return
	if job.is_empty():
		_deliver_button.disabled = true
		return
	var started:= FreelanceStateScript.timer_started(job)
	var build: Dictionary = job.get("build", {})
	var complete:= FreelanceStateScript.is_build_complete(build)
	_deliver_button.disabled = not started or not complete
	if not started:
		_deliver_button.tooltip_text = _text("studio.deliver_not_started", "Start the build first.")
	elif not complete:
		_deliver_button.tooltip_text = _text("studio.deliver_blocked", "Pick every piece first.")
	else:
		_deliver_button.tooltip_text = ""

func _make_check_row(check: Dictionary) -> Control:
	var ok:= bool(check.get("ok", false))
	var chosen:= str(check.get("chosen", ""))
	var tint:= POSITIVE if ok else (EndChatTheme.LABEL_QUATERNARY if chosen.is_empty() else NEGATIVE)

	var row:= HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 16)

	var dot:= PanelContainer.new()
	dot.custom_minimum_size = Vector2(52.9, 52.9)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.add_theme_stylebox_override("panel", _panel_style(Color(tint, 0.2), 11, Color(tint, 0.6)))
	row.add_child(dot)

	var glyph:= _make_label("✓" if ok else ("·" if chosen.is_empty() else "✗"), 13, tint)
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dot.add_child(glyph)

	var text:= UiKit.column(row, 2)

	var wanted:= _make_label(str(check.get("wanted", "")), 15, EndChatTheme.LABEL)
	wanted.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wanted.clip_text = true
	wanted.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.add_child(wanted)

	var label:= _slot_title(str(check.get("slot", "")))
	var detail:= label if chosen.is_empty() else "%s · %s" % [label, chosen]
	var sub:= _make_label(detail, 13, tint if not ok else EndChatTheme.LABEL_TERTIARY)
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub.clip_text = true
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.add_child(sub)

	return row

func _slot_ids() -> Array:
	return ["header", "section", "footer", "logo", "color_1", "color_2"]

func _slot_title(slot: String) -> String:
	match slot:
		"header":
			return _text("studio.slot_header", "Header")
		"section":
			return _text("studio.slot_section", "Main section")
		"footer":
			return _text("studio.slot_footer", "Footer")
		"logo":
			return _text("studio.slot_logo", "Logo")
		"color_1":
			return _text("studio.slot_color_1", "Colour 1")
		"color_2":
			return _text("studio.slot_color_2", "Colour 2")
		"colors":
			return _text("studio.slot_colors", "Colours")
	return slot

func _rebuild_slots() -> void:
	if _slot_row == null:
		return

	UiKit.clear(_slot_row)
	_slot_buttons.clear()

	var build: Dictionary = _current_job().get("build", {})
	for slot in _slot_ids():
		var filled:= not str(build.get(slot, "")).is_empty()
		var button:= _make_segment("%s%s" % [_slot_title(slot), "  ●" if filled else ""])
		_style_segment(button, slot == _slot, ACCENT)
		button.pressed.connect(_on_slot_pressed.bind(slot))
		_slot_buttons[slot] = button
		_slot_row.add_child(button)

func _on_slot_pressed(slot: String) -> void:
	if _slot == slot:
		return
	_slot = slot
	_rebuild_slots()
	_rebuild_choices()

func _rebuild_choices() -> void:
	if _choice_column == null:
		return

	UiKit.clear(_choice_column)

	var job:= _current_job()
	if job.is_empty():
		_choice_column.add_child(_make_notice(
			_text("studio.library_locked", "Library locked"),
			_text("studio.library_locked_body", "Open a project to see the components for its category.")
		))
		return

	if _slot.begins_with("color"):
		_choice_column.add_child(_build_color_grid(job))
		return

	var category:= str(job.get("category", ""))
	var build: Dictionary = job.get("build", {})
	var chosen:= str(build.get(_slot, ""))

	var heading:= _make_label(
		_text("studio.library_hint", "%s templates for %s") % [
			_slot_title(_slot),
			FreelanceDataScript.category_label(category),
		],
		14,
		EndChatTheme.LABEL_TERTIARY
	)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_choice_column.add_child(heading)

	for entry in FreelanceDataScript.components(category, _slot):
		_choice_column.add_child(_make_component_card(entry, category, build, chosen))

func _make_component_card(entry: Dictionary, category: String, build: Dictionary, chosen: String) -> Control:
	var entry_id:= str(entry.get("id", ""))
	var selected:= entry_id == chosen

	var panel:= PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	panel.add_theme_stylebox_override("panel", _card_style(selected))
	panel.gui_input.connect(_on_card_input.bind(entry_id))
	panel.mouse_entered.connect( func() -> void:
		if not selected:
			panel.add_theme_stylebox_override("panel", _card_style_hover())
	)
	panel.mouse_exited.connect( func() -> void:
		panel.add_theme_stylebox_override("panel", _card_style(selected))
	)

	var margin:= UiKit.pad_all(panel, 19)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var column:= UiKit.column(margin, 16)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var thumb: Control = SitePreviewScene.new()
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thumb.custom_minimum_size.y = maxf(_thumb_width, 279.0) / _thumb_ratio()
	var thumb_build:= build.duplicate()
	thumb_build[_slot] = entry_id
	thumb.configure(thumb_build, category)
	thumb.company = str(_current_job().get("company", ""))
	thumb.focus = _slot
	column.add_child(thumb)

	var row:= UiKit.row(column, 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var text:= UiKit.column(row, 3)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var name_label:= _make_label(
		FreelanceDataScript.component_name(category, _slot, entry_id),
		16,
		EndChatTheme.LABEL
	)
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if selected:
		name_label.add_theme_font_override("font", _bold_font())
	text.add_child(name_label)

	var note:= _make_label(
		FreelanceDataScript.component_note(category, _slot, entry_id),
		13,
		EndChatTheme.LABEL_TERTIARY
	)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_child(note)

	if selected:
		var tick:= _make_label("✓", 18, ACCENT)
		tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(tick)

	return panel

func _thumb_ratio() -> float:
	match _slot:
		"section":
			return THUMB_SECTION_RATIO
		"logo":
			return 1.6
	return THUMB_RATIO

func _on_card_input(event: InputEvent, entry_id: String) -> void:
	if not UiKit.is_tap(event):
		return

	FreelanceStateScript.set_choice(_active_device_id, _job_id, _slot, entry_id)
	_last_revision = FreelanceStateScript.get_revision()
	_rebuild_slots()
	_rebuild_choices()
	_rebuild_brief()
	_update_preview()

func _build_color_grid(job: Dictionary) -> Control:
	var build: Dictionary = job.get("build", {})
	var chosen:= str(build.get(_slot, ""))
	var other:= str(build.get("color_2" if _slot == "color_1" else "color_1", ""))

	var column:= VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 22)

	var heading:= _make_label(
		_text("studio.color_hint", "Pick the exact shade the client named."),
		14,
		EndChatTheme.LABEL_TERTIARY
	)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(heading)

	var grid:= HFlowContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	column.add_child(grid)

	for color_id in FreelanceDataScript.COLOR_ORDER:
		grid.add_child(_make_color_card(str(color_id), chosen, other))

	return column

func _make_color_card(color_id: String, chosen: String, other: String) -> Control:
	var selected:= color_id == chosen
	var taken:= color_id == other and not selected
	var tint:= FreelanceDataScript.color_of(color_id)

	var panel:= PanelContainer.new()
	panel.custom_minimum_size = Vector2(192.2, 142.6)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	panel.add_theme_stylebox_override("panel", _card_style(selected))
	panel.gui_input.connect(_on_color_input.bind(color_id))

	var margin:= UiKit.pad_all(panel, 16)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var column:= UiKit.column(margin, 12, false)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var swatch:= Panel.new()
	swatch.custom_minimum_size.y = 58.9
	swatch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	swatch.add_theme_stylebox_override("panel", _panel_style(
		Color(tint, 0.35) if taken else tint,
		9,
		Color(1.0, 1.0, 1.0, 0.45) if selected else Color(1.0, 1.0, 1.0, 0.12)
	))
	column.add_child(swatch)

	var label:= _make_label(FreelanceDataScript.color_label(color_id), 14, EndChatTheme.LABEL if not taken else EndChatTheme.LABEL_QUATERNARY)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(label)

	return panel

func _on_color_input(event: InputEvent, color_id: String) -> void:
	if not UiKit.is_tap(event):
		return

	var build: Dictionary = _current_job().get("build", {})
	var other_slot:= "color_2" if _slot == "color_1" else "color_1"
	if str(build.get(other_slot, "")) == color_id:
		var previous:= str(build.get(_slot, ""))
		FreelanceStateScript.set_choice(_active_device_id, _job_id, other_slot, previous)

	FreelanceStateScript.set_choice(_active_device_id, _job_id, _slot, color_id)
	_last_revision = FreelanceStateScript.get_revision()
	_rebuild_slots()
	_rebuild_choices()
	_rebuild_brief()
	_update_preview()

func _update_preview() -> void:
	if _preview == null:
		return

	var job:= _current_job()
	if job.is_empty():
		_preview.configure({}, FreelanceDataScript.CATEGORY_ORDER[0])
		_set_address("about:blank")
		return

	var company:= str(job.get("company", ""))
	_preview.configure(job.get("build", {}), str(job.get("category", "")))
	_preview.company = company
	_set_address("https://www.%s.com" % _slugify(company))

func _set_address(text: String) -> void:
	if _address_label == null:
		return
	_address_label.text = text
	_address_label.tooltip_text = text

func _slugify(text: String) -> String:
	var out:= ""
	for index in text.length():
		var glyph:= text.substr(index, 1).to_lower()
		if glyph >= "a" and glyph <= "z":
			out += glyph
		elif glyph >= "0" and glyph <= "9":
			out += glyph
	return out if not out.is_empty() else "site"

func _on_deliver_pressed() -> void:
	var job:= _current_job()
	if job.is_empty():
		return

	var result:= FreelanceStateScript.deliver(_active_device_id, _job_id)
	_last_revision = FreelanceStateScript.get_revision()
	_show_result(result)
	_ensure_valid_job()
	_rebuild_all()
	_apply_layout()

func _show_expired() -> void:
	_show_card(
		NEGATIVE,
		_text("studio.expired", "Out of time"),
		FreelanceStateScript.MIN_STARS,
		_text("studio.expired_body", "The client waited, then went elsewhere. Nothing was delivered and nothing was paid."),
		[]
	)

func _show_result(result: Dictionary) -> void:
	var errors:= int(result.get("errors", 0))
	var amount:= float(result.get("amount", 0.0))
	var tint:= POSITIVE if errors == 0 else (NEGATIVE if amount <= 0.0 else Color(1.0, 0.706, 0.329, 1.0))

	var title:= _text("studio.result_ok", "Spot on — paid in full")
	if errors == 1:
		title = _text("studio.result_one", "One thing off — paid 80%")
	elif errors == 2:
		title = _text("studio.result_two", "Two things off — paid half")
	elif errors > 2:
		title = _text("studio.result_many", "Too far off — not paid")

	var body:= _text("studio.result_paid", "%s has landed in your wallet.") % _money(amount)
	if amount <= 0.0:
		body = _text("studio.result_unpaid", "The client refused the delivery. Nothing was paid.")

	var wrong:= []
	for check in result.get("checks", []):
		if typeof(check) == TYPE_DICTIONARY and not bool(check.get("ok", false)):
			wrong.append(check)

	_show_card(tint, title, int(result.get("stars", 0)), body, wrong)

func _show_card(tint: Color, title_text: String, stars: int, body_text: String, wrong: Array) -> void:
	_close_overlay()

	_overlay = Control.new()
	_overlay.name = "StudioResult"
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_overlay)

	var scrim:= ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.0, 0.0, 0.0, 0.62)
	_overlay.add_child(scrim)

	var centre:= CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(centre)

	var card:= PanelContainer.new()
	card.custom_minimum_size.x = minf(868.0, maxf(size.x - 124.0, 465.0))
	card.add_theme_stylebox_override("panel", _panel_style(EndChatTheme.SURFACE_RAISED, 18, Color(tint, 0.5)))
	centre.add_child(card)

	var column:= UiKit.column(UiKit.pad(card, 43, 40, 43, 40), 28)

	var title:= _make_label(title_text, 22, tint)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_override("font", _bold_font())
	column.add_child(title)

	column.add_child(_make_rating_block(stars, tint))

	var body:= _make_label(body_text, 16, EndChatTheme.LABEL_SOFT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(body)

	if not wrong.is_empty():
		var intro:= _make_label(
			_text("studio.result_wrong", "What did not match:"),
			15,
			EndChatTheme.LABEL_SECONDARY
		)
		intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		intro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_child(intro)
		for check in wrong:
			column.add_child(_make_check_row(check))

	var close:= _make_button(_text("studio.result_close", "Close"), tint, true)
	close.pressed.connect(_close_overlay)
	column.add_child(close)

func _make_rating_block(stars: int, tint: Color) -> Control:
	var column:= VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)

	var row:= UiKit.row(column, 14)

	var glyphs:= _make_label(FreelanceStateScript.star_glyphs(stars), 30, tint)
	glyphs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(glyphs)

	var caption:= _make_label(
		_text("studio.rating_line", "%d out of 5") % stars,
		18,
		EndChatTheme.LABEL_SOFT
	)
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(caption)

	var band:= FreelanceStateScript.budget_range(_active_device_id)
	var effect:= _make_label(
		_text("studio.rating_effect", "Next briefs: %s to %s") % [
			_money(float(band[0])),
			_money(float(band[1])),
		],
		15,
		EndChatTheme.LABEL_TERTIARY
	)
	effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	effect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(effect)

	return column

func _close_overlay() -> void:
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null

func _on_pane_pressed(pane: String) -> void:
	_pane = pane
	_apply_layout()

func _pane_label(pane: String) -> String:
	match pane:
		"stage":
			return _text("studio.pane_stage", "Preview")
		"picker":
			return _text("studio.pane_picker", "Build")
		"brief":
			return _text("studio.pane_brief", "Brief")
	return pane

func _apply_layout() -> void:
	if _body == null:
		return

	_narrow = size.x < NARROW_WIDTH
	_pane_row.visible = _narrow

	var brief_width:= 0.0
	var picker_width:= 0.0

	if _narrow:
		for pane in PANES:
			var button: Button = _pane_buttons.get(pane, null)
			if button != null:
				_style_segment(button, pane == _pane, ACCENT)
		_brief_panel.visible = _pane == "brief"
		_stage_panel.visible = _pane == "stage"
		_picker_panel.visible = _pane == "picker"
		for panel in [_brief_panel, _stage_panel, _picker_panel]:
			panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			panel.custom_minimum_size.x = 0.0
		picker_width = size.x
	else:
		_brief_panel.visible = true
		_stage_panel.visible = true
		_picker_panel.visible = true
		_brief_panel.size_flags_horizontal = Control.SIZE_FILL
		_picker_panel.size_flags_horizontal = Control.SIZE_FILL
		_stage_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		brief_width = clampf(size.x * BRIEF_RATIO, BRIEF_MIN_WIDTH, BRIEF_MAX_WIDTH)
		picker_width = clampf(size.x * PICKER_RATIO, PICKER_MIN_WIDTH, PICKER_MAX_WIDTH)
		_brief_panel.custom_minimum_size.x = brief_width
		_picker_panel.custom_minimum_size.x = picker_width

	_apply_stage_size(size.x - brief_width - picker_width if not _narrow else size.x)
	_apply_thumb_width(picker_width)

func _apply_stage_size(available_width: float) -> void:
	if _preview == null:
		return

	var body_height:= _body.size.y if _body.size.y > 186.0 else maxf(size.y - 264.0, 310.0)
	var usable_width:= maxf(available_width - STAGE_CHROME_WIDTH, 372.0)
	var usable_height:= maxf(body_height - STAGE_CHROME_HEIGHT, 248.0)
	var page_width:= minf(usable_width, usable_height * PAGE_RATIO)
	page_width = clampf(page_width, 372.0, 2325.0)
	_preview.custom_minimum_size = Vector2(page_width, page_width / PAGE_RATIO)

func _apply_thumb_width(picker_width: float) -> void:
	var inner:= maxf(picker_width - PICKER_INNER_MARGIN, 279.0)
	if absf(inner - _thumb_width) < 12.0:
		return
	_thumb_width = inner
	if _built:
		_rebuild_choices()

func _make_app_icon() -> Control:
	var icon:= TextureRect.new()
	icon.custom_minimum_size = Vector2(110.5, 110.5)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = load("res://assets/app_icons/wixel.png")
	return icon

func _make_dot(tint: Color, side: float = 17.0) -> Control:
	var dot:= Panel.new()
	dot.custom_minimum_size = Vector2(side, side)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.add_theme_stylebox_override("panel", _panel_style(tint, int(side * 0.5)))
	return dot

func _make_chip(text: String, tint: Color, with_dot: bool = false) -> Control:
	var panel:= PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", _panel_style(Color(tint, 0.18), 9, Color(tint, 0.4)))

	var margin:= UiKit.pad(panel, 16, 5, 16, 6)

	var row:= UiKit.row(margin, 11)
	if with_dot:
		row.add_child(_make_dot(tint, 14.0))
	row.add_child(_make_label(text, 13, tint))

	return panel

func _make_notice(title: String, body: String) -> Control:
	var panel:= PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _panel_style(EndChatTheme.SURFACE_RAISED, 12))

	var column:= UiKit.column(UiKit.pad(panel, 25, 25, 25, 28), 9)

	var heading:= _make_label(title, 16, EndChatTheme.LABEL)
	heading.add_theme_font_override("font", _bold_font())
	column.add_child(heading)

	var text:= _make_label(body, 14, EndChatTheme.LABEL_TERTIARY)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(text)

	return panel

func _make_segment(text: String) -> Button:
	var button:= Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = 58.9
	button.add_theme_font_size_override("font_size", _font_size(14))
	_style_segment(button, false, ACCENT)
	return button

func _style_segment(button: Button, active: bool, tint: Color) -> void:
	if button == null:
		return
	var bg:= Color(tint, 0.24) if active else Color(1.0, 1.0, 1.0, 0.05)
	var border:= Color(tint, 0.7) if active else Color(1.0, 1.0, 1.0, 0.09)
	button.add_theme_stylebox_override("normal", _segment_style(bg, border))
	button.add_theme_stylebox_override("hover", _segment_style(bg.lightened(0.06), Color(tint, 0.55)))
	button.add_theme_stylebox_override("pressed", _segment_style(Color(tint, 0.3), Color(tint, 0.8)))
	var ink:= EndChatTheme.LABEL if active else EndChatTheme.LABEL_SECONDARY
	button.add_theme_color_override("font_color", ink)
	button.add_theme_color_override("font_hover_color", EndChatTheme.LABEL)
	button.add_theme_color_override("font_pressed_color", EndChatTheme.LABEL)

func _make_button(text: String, tint: Color, primary: bool) -> Button:
	var button:= Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = 71.3
	button.add_theme_font_size_override("font_size", _font_size(16))

	if primary:
		button.add_theme_stylebox_override("normal", _button_style(tint, tint, 0))
		button.add_theme_stylebox_override("hover", _button_style(tint.lightened(0.1), tint, 0))
		button.add_theme_stylebox_override("pressed", _button_style(tint.darkened(0.14), tint, 0))
		button.add_theme_stylebox_override("disabled", _button_style(Color(tint, 0.22), Color(tint, 0.28), 1))
		var ink:= Color(0.06, 0.07, 0.09, 1.0) if tint.get_luminance() > 0.55 else Color(1, 1, 1, 1)
		button.add_theme_color_override("font_color", ink)
		button.add_theme_color_override("font_hover_color", ink)
		button.add_theme_color_override("font_pressed_color", ink)
		button.add_theme_color_override("font_disabled_color", Color(1.0, 1.0, 1.0, 0.38))
	else:
		button.add_theme_stylebox_override("normal", _button_style(Color(tint, 0.12), Color(tint, 0.4), 1))
		button.add_theme_stylebox_override("hover", _button_style(Color(tint, 0.2), Color(tint, 0.55), 1))
		button.add_theme_stylebox_override("pressed", _button_style(Color(tint, 0.28), Color(tint, 0.7), 1))
		button.add_theme_color_override("font_color", tint)
		button.add_theme_color_override("font_hover_color", tint.lightened(0.2))
		button.add_theme_color_override("font_pressed_color", tint)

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

func _segment_style(bg: Color, border: Color) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = bg
	style.set_corner_radius_all(_radius(10))
	style.set_border_width_all(1)
	style.border_color = border
	style.content_margin_left = 21.7
	style.content_margin_right = 21.7
	style.content_margin_top = 10.8
	style.content_margin_bottom = 10.8
	return style

func _button_style(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = bg
	style.set_corner_radius_all(_radius(11))
	style.content_margin_left = 34.1
	style.content_margin_right = 34.1
	style.content_margin_top = 15.5
	style.content_margin_bottom = 15.5
	if width > 0:
		style.set_border_width_all(width)
		style.border_color = border
	return style

func _card_style(selected: bool) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = Color(ACCENT, 0.14) if selected else EndChatTheme.SURFACE_RAISED
	style.set_corner_radius_all(_radius(14))
	style.set_border_width_all(1)
	style.border_color = Color(ACCENT, 0.7) if selected else Color(1.0, 1.0, 1.0, 0.07)
	return style

func _card_style_hover() -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = EndChatTheme.SURFACE_HOVER
	style.set_corner_radius_all(_radius(14))
	style.set_border_width_all(1)
	style.border_color = Color(ACCENT, 0.32)
	return style

func _chrome_style() -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = Color(0.106, 0.11, 0.125, 1.0)
	style.set_corner_radius_all(_radius(16))
	style.set_border_width_all(1)
	style.border_color = Color(1.0, 1.0, 1.0, 0.09)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	style.shadow_size = 18
	style.shadow_offset = Vector2(0.0, 8.0)
	style.content_margin_left = 12.4
	style.content_margin_right = 12.4
	style.content_margin_top = 9.3
	style.content_margin_bottom = 12.4
	return style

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
