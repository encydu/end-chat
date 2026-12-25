extends Control

const FreelanceStateScript = preload("res://src/domain/freelance_state.gd")
const FreelanceDataScript = preload("res://src/domain/freelance_data.gd")
const WalletStateScript = preload("res://src/domain/wallet_state.gd")
const EndChatTheme = preload("res://src/presentation/endchat_theme.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")
const SitePreviewScene = preload("res://src/apps/site_preview.gd")
const StudioStyles = preload("res://src/apps/freelance_studio_parts/freelance_studio_styles.gd")
const StudioLayout = preload("res://src/apps/freelance_studio_parts/freelance_studio_layout.gd")
const StudioCards = preload("res://src/apps/freelance_studio_parts/freelance_studio_cards.gd")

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

func _build() -> void: StudioLayout.build(self)

func _build_header() -> Control: return StudioLayout.build_header(self)

func _build_brief_panel() -> Control: return StudioLayout.build_brief_panel(self)

func _build_stage_panel() -> Control: return StudioLayout.build_stage_panel(self)

func _build_chrome_bar() -> Control: return StudioLayout.build_chrome_bar(self)

func _build_picker_panel() -> Control: return StudioLayout.build_picker_panel(self)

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

func _make_check_row(check: Dictionary) -> Control: return StudioCards.make_check_row(self, check)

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

func _make_component_card(entry: Dictionary, category: String, build: Dictionary, chosen: String) -> Control: return StudioCards.make_component_card(self, entry, category, build, chosen)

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

func _build_color_grid(job: Dictionary) -> Control: return StudioCards.build_color_grid(self, job)

func _make_color_card(color_id: String, chosen: String, other: String) -> Control: return StudioCards.make_color_card(self, color_id, chosen, other)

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

func _show_card(tint: Color, title_text: String, stars: int, body_text: String, wrong: Array) -> void: StudioCards.show_card(self, tint, title_text, stars, body_text, wrong)

func _make_rating_block(stars: int, tint: Color) -> Control: return StudioCards.make_rating_block(self, stars, tint)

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

func _make_app_icon() -> Control: return StudioStyles.make_app_icon()

func _make_dot(tint: Color, side: float = 17.0) -> Control: return StudioStyles.make_dot(tint, side)

func _make_chip(text: String, tint: Color, with_dot: bool = false) -> Control: return StudioStyles.make_chip(text, tint, with_dot)

func _make_notice(title: String, body: String) -> Control: return StudioStyles.make_notice(self, title, body)

func _make_segment(text: String) -> Button: return StudioStyles.make_segment(text)

func _style_segment(button: Button, active: bool, tint: Color) -> void: StudioStyles.style_segment(button, active, tint)

func _make_button(text: String, tint: Color, primary: bool) -> Button: return StudioStyles.make_button(text, tint, primary)

const TEXT_SCALE:= 1.55

func _radius(design_radius: int) -> int: return StudioStyles.radius(design_radius)

func _font_size(design_size: int) -> int: return StudioStyles.font_size(design_size)

func _make_label(text: String, font_size: int, color: Color) -> Label: return StudioStyles.make_label(text, font_size, color)

func _make_rule() -> Control: return StudioStyles.make_rule()

func _bold_font() -> Font: return StudioStyles.bold_font(self)

func _panel_style(color: Color, radius: int, border: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat: return StudioStyles.panel_style(color, radius, border)

func _segment_style(bg: Color, border: Color) -> StyleBoxFlat: return StudioStyles.segment_style(bg, border)

func _button_style(bg: Color, border: Color, width: int) -> StyleBoxFlat: return StudioStyles.button_style(bg, border, width)

func _card_style(selected: bool) -> StyleBoxFlat: return StudioStyles.card_style(selected)

func _card_style_hover() -> StyleBoxFlat: return StudioStyles.card_style_hover()

func _chrome_style() -> StyleBoxFlat: return StudioStyles.chrome_style()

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
