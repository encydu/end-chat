class_name OsWindow
extends Control

signal focus_requested(window: OsWindow)
signal close_requested(window: OsWindow)
signal minimize_requested(window: OsWindow)
signal maximize_toggled(window: OsWindow)
signal back_requested(window: OsWindow)
signal drag_moved(window: OsWindow, pointer: Vector2)
signal drag_released(window: OsWindow, pointer: Vector2)
signal snap_layouts_requested(window: OsWindow, anchor: Rect2)
signal snap_layouts_dismissed(window: OsWindow)
signal geometry_changed(window: OsWindow)

const CONTENT_GUTTER:= 7.0
const CAPTION_SIZE:= Vector2(44.0, OsTheme.TITLE_BAR_HEIGHT)
const SNAP_HOVER_DELAY:= 0.42

const Chrome = preload("res://src/shell/desktop/os_window_parts/os_window_chrome.gd")

const CONTENT_DESIGN_HEIGHT:= 1920.0
const CONTENT_SCALE_MIN:= 0.3
const CONTENT_SCALE_MAX:= 0.62

const CONTENT_MAX_LOGICAL_WIDTH:= 2200.0

const SPLIT_MIN_PANE:= 300.0
const SPLIT_DIVIDER_HIT:= 7.0
const SPLIT_RATIO_MIN:= 0.22
const SPLIT_RATIO_MAX:= 0.58

var app_id:= ""
var is_maximized:= false
var is_minimized:= false
var is_active:= false
var min_window_size:= OsTheme.WINDOW_MIN_SIZE
var catalog_min_window_size:= OsTheme.WINDOW_MIN_SIZE
var restore_rect:= Rect2()

var snap_zone:= Rect2()

var _appearance: OsAppAppearance
var _secondary_appearance: OsAppAppearance

var _rounded_clip: Panel
var _frame: Panel
var _title_bar: Panel
var _title_label: Label
var _icon_rect: TextureRect
var _back_button: Button
var _maximize_button: Button
var _maximize_icon: OsIcon
var _caption_buttons: Array[Button] = []
var _content_host: Panel
var _screen_slot: Control
var _screen: Control
var _secondary_slot: Control
var _secondary_screen: Control
var _divider: Control
var _empty_state: Control
var _empty_title: Label
var _empty_subtitle: Label
var _empty_icon: TextureRect
var _split_enabled:= false
var _split_ratio:= 0.34
var _divider_dragging:= false

var _dragging:= false
var _drag_offset:= Vector2.ZERO
var _drag_started_maximized:= false
var _resizing:= false
var _resize_direction:= Vector2i.ZERO
var _resize_start_rect:= Rect2()
var _resize_start_pointer:= Vector2.ZERO
var _geometry_tween: Tween
var _pre_minimize_position:= Vector2.ZERO
var _snap_hover_time:= -1.0
var _snap_flyout_open:= false
var _controls_locked:= false

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_contents = false

func _ready() -> void:
	_build()
	_appearance = OsAppAppearance.new()
	add_child(_appearance)
	_secondary_appearance = OsAppAppearance.new()
	add_child(_secondary_appearance)
	apply_appearance()
	DesktopAppearanceSettings.events.changed.connect(apply_appearance)
	DesktopAppearanceSettings.add_palette(_frame, [_screen_slot, _secondary_slot])
	set_process(true)

func _build() -> void:
	Chrome.build(self)

func apply_appearance() -> void:
	Chrome.apply_appearance(self)

func _build_title_bar(layout: VBoxContainer) -> void:
	Chrome.build_title_bar(self, layout)

func _build_content(layout: VBoxContainer) -> void:
	Chrome.build_content(self, layout)

func _build_empty_state() -> void:
	Chrome.build_empty_state(self)

func _build_divider() -> void:
	Chrome.build_divider(self)

func _build_resize_handles() -> void:
	Chrome.build_resize_handles(self)

func _add_resize_handle(direction: Vector2i, preset: int, insets: Rect2, cursor: int) -> void:
	Chrome.add_resize_handle(self, direction, preset, insets, cursor)

func _make_caption_button(icon_kind: String, tooltip: String, danger: bool) -> Button:
	return Chrome.make_caption_button(self, icon_kind, tooltip, danger)

func _centered_icon(kind: String, box: float, color: Color) -> OsIcon:
	return Chrome.centered_icon(kind, box, color)

func _make_frame_style(active: bool) -> StyleBoxFlat:
	return Chrome.make_frame_style(active)

func _make_title_style(active: bool) -> StyleBoxFlat:
	return Chrome.make_title_style(active)

func configure(id: String, title: String, icon: Texture2D, minimum: Vector2) -> void:
	app_id = id
	if id == "files": _title_bar.hide()
	catalog_min_window_size = Vector2(maxf(minimum.x, OsTheme.WINDOW_MIN_SIZE.x), maxf(minimum.y, OsTheme.WINDOW_MIN_SIZE.y))
	if OsAppCatalog.is_image_window(id): catalog_min_window_size = minimum
	min_window_size = catalog_min_window_size
	set_title(title)
	set_icon(icon)

func fit_minimum_to(available: Vector2) -> void:
	Chrome.fit_minimum_to(self, available)

func set_title(title: String) -> void:
	if _title_label != null:
		_title_label.text = title

func get_title() -> String:
	return _title_label.text if _title_label != null else ""

func set_icon(icon: Texture2D) -> void:
	if _icon_rect != null:
		_icon_rect.texture = icon
		_icon_rect.theme_changed.emit()

func get_icon() -> Texture2D:
	return _icon_rect.texture if _icon_rect != null else null

func set_back_available(available: bool) -> void:
	if _back_button != null:
		_back_button.visible = available

func set_controls_locked(locked: bool) -> void:
	Chrome.set_controls_locked(self, locked)

func is_controls_locked() -> bool:
	return _controls_locked

func mount_screen(screen: Control) -> void:
	if screen == null or _screen == screen:
		return

	unmount_screen()
	_screen = screen
	if screen.get_parent() != _screen_slot:
		screen.reparent(_screen_slot, false)
	_normalize_screen(screen)
	_appearance.attach(screen)
	screen.visible = true
	_apply_content_scale()

func unmount_screen() -> Control:
	if _appearance != null: _appearance.detach()
	var previous:= _screen
	_screen = null
	return previous

func get_screen() -> Control:
	return _screen

func get_content_host() -> Control:
	return _content_host

func get_frame_rect() -> Rect2:
	return Rect2(position, size)

func set_frame_rect(rect: Rect2) -> void:
	position = rect.position
	size = rect.size
	geometry_changed.emit(self)

func set_active(active: bool) -> void:
	Chrome.set_active(self, active)

func animate_to(rect: Rect2, duration: float = OsTheme.EASE_TIME) -> void:
	Chrome.animate_to(self, rect, duration)

func play_open(from_scale: float = 0.94) -> void:
	Chrome.play_open(self, from_scale)

func play_close() -> void:
	await Chrome.play_close(self)

func play_minimize(target: Vector2) -> void:
	await Chrome.play_minimize(self, target)

func play_restore(from: Vector2) -> void:
	Chrome.play_restore(self, from)

func set_maximized_state(maximized: bool) -> void:
	Chrome.set_maximized_state(self, maximized)

func _kill_geometry_tween() -> void:
	Chrome.kill_geometry_tween(self)

func _apply_content_scale() -> void:
	if _screen_slot == null or _content_host == null:
		return

	var host_size:= _content_host.size
	if host_size.x <= 1.0 or host_size.y <= 1.0:
		return

	var native_layout:= _screen != null and bool(_screen.get_meta("desktop_native_layout", false))
	var content_scale:= 1.0 if native_layout else clampf(host_size.y / CONTENT_DESIGN_HEIGHT, CONTENT_SCALE_MIN, CONTENT_SCALE_MAX)

	if app_id in ["wallet", "mail", "browser", "crypto", "wixel"]:
		content_scale = 0.64
	if not _split_enabled:
		_divider.visible = false
		_secondary_slot.visible = false
		_empty_state.visible = false
		_layout_pane(_screen_slot, Rect2(Vector2.ZERO, host_size), content_scale, _screen)
		return

	var pane_width:= clampf(
		host_size.x * _split_ratio,
		minf(SPLIT_MIN_PANE, host_size.x * 0.5),
		maxf(host_size.x - SPLIT_MIN_PANE, host_size.x * 0.5)
	)
	_layout_pane(_screen_slot, Rect2(0.0, 0.0, pane_width, host_size.y), content_scale, _screen)

	_divider.visible = true
	_divider.position = Vector2(pane_width - SPLIT_DIVIDER_HIT * 0.5, 0.0)
	_divider.size = Vector2(SPLIT_DIVIDER_HIT, host_size.y)

	var right:= Rect2(pane_width, 0.0, maxf(host_size.x - pane_width, 1.0), host_size.y)
	var has_secondary:= _secondary_screen != null and is_instance_valid(_secondary_screen)
	_secondary_slot.visible = has_secondary
	_empty_state.visible = not has_secondary
	if has_secondary:
		_layout_pane(_secondary_slot, right, content_scale, _secondary_screen)
	else:
		_empty_state.position = right.position
		_empty_state.size = right.size

func _layout_pane(slot: Control, rect: Rect2, content_scale: float, screen: Control = null) -> void:
	Chrome.layout_pane(self, slot, rect, content_scale, screen)

func _max_logical_width(screen: Control) -> float:
	return Chrome.max_logical_width(self, screen)

func enable_split(enabled: bool, ratio: float = 0.34) -> void:
	if _split_enabled == enabled:
		return

	_split_enabled = enabled
	if enabled:
		_split_ratio = clampf(ratio, SPLIT_RATIO_MIN, SPLIT_RATIO_MAX)
	_apply_content_scale()

func is_split_enabled() -> bool:
	return _split_enabled

func mount_secondary_screen(screen: Control) -> void:
	if screen == null or _secondary_screen == screen:
		return

	_secondary_appearance.detach()
	_secondary_screen = screen
	if screen.get_parent() != _secondary_slot:
		screen.reparent(_secondary_slot, false)
	_normalize_screen(screen)
	_secondary_appearance.attach(screen)
	screen.visible = true
	_apply_content_scale()

func unmount_secondary_screen() -> Control:
	if _secondary_appearance != null: _secondary_appearance.detach()
	var previous:= _secondary_screen
	_secondary_screen = null
	_apply_content_scale()
	return previous

func get_secondary_screen() -> Control:
	return _secondary_screen

func set_empty_state(title: String, subtitle: String, icon: Texture2D) -> void:
	Chrome.set_empty_state(self, title, subtitle, icon)

func _on_divider_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button_event:= event as InputEventMouseButton
		if button_event.button_index != MOUSE_BUTTON_LEFT:
			return

		_divider_dragging = button_event.pressed
		focus_requested.emit(self)
		accept_event()
	elif event is InputEventMouseMotion and _divider_dragging:
		var local:= _content_host.get_local_mouse_position()
		_split_ratio = clampf(local.x / maxf(_content_host.size.x, 1.0), SPLIT_RATIO_MIN, SPLIT_RATIO_MAX)
		_apply_content_scale()
		accept_event()

func _normalize_screen(screen: Control) -> void:
	Chrome.normalize_screen(screen)

func _on_frame_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		focus_requested.emit(self)

func _on_title_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button_event:= event as InputEventMouseButton
		if button_event.button_index != MOUSE_BUTTON_LEFT:
			return

		if button_event.pressed:
			focus_requested.emit(self)
			if button_event.double_click:
				_dragging = false
				maximize_toggled.emit(self)
				accept_event()
				return

			_dragging = true
			_drag_started_maximized = is_maximized
			_drag_offset = get_global_mouse_position() - position
			_kill_geometry_tween()
			accept_event()
		elif _dragging:
			_dragging = false
			drag_released.emit(self, get_global_mouse_position())
			accept_event()
	elif event is InputEventMouseMotion and _dragging:
		var pointer:= get_global_mouse_position()
		if _drag_started_maximized:

			_drag_started_maximized = false
			var ratio:= clampf(_drag_offset.x / maxf(size.x, 1.0), 0.05, 0.95)
			var target_size:= restore_rect.size if restore_rect.size.x > 0.0 else min_window_size * 1.6
			maximize_toggled.emit(self)
			_drag_offset = Vector2(target_size.x * ratio, minf(_drag_offset.y, DesktopAppearanceSettings.title_height() * 0.5))
		position = pointer - _drag_offset
		drag_moved.emit(self, pointer)
		accept_event()

func _on_resize_gui_input(event: InputEvent, direction: Vector2i) -> void:
	if is_maximized:
		return

	if event is InputEventMouseButton:
		var button_event:= event as InputEventMouseButton
		if button_event.button_index != MOUSE_BUTTON_LEFT:
			return

		if button_event.pressed:
			focus_requested.emit(self)
			_resizing = true
			_resize_direction = direction
			_resize_start_rect = get_frame_rect()
			_resize_start_pointer = get_global_mouse_position()
			_kill_geometry_tween()
		else:
			_resizing = false
			snap_zone = Rect2()
		accept_event()
	elif event is InputEventMouseMotion and _resizing:
		_apply_resize(get_global_mouse_position() - _resize_start_pointer)
		accept_event()

func _apply_resize(delta: Vector2) -> void:
	Chrome.apply_resize(self, delta)

func _process(delta: float) -> void:
	if _snap_hover_time < 0.0:
		return

	_snap_hover_time += delta
	if _snap_hover_time >= SNAP_HOVER_DELAY and not _snap_flyout_open:
		_snap_flyout_open = true
		snap_layouts_requested.emit(self, Rect2(_maximize_button.global_position, _maximize_button.size))

func _on_maximize_hover_entered() -> void:
	if _controls_locked:
		return
	_snap_hover_time = 0.0

func _on_maximize_hover_exited() -> void:
	_snap_hover_time = -1.0
	if _snap_flyout_open:
		_snap_flyout_open = false
		snap_layouts_dismissed.emit(self)

func notify_snap_flyout_closed() -> void:
	_snap_flyout_open = false
	_snap_hover_time = -1.0
