class_name OsWindowManager
extends Control








signal windows_changed
signal focus_changed(app_id: String)
signal window_opened(app_id: String)
signal window_closed(app_id: String)

const CASCADE_STEP: = Vector2(32.0, 30.0)
const CASCADE_WRAP: = 6
const EDGE_THRESHOLD: = 10.0
const CORNER_BAND: = 0.28

const SNAP_LAYOUTS: = [
	[Rect2(0.0, 0.0, 0.5, 1.0), Rect2(0.5, 0.0, 0.5, 1.0)], 
	[Rect2(0.0, 0.0, 1.0 / 3.0, 1.0), Rect2(1.0 / 3.0, 0.0, 1.0 / 3.0, 1.0), Rect2(2.0 / 3.0, 0.0, 1.0 / 3.0, 1.0)], 
	[Rect2(0.0, 0.0, 0.5, 1.0), Rect2(0.5, 0.0, 0.5, 0.5), Rect2(0.5, 0.5, 0.5, 0.5)], 
	[Rect2(0.0, 0.0, 0.5, 0.5), Rect2(0.5, 0.0, 0.5, 0.5), Rect2(0.0, 0.5, 0.5, 0.5), Rect2(0.5, 0.5, 0.5, 0.5)], 
]

var work_area: = Rect2(0.0, 0.0, 1920.0, 1040.0)
var park_root: Control

var dock_anchor: Callable = Callable()


var close_guard: Callable = Callable()

var _window_layer: Control
var _snap_preview: Panel
var _snap_flyout: PanelContainer
var _snap_flyout_window: OsWindow
var _windows: Dictionary = {}
var _z_order: Array[String] = []
var _focused_id: = ""
var _cascade_index: = 0
var _active_drag_zone: = ""

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	OsTheme.full_rect(self)
	_build()

func _build() -> void :
	_snap_preview = Panel.new()
	_snap_preview.name = "SnapPreview"
	_snap_preview.visible = false
	_snap_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_snap_preview.add_theme_stylebox_override("panel", OsTheme.flat(OsTheme.ACCENT_WASH, OsTheme.RADIUS_WINDOW, 2, OsTheme.ACCENT))
	add_child(_snap_preview)

	_window_layer = Control.new()
	_window_layer.name = "WindowLayer"
	_window_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	OsTheme.full_rect(_window_layer)
	add_child(_window_layer)

	_build_snap_flyout()

func _build_snap_flyout() -> void :
	_snap_flyout = PanelContainer.new()
	_snap_flyout.name = "SnapLayouts"
	_snap_flyout.visible = false
	_snap_flyout.mouse_filter = Control.MOUSE_FILTER_STOP
	_snap_flyout.add_theme_stylebox_override("panel", OsTheme.elevated(OsTheme.FLYOUT, OsTheme.RADIUS_FLYOUT, 26))
	_snap_flyout.mouse_exited.connect(_on_snap_flyout_exited)
	add_child(_snap_flyout)

	var margin: = UiKit.pad(_snap_flyout, 10, 10, 10, 10)

	var grid: = GridContainer.new()
	grid.name = "Grid"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	margin.add_child(grid)

	for layout_index in range(SNAP_LAYOUTS.size()):
		grid.add_child(_make_snap_layout_tile(layout_index))

func _make_snap_layout_tile(layout_index: int) -> Control:
	var cells: Array = SNAP_LAYOUTS[layout_index]
	var tile: = Control.new()
	tile.custom_minimum_size = Vector2(112.0, 72.0)
	tile.mouse_filter = Control.MOUSE_FILTER_PASS
	for cell in cells:
		var zone: Rect2 = cell
		var button: = Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.anchor_left = zone.position.x
		button.anchor_top = zone.position.y
		button.anchor_right = zone.position.x + zone.size.x
		button.anchor_bottom = zone.position.y + zone.size.y
		button.offset_left = 2.0
		button.offset_top = 2.0
		button.offset_right = -2.0
		button.offset_bottom = -2.0
		button.add_theme_stylebox_override("normal", OsTheme.flat(Color(1.0, 1.0, 1.0, 0.13), 4))
		button.add_theme_stylebox_override("hover", OsTheme.flat(OsTheme.ACCENT, 4))
		button.add_theme_stylebox_override("pressed", OsTheme.flat(OsTheme.ACCENT_PRESSED, 4))
		button.add_theme_stylebox_override("focus", OsTheme.empty_style())
		button.pressed.connect(_on_snap_layout_pressed.bind(zone))
		tile.add_child(button)
	return tile


func has_window(app_id: String) -> bool:
	return _windows.has(app_id)

func get_app_window(app_id: String) -> OsWindow:
	return _windows.get(app_id, null)

func get_focused_window() -> OsWindow:
	return get_app_window(_focused_id)

func get_focused_id() -> String:
	return _focused_id


func get_open_ids() -> Array[String]:
	return _z_order.duplicate()

func get_visible_windows() -> Array[OsWindow]:
	var result: Array[OsWindow] = []
	for app_id in _z_order:
		var window: OsWindow = _windows.get(app_id, null)
		if window != null and not window.is_minimized:
			result.append(window)
	return result



func open_split_app(
	app_id: String, 
	screen: Control, 
	title: String = "", 
	empty_state: Dictionary = {}
) -> OsWindow:
	var window: = open_app(app_id, screen, title)
	window.enable_split(true)
	if not empty_state.is_empty():
		window.set_empty_state(
			str(empty_state.get("title", "")), 
			str(empty_state.get("subtitle", "")), 
			empty_state.get("icon", OsAppCatalog.icon(app_id))
		)


	window.set_back_available(false)
	return window


func set_split_secondary(app_id: String, screen: Control) -> void :
	var window: OsWindow = _windows.get(app_id, null)
	if window == null:
		return

	if window.get_secondary_screen() == screen:
		return

	if screen != null:
		_evict_screen(screen, window)
	var previous: = window.unmount_secondary_screen()
	if previous != null and previous != screen:
		_park_screen(previous)
	if screen != null:
		window.mount_secondary_screen(screen)
	windows_changed.emit()

func open_app(app_id: String, screen: Control, title: String = "", focus: bool = true) -> OsWindow:
	var window: OsWindow = _windows.get(app_id, null)
	var app_title: = DesktopOrganization.label(app_id, title) if not title.is_empty() else OsAppCatalog.desktop_title(app_id)
	if window == null:
		window = _create_window(app_id, app_title)

	window.set_title(app_title)
	window.set_icon(OsAppCatalog.icon(app_id))
	if screen != null and window.get_screen() != screen:
		_evict_screen(screen, window)
		var previous: = window.unmount_screen()
		if previous != null and previous != screen:
			_park_screen(previous)
		window.mount_screen(screen)
	window.set_back_available(screen != null and screen.has_method("on_back"))

	if window.is_minimized:
		_restore_window(window)
	if focus:
		focus_window(window)
	windows_changed.emit()
	return window

func _create_window(app_id: String, title: String) -> OsWindow:
	var window: = OsWindow.new()
	window.name = "Window_" + app_id
	_window_layer.add_child(window)
	window.configure(app_id, title, OsAppCatalog.icon(app_id), OsAppCatalog.min_size(app_id))
	window.fit_minimum_to(Vector2(maxf(work_area.size.x - 24.0, 1.0), maxf(work_area.size.y - 24.0, 1.0)))

	var desired: = OsAppCatalog.window_size(app_id)
	var window_size: = Vector2(
		clampf(desired.x, window.min_window_size.x, work_area.size.x - 24.0), 
		clampf(desired.y, window.min_window_size.y, work_area.size.y - 24.0)
	)
	window.set_frame_rect(Rect2(_next_cascade_position(window_size), window_size))
	window.restore_rect = window.get_frame_rect()

	window.focus_requested.connect(focus_window)
	window.close_requested.connect(close_window)
	window.minimize_requested.connect(minimize_window)
	window.maximize_toggled.connect(toggle_maximize)
	window.back_requested.connect(_on_window_back)
	window.drag_moved.connect(_on_window_drag_moved)
	window.drag_released.connect(_on_window_drag_released)
	window.snap_layouts_requested.connect(_on_snap_layouts_requested)
	window.snap_layouts_dismissed.connect(_on_snap_layouts_dismissed)

	_windows[app_id] = window
	_z_order.push_front(app_id)
	window.play_open()
	window_opened.emit(app_id)
	return window

func _next_cascade_position(window_size: Vector2) -> Vector2:
	var slot: = _cascade_index % CASCADE_WRAP
	_cascade_index += 1
	var base: = work_area.position + Vector2(
		(work_area.size.x - window_size.x) * 0.5, 
		(work_area.size.y - window_size.y) * 0.5
	)
	var offset: = CASCADE_STEP * float(slot) - CASCADE_STEP * float(CASCADE_WRAP - 1) * 0.5
	return _place_inside_work_area(base + offset, window_size)








func _place_inside_work_area(window_position: Vector2, window_size: Vector2) -> Vector2:
	var max_x: = work_area.position.x + maxf(work_area.size.x - window_size.x, 0.0)
	var max_y: = work_area.position.y + maxf(work_area.size.y - window_size.y, 0.0)
	return Vector2(
		clampf(window_position.x, work_area.position.x, max_x), 
		clampf(window_position.y, work_area.position.y, max_y)
	)

func _clamp_to_work_area(window_position: Vector2, window_size: Vector2) -> Vector2:
	var min_x: = work_area.position.x - window_size.x + 140.0
	var max_x: = work_area.position.x + work_area.size.x - 140.0
	var min_y: = work_area.position.y
	var max_y: = work_area.position.y + work_area.size.y - DesktopAppearanceSettings.title_height()
	return Vector2(clampf(window_position.x, min_x, max_x), clampf(window_position.y, min_y, max_y))

func close_window(window: OsWindow) -> void :
	if window == null or window.is_controls_locked():
		return



	if close_guard.is_valid() and not bool(close_guard.call(window.app_id)):
		return

	var app_id: = window.app_id
	var screen: = window.get_screen()
	_windows.erase(app_id)
	_z_order.erase(app_id)
	_hide_snap_preview()
	_close_snap_flyout()
	var secondary: = window.unmount_secondary_screen()
	window.unmount_screen()
	_park_screen(screen)
	_park_screen(secondary)
	await window.play_close()
	if is_instance_valid(window):
		window.queue_free()

	if _focused_id == app_id:
		_focused_id = ""
		_focus_topmost()
	windows_changed.emit()
	window_closed.emit(app_id)

func close_app(app_id: String) -> void :
	close_window(get_app_window(app_id))

func minimize_window(window: OsWindow) -> void :
	if window == null or window.is_minimized or window.is_controls_locked():
		return

	_hide_snap_preview()
	_close_snap_flyout()
	var target: = _dock_point(window.app_id)
	if _focused_id == window.app_id:
		_focused_id = ""
	window.set_active(false)
	windows_changed.emit()
	await window.play_minimize(target)
	_focus_topmost()
	windows_changed.emit()

func minimize_app(app_id: String) -> void :
	minimize_window(get_app_window(app_id))

func _restore_window(window: OsWindow) -> void :
	if window == null or not window.is_minimized:
		return

	window.play_restore(_dock_point(window.app_id))


func toggle_app(app_id: String) -> bool:
	var window: OsWindow = _windows.get(app_id, null)
	if window == null:
		return false

	if window.is_minimized:
		_restore_window(window)
		focus_window(window)
	elif _focused_id == app_id:
		minimize_window(window)
	else:
		focus_window(window)
	return true

func focus_app(app_id: String) -> void :
	var window: OsWindow = _windows.get(app_id, null)
	if window == null:
		return

	if window.is_minimized:
		_restore_window(window)
	focus_window(window)

func focus_window(window: OsWindow) -> void :
	if window == null or not is_instance_valid(window):
		return

	if _focused_id == window.app_id and window.get_index() == _window_layer.get_child_count() - 1:
		return

	_focused_id = window.app_id
	_z_order.erase(window.app_id)
	_z_order.push_front(window.app_id)
	_window_layer.move_child(window, _window_layer.get_child_count() - 1)
	for id in _windows:
		var other: OsWindow = _windows[id]
		other.set_active(id == _focused_id)
	focus_changed.emit(_focused_id)
	windows_changed.emit()

func _focus_topmost() -> void :
	for app_id in _z_order:
		var window: OsWindow = _windows.get(app_id, null)
		if window != null and not window.is_minimized:
			focus_window(window)
			return

	_focused_id = ""
	focus_changed.emit("")


func focus_next_window(reverse: bool = false) -> void :
	var candidates: Array[String] = []
	for app_id in _z_order:
		var window: OsWindow = _windows.get(app_id, null)
		if window != null and not window.is_minimized:
			candidates.append(app_id)
	if candidates.size() < 2:
		return

	var index: = candidates.find(_focused_id)
	var next_index: = (index + (candidates.size() - 1 if reverse else 1)) % candidates.size()
	focus_app(candidates[next_index])

func show_desktop() -> void :
	for app_id in _z_order.duplicate():
		var window: OsWindow = _windows.get(app_id, null)
		if window != null and not window.is_minimized:
			minimize_window(window)

func has_visible_window() -> bool:
	return not get_visible_windows().is_empty()

func close_all() -> void :
	for app_id in _windows.keys():
		close_window(_windows[app_id])


func toggle_maximize(window: OsWindow) -> void :
	if window == null:
		return

	_close_snap_flyout()
	if window.is_maximized:
		window.set_maximized_state(false)
		window.snap_zone = Rect2()
		window.animate_to(_sane_restore_rect(window))
	else:
		window.restore_rect = window.get_frame_rect()
		window.set_maximized_state(true)
		window.snap_zone = Rect2(0.0, 0.0, 1.0, 1.0)
		window.animate_to(work_area)
	focus_window(window)
	windows_changed.emit()

func _sane_restore_rect(window: OsWindow) -> Rect2:
	var rect: = window.restore_rect
	if rect.size.x < window.min_window_size.x or rect.size.y < window.min_window_size.y:
		rect = Rect2(work_area.position + work_area.size * 0.15, OsAppCatalog.window_size(window.app_id))
	rect.position = _clamp_to_work_area(rect.position, rect.size)
	return rect

func apply_normalized_snap(window: OsWindow, zone: Rect2) -> void :
	if window == null:
		return

	if not window.is_maximized and window.snap_zone.size == Vector2.ZERO:
		window.restore_rect = window.get_frame_rect()
	window.snap_zone = zone
	window.set_maximized_state(is_equal_approx(zone.size.x, 1.0) and is_equal_approx(zone.size.y, 1.0))
	window.animate_to(_zone_to_rect(zone))
	focus_window(window)
	windows_changed.emit()

func _zone_to_rect(zone: Rect2) -> Rect2:
	var gap: = OsTheme.SNAP_MARGIN * 0.5
	var rect: = Rect2(
		work_area.position + work_area.size * zone.position, 
		work_area.size * zone.size
	)
	if is_equal_approx(zone.size.x, 1.0) and is_equal_approx(zone.size.y, 1.0):
		return rect

	rect.position += Vector2(gap, gap)
	rect.size -= Vector2(gap * 2.0, gap * 2.0)
	return rect

func _zone_for_pointer(pointer: Vector2) -> Rect2:
	var left: = work_area.position.x
	var top: = work_area.position.y
	var right: = work_area.position.x + work_area.size.x
	var bottom: = work_area.position.y + work_area.size.y
	var vertical_ratio: = clampf((pointer.y - top) / maxf(work_area.size.y, 1.0), 0.0, 1.0)

	if pointer.y <= top + EDGE_THRESHOLD:
		return Rect2(0.0, 0.0, 1.0, 1.0)

	if pointer.x <= left + EDGE_THRESHOLD:
		if vertical_ratio < CORNER_BAND:
			return Rect2(0.0, 0.0, 0.5, 0.5)
		if vertical_ratio > 1.0 - CORNER_BAND:
			return Rect2(0.0, 0.5, 0.5, 0.5)
		return Rect2(0.0, 0.0, 0.5, 1.0)

	if pointer.x >= right - EDGE_THRESHOLD:
		if vertical_ratio < CORNER_BAND:
			return Rect2(0.5, 0.0, 0.5, 0.5)
		if vertical_ratio > 1.0 - CORNER_BAND:
			return Rect2(0.5, 0.5, 0.5, 0.5)
		return Rect2(0.5, 0.0, 0.5, 1.0)

	if pointer.y >= bottom - EDGE_THRESHOLD:
		return Rect2()

	return Rect2()

func _on_window_drag_moved(window: OsWindow, pointer: Vector2) -> void :
	var zone: = _zone_for_pointer(pointer)
	if zone.size == Vector2.ZERO:
		_hide_snap_preview()
		_active_drag_zone = ""
		return

	var key: = str(zone)
	if key != _active_drag_zone:
		_active_drag_zone = key
		_show_snap_preview(_zone_to_rect(zone))
	window.snap_zone = Rect2()

func _on_window_drag_released(window: OsWindow, pointer: Vector2) -> void :
	var zone: = _zone_for_pointer(pointer)
	_hide_snap_preview()
	_active_drag_zone = ""
	if zone.size != Vector2.ZERO:
		apply_normalized_snap(window, zone)
		return

	window.position = _clamp_to_work_area(window.position, window.size)
	if not window.is_maximized:
		window.restore_rect = window.get_frame_rect()

func _show_snap_preview(rect: Rect2) -> void :
	_snap_preview.visible = true
	_snap_preview.modulate.a = 0.0
	_snap_preview.position = rect.position
	_snap_preview.size = rect.size
	var tween: = OsTheme.tween(_snap_preview)
	tween.tween_property(_snap_preview, "modulate:a", 1.0, OsTheme.EASE_TIME_FAST)

func _hide_snap_preview() -> void :
	if _snap_preview != null:
		_snap_preview.visible = false


func _on_snap_layouts_requested(window: OsWindow, anchor: Rect2) -> void :
	_snap_flyout_window = window
	_snap_flyout.visible = true
	_snap_flyout.reset_size()
	await get_tree().process_frame
	if not is_instance_valid(_snap_flyout_window):
		return

	var flyout_size: = _snap_flyout.size
	var target_x: = clampf(
		anchor.position.x + anchor.size.x * 0.5 - flyout_size.x * 0.5, 
		work_area.position.x + 8.0, 
		work_area.position.x + work_area.size.x - flyout_size.x - 8.0
	)
	_snap_flyout.position = Vector2(target_x, anchor.position.y + anchor.size.y + 4.0)
	_snap_flyout.modulate.a = 0.0
	var tween: = OsTheme.tween(_snap_flyout)
	tween.tween_property(_snap_flyout, "modulate:a", 1.0, OsTheme.EASE_TIME_FAST)

func _on_snap_layouts_dismissed(_window: OsWindow) -> void :

	await get_tree().create_timer(0.18).timeout
	if _snap_flyout != null and _snap_flyout.visible and not _snap_flyout.get_global_rect().has_point(get_global_mouse_position()):
		_close_snap_flyout()

func _on_snap_flyout_exited() -> void :
	_close_snap_flyout()

func _close_snap_flyout() -> void :
	if _snap_flyout == null or not _snap_flyout.visible:
		return

	_snap_flyout.visible = false
	if is_instance_valid(_snap_flyout_window):
		_snap_flyout_window.notify_snap_flyout_closed()
	_snap_flyout_window = null

func _on_snap_layout_pressed(zone: Rect2) -> void :
	var window: = _snap_flyout_window
	_close_snap_flyout()
	if is_instance_valid(window):
		apply_normalized_snap(window, zone)


func _park_screen(screen: Control) -> void :
	if screen == null or not is_instance_valid(screen):
		return

	if bool(screen.get_meta("desktop_disposable", false)):
		screen.hide()
		screen.queue_free()
		return
	if park_root != null and screen.get_parent() != park_root:
		screen.reparent(park_root, false)
	screen.visible = false
	screen.scale = Vector2.ONE
	screen.position = Vector2.ZERO
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.offset_left = 0.0
	screen.offset_top = 0.0
	screen.offset_right = 0.0
	screen.offset_bottom = 0.0


func _evict_screen(screen: Control, target: OsWindow) -> void :
	for app_id in _windows.keys():
		var window: OsWindow = _windows[app_id]
		if window == target:
			continue

		if window.get_secondary_screen() == screen:
			window.unmount_secondary_screen()
			continue

		if window.get_screen() != screen:
			continue

		var orphan_secondary: = window.unmount_secondary_screen()
		if orphan_secondary != null:
			_park_screen(orphan_secondary)
		window.unmount_screen()
		_windows.erase(app_id)
		_z_order.erase(app_id)
		if _focused_id == app_id:
			_focused_id = ""
		window.queue_free()
		window_closed.emit(app_id)


func set_work_area(rect: Rect2) -> void :
	if work_area.is_equal_approx(rect):
		return

	work_area = rect
	for app_id in _windows:
		var window: OsWindow = _windows[app_id]
		window.fit_minimum_to(work_area.size)
		if window.snap_zone.size != Vector2.ZERO:
			window.set_frame_rect(_zone_to_rect(window.snap_zone))
		else:
			window.size = Vector2(
				clampf(window.size.x, window.min_window_size.x, work_area.size.x), 
				clampf(window.size.y, window.min_window_size.y, work_area.size.y)
			)
			window.position = _clamp_to_work_area(window.position, window.size)

func _dock_point(app_id: String) -> Vector2:
	if dock_anchor.is_valid():
		var point = dock_anchor.call(app_id)
		if point is Vector2:
			return point
	return Vector2(work_area.position.x + work_area.size.x * 0.5, work_area.position.y + work_area.size.y)

func _on_window_back(window: OsWindow) -> void :
	var screen: = window.get_screen()
	if screen != null and screen.has_method("on_back"):
		screen.call("on_back")




func _input(event: InputEvent) -> void :
	if not (event is InputEventMouseButton):
		return

	var button_event: = event as InputEventMouseButton
	if not button_event.pressed or button_event.button_index != MOUSE_BUTTON_LEFT:
		return

	var pointer: = button_event.global_position
	for app_id in _z_order:
		var window: OsWindow = _windows.get(app_id, null)
		if window == null or window.is_minimized or not window.visible:
			continue
		if Rect2(window.position, window.size).has_point(pointer):
			if app_id != _focused_id:
				focus_window(window)
			return
