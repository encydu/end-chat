class_name OsTopBar
extends Control

signal quick_action(action_id: String, value: Variant)
signal notification_activated(entry: Dictionary)

const StoryContext = preload("res://src/services/story_context.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")
const MusicMiniPlayerScript = preload("res://src/ui/music_mini_player.gd")
const MusicPlayerScript = preload("res://src/services/music_player.gd")
const PulseDotScript = preload("res://src/ui/pulse_dot.gd")

const HISTORY_LIMIT:= 24
const FLYOUT_WIDTH:= 360.0

var _bar: Panel
var _app_icon: TextureRect
var _app_title: Label
var _clock_label: Label
var _skip_button: Button
var _skip_shown:= ""
var _date_label: Label
var _status_slot: HBoxContainer
var _bell_button: Button
var _bell_badge: Panel
var _status_button: Button

var _notification_panel: PanelContainer
var _notification_list: VBoxContainer
var _notification_empty: Label
var _quick_panel: PanelContainer
var _music_volume_slider: HSlider

var _extra_flyouts: Array[Control] = []
var _history: Array = []
var _clock_shown:= ""
var _unread:= 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	OsTheme.anchor_to(self, Control.PRESET_TOP_WIDE, 0.0, 0.0, 0.0, DesktopAppearanceSettings.top_height())
	_build()
	_bind_music_volume()
	_update_clock(true)
	_refresh_skip()
	apply_appearance()
	resized.connect(apply_appearance)
	DesktopAppearanceSettings.events.changed.connect(apply_appearance)

func apply_appearance() -> void:
	offset_bottom = DesktopAppearanceSettings.top_height()
	var factor:= DesktopAppearanceSettings.scale_for("top_bar")
	_bar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_bar.position = Vector2.ZERO
	_bar.size = Vector2(size.x / factor, DesktopAppearanceSettings.top_height() / factor)
	_bar.scale = Vector2.ONE * factor
	close_flyouts()

func _build() -> void:
	_bar = Panel.new()
	_bar.name = "Bar"
	_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	OsTheme.full_rect(_bar)
	_bar.add_theme_stylebox_override("panel", OsTheme.flat(OsTheme.CHROME, 0))
	add_child(_bar)

	var rule:= ColorRect.new()

	rule.color = OsTheme.STROKE_STRONG
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	OsTheme.anchor_to(rule, Control.PRESET_BOTTOM_WIDE, 0.0, -1.0, 0.0, 0.0)
	_bar.add_child(rule)

	_build_left()
	_build_center()
	_build_right()
	_build_notification_panel()
	_build_quick_panel()

func _build_left() -> void:
	var left:= HBoxContainer.new()
	left.name = "Left"
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_theme_constant_override("separation", 8)
	OsTheme.anchor_to(left, Control.PRESET_LEFT_WIDE, 14.0, 0.0, 460.0, 0.0)
	left.alignment = BoxContainer.ALIGNMENT_BEGIN
	_bar.add_child(left)

	var brand:= OsTheme.label("EC", 13, OsTheme.ACCENT_TEXT)
	left.add_child(brand)
	var separator:= OsTheme.label("/", 14, OsTheme.TEXT_FAINT)
	left.add_child(separator)
	_app_icon = TextureRect.new()
	_app_icon.custom_minimum_size = Vector2(17.0, 17.0)
	_app_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_app_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_app_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_app_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(_app_icon)

	_app_title = OsTheme.clipped_label(OsTheme.tr_os("desktop", "Desktop"), OsTheme.FONT_SMALL, OsTheme.TEXT)
	_app_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(_app_title)

func _build_center() -> void:

	var capsule:= PanelContainer.new()
	capsule.name = "ClockCapsule"
	capsule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capsule.add_theme_stylebox_override("panel", OsTheme.flat(Color(1.0, 1.0, 1.0, 0.055), 11, 1, OsTheme.STROKE))
	OsTheme.anchor_to(capsule, Control.PRESET_CENTER, 0.0, - 11.0, 0.0, 11.0)
	capsule.grow_horizontal = Control.GROW_DIRECTION_BOTH
	capsule.grow_vertical = Control.GROW_DIRECTION_BOTH
	_bar.add_child(capsule)

	var capsule_margin:= MarginContainer.new()
	capsule_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]: capsule_margin.add_theme_constant_override("margin_" + side, 12)
	capsule.add_child(capsule_margin)

	var center:= HBoxContainer.new()
	center.name = "Center"
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_theme_constant_override("separation", 10)
	capsule_margin.add_child(center)

	_clock_label = OsTheme.label("09:41", OsTheme.FONT_BODY, OsTheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	center.add_child(_clock_label)

	var dot:= OsTheme.label("•", OsTheme.FONT_SMALL, OsTheme.TEXT_FAINT)
	center.add_child(dot)

	_date_label = OsTheme.label("", OsTheme.FONT_SMALL, OsTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	center.add_child(_date_label)

	_skip_button = Button.new()
	_skip_button.name = "SkipAhead"
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.visible = false
	_skip_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_skip_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_skip_button.add_theme_font_size_override("font_size", OsTheme.FONT_SMALL)
	_skip_button.add_theme_color_override("font_color", OsTheme.TEXT)
	_skip_button.add_theme_color_override("font_hover_color", OsTheme.TEXT)
	_skip_button.add_theme_color_override("font_pressed_color", OsTheme.TEXT)
	_skip_button.add_theme_stylebox_override("normal", OsTheme.flat(OsTheme.ACCENT_WASH, 8, 1, OsTheme.STROKE_STRONG, 5.0))
	_skip_button.add_theme_stylebox_override("hover", OsTheme.flat(OsTheme.ACCENT, 8, 1, OsTheme.STROKE_ACTIVE, 5.0))
	_skip_button.add_theme_stylebox_override("pressed", OsTheme.flat(OsTheme.ACCENT_PRESSED, 8, 1, OsTheme.STROKE_ACTIVE, 5.0))
	_skip_button.pressed.connect(_on_skip_pressed)

	var skip_dot:= PulseDotScript.create(3.5)
	OsTheme.anchor_to(skip_dot, Control.PRESET_TOP_RIGHT, -6.0, -4.0, 8.0, 10.0)
	_skip_button.add_child(skip_dot)
	center.add_child(_skip_button)

func _build_right() -> void:
	var right:= HBoxContainer.new()
	right.name = "Right"
	right.mouse_filter = Control.MOUSE_FILTER_PASS
	right.add_theme_constant_override("separation", 4)
	OsTheme.anchor_to(right, Control.PRESET_RIGHT_WIDE, -560.0, 0.0, -8.0, 0.0)
	right.alignment = BoxContainer.ALIGNMENT_END
	_bar.add_child(right)

	_status_slot = HBoxContainer.new()
	_status_slot.name = "StatusSlot"
	_status_slot.mouse_filter = Control.MOUSE_FILTER_PASS
	_status_slot.add_theme_constant_override("separation", 6)
	_status_slot.alignment = BoxContainer.ALIGNMENT_END
	right.add_child(_status_slot)

	_bell_button = Button.new()
	_bell_button.name = "Bell"
	_bell_button.custom_minimum_size = Vector2(32.0, 26.0)
	_bell_button.tooltip_text = OsTheme.tr_os("notifications", "Notifications")
	_bell_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	OsTheme.style_ghost_button(_bell_button, OsTheme.RADIUS_CTRL)
	_bell_button.pressed.connect(toggle_notification_center)
	var bell_icon:= OsIcon.create("bell", 16.0, OsTheme.TEXT)
	OsTheme.anchor_to(bell_icon, Control.PRESET_CENTER, -8.0, -8.0, 8.0, 8.0)
	_bell_button.add_child(bell_icon)

	_bell_badge = Panel.new()
	_bell_badge.visible = false
	_bell_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bell_badge.add_theme_stylebox_override("panel", OsTheme.flat(OsTheme.ACCENT_TEXT, 4))
	OsTheme.anchor_to(_bell_badge, Control.PRESET_TOP_RIGHT, -13.0, 5.0, -5.0, 13.0)
	_bell_button.add_child(_bell_badge)
	right.add_child(_bell_button)

	_status_button = Button.new()
	_status_button.name = "Status"
	_status_button.custom_minimum_size = Vector2(74.0, 26.0)
	_status_button.tooltip_text = OsTheme.tr_os("quick_settings", "Quick settings")
	_status_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	OsTheme.style_ghost_button(_status_button, OsTheme.RADIUS_CTRL)
	_status_button.pressed.connect(toggle_quick_settings)
	right.add_child(_status_button)

	var status_row:= HBoxContainer.new()
	status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_row.alignment = BoxContainer.ALIGNMENT_CENTER
	status_row.add_theme_constant_override("separation", 8)
	OsTheme.full_rect(status_row)
	_status_button.add_child(status_row)
	for kind in ["wifi", "volume", "battery"]:
		status_row.add_child(OsIcon.create(kind, 15.0, OsTheme.TEXT))

func _make_flyout(flyout_name: String) -> PanelContainer:
	var panel:= PanelContainer.new()
	panel.name = flyout_name
	panel.visible = false
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.custom_minimum_size = Vector2(FLYOUT_WIDTH, 0.0)
	panel.add_theme_stylebox_override("panel", OsTheme.elevated(OsTheme.FLYOUT, OsTheme.RADIUS_FLYOUT, 28))
	add_child(panel)
	return panel

func _build_notification_panel() -> void:
	_notification_panel = _make_flyout("NotificationCenter")

	var margin:= UiKit.pad(_notification_panel, 16, 14, 16, 14)

	var column:= UiKit.column(margin, 10, false)

	var header:= UiKit.row(column, 8)

	var title:= OsTheme.label(OsTheme.tr_os("notifications", "Notifications"), OsTheme.FONT_TITLE, OsTheme.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var clear_button:= Button.new()
	clear_button.text = OsTheme.tr_os("clear_all", "Clear all")
	clear_button.add_theme_font_size_override("font_size", OsTheme.FONT_SMALL)
	OsTheme.style_ghost_button(clear_button, OsTheme.RADIUS_CTRL, OsTheme.TEXT_DIM)
	clear_button.pressed.connect(clear_notifications)
	header.add_child(clear_button)

	column.add_child(OsTheme.separator())

	var scroll:= ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0.0, 250.0)
	DragScroll.attach(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	OsTheme.style_scroll(scroll)
	column.add_child(scroll)

	_notification_list = VBoxContainer.new()
	_notification_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_notification_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_notification_list)

	_notification_empty = OsTheme.label(OsTheme.tr_os("no_notifications", "No notifications"), OsTheme.FONT_SMALL, OsTheme.TEXT_FAINT, HORIZONTAL_ALIGNMENT_CENTER)
	_notification_empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_notification_list.add_child(_notification_empty)

func _build_quick_panel() -> void:
	_quick_panel = _make_flyout("QuickSettings")

	var margin:= UiKit.pad(_quick_panel, 16, 14, 16, 16)

	var column:= UiKit.column(margin, 12, false)

	column.add_child(OsTheme.label(OsTheme.tr_os("quick_settings", "Quick settings"), OsTheme.FONT_TITLE, OsTheme.TEXT))

	column.add_child(_make_quick_slider("sfx_volume", OsTheme.tr_os("volume", "Volume"), UiPreferences.get_sfx_volume(), UiPreferences.MIN_SFX_VOLUME, UiPreferences.MAX_SFX_VOLUME, 0.05))
	column.add_child(_make_quick_slider("music_volume", OsTheme.tr_os("music_volume", "Music volume"), UiPreferences.get_music_volume(), 0.0, 1.0, 0.05))

	column.add_child(OsTheme.separator())
	var music:= MusicMiniPlayerScript.create({
		"ink": OsTheme.TEXT,
		"dim": OsTheme.TEXT_DIM,
		"faint": OsTheme.TEXT_FAINT,
		"accent": OsTheme.ACCENT_TEXT,
		"title_size": OsTheme.FONT_SMALL,
		"label_size": OsTheme.FONT_TINY,
		"touch": 30.0,
	})
	column.add_child(music)

	var open_music:= _make_quick_action_button("music", OsTheme.tr_os("open_music", "Open Slutify"), "open_slutify")
	column.add_child(open_music)

	column.add_child(OsTheme.separator())

	var actions:= UiKit.row(column, 8)

	var settings_button:= _make_quick_action_button("settings", OsTheme.tr_os("settings", "Settings"), "open_settings")
	settings_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(settings_button)

	var save_button:= _make_quick_action_button("save", OsTheme.tr_os("save_game", "Save"), "save_game")
	save_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(save_button)

func _make_quick_slider(action_id: String, text: String, value: float, minimum: float, maximum: float, step: float) -> Control:
	var column:= VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	column.add_child(OsTheme.label(text, OsTheme.FONT_SMALL, OsTheme.TEXT_DIM))

	var slider:= HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.value = value
	slider.custom_minimum_size = Vector2(0.0, 20.0)
	slider.focus_mode = Control.FOCUS_ALL
	slider.add_theme_stylebox_override("slider", OsTheme.flat(Color(1.0, 1.0, 1.0, 0.14), 2, 0, OsTheme.STROKE, 2.0))
	slider.add_theme_stylebox_override("grabber_area", OsTheme.flat(OsTheme.ACCENT, 2, 0, OsTheme.STROKE, 2.0))
	slider.add_theme_stylebox_override("grabber_area_highlight", OsTheme.flat(OsTheme.ACCENT_HOVER, 2, 0, OsTheme.STROKE, 2.0))
	slider.add_theme_stylebox_override("focus", OsTheme.flat(Color(0, 0, 0, 0), 2, 0, OsTheme.ACCENT, 1.0))
	slider.value_changed.connect( func(new_value: float) -> void: quick_action.emit(action_id, new_value))
	if action_id == "music_volume":
		_music_volume_slider = slider
	column.add_child(slider)
	return column

func _bind_music_volume() -> void:
	var player:= MusicPlayerScript.instance()
	if player != null and not player.changed.is_connected(_sync_music_volume):
		player.changed.connect(_sync_music_volume)
	_sync_music_volume()

func _sync_music_volume() -> void:
	if _music_volume_slider == null:
		return
	var player:= MusicPlayerScript.instance()
	if player == null:
		return
	if not _music_volume_slider.has_focus() and not is_equal_approx(_music_volume_slider.value, player.volume()):
		_music_volume_slider.set_value_no_signal(player.volume())

func _make_quick_action_button(icon_kind: String, text: String, action_id: String) -> Button:
	var button:= Button.new()
	button.custom_minimum_size = Vector2(0.0, 36.0)
	button.tooltip_text = text
	OsTheme.style_ghost_button(button, OsTheme.RADIUS_CTRL, OsTheme.TEXT, OsTheme.CARD_HOVER, OsTheme.PRESSED, OsTheme.CARD)
	button.pressed.connect( func() -> void: quick_action.emit(action_id, true))

	var row:= HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	OsTheme.full_rect(row)
	row.offset_left = 10.0
	row.offset_right = -10.0
	button.add_child(row)

	var icon:= OsIcon.create(icon_kind, 15.0, OsTheme.TEXT_DIM)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)

	var label:= OsTheme.clipped_label(text, OsTheme.FONT_SMALL, OsTheme.TEXT)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	return button

func add_status_widget(widget: Control) -> void:
	if widget == null:
		return

	if widget.get_parent() != null:
		widget.reparent(_status_slot, false)
	else:
		_status_slot.add_child(widget)

func get_status_slot() -> Control:
	return _status_slot

func set_focused_app(app_id: String, title: String) -> void:
	if app_id.is_empty():
		_app_title.text = OsTheme.tr_os("desktop", "Desktop")
		_app_icon.texture = null
		return

	_app_title.text = title
	_app_icon.texture = OsAppCatalog.icon(app_id)
	_app_icon.theme_changed.emit()

func push_notification(entry: Dictionary) -> void:
	var record:= {
		"title": str(entry.get("title", OsTheme.tr_os("notification", "Notification"))),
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
	if _notification_panel.visible:
		_rebuild_notification_list()

func clear_notifications() -> void:
	_history.clear()
	_unread = 0
	_refresh_bell()
	_rebuild_notification_list()

func _refresh_bell() -> void:
	_bell_badge.visible = _unread > 0

func toggle_notification_center() -> void:
	if _notification_panel.visible:
		close_flyouts()
		return

	close_flyouts()
	_unread = 0
	_refresh_bell()
	_rebuild_notification_list()
	_open_flyout(_notification_panel, 8.0)

func toggle_quick_settings() -> void:
	if _quick_panel.visible:
		close_flyouts()
		return

	close_flyouts()
	_open_flyout(_quick_panel, 8.0)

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
	var panels: Array = [_notification_panel, _quick_panel]
	for panel in _extra_flyouts:
		if is_instance_valid(panel):
			panels.append(panel)
	return panels

func _open_flyout(panel: PanelContainer, margin: float) -> void:
	if panel == _quick_panel:
		_bind_music_volume()
	panel.visible = true
	panel.reset_size()
	panel.position = Vector2(size.x - panel.size.x - margin, DesktopAppearanceSettings.top_height() + 6.0)
	panel.modulate.a = 0.0
	var start_y:= panel.position.y - 8.0
	var target_y:= panel.position.y
	panel.position.y = start_y
	var tween:= OsTheme.tween(panel)
	tween.tween_property(panel, "modulate:a", 1.0, OsTheme.EASE_TIME_FAST)
	tween.tween_property(panel, "position:y", target_y, OsTheme.EASE_TIME)

func _rebuild_notification_list() -> void:
	UiKit.clear(_notification_list)

	if _history.is_empty():
		var empty:= OsTheme.label(OsTheme.tr_os("no_notifications", "No notifications"), OsTheme.FONT_SMALL, OsTheme.TEXT_FAINT, HORIZONTAL_ALIGNMENT_CENTER)
		empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty.custom_minimum_size = Vector2(0.0, 60.0)
		_notification_list.add_child(empty)
		return

	for entry in _history:
		_notification_list.add_child(_make_notification_card(entry))

func _make_notification_card(entry: Dictionary) -> Control:
	var button:= Button.new()
	button.custom_minimum_size = Vector2(0.0, 62.0)
	OsTheme.style_ghost_button(button, OsTheme.RADIUS_CARD, OsTheme.TEXT, OsTheme.CARD_HOVER, OsTheme.PRESSED, OsTheme.CARD)
	button.pressed.connect( func() -> void:
		close_flyouts()
		notification_activated.emit(entry.get("payload", {}))
	)

	var row:= HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	OsTheme.full_rect(row)
	row.offset_left = 10.0
	row.offset_right = -10.0
	row.offset_top = 8.0
	row.offset_bottom = -8.0
	button.add_child(row)

	var icon:= TextureRect.new()
	icon.texture = OsAppCatalog.icon(str(entry.get("app_id", "messages")))
	icon.custom_minimum_size = Vector2(28.0, 28.0)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)

	var text_column:= UiKit.column(row, 2, true, true)
	text_column.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var title_row:= HBoxContainer.new()
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_theme_constant_override("separation", 6)
	text_column.add_child(title_row)

	var title:= OsTheme.clipped_label(str(entry.get("title", "")), OsTheme.FONT_SMALL, OsTheme.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	title_row.add_child(OsTheme.label(str(entry.get("time", "")), OsTheme.FONT_TINY, OsTheme.TEXT_FAINT))

	var body:= OsTheme.clipped_label(str(entry.get("body", "")), OsTheme.FONT_TINY, OsTheme.TEXT_DIM)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_column.add_child(body)
	return button

func _process(_delta: float) -> void:
	_update_clock(false)
	_refresh_skip()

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
		_skip_button.tooltip_text = OsTheme.tr_os("skip_ahead", "Skip ahead to %s") % target
		return

	_skip_button.disabled = true
	_skip_button.text = "⏳ %s" % str(hint.get("time", ""))
	_skip_button.tooltip_text = OsTheme.tr_os("skip_blocked", "Read first: %s") % str(hint.get("who", ""))

func _on_skip_pressed() -> void:
	if not StoryContext.skip_ahead():
		return
	_update_clock(true)
	_refresh_skip()

func _refresh_date() -> void:
	var date:= StoryContext.get_story_date()
	if date.is_empty():
		date = Time.get_datetime_dict_from_system()
	_date_label.text = "%02d/%02d/%04d" % [int(date.day), int(date.month), int(date.year)]
