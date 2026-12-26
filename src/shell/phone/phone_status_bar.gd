class_name PhoneStatusBar
extends Control

signal notification_activated(entry: Dictionary)
signal notifications_opened

signal app_requested(app_id: String)

const StoryContext = preload("res://src/services/story_context.gd")
const MusicMiniPlayerScript = preload("res://src/ui/music_mini_player.gd")
const MusicPlayerScript = preload("res://src/services/music_player.gd")
const UiPreferencesScript = preload("res://src/services/ui_preferences.gd")
const PulseDotScript = preload("res://src/ui/pulse_dot.gd")

const Builders = preload("res://src/shell/phone/phone_status_bar_parts/phone_bar_builders.gd")
const ControlCenter = preload("res://src/shell/phone/phone_status_bar_parts/phone_control_center.gd")
const PillSlider = ControlCenter.PillSlider

const HISTORY_LIMIT:= 24
const CLOCK_FONT:= 34
const DATE_FONT:= 26
const GLYPH_SIZE:= 40.0
const BELL_SIZE:= 64.0

const BANNER_MARGIN:= 24.0
const BANNER_HEIGHT:= 150.0
const BANNER_TITLE_FONT:= 30
const BANNER_BODY_FONT:= 25
const BANNER_HOLD_SECONDS:= 3.6

var flyout_host: Control

var _canvas: Control
var _bar: Panel
var _clock_label: Label
var _skip_button: Button
var _skip_shown:= ""
var _date_label: Label
var _status_slot: HBoxContainer
var _bell_button: Button
var _bell_badge: Panel

var _sheet: PanelContainer
var _sheet_list: VBoxContainer
var _sheet_empty: Label

var _banner: Button
var _banner_title: Label
var _banner_body: Label
var _banner_payload: Dictionary = {}
var _banner_tween: Tween
var _banner_token:= 0

var _extra_flyouts: Array[Control] = []
var _history: Array = []
var _clock_shown:= ""
var _unread:= 0
var _scale:= 1.0

var _control_center: PanelContainer

var _cc_scrim: ColorRect
var _cc_column: VBoxContainer
var _music_slider

var _cosmetic_toggles: Dictionary = {"wifi": true, "data": true}
var _bar_drag_from:= -1.0
var _cc_drag_from:= -1.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_build()
	_update_clock(true)
	_refresh_skip()
	set_process(true)

func _process(_delta: float) -> void:
	_update_clock(false)
	_refresh_skip()

func _build() -> void:
	Builders.build(self)

func _build_bell(row: HBoxContainer) -> void:
	Builders.build_bell(self, row)

func _ensure_sheet() -> void:
	Builders.ensure_sheet(self)

func _on_bar_input(event: InputEvent) -> void:
	var button_event:= event as InputEventMouseButton
	if button_event != null:
		if button_event.button_index != MOUSE_BUTTON_LEFT:
			return
		_bar_drag_from = button_event.position.y if button_event.pressed else -1.0
		return
	var motion:= event as InputEventMouseMotion
	if motion == null or _bar_drag_from < 0.0:
		return
	if motion.position.y - _bar_drag_from > 34.0:
		_bar_drag_from = -1.0
		open_control_center()

func toggle_control_center() -> void:
	if _control_center != null and _control_center.visible:
		close_flyouts()
		return
	open_control_center()

func open_control_center() -> void:
	_ensure_control_center()
	if _control_center == null:
		return
	_sync_music_slider()
	close_flyouts()
	_cc_scrim.visible = true
	_cc_scrim.modulate = Color(1.0, 1.0, 1.0, 0.0)
	PhoneTheme.tween(_cc_scrim).tween_property(_cc_scrim, "modulate:a", 1.0, 0.22)
	_control_center.visible = true
	_layout_control_center()

	var resting:= _control_center.position
	_control_center.position = Vector2(resting.x, resting.y - _control_center.size.y - 40.0 * _scale)
	var tween:= PhoneTheme.tween(_control_center)
	tween.tween_property(_control_center, "position", resting, 0.3)
	var index:= 0
	for module in _cc_column.get_children():
		var control:= module as Control
		if control == null:
			continue
		control.modulate = Color(1.0, 1.0, 1.0, 0.0)
		PhoneTheme.tween(control).tween_property(control, "modulate:a", 1.0, 0.24).set_delay(0.08 + index * 0.05)
		index += 1

func _sync_music_slider() -> void:
	if _music_slider == null:
		return
	var player:= MusicPlayerScript.instance()
	if player == null:
		return
	_music_slider.set_value_silent(player.volume())

func _layout_control_center() -> void:
	if _control_center == null or flyout_host == null:
		return
	var margin:= 22.0 * _scale
	_control_center.custom_minimum_size.x = flyout_host.size.x - margin * 2.0
	_control_center.reset_size()
	_control_center.position = Vector2(margin, 12.0 * _scale)

func _ensure_control_center() -> void:
	ControlCenter.ensure_control_center(self)

func _cc_module() -> PanelContainer:
	return ControlCenter.cc_module(self)

func _make_cc_shortcut(app_id: String) -> Button:
	return ControlCenter.make_cc_shortcut(self, app_id)

func _on_control_center_input(event: InputEvent) -> void:
	var button_event:= event as InputEventMouseButton
	if button_event != null:
		if button_event.button_index != MOUSE_BUTTON_LEFT:
			return
		_cc_drag_from = button_event.position.y if button_event.pressed else -1.0
		return
	var motion:= event as InputEventMouseMotion
	if motion == null or _cc_drag_from < 0.0:
		return
	if _cc_drag_from - motion.position.y > 40.0 * _scale:
		_cc_drag_from = -1.0
		close_flyouts()

func _make_cosmetic_toggle(id: String, glyph_text: String) -> Button:
	return ControlCenter.make_cosmetic_toggle(self, id, glyph_text)

func _style_cosmetic_toggle(button: Button) -> void:
	ControlCenter.style_cosmetic_toggle(self, button)

func _sheet_rule() -> ColorRect:
	return Builders.sheet_rule()

func layout(rect: Rect2, scale: float) -> void:
	_scale = scale
	position = rect.position
	size = rect.size
	if _canvas != null:
		_canvas.scale = Vector2(scale, scale)
		_canvas.size = Vector2(PhoneTheme.DESIGN_WIDTH, PhoneTheme.STATUS_BAR_HEIGHT)

func _update_clock(force: bool) -> void:
	var clock:= StoryContext.display_clock()
	if not force and clock == _clock_shown:
		return
	_clock_shown = clock
	_clock_label.text = clock
	_refresh_date()

func _refresh_skip() -> void:
	var target:= StoryContext.skip_target()
	var hint: Dictionary = {} if not target.is_empty() else StoryContext.skip_hint()
	var shown:= target if not target.is_empty() else ("~" + str(hint.get("time", "")) + "|" + str(hint.get("who", "")) if not hint.is_empty() else "")
	if shown == _skip_shown:
		return
	_skip_shown = shown
	_skip_button.visible = not shown.is_empty()
	if shown.is_empty():
		return
	if not target.is_empty():
		_skip_button.disabled = false
		_skip_button.text = "⏩ %s" % target
		_skip_button.tooltip_text = PhoneTheme.tr_phone("skip_ahead", "Skip ahead to %s") % target
		return

	_skip_button.disabled = true
	_skip_button.text = "⏳ %s" % str(hint.get("time", ""))
	_skip_button.tooltip_text = PhoneTheme.tr_phone("skip_blocked", "Read first: %s") % str(hint.get("who", ""))

func _on_skip_pressed() -> void:
	if not StoryContext.skip_ahead():
		return
	_update_clock(true)
	_refresh_skip()

func _refresh_date() -> void:
	var date: Dictionary = StoryContext.get_story_date()
	if date.is_empty():
		date = Time.get_datetime_dict_from_system()
	_date_label.text = "%02d/%02d" % [int(date.day), int(date.month)]

func add_status_widget(widget: Control) -> void:
	if widget == null:
		return

	if widget.get_parent() != null:
		widget.reparent(_status_slot, false)
	else:
		_status_slot.add_child(widget)

func get_status_slot() -> Control:
	return _status_slot

func set_focused_app(_app_id: String, _title: String) -> void:
	pass

func push_notification(entry: Dictionary) -> void:
	var record:= {
		"title": str(entry.get("title", PhoneTheme.tr_phone("notification", "Notification"))),
		"body": str(entry.get("body", "")),
		"app_id": str(entry.get("app_id", "messages")),
		"time": Time.get_time_string_from_system().substr(0, 5),
		"payload": entry,
	}
	_history.push_front(record)
	while _history.size() > HISTORY_LIMIT:
		_history.pop_back()

	_unread += 1
	_refresh_bell()
	_show_banner(record)
	if _sheet != null and _sheet.visible:
		_rebuild_sheet()

func _ensure_banner() -> void:
	Builders.ensure_banner(self)

func _show_banner(record: Dictionary) -> void:
	_ensure_banner()
	if _banner == null:
		return

	_banner_payload = record.get("payload", {})
	_banner_title.text = str(record.get("title", ""))
	_banner_body.text = str(record.get("body", ""))
	_banner_body.visible = not _banner_body.text.is_empty()

	_layout_banner()
	_apply_banner_fonts()
	_banner.visible = true

	var resting:= _banner.position
	_banner.position = Vector2(resting.x, resting.y - BANNER_HEIGHT * _scale)
	_banner.modulate = Color(1.0, 1.0, 1.0, 0.0)

	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_tween = PhoneTheme.tween(_banner)
	_banner_tween.tween_property(_banner, "position", resting, 0.24)
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.24)

	_banner_token += 1
	_hide_banner_after_delay(_banner_token)

func _layout_banner() -> void:
	Builders.layout_banner(self)

func _apply_banner_fonts() -> void:
	Builders.apply_banner_fonts(self)

func _hide_banner_after_delay(token: int) -> void:
	await get_tree().create_timer(BANNER_HOLD_SECONDS).timeout
	if token != _banner_token or _banner == null or not _banner.visible:
		return

	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_tween = PhoneTheme.tween(_banner)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.2)
	await _banner_tween.finished
	if token == _banner_token and _banner != null:
		_banner.visible = false

func _activate_banner() -> void:
	_banner_token += 1
	if _banner != null:
		_banner.visible = false
	notification_activated.emit(_banner_payload)

func clear_notifications() -> void:
	_history.clear()
	_unread = 0
	_refresh_bell()
	if _sheet != null and _sheet.visible:
		_rebuild_sheet()

func toggle_notification_center() -> void:
	_ensure_sheet()
	if _sheet == null:
		return

	if _sheet.visible:
		close_flyouts()
		return

	close_flyouts()
	_unread = 0
	_refresh_bell()
	_rebuild_sheet()
	_sheet.visible = true
	notifications_opened.emit()

func close_flyouts() -> bool:
	var was_open:= false
	for panel in _all_flyouts():
		if panel != null and panel.visible:
			panel.visible = false
			was_open = true
	return was_open

func has_open_flyout() -> bool:
	for panel in _all_flyouts():
		if panel != null and panel.visible:
			return true
	return false

func register_flyout(panel: Control) -> void:
	if panel != null and not _extra_flyouts.has(panel):
		_extra_flyouts.append(panel)

func is_point_in_chrome(point: Vector2) -> bool:
	if get_global_rect().has_point(point):
		return true

	for panel in _all_flyouts():
		if panel != null and panel.visible and panel.get_global_rect().has_point(point):
			return true
	return false

func _all_flyouts() -> Array:
	var panels: Array = []
	if _sheet != null:
		panels.append(_sheet)
	if _control_center != null:
		panels.append(_control_center)
	for panel in _extra_flyouts:
		if is_instance_valid(panel) and panel != _sheet and panel != _control_center:
			panels.append(panel)
	return panels

func _refresh_bell() -> void:
	if _bell_badge != null:
		_bell_badge.visible = _unread > 0

func _rebuild_sheet() -> void:
	if _sheet_list == null:
		return

	UiKit.clear(_sheet_list)

	_sheet_empty.visible = _history.is_empty()
	for record in _history:
		_sheet_list.add_child(_make_notification_row(record))

func _make_notification_row(record: Dictionary) -> Control:
	return Builders.make_notification_row(self, record)
