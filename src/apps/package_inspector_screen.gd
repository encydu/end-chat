class_name PackageInspectorScreen
extends Control

signal progress_changed
signal case_resolved(result: Dictionary)
signal shift_finished(summary: Dictionary)
signal shift_started(shift_id: String)

const PackageState = preload("res://src/domain/package_shift_state.gd")
const CardScript = preload("res://src/apps/package_inspector/package_card.gd")
const UiKit = preload("res://src/presentation/ui_kit.gd")

const BG:= Color("14121d")
const PANEL:= Color("211d2a")
const INSET:= Color("191620")
const BORDER:= Color("41334d")
const TEXT:= Color("f4eff6")
const DIM:= Color("bdb0c7")
const AMBER:= Color("efbc7a")
const GOOD:= Color("72d9b5")
const BAD:= Color("f093a5")
const DESKTOP_DESIGN_HEIGHT:= 950.0
const DESKTOP_DESIGN_WIDTH:= 960.0
const PHONE_UI_SCALE:= 1.90
const UI_SCALE_MIN:= 1.0
const UI_SCALE_MAX:= 2.1

var engine: Variant
var compact:= false
var _mode:= ""
var _content: VBoxContainer
var _header: Label
var _progress: Label
var _streak: Label
var _card: PackageInspectorCard
var _rooms: Dictionary = {}
var _safe_button: Button
var _report_button: Button
var _destination_caption: Label
var _tools: Dictionary = {}
var _last_tool:= "scan"
var _flips: Dictionary = {}
var _summary: Dictionary = {}
var _summary_shift:= ""
var _finishing:= false
var _last_size:= Vector2.ZERO
var _last_ui_scale:= 0.0
var _page_margin: MarginContainer
var _page: VBoxContainer
var _top: HBoxContainer
var _icon: TextureRect
var _rule: ColorRect

func _t(key: String, fallback: String = "") -> String:
	return PackageState.text(key, fallback)

func _ready() -> void:
	set_meta("desktop_native_layout", true)
	_build_shell()
	resized.connect(_on_resized)
	_last_size = size
	_last_ui_scale = _ui_scale()
	refresh()

func setup(value: Variant) -> void:
	engine = value
	refresh()

func set_compact_layout(enabled: bool) -> void:
	var changed:= compact != enabled
	compact = enabled
	_last_size = size
	_last_ui_scale = _ui_scale()
	_apply_shell_metrics()
	_apply_font_overrides()
	if changed: refresh()

func _apply_font_overrides() -> void:
	if is_instance_valid(_header): _header.add_theme_font_size_override("font_size", _font_size(27))
	if is_instance_valid(_streak): _streak.add_theme_font_size_override("font_size", _font_size(12))

func _apply_shell_metrics() -> void:
	if is_instance_valid(_page_margin): _add_margins(_page_margin, _design(24))
	if is_instance_valid(_page): _page.add_theme_constant_override("separation", _pixel(14))
	if is_instance_valid(_top): _top.add_theme_constant_override("separation", _pixel(12))
	if is_instance_valid(_icon): _icon.custom_minimum_size = Vector2(_pixel(48), _pixel(48))
	if is_instance_valid(_rule): _rule.custom_minimum_size.y = maxf(1.0, float(_design(1)))
	if is_instance_valid(_content): _content.add_theme_constant_override("separation", _pixel(12))

func _on_resized() -> void:
	if size.x <= 0.0 or size.y <= 0.0: return
	var current_scale:= _ui_scale()
	var unmeasured:= _last_size == Vector2.ZERO
	var breakpoint_changed:= not unmeasured and (_last_size.x < 930.0) != (size.x < 930.0)
	var scale_changed:= absf(_last_ui_scale - current_scale) > 0.001
	_last_size = size
	if not unmeasured and not breakpoint_changed and not scale_changed: return
	_last_ui_scale = current_scale
	_apply_shell_metrics()
	_apply_font_overrides()
	refresh()

func _device() -> String:
	if get_tree() != null:
		var directory:= get_tree().root.get_node_or_null("DeviceDirectory")
		if directory != null: return str(directory.current_device_id())
	return "mc_main"

func _build_shell() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background:= ColorRect.new()
	background.color = BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	_page_margin = MarginContainer.new()
	_page_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_add_margins(_page_margin, _design(24))
	add_child(_page_margin)
	_page = VBoxContainer.new()
	_page.name = "PackagePage"
	_page.add_theme_constant_override("separation", _pixel(14))
	_page_margin.add_child(_page)
	_top = HBoxContainer.new()
	_top.add_theme_constant_override("separation", _pixel(12))
	_page.add_child(_top)
	var titles:= VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top.add_child(titles)
	_icon = TextureRect.new()
	_icon.texture = load("res://assets/ui/icons/package_inspector.svg") as Texture2D
	_icon.custom_minimum_size = Vector2(_pixel(48), _pixel(48))
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titles.add_child(_icon)
	_header = _label(_t("packages.title", "Lobby Parcels"), _raw_font(27), TEXT, true)
	_header.name = "PackagesTitle"
	titles.add_child(_header)
	_streak = _label("", _raw_font(12), AMBER)
	_streak.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_streak.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_streak.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_top.add_child(_streak)
	_rule = ColorRect.new()
	_rule.color = BORDER
	_rule.custom_minimum_size.y = maxf(1.0, float(_design(1)))
	_page.add_child(_rule)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", _pixel(12))
	_page.add_child(_content)

func refresh() -> void:
	if _content == null: return
	if PackageState.has_active_shift(_device()):
		var view:= PackageState.current_view(_device())
		if bool(view.get("resolved", false)):
			_show_result(false)
		else:
			_show_play(false)
	else:
		if _mode.is_empty(): _mode = "hub"
		if _mode == "summary":
			_summary = PackageState.last_summary(_device())
			_show_summary()
		else: _show_hub()

func holds_story() -> bool:
	return is_visible_in_tree() and _mode in ["inspection", "result"] and PackageState.has_active_shift(_device())

func request_close() -> bool:
	if is_instance_valid(_card): _card.stop_scan()
	return true

func on_back() -> bool:
	if _mode in ["inspection", "result", "summary"]:
		_show_hub()
		return true
	return false

func _show_hub() -> void:
	_mode = "hub"
	set_meta("screen", _mode)
	_progress = null
	_streak.visible = true
	_streak.text = _t("packages.live_mode", "RELAXED · NO TIMER")
	_clear_content()
	var intro:= UiKit.row(_content, _pixel(10), true)
	var words:= UiKit.column(intro, _pixel(5), true, true)
	words.add_child(_label(_t("packages.welcome_title", "Every parcel tells two stories."), _raw_font(22), TEXT, true))
	words.add_child(_label(_t("packages.welcome_body", "Inspect the evidence. Choose the right room. Report anything you can't trust."), _raw_font(14), DIM))
	var shifts_label:= _label(_t("packages.shift.heading", "YOUR SHIFTS"), _raw_font(12 if compact else 16), AMBER, true)
	_content.add_child(shifts_label)
	var scroll:= _scroll(_content)
	var list:= VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", _pixel(10))
	scroll.add_child(list)
	var active_id:= PackageState.active_shift_id(_device())
	for definition in PackageState.shifts():
		var shift_id:= str(definition.id)
		var unlocked:= PackageState.is_shift_unlocked(_device(), shift_id)
		var open:= active_id.is_empty() or active_id == shift_id
		var row:= _panel(list, PANEL if unlocked else INSET, BORDER, _pixel(12), true)
		row.add_theme_constant_override("separation", _pixel(12))
		var title_box:= VBoxContainer.new()
		title_box.add_theme_constant_override("separation", _pixel(5))
		title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(title_box)
		title_box.add_child(_label(_t(str(definition.title_key)), _font_size(19), TEXT if unlocked else DIM, true))
		title_box.add_child(_label(_t(str(definition.description_key)), _body_font(), DIM))
		var best:= PackageState.best_for(_device(), shift_id)
		var status:= _t("packages.shift.unplayed", "Not played yet")
		if active_id == shift_id:
			status = _t("packages.shift.resume_hint", "Shift in progress · {current}/{total}")
			status = status.replace("{current}", str(PackageState.current_view(_device()).index + 1)).replace("{total}", "6")
		elif not best.is_empty():
			status = str(best.grade) + " · " + str(int(best.accuracy)) + "%"
		title_box.add_child(_label(status, _font_size(12), GOOD if not best.is_empty() else DIM))
		if not unlocked:
			var needed:= PackageState.shift(str(definition.unlock_after))
			title_box.add_child(_label(_t("packages.shift.prereq", "Finish {shift} to unlock").replace("{shift}", _t(str(needed.title_key))), _font_size(12), AMBER))
		var button_text:= _t("packages.shift.locked", "Locked")
		if unlocked:
			if active_id == shift_id: button_text = _t("packages.shift.resume", "Continue")
			elif PackageState.completed_for(_device(), shift_id): button_text = _t("packages.shift.replay", "Play again")
			else: button_text = _t("packages.shift.start", "Start shift")
		var button:= _button(button_text, AMBER, func(): _choose_shift(shift_id), "StartShift_" + shift_id)
		button.disabled = not unlocked or not open
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var button_holder:= CenterContainer.new()
		button_holder.custom_minimum_size.x = _pixel(135)
		row.add_child(button_holder)
		button_holder.add_child(button)
	if not active_id.is_empty(): return
	var last:= PackageState.last_summary(_device())
	if not last.is_empty():
		var button:= _button(_t("packages.summary.last", "Review last shift"), Color("433551"), _show_last_summary, "LastSummary", false)
		_content.add_child(button)

func _choose_shift(shift_id: String) -> void:
	if not PackageState.start_shift(_device(), shift_id): return
	shift_started.emit(shift_id)
	_finishing = false
	progress_changed.emit()
	_show_play()

func _show_play(animate: bool = true) -> void:
	var view:= PackageState.current_view(_device())
	if view.is_empty():
		_show_hub()
		return
	_mode = "inspection"
	set_meta("screen", _mode)
	_streak.visible = true
	_streak.text = "✦ %s · %s" % [_t("packages.streak", "Perfect streak"), str(view.streak)]
	_clear_content()
	var progress_row:= HBoxContainer.new()
	_content.add_child(progress_row)
	_progress = _label(_t("packages.progress", "Package {current}/{total}").replace("{current}", str(int(view.index) + 1)).replace("{total}", str(view.count)), _raw_font(18), TEXT, true)
	_progress.name = "PackageProgress"
	progress_row.add_child(_progress)
	var space:= Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	progress_row.add_child(space)
	progress_row.add_child(_label(_t("packages.six_parcels", "Six decisions · no timer"), _raw_font(12), DIM))
	var scroll:= _scroll(_content)
	var stacked: bool = compact or (size.x > 0.0 and size.x < 930.0)
	var columns: Container = VBoxContainer.new() if stacked else HBoxContainer.new()
	columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", _pixel(14))
	scroll.add_child(columns)
	var work:= VBoxContainer.new()
	work.name = "ParcelWorkspace"
	work.add_theme_constant_override("separation", _pixel(10))
	work.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	work.size_flags_stretch_ratio = 1.35
	columns.add_child(work)
	_build_parcel(work, view)
	var checks:= VBoxContainer.new()
	checks.name = "InspectionControls"
	checks.add_theme_constant_override("separation", _pixel(12))
	checks.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not stacked: checks.custom_minimum_size.x = _pixel(330)
	columns.add_child(checks)
	_build_tools(checks, view)
	_build_destination(checks, view)
	_build_actions(checks, view)
	if stacked: scroll.set_meta("phone_scroll", true)
	if animate:
		_content.modulate.a = 0.0
		create_tween().tween_property(_content, "modulate:a", 1.0, 0.18)

func _build_parcel(parent: Container, view: Dictionary) -> void:
	var entry: Dictionary = view.package
	var card_panel:= _panel(parent, Color("29202b"), BORDER, _pixel(8))
	_card = CardScript.new()
	_card.name = "PackageCard"
	_card.custom_minimum_size = Vector2(_pixel(320), _pixel(350) if not compact else _pixel(560))
	_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_card.compact = compact
	if not compact:
		_card.ui_scale = _ui_scale()
		_card.font_scale = _ui_scale()
	_card.set_package(entry)
	_card.flipped = bool(_flips.get(str(entry.id), false))
	_card.flipped_changed.connect(func(value: bool): _flips[str(entry.id)] = value)
	card_panel.add_child(_card)
	if not str(entry.tutorial_key).is_empty():
		var tutorial:= _panel(parent, Color("2d2731"), Color("6f5273"), _pixel(8))
		var heading:= _label(_t("packages.tutorial.heading", "LOBBY GUIDE"), _section_font(11), AMBER, true)
		tutorial.add_child(heading)
		tutorial.add_child(_label(_t(str(entry.tutorial_key)), _body_font(), TEXT))
	var flip:= _button(_t("packages.card.flip", "Flip parcel"), Color("443249"), func(): _card.flip_side(), "FlipParcel", false)
	parent.add_child(flip)

func _build_tools(parent: Container, view: Dictionary) -> void:
	var panel:= _panel(parent, PANEL, BORDER, _pixel(10))
	panel.add_child(_label(_t("packages.tool.heading", "INSPECT"), _section_font(12), AMBER, true))
	var grid:= GridContainer.new()
	grid.columns = 1 if _is_phone() else 3
	grid.add_theme_constant_override("h_separation", _pixel(12))
	panel.add_child(grid)
	_tools.clear()
	for id in PackageState.TOOLS:
		var used: bool = view.used_tools.has(id)
		var text:= ("✓ " if used else "") + _t("packages.tool." + id, id.capitalize())
		var button:= _button(text, Color("34594f") if used else Color("393047"), func(): _use_tool(id), "Tool_" + id, false)
		if not compact:
			button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.tooltip_text = _t("packages.tool." + id + "_hint", "Inspect")
		grid.add_child(button)
		_tools[id] = button
	if not view.tool_results.is_empty():
		_add_tool_results(panel, view)

func _use_tool(tool_id: String) -> void:
	if not PackageState.use_tool(_device(), tool_id): return
	_last_tool = tool_id
	if is_instance_valid(_card): _card.play_scan()
	play_feedback(false)
	progress_changed.emit()
	_show_play(false)

func _add_tool_results(parent: Container, view: Dictionary) -> void:
	var result:= _panel(parent, INSET, Color("354941"), _pixel(9))
	result.add_child(_label(_t("packages.evidence.heading", "EVIDENCE"), _section_font(11), GOOD, true))
	var results: Dictionary = view.tool_results
	if results.has("scan"):
		var data: Dictionary = results.scan
		_fact(result, _t("packages.scan.status", "Tracking"), _t("packages.scan.registered", "Registered") if bool(data.registered) else _t("packages.scan.unregistered", "Not registered"), bool(data.registered))
		_fact(result, _t("packages.scan.recipient", "Registered recipient"), str(data.recipient_name) if not str(data.recipient_name).is_empty() else _t("packages.common.none", "No match"))
		_fact(result, _t("packages.scan.destination", "Registered room"), str(data.room) if not str(data.room).is_empty() else "—")
		_fact(result, _t("packages.scan.sender", "Sender"), str(data.sender))
	if results.has("weight"):
		var data: Dictionary = results.weight
		_fact(result, _t("packages.weight.actual", "Actual weight"), "%.2f kg" % float(data.actual))
		_fact(result, _t("packages.weight.manifest", "Manifest"), "%.2f kg" % float(data.declared))
		_fact(result, _t("packages.weight.tolerance", "Tolerance"), "%.2f kg" % float(data.tolerance))
		var within:= absf(float(data.difference)) <= float(data.tolerance) + 0.0001
		_fact(result, _t("packages.weight.difference", "Difference"), "%+.2f kg" % float(data.difference), within)
	if results.has("wrap"):
		var data: Dictionary = results.wrap
		result.add_child(_label(_t(str(data.condition_key)), _body_font(), TEXT))
		var seal:= _t("packages.wrap.seal_intact", "Seal appears untouched")
		if bool(data.tampered): seal = _t("packages.wrap.seal_breached", "Evidence of re-taping")
		_fact(result, _t("packages.wrap.seal", "Seal check"), seal, not bool(data.tampered))

func _fact(parent: Container, title: String, value: String, good: Variant = null) -> void:
	var label:= _label(title, _font_size(10 if compact else 12), DIM)
	parent.add_child(label)
	var color:= TEXT
	if good is bool: color = GOOD if good else AMBER
	parent.add_child(_label(value, _body_font(), color))

func _build_destination(parent: Container, view: Dictionary) -> void:
	var panel:= _panel(parent, PANEL, BORDER, _pixel(10))
	panel.add_child(_label(_t("packages.destination.heading", "DESTINATION"), _section_font(12), AMBER, true))
	var grid:= GridContainer.new()
	grid.columns = 5 if not compact else 2
	grid.add_theme_constant_override("h_separation", _pixel(7))
	grid.add_theme_constant_override("v_separation", _pixel(7))
	panel.add_child(grid)
	_rooms.clear()
	for resident in PackageState.residents():
		var room:= str(resident.room)
		var button:= _button(room, Color("383044"), func(): _select_room(room), "Room_" + room, false)
		button.tooltip_text = PackageState.resident_name(room)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(button)
		_rooms[room] = button
	_destination_caption = _label(_t("packages.destination.hint", "Choose a room to send safely. A report needs no destination."), _font_size(11 if compact else 12), DIM)
	panel.add_child(_destination_caption)
	_update_destinations(str(view.selected_room))

func _select_room(room: String) -> void:
	if not PackageState.select_room(_device(), room): return
	_update_destinations(room)
	progress_changed.emit()

func _update_destinations(selected: String) -> void:
	for room in _rooms:
		_style_button(_rooms[room], AMBER if room == selected else Color("383044"))
	for room in _rooms:
		_rooms[room].text = ("✓ " if room == selected else "") + room
	if is_instance_valid(_safe_button): _safe_button.disabled = selected.is_empty()
	var description:= _t("packages.destination.hint", "Choose a room to send safely. A report needs no destination.")
	if not selected.is_empty():
		description = _t("packages.destination.selected", "Selected: {name} · room {room}").replace("{name}", PackageState.resident_name(selected)).replace("{room}", selected)
	if is_instance_valid(_destination_caption): _destination_caption.text = description

func _build_actions(parent: Container, view: Dictionary) -> void:
	var actions:= HBoxContainer.new()
	actions.add_theme_constant_override("separation", _pixel(10))
	parent.add_child(actions)
	_report_button = _button(_t("packages.action.report", "Report"), Color("71384d"), func(): _decide(PackageState.REPORT), "Report", false)
	_report_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(_report_button)
	_safe_button = _button(_t("packages.action.send", "Send safely"), Color("34735e"), func(): _decide(PackageState.SAFE), "SendSafe")
	_safe_button.disabled = str(view.selected_room).is_empty()
	_safe_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(_safe_button)

func _decide(verdict: String) -> void:
	var view:= PackageState.current_view(_device())
	if view.is_empty() or bool(view.resolved): return
	var result:= PackageState.resolve_case(_device(), str(view.selected_room), verdict)
	if result.is_empty(): return
	case_resolved.emit(result)
	progress_changed.emit()
	play_feedback(true)
	_show_result()

func _show_result(animate: bool = true) -> void:
	var view:= PackageState.current_view(_device())
	if view.is_empty() or not bool(view.resolved): return
	_mode = "result"
	set_meta("screen", _mode)
	_streak.text = _t("packages.streak", "Perfect streak") + " · " + str(view.streak)
	_clear_content()
	var result: Dictionary = view.result
	var narrow: bool = compact or size.x < 930.0
	var columns: Container = VBoxContainer.new() if narrow else HBoxContainer.new()
	columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Native desktop layout has no shell shrink, so short windows must scroll here too.
	var scroll:= _scroll(_content)
	scroll.add_child(columns)
	var left:= VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(left)
	var hero:= _panel(left, Color("244238") if bool(result.perfect) else Color("382b36"), GOOD if bool(result.perfect) else BAD, _pixel(16))
	hero.add_child(_label(_t("packages.result.perfect", "Nicely handled") if bool(result.perfect) else _t("packages.result.incomplete", "A decision has consequences"), _font_size(23), GOOD if bool(result.perfect) else BAD, true))
	var entry: Dictionary = view.package
	_card = CardScript.new()
	_card.name = "ResultPackageCard"
	_card.custom_minimum_size = Vector2(_pixel(220), _pixel(245))
	if not compact:
		_card.custom_minimum_size = Vector2(_pixel(360), _pixel(420))
		_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_card.ui_scale = _ui_scale()
		_card.font_scale = _ui_scale()
	_card.set_package(entry)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(_card)
	_card.stamp(_t("packages.result.known", "CORRECT") if bool(result.perfect) else _t("packages.result.review", "REVIEW"), GOOD if bool(result.perfect) else BAD)
	var right:= VBoxContainer.new()
	right.custom_minimum_size.x = 0 if narrow else _pixel(280)
	columns.add_child(right)
	var outcomes:= _panel(right, PANEL, BORDER, _pixel(12))
	_outcome(outcomes, _t("packages.result.destination", "Destination"), bool(result.route_ok), bool(result.route_ignored))
	_outcome(outcomes, _t("packages.result.safety", "Safety decision"), bool(result.security_ok), false)
	var explanation:= _panel(right, INSET, BORDER, _pixel(12))
	explanation.add_child(_label(_t("packages.result.reason_heading", "Why the answer makes sense"), _section_font(12), AMBER, true))
	explanation.add_child(_label(_t(str(result.reason_key)), _body_font(), TEXT))
	var comment_key:= str(result.get("comment_key", ""))
	if not comment_key.is_empty():
		var resident:= _resident_by_id(str(result.get("comment_resident_id", "")))
		explanation.add_child(_label(_t("packages.result.comment", "{name} says").replace("{name}", _resident_name(resident)), _section_font(12), AMBER, true))
		explanation.add_child(_label("“" + _t(comment_key) + "”", _body_font(), DIM))
	var next_text:= _t("packages.action.next", "Next parcel")
	if int(view.index) == int(view.count) - 1: next_text = _t("packages.action.finish", "Finish shift")
	var next:= _button(next_text, AMBER, _next_step, "NextPackage")
	next.call_deferred("grab_focus")
	right.add_child(next)
	if animate:
		right.modulate.a = 0.0
		create_tween().tween_property(right, "modulate:a", 1.0, 0.2)

func _outcome(parent: Container, title: String, correct: bool, ignored: bool) -> void:
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", _pixel(8))
	parent.add_child(row)
	var title_label:= _label(title, _body_font(), DIM)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title_label)
	var status:= _t("packages.result.correct", "Correct") if correct else _t("packages.result.wrong", "Wrong")
	if ignored: status = _t("packages.result.no_room", "Not needed")
	row.add_child(_label(status, _body_font(), GOOD if correct else BAD, true))

func _next_step() -> void:
	if _finishing: return
	var view:= PackageState.current_view(_device())
	if view.is_empty() or not bool(view.resolved): return
	if int(view.index) == int(view.count) - 1:
		_complete_shift()
	else:
		if PackageState.advance_case(_device()):
			progress_changed.emit()
			_show_play()

func _complete_shift() -> void:
	if _finishing: return
	var summary:= PackageState.complete_shift(_device())
	if summary.is_empty(): return
	_finishing = true
	_summary = summary
	_summary_shift = str(summary.shift_id)
	shift_finished.emit(summary)
	progress_changed.emit()
	_show_summary()

func _show_last_summary() -> void:
	_summary = PackageState.last_summary(_device())
	_summary_shift = str(_summary.get("shift_id", ""))
	_show_summary()

func _show_summary() -> void:
	if _summary.is_empty():
		_summary = PackageState.last_summary(_device())
	if _summary.is_empty():
		_show_hub()
		return
	_mode = "summary"
	set_meta("screen", _mode)
	_streak.visible = true
	_streak.text = _t("packages.shift.complete", "SHIFT COMPLETE")
	_clear_content()
	var scroll:= _scroll(_content)
	var narrow: bool = compact or size.x < 930.0
	var center: Container = VBoxContainer.new() if narrow else HBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation", _pixel(20))
	scroll.add_child(center)
	var hero:= _panel(center, Color("392a34"), AMBER, _pixel(18))
	var hero_container: Control = hero.get_parent()
	hero_container.custom_minimum_size.x = 0 if narrow else _pixel(310)
	hero_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL if narrow else Control.SIZE_FILL
	hero.add_child(_label(_t("packages.shift.complete_body", "Your desk is clear."), _font_size(18), TEXT, true))
	hero.add_child(_label(str(_summary.grade), _raw_font(82 if compact else 64), AMBER, true))
	hero.add_child(_label(str(int(_summary.accuracy)) + "%", _font_size(22), TEXT, true))
	var details:= VBoxContainer.new()
	details.add_theme_constant_override("separation", _pixel(12))
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_child(details)
	details.add_child(_label(_t(str(PackageState.shift(_summary_shift).title_key)), _font_size(23), TEXT, true))
	_fact(details, _t("packages.summary.perfect", "Perfect parcels"), "%d / %d" % [int(_summary.perfect_count), int(_summary.package_count)])
	_fact(details, _t("packages.summary.route", "Correct destinations"), "%d / %d" % [int(_summary.route_correct), int(_summary.package_count)])
	_fact(details, _t("packages.summary.safety", "Correct safety calls"), "%d / %d" % [int(_summary.security_correct), int(_summary.package_count)])
	var bonus:= _t("packages.summary.reward", "One-time shift bonus · €{amount}")
	details.add_child(_label(bonus.replace("{amount}", "%.2f" % float(_summary.bonus)), _font_size(15), GOOD, true))
	details.add_child(_label(_t("packages.summary.replay_hint", "Celebrate the result, then replay to improve your grade. A repeat shift never pays twice."), _body_font(), DIM))
	var buttons:= HBoxContainer.new()
	buttons.add_theme_constant_override("separation", _pixel(10))
	details.add_child(buttons)
	buttons.add_child(_button(_t("packages.summary.replay", "Play again"), AMBER, func(): _choose_shift(_summary_shift), "ReplayShift"))
	buttons.add_child(_button(_t("packages.summary.back", "Back to shifts"), Color("443249"), _show_hub, "ShiftList", false))
	_finishing = false

func _resident_by_id(id: String) -> Dictionary:
	for resident in PackageState.residents():
		if str(resident.id) == id: return resident
	return {}

func _resident_name(resident: Dictionary) -> String:
	if str(resident.get("id", "")) == "lucia" and engine != null:
		return str(engine.get_profile_name("lucia_phone"))
	return _t(str(resident.get("name_key", "")), str(resident.get("fallback", "Resident")))

func _is_phone() -> bool:
	return compact or size.x < 730.0

func _ui_scale() -> float:
	if compact: return PHONE_UI_SCALE
	if size.x <= 0.0 or size.y <= 0.0: return UI_SCALE_MIN
	var by_height:= size.y / DESKTOP_DESIGN_HEIGHT
	var by_width:= size.x / DESKTOP_DESIGN_WIDTH
	return clampf(minf(by_height, by_width), UI_SCALE_MIN, UI_SCALE_MAX)

func _font_size(base: int) -> int:
	return int(round(float(base) * _ui_scale()))

# Desktop floors from the legibility audit (body >= 13, section heading >= 16).
# Phone compact keeps its 1.90x design sizes unchanged.
func _body_font() -> int:
	return _font_size(13 if compact else 14)

func _section_font(phone_base: int) -> int:
	return _font_size(phone_base if compact else 16)

func _pixel(value: int) -> int:
	return int(round(float(value) * _ui_scale()))

# Raw literals: phone keeps them untouched (as before), desktop scales them with the pane.
func _raw_font(base: int) -> int:
	if compact: return base
	return int(round(float(base) * _ui_scale()))

# Literal shell sizes: phone stays at the old raw value, desktop scales with the pane.
func _design(value: int) -> int:
	if compact or value <= 0: return value
	return int(round(float(value) * _ui_scale()))

func _clear_content() -> void:
	UiKit.clear(_content)
	_card = null
	_rooms.clear()
	_safe_button = null
	_report_button = null
	_destination_caption = null

func _scroll(parent: Container) -> ScrollContainer:
	var scroll:= ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(scroll)
	return scroll

func _add_margins(margin: MarginContainer, amount: int) -> void:
	for name in ["left", "right", "top", "bottom"]: margin.add_theme_constant_override("margin_" + name, amount)

func _panel(parent: Container, color: Color, border: Color, padding: int, horizontal: bool = false) -> BoxContainer:
	var panel:= PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _style(color, border, 14, 1))
	parent.add_child(panel)
	var margin:= MarginContainer.new()
	_add_margins(margin, padding)
	panel.add_child(margin)
	var box: BoxContainer = HBoxContainer.new() if horizontal else VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", _pixel(6))
	margin.add_child(box)
	return box

func _style(color: Color, border: Color, radius: int = 12, border_width: int = 1) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(_design(border_width))
	style.set_corner_radius_all(_design(radius))
	style.content_margin_left = _pixel(10)
	style.content_margin_right = _pixel(10)
	style.content_margin_top = _pixel(10)
	style.content_margin_bottom = _pixel(10)
	return style

func _label(value: String, font_size: int, color: Color = TEXT, strong: bool = false) -> Label:
	var label:= Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if strong:
		var font:= get_theme_default_font()
		if font != null: label.add_theme_font_override("font", font)
	return label

func _button(value: String, color: Color, callback: Callable, tag: String, emphasis: bool = true) -> Button:
	var button:= Button.new()
	button.text = value
	button.name = tag
	button.set_meta("package_action", tag)
	button.custom_minimum_size = Vector2(0, _pixel(46))
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", _font_size(13 if compact else 14))
	button.add_theme_constant_override("outline_size", 0)
	_style_button(button, color, emphasis)
	button.pressed.connect(callback)
	return button

func _style_button(button: Button, tint: Color, emphasis: bool = false) -> void:
	button.add_theme_stylebox_override("normal", _style(tint, AMBER.darkened(0.14) if button.name.begins_with("Room_") else tint.lightened(0.06), 11))
	button.add_theme_stylebox_override("hover", _style(tint.lightened(0.12), AMBER, 11))
	button.add_theme_stylebox_override("pressed", _style(tint.darkened(0.13), AMBER, 11))
	button.add_theme_stylebox_override("disabled", _style(tint.darkened(0.38), BORDER, 11))
	button.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, AMBER, 11, 2))
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", TEXT)
	button.add_theme_color_override("font_disabled_color", Color("82758e"))
	button.add_theme_color_override("font_focus_color", TEXT)

func play_feedback(completed: bool) -> void:
	if get_tree() == null: return
	var player:= get_tree().root.get_node_or_null("SoundPlayer")
	if player == null: return
	if completed and player.has_method("play_notification"): player.play_notification()
	elif player.has_method("play_message"): player.play_message()
