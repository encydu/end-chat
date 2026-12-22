class_name OsDock
extends Control








signal start_pressed
signal task_view_pressed
signal show_desktop_pressed
signal app_activated(app_id: String)
signal app_close_requested(app_id: String)

const CountBadgeScript = preload("res://src/ui/count_badge.gd")
const StoryContext = preload("res://src/services/story_context.gd")
const ContextMenuScript = preload("res://src/shell/desktop/os_context_menu.gd")
const UiPreferencesScript = preload("res://src/services/ui_preferences.gd")

const ICON_BUTTON: = Vector2(44.0, 46.0)
const ICON_SIZE: = 30.0
const INDICATOR_WIDTH_FOCUSED: = 17.0
const INDICATOR_WIDTH_OPEN: = 7.0
const BADGE_SIZE: = 15.0

var _bar: PanelContainer
var _row: HBoxContainer
var _apps_row: HBoxContainer
var _tooltip: PanelContainer
var _tooltip_label: Label
var _buttons: Dictionary = {}
var _current_ids: Array[String] = []
var _focused_id: = ""
var _open_ids: Array[String] = []
var _hovered_id: = ""
var _menu: OsContextMenu




const DRAG_THRESHOLD: = 8.0
var _drag_id: = ""
var _dragging: = false
var _press_at: = Vector2.ZERO
var _ghost: TextureRect
var _dropped_id: = ""

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	OsTheme.anchor_to(self, Control.PRESET_BOTTOM_WIDE, 0.0, - (DesktopAppearanceSettings.dock_reserve()), 0.0, 0.0)
	_build()
	resized.connect(_fit_bar)
	_bar.resized.connect(_fit_bar)
	_bar.minimum_size_changed.connect(_fit_bar.call_deferred)
	DesktopAppearanceSettings.events.changed.connect(apply_appearance)

func apply_appearance() -> void :
	offset_top = - DesktopAppearanceSettings.dock_reserve()
	_fit_bar()

func _fit_bar() -> void :
	if _bar == null or size.x <= 1.0: return
	_bar.size = _bar.get_combined_minimum_size()
	var factor: = minf(DesktopAppearanceSettings.scale_for("dock"), maxf(size.x - 32.0, 1.0) / maxf(_bar.size.x, 1.0))
	_bar.pivot_offset = _bar.size * 0.5
	_bar.scale = Vector2.ONE * factor
	_bar.position = (size - _bar.size) * 0.5

func _build() -> void :
	_tooltip = PanelContainer.new()
	_tooltip.name = "DockTooltip"
	_tooltip.visible = false
	_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip.add_theme_stylebox_override("panel", OsTheme.elevated(OsTheme.FLYOUT, OsTheme.RADIUS_CTRL, 16))
	add_child(_tooltip)

	var tooltip_margin: = UiKit.pad(_tooltip, 10, 5, 10, 5)

	_tooltip_label = OsTheme.label("", OsTheme.FONT_SMALL, OsTheme.TEXT)
	tooltip_margin.add_child(_tooltip_label)



	var center: = Control.new()
	center.name = "DockCenter"
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	OsTheme.full_rect(center)
	add_child(center)

	_bar = PanelContainer.new()
	_bar.name = "DockBar"
	_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_bar.custom_minimum_size = Vector2(0.0, OsTheme.DOCK_HEIGHT)
	_bar.gui_input.connect(_on_bar_gui_input)
	_bar.add_theme_stylebox_override("panel", _make_bar_style())
	center.add_child(_bar)

	var margin: = UiKit.pad(_bar, 10, 8, 10, 8)

	_row = HBoxContainer.new()
	_row.name = "DockRow"
	_row.add_theme_constant_override("separation", 4)
	margin.add_child(_row)

	var start_button: = _make_shell_button("start", OsTheme.tr_os("start", "Start"))
	start_button.pressed.connect( func() -> void : start_pressed.emit())
	_row.add_child(start_button)

	var task_button: = _make_shell_button("task_view", OsTheme.tr_os("task_view", "Task view"))
	task_button.pressed.connect( func() -> void : task_view_pressed.emit())
	_row.add_child(task_button)

	var desktop_button: = _make_shell_button("desktop", OsTheme.tr_os("show_desktop", "Show desktop"))
	desktop_button.pressed.connect( func() -> void : show_desktop_pressed.emit())
	_row.add_child(desktop_button)

	_row.add_child(_make_divider())

	_apps_row = HBoxContainer.new()
	_apps_row.name = "Apps"
	_apps_row.add_theme_constant_override("separation", 4)
	_row.add_child(_apps_row)




func _make_bar_style() -> StyleBoxFlat:
	var style: = OsTheme.flat(OsTheme.CHROME, OsTheme.RADIUS_DOCK, 1, OsTheme.STROKE_STRONG)
	style.border_width_top = 2
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.34)
	style.shadow_size = 22
	style.shadow_offset = Vector2(0.0, 8.0)
	return style

func _make_divider() -> Control:
	var wrapper: = MarginContainer.new()
	wrapper.add_theme_constant_override("margin_left", 4)
	wrapper.add_theme_constant_override("margin_right", 4)
	wrapper.add_theme_constant_override("margin_top", 9)
	wrapper.add_theme_constant_override("margin_bottom", 9)
	wrapper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrapper.add_child(OsTheme.separator(true, OsTheme.STROKE_STRONG))
	return wrapper

func _make_shell_button(icon_kind: String, tooltip: String) -> Button:
	var button: = Button.new()
	button.custom_minimum_size = ICON_BUTTON
	button.tooltip_text = tooltip
	OsTheme.style_ghost_button(button, OsTheme.RADIUS_CARD)
	var icon: = OsIcon.create(icon_kind, 20.0, OsTheme.TEXT)
	icon.set_anchors_preset(Control.PRESET_CENTER)
	icon.offset_left = -10.0
	icon.offset_top = -10.0
	icon.offset_right = 10.0
	icon.offset_bottom = 10.0
	button.add_child(icon)
	return button


func refresh(open_ids: Array, focused_id: String) -> void :
	_focused_id = focused_id
	_open_ids.clear()
	for id in open_ids:
		_open_ids.append(str(id))

	var desired: Array[String] = []
	for app_id in OsAppCatalog.desktop_window_ids():
		if UiPreferencesScript.is_dock_pinned(app_id):
			desired.append(app_id)


	var ordered: Array[String] = []
	for app_id in UiPreferencesScript.get_dock_order():
		if desired.has(str(app_id)):
			ordered.append(str(app_id))
	for app_id in desired:
		if not ordered.has(app_id):
			ordered.append(app_id)
	desired = ordered


	for app_id in _open_ids:
		if not desired.has(app_id):
			desired.append(app_id)

	if desired != _current_ids:
		_current_ids = desired
		_rebuild_app_buttons()
	_refresh_states()

func _rebuild_app_buttons() -> void :
	UiKit.clear(_apps_row)
	_buttons.clear()

	for app_id in _current_ids:
		var button: = _make_app_button(app_id)
		_apps_row.add_child(button)
		_buttons[app_id] = button

func _make_app_button(app_id: String) -> Control:
	var holder: = Control.new()
	holder.name = "Dock_" + app_id
	holder.custom_minimum_size = ICON_BUTTON
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var button: = Button.new()
	button.name = "Button"
	OsTheme.full_rect(button)
	OsTheme.style_ghost_button(button, OsTheme.RADIUS_CARD)
	button.tooltip_text = ""
	button.mouse_entered.connect(_on_app_hover.bind(app_id, holder))
	button.mouse_exited.connect(_on_app_hover_exit.bind(app_id))
	button.gui_input.connect(_on_app_gui_input.bind(app_id))
	button.pressed.connect(_on_app_pressed.bind(app_id))
	holder.add_child(button)

	var icon: = TextureRect.new()
	icon.name = "Icon"
	icon.texture = OsAppCatalog.icon(app_id)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_anchors_preset(Control.PRESET_CENTER)
	icon.offset_left = - ICON_SIZE * 0.5
	icon.offset_top = - ICON_SIZE * 0.5 - 1.0
	icon.offset_right = ICON_SIZE * 0.5
	icon.offset_bottom = ICON_SIZE * 0.5 - 1.0
	icon.pivot_offset = Vector2(ICON_SIZE, ICON_SIZE) * 0.5
	holder.add_child(icon)

	var indicator: = Panel.new()
	indicator.name = "Indicator"
	indicator.visible = false
	indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	indicator.add_theme_stylebox_override("panel", OsTheme.flat(OsTheme.ACCENT_TEXT, 2))
	OsTheme.anchor_to(indicator, Control.PRESET_CENTER_BOTTOM, - INDICATOR_WIDTH_OPEN * 0.5, -4.0, INDICATOR_WIDTH_OPEN * 0.5, -1.0)
	holder.add_child(indicator)




	var badge: CountBadge = CountBadgeScript.new()
	badge.name = "Badge"
	badge.configure(BADGE_SIZE, 9, OsTheme.CHROME_SOLID, Vector2(-1.0, 1.0))
	holder.add_child(badge)

	return holder

func _refresh_states() -> void :
	for app_id in _buttons:
		var holder: Control = _buttons[app_id]
		if not is_instance_valid(holder):
			continue

		var indicator: = holder.get_node_or_null("Indicator") as Panel
		var is_open: bool = _open_ids.has(app_id)
		var is_focused: bool = app_id == _focused_id
		var button: = holder.get_node_or_null("Button") as Button
		if button != null:
			button.add_theme_stylebox_override("normal", OsTheme.flat(OsTheme.ACCENT_WASH if is_focused else Color.TRANSPARENT, 10))
		if indicator != null:
			indicator.visible = is_open
			var width: = INDICATOR_WIDTH_FOCUSED if is_focused else INDICATOR_WIDTH_OPEN
			indicator.offset_left = - width * 0.5
			indicator.offset_right = width * 0.5
			indicator.modulate = Color.WHITE if is_focused else Color(1.0, 1.0, 1.0, 0.55)

		var badge: = holder.get_node_or_null("Badge") as CountBadge
		if badge != null:
			badge.set_count(StoryContext.badge_count(str(app_id)))
			badge.set_pulse(StoryContext.badge_pulses(str(app_id)))

		var icon: = holder.get_node_or_null("Icon") as TextureRect
		if icon != null:
			var texture: = OsAppCatalog.icon(app_id)
			if icon.texture != texture:
				icon.texture = texture
				icon.theme_changed.emit()

func _on_app_hover(app_id: String, holder: Control) -> void :
	_hovered_id = app_id
	var icon: = holder.get_node_or_null("Icon") as TextureRect
	if icon != null:
		var tween: = OsTheme.tween(icon)
		tween.tween_property(icon, "scale", Vector2(1.12, 1.12), OsTheme.EASE_TIME_FAST)

	_tooltip_label.text = OsAppCatalog.desktop_title(app_id)
	_tooltip.reset_size()
	_tooltip.visible = true
	_tooltip.modulate.a = 0.0
	var anchor: = holder.get_global_rect()
	var tooltip_size: = _tooltip.size
	_tooltip.global_position = Vector2(
		clampf(anchor.position.x + anchor.size.x * 0.5 - tooltip_size.x * 0.5, 8.0, maxf(size.x - tooltip_size.x - 8.0, 8.0)), 
		anchor.position.y - tooltip_size.y - 8.0
	)
	var fade: = OsTheme.tween(_tooltip)
	fade.tween_property(_tooltip, "modulate:a", 1.0, OsTheme.EASE_TIME_FAST)

func _on_app_hover_exit(app_id: String) -> void :
	var holder: Control = _buttons.get(app_id, null)
	if holder != null and is_instance_valid(holder):
		var icon: = holder.get_node_or_null("Icon") as TextureRect
		if icon != null:
			var tween: = OsTheme.tween(icon)
			tween.tween_property(icon, "scale", Vector2.ONE, OsTheme.EASE_TIME_FAST)

	if _hovered_id == app_id:
		_hovered_id = ""
		_tooltip.visible = false



func _on_app_pressed(app_id: String) -> void :
	if _dropped_id == app_id:
		_dropped_id = ""
		return
	app_activated.emit(app_id)

func _on_app_gui_input(event: InputEvent, app_id: String) -> void :
	if event is InputEventMouseButton:
		var button_event: = event as InputEventMouseButton
		if button_event.pressed and button_event.button_index == MOUSE_BUTTON_RIGHT:
			accept_event()
			_cancel_drag()
			_open_app_menu(app_id, button_event.global_position)
			return
		if button_event.button_index == MOUSE_BUTTON_LEFT:
			if button_event.pressed:
				_dropped_id = ""
				_drag_id = app_id
				_dragging = false
				_press_at = button_event.global_position
			elif _drag_id == app_id:
				if _dragging:
					_drop(app_id)
				_drag_id = ""
				_dragging = false
		return
	if event is InputEventMouseMotion and _drag_id == app_id:
		var motion: = event as InputEventMouseMotion
		if not _dragging:
			if motion.global_position.distance_to(_press_at) < DRAG_THRESHOLD:
				return
			_begin_drag(app_id)
		_follow_drag(app_id, motion.global_position)





func _begin_drag(app_id: String) -> void :
	var holder: Control = _buttons.get(app_id, null)
	if holder == null:
		return
	_dragging = true
	_hovered_id = ""
	_tooltip.visible = false
	var icon: TextureRect = holder.get_node_or_null("Icon")
	if icon != null:
		icon.modulate.a = 0.25
	_ghost = TextureRect.new()
	_ghost.name = "DragGhost"
	_ghost.texture = OsAppCatalog.icon(app_id)
	_ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ghost.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost.size = Vector2.ONE * ICON_SIZE
	_ghost.pivot_offset = _ghost.size * 0.5
	_ghost.z_index = 20
	add_child(_ghost)
	_ghost.global_position = holder.get_global_rect().get_center() - _ghost.size * 0.5
	_ghost.scale = Vector2.ONE
	var tween: = _ghost.create_tween().set_parallel(true)
	tween.tween_property(_ghost, "scale", Vector2(1.35, 1.35), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_ghost, "modulate", Color(1, 1, 1, 0.92), 0.12)

func _follow_drag(app_id: String, at: Vector2) -> void :
	if _ghost == null or not is_instance_valid(_ghost):
		return
	_ghost.global_position = at - _ghost.size * 0.5
	var holder: Control = _buttons.get(app_id, null)
	if holder == null:
		return


	var wanted: = 0
	for child in _apps_row.get_children():
		if child == holder:
			continue
		if at.x > (child as Control).get_global_rect().get_center().x:
			wanted += 1
	if wanted != holder.get_index():
		_reorder(holder, wanted)





func _reorder(holder: Control, index: int) -> void :
	var before: Dictionary = {}
	for child in _apps_row.get_children():
		before[child] = (child as Control).global_position
	_apps_row.move_child(holder, index)
	var ids: Array[String] = []
	for child in _apps_row.get_children():
		ids.append(str((child as Node).name).trim_prefix("Dock_"))
	_current_ids = ids
	await get_tree().process_frame
	for child in _apps_row.get_children():
		if child == holder or not before.has(child) or not is_instance_valid(child):
			continue
		var control: = child as Control
		var landing: = control.global_position
		var origin: Vector2 = before[child]
		if origin.is_equal_approx(landing):
			continue
		if control.has_meta("slide"):
			var old: Tween = control.get_meta("slide")
			if old != null and old.is_valid():
				old.kill()
		control.global_position = origin
		var tween: = control.create_tween()
		control.set_meta("slide", tween)
		tween.tween_property(control, "global_position", landing, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)



func _drop(app_id: String) -> void :
	var holder: Control = _buttons.get(app_id, null)
	_dropped_id = app_id
	if _ghost != null and is_instance_valid(_ghost):
		var ghost: = _ghost
		_ghost = null
		var landing: = ghost.global_position
		if holder != null:
			landing = holder.get_global_rect().get_center() - ghost.size * 0.5
		var tween: = ghost.create_tween().set_parallel(true)
		tween.tween_property(ghost, "global_position", landing, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(ghost, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.chain().tween_callback( func() -> void :
			if is_instance_valid(ghost):
				ghost.queue_free()
			_relight(holder))
	else:
		_relight(holder)
	var ids: Array = []
	for child in _apps_row.get_children():
		var id: = str((child as Node).name).trim_prefix("Dock_")
		if UiPreferencesScript.is_dock_pinned(id):
			ids.append(id)
	UiPreferencesScript.set_dock_order(ids)

func _relight(holder: Control) -> void :
	if holder == null or not is_instance_valid(holder):
		return
	var icon: TextureRect = holder.get_node_or_null("Icon")
	if icon != null:
		icon.modulate.a = 1.0

func _cancel_drag() -> void :
	if _dragging:
		_drop(_drag_id)
	_drag_id = ""
	_dragging = false

func is_dragging() -> bool:
	return _dragging

func dock_order() -> Array[String]:
	return _current_ids.duplicate()


func _on_bar_gui_input(event: InputEvent) -> void :
	if event is InputEventMouseButton:
		var button_event: = event as InputEventMouseButton
		if button_event.pressed and button_event.button_index == MOUSE_BUTTON_RIGHT:
			accept_event()
			_open_bar_menu(button_event.global_position)




func _menu_host() -> Control:
	var host: = get_parent() as Control
	return host if host != null else self

func close_menu() -> void :
	if _menu != null and is_instance_valid(_menu):
		_menu.close()
	_menu = null

func _open_menu(at: Vector2) -> OsContextMenu:
	close_menu()
	_hovered_id = ""
	_tooltip.visible = false
	_menu = ContextMenuScript.open(_menu_host(), at)
	return _menu


func _open_app_menu(app_id: String, at: Vector2) -> void :
	var menu: = _open_menu(at)
	var is_open: = _open_ids.has(app_id)
	var pinned: = UiPreferencesScript.is_dock_pinned(app_id)
	menu.add_item(OsAppCatalog.desktop_title(app_id), func() -> void : app_activated.emit(app_id), OsAppCatalog.icon(app_id))
	menu.add_separator()
	if app_id == "image_viewer": pass
	elif pinned:
		menu.add_item(OsTheme.tr_os("unpin", "Unpin from taskbar"), func() -> void : set_pinned(app_id, false))
	else:
		menu.add_item(OsTheme.tr_os("pin", "Pin to taskbar"), func() -> void : set_pinned(app_id, true))
	menu.add_item(OsTheme.tr_os("close_window", "Close window"), func() -> void : app_close_requested.emit(app_id), null, is_open)


func _open_bar_menu(at: Vector2) -> void :
	var menu: = _open_menu(at)
	var hidden: Array[String] = []
	for app_id in OsAppCatalog.desktop_window_ids():
		if not UiPreferencesScript.is_dock_pinned(app_id):
			hidden.append(app_id)
	menu.add_heading(OsTheme.tr_os("pin_heading", "Pin to taskbar"))
	if hidden.is_empty():
		menu.add_item(OsTheme.tr_os("pin_none", "Every app is already on the taskbar"), Callable(), null, false)
		return
	for app_id in hidden:
		menu.add_item(OsAppCatalog.desktop_title(app_id), set_pinned.bind(app_id, true), OsAppCatalog.icon(app_id))

func set_pinned(app_id: String, pinned: bool) -> void :
	UiPreferencesScript.set_dock_pinned(app_id, pinned)
	refresh(_open_ids, _focused_id)

func is_pinned(app_id: String) -> bool:
	return UiPreferencesScript.is_dock_pinned(app_id)


func adopt_menu(menu: OsContextMenu) -> void :
	close_menu()
	_menu = menu


func get_icon_center(app_id: String) -> Vector2:
	var holder: Control = _buttons.get(app_id, null)
	if holder != null and is_instance_valid(holder):
		var rect: = holder.get_global_rect()
		return rect.position + rect.size * 0.5

	return Vector2(size.x * 0.5, global_position.y + OsTheme.DOCK_HEIGHT * 0.5)
