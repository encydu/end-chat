class_name PhoneShell
extends Control














signal app_launch_requested(app_id: String)
signal quick_action(action_id: String, value: Variant)
signal power_action(action_id: String)
signal notification_activated(payload: Dictionary)
signal focus_changed(app_id: String)
signal back_requested
signal home_requested



var park_root: Control


var close_guard: Callable = Callable()

var status_bar: PhoneStatusBar
var nav_bar: PhoneNavBar
var home: PhoneHome
var recents: PhoneRecents

var _backdrop: TextureRect
var _device: Panel
var _content_host: Control
var _screen_slot: Control
var _home_slot: Control
var _flyout_layer: Control




var _overlay_host: Control


var _open_tween: Tween



var _next_open_origin: = Vector2.ZERO
var _next_open_origin_at: = 0



var _splash: Panel
var _splash_icon: TextureRect
var _splash_spinner: Control
var _spinner_tween: Tween


var _open_apps: Dictionary = {}

var _order: Array[String] = []
var _current_app_id: = ""
var _desktop_screen: Control
var _scale: = 1.0
var _device_rect: = Rect2()
var _controls_locked: = false

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_PASS


	add_to_group("ec_phone_shell")
	_full_rect(self)
	_build()
	_connect_signals()
	_relayout()
	get_viewport().size_changed.connect(_relayout)
	show_desktop()
	DesktopAppearanceSettings.events.changed.connect(home.refresh_wallpaper)
	HalloweenTheme.install(self)


func _build() -> void :
	_backdrop = TextureRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	_backdrop.texture = _make_backdrop_texture()
	_full_rect(_backdrop)
	add_child(_backdrop)

	_device = Panel.new()
	_device.name = "Device"
	_device.mouse_filter = Control.MOUSE_FILTER_STOP
	_device.clip_contents = true
	_device.add_theme_stylebox_override("panel", PhoneTheme.flat(PhoneTheme.DEVICE_BODY, PhoneTheme.DEVICE_RADIUS))
	add_child(_device)

	_home_slot = Control.new()
	_home_slot.name = "HomeSlot"
	_home_slot.mouse_filter = Control.MOUSE_FILTER_PASS
	_device.add_child(_home_slot)

	home = PhoneHome.new()
	home.name = "PhoneHome"
	_home_slot.add_child(home)
	_full_rect(home)

	_content_host = Control.new()
	_content_host.name = "ContentHost"
	_content_host.mouse_filter = Control.MOUSE_FILTER_PASS
	_content_host.clip_contents = true
	_device.add_child(_content_host)

	_screen_slot = Control.new()
	_screen_slot.name = "ScreenSlot"
	_screen_slot.mouse_filter = Control.MOUSE_FILTER_PASS
	_content_host.add_child(_screen_slot)



	_splash = Panel.new()
	_splash.name = "LaunchSplash"
	_splash.visible = false
	_splash.mouse_filter = Control.MOUSE_FILTER_STOP
	_content_host.add_child(_splash)

	_splash_icon = TextureRect.new()
	_splash_icon.name = "Icon"
	_splash_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_splash_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_splash_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_splash.add_child(_splash_icon)

	_splash_spinner = Control.new()
	_splash_spinner.name = "Spinner"
	_splash_spinner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_splash_spinner.draw.connect(_draw_spinner)
	_splash.add_child(_splash_spinner)

	status_bar = PhoneStatusBar.new()
	status_bar.name = "StatusBar"
	_device.add_child(status_bar)




	recents = PhoneRecents.new()
	recents.name = "Recents"
	_device.add_child(recents)

	nav_bar = PhoneNavBar.new()
	nav_bar.name = "NavBar"
	_device.add_child(nav_bar)

	_flyout_layer = Control.new()
	_flyout_layer.name = "FlyoutLayer"
	_flyout_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_device.add_child(_flyout_layer)
	status_bar.flyout_host = _flyout_layer



	_overlay_host = Control.new()
	_overlay_host.name = "OverlayLayer"
	_overlay_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_device.add_child(_overlay_host)

func _make_backdrop_texture() -> Texture2D:
	var gradient: = Gradient.new()
	gradient.set_color(0, PhoneTheme.BACKDROP_TOP)
	gradient.set_color(1, PhoneTheme.BACKDROP_BOTTOM)
	var texture: = GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 16
	texture.height = 256
	texture.fill_from = Vector2(0.0, 0.0)
	texture.fill_to = Vector2(0.0, 1.0)
	return texture

func _connect_signals() -> void :
	home.app_activated.connect(_on_home_app_activated)
	nav_bar.back_pressed.connect( func() -> void : back_requested.emit())
	nav_bar.home_pressed.connect( func() -> void : home_requested.emit())
	nav_bar.recents_pressed.connect(toggle_task_view)
	recents.app_selected.connect(_on_recents_selected)
	recents.app_closed.connect( func(app_id: String) -> void :
		close_app(app_id)
		if recents.visible:
			recents.open(get_recent_entries())
	)
	recents.close_all_requested.connect( func() -> void :
		close_all_apps()
		recents.close()
	)
	status_bar.notification_activated.connect( func(payload: Dictionary) -> void : notification_activated.emit(payload))


	status_bar.app_requested.connect(_on_home_app_activated)


func _relayout() -> void :
	var viewport: = get_viewport_rect().size



	var insets: = _safe_insets(viewport)
	var available: = Vector2(viewport.x, maxf(viewport.y - insets.x - insets.y, 1.0))
	_device_rect = PhoneTheme.device_rect(available)
	_device_rect.position.y += insets.x
	_scale = _device_rect.size.x / PhoneTheme.DESIGN_WIDTH
	_backdrop.self_modulate = Color.BLACK if insets != Vector2.ZERO else Color.WHITE

	_device.position = _device_rect.position
	_device.size = _device_rect.size

	var status_height: = PhoneTheme.STATUS_BAR_HEIGHT * _scale
	var nav_height: = PhoneTheme.NAV_BAR_HEIGHT * _scale
	var content_height: = maxf(_device_rect.size.y - status_height - nav_height, 1.0)
	var content_rect: = Rect2(0.0, status_height, _device_rect.size.x, content_height)

	status_bar.layout(Rect2(0.0, 0.0, _device_rect.size.x, status_height), _scale)
	nav_bar.layout(
		Rect2(0.0, _device_rect.size.y - nav_height, _device_rect.size.x, nav_height), 
		_scale
	)

	_content_host.position = content_rect.position
	_content_host.size = content_rect.size



	var logical: = content_rect.size / _scale


	_screen_slot.scale = Vector2(_scale, _scale)
	_screen_slot.position = Vector2.ZERO
	_screen_slot.size = logical


	_home_slot.scale = Vector2(_scale, _scale)
	_home_slot.position = content_rect.position
	_home_slot.size = logical

	recents.layout(Rect2(Vector2.ZERO, _device_rect.size), _scale)
	_flyout_layer.position = Vector2.ZERO
	_flyout_layer.size = _device_rect.size




	_overlay_host.scale = Vector2(_scale, _scale)
	_overlay_host.position = Vector2.ZERO
	_overlay_host.size = _device_rect.size / _scale



	var filled: = (available - _device_rect.size).length() < 2.0
	_device.add_theme_stylebox_override("panel", 
		PhoneTheme.flat(PhoneTheme.DEVICE_BODY, 0.0 if filled else PhoneTheme.DEVICE_RADIUS))


	if _open_tween != null and _open_tween.is_valid():
		_open_tween.kill()
	_end_splash()
	_screen_slot.modulate = Color.WHITE
	if not _current_app_id.is_empty():
		home.visible = false


func _safe_insets(viewport: Vector2) -> Vector2:
	var insets: = UiKit.safe_insets()
	if insets == Vector2.ZERO:
		return insets
	var window: = Vector2(DisplayServer.window_get_size())
	if window.y <= 0.0:
		return Vector2.ZERO
	return insets * (viewport.y / window.y)

func _full_rect(control: Control) -> void :
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	control.offset_left = 0.0
	control.offset_top = 0.0
	control.offset_right = 0.0
	control.offset_bottom = 0.0




func set_desktop_screen(screen: Control) -> void :
	_desktop_screen = screen
	if screen != null:
		screen.visible = false

func open_app(app_id: String, screen: Control, title: String = "") -> void :
	close_overlays()
	if app_id.is_empty() or screen == null:
		return

	var record: Dictionary = _open_apps.get(app_id, {})
	record["screen"] = screen
	record["label"] = title if not title.is_empty() else OsAppCatalog.title(app_id)
	if not record.has("secondary"):
		record["secondary"] = null
	_open_apps[app_id] = record

	_remember(app_id)
	_show_app(app_id)




func open_split_app(app_id: String, screen: Control, title: String = "", _empty_state: Dictionary = {}) -> void :
	open_app(app_id, screen, title)

func set_split_secondary(app_id: String, screen: Control) -> void :
	if not _open_apps.has(app_id):
		if screen == null:
			return
		open_app(app_id, screen)
		return

	var record: Dictionary = _open_apps[app_id]
	record["secondary"] = screen
	_open_apps[app_id] = record
	if _current_app_id == app_id or screen != null:
		_remember(app_id)
		_show_app(app_id)

func focus_app(app_id: String) -> void :
	if not _open_apps.has(app_id):
		return

	close_overlays()
	_remember(app_id)
	_show_app(app_id)

func close_app(app_id: String) -> void :
	if not _open_apps.has(app_id):
		return
	if close_guard.is_valid() and not bool(close_guard.call(app_id)):
		return

	var record: Dictionary = _open_apps[app_id]
	_park(record.get("screen", null))
	_park(record.get("secondary", null))
	_open_apps.erase(app_id)
	_order.erase(app_id)

	if _current_app_id != app_id:
		return

	_current_app_id = ""
	if _order.is_empty():
		show_desktop()
		return

	_show_app(_order[0])

func close_all_apps() -> void :
	for app_id in _open_apps.keys():
		var record: Dictionary = _open_apps[app_id]
		_park(record.get("screen", null))
		_park(record.get("secondary", null))
	_open_apps.clear()
	_order.clear()
	_current_app_id = ""
	show_desktop()

func is_app_open(app_id: String) -> bool:
	return _open_apps.has(app_id)

func get_focused_screen() -> Control:
	if _current_app_id.is_empty():
		return null

	var record: Dictionary = _open_apps.get(_current_app_id, {})
	var secondary: Control = record.get("secondary", null)
	if secondary != null and is_instance_valid(secondary):
		return secondary
	return record.get("screen", null)

func get_app_screen(app_id: String) -> Control:
	var record: Dictionary = _open_apps.get(app_id, {})
	return record.get("screen", null)

func get_focused_id() -> String:
	return _current_app_id




func get_device_rect() -> Rect2:
	return _device_rect



func get_overlay_host() -> Control:
	return _overlay_host




func get_ui_scale() -> float:
	return _scale

func show_desktop() -> void :
	close_overlays()
	_detach_current()
	_current_app_id = ""
	home.visible = true
	home.refresh()
	_content_host.visible = false

	home.modulate = Color(1.0, 1.0, 1.0, 0.65)
	PhoneTheme.tween(home).tween_property(home, "modulate:a", 1.0, 0.18)
	focus_changed.emit("")



func get_status_bar_height() -> float:
	return PhoneTheme.STATUS_BAR_HEIGHT * _scale

func notify(entry: Dictionary) -> void :
	status_bar.push_notification(entry)

func refresh() -> void :
	home.refresh_pending_badges()


	home.sync_apps()

func set_window_controls_locked(_app_id: String, locked: bool) -> void :
	nav_bar.set_locked(locked)

func lock_all_window_controls(locked: bool) -> void :
	_controls_locked = locked
	nav_bar.set_locked(locked)

func close_overlays() -> bool:
	var closed: = status_bar.close_flyouts()
	if recents.visible:
		recents.close()
		closed = true
	return closed

func toggle_task_view() -> void :
	if recents.visible:
		recents.close()
		return

	status_bar.close_flyouts()
	recents.open(get_recent_entries())

func get_recent_entries() -> Array:
	var entries: = []
	for app_id in _order:
		var record: Dictionary = _open_apps.get(app_id, {})
		entries.append({
			"id": app_id, 
			"label": str(record.get("label", OsAppCatalog.title(app_id))), 
			"subtitle": PhoneTheme.tr_phone("running", "Running") if app_id != _current_app_id else PhoneTheme.tr_phone("on_screen", "On screen"), 
		})
	return entries


func add_status_widget(widget: Control) -> void :
	status_bar.add_status_widget(widget)

func add_flyout(panel: Control) -> void :
	if panel == null:
		return

	if panel.get_parent() != null:
		panel.reparent(_flyout_layer, false)
	else:
		_flyout_layer.add_child(panel)
	status_bar.register_flyout(panel)




func add_overlay(node: Control) -> void :
	if node == null:
		return
	_flyout_layer.add_child(node)

func position_flyout(panel: Control, anchor: Rect2) -> void :
	if panel == null:
		return

	panel.reset_size()
	var host_rect: = _flyout_layer.get_global_rect()
	var target_x: = anchor.position.x + anchor.size.x * 0.5 - panel.size.x * 0.5
	var margin: = 12.0 * _scale
	var max_x: = maxf(host_rect.position.x + host_rect.size.x - panel.size.x - margin, host_rect.position.x + margin)
	panel.global_position = Vector2(
		clampf(target_x, host_rect.position.x + margin, max_x), 
		host_rect.position.y + PhoneTheme.STATUS_BAR_HEIGHT * _scale + margin
	)

func is_point_in_chrome(point: Vector2) -> bool:
	return status_bar.is_point_in_chrome(point)

func has_open_flyout() -> bool:
	return status_bar.has_open_flyout()


func _show_app(app_id: String) -> void :
	var record: Dictionary = _open_apps.get(app_id, {})
	var secondary: Control = record.get("secondary", null)
	var target: Control = secondary if secondary != null and is_instance_valid(secondary) else record.get("screen", null)
	if target == null or not is_instance_valid(target):
		return

	var was_on_screen: = _current_app_id == app_id and _content_host.visible
	_detach_current()
	_current_app_id = app_id
	_content_host.visible = true
	_mount(target)



	if not was_on_screen:
		_animate_open(app_id)
	else:
		home.visible = false
	focus_changed.emit(app_id)






func _animate_open(app_id: String) -> void :
	if _open_tween != null and _open_tween.is_valid():
		_open_tween.kill()
	_end_splash()

	var area: = _content_host.size
	var fresh: = _next_open_origin_at != 0 and Time.get_ticks_msec() - _next_open_origin_at < 1500
	_next_open_origin_at = 0

	_screen_slot.scale = Vector2(_scale, _scale)
	_screen_slot.position = Vector2.ZERO
	_screen_slot.modulate = Color(1.0, 1.0, 1.0, 0.0)


	if not fresh:
		home.visible = false
		_open_tween = PhoneTheme.tween(self)
		_open_tween.tween_property(_screen_slot, "modulate:a", 1.0, 0.16)
		return

	var start_center: Vector2 = _next_open_origin.clamp(Vector2.ZERO, area)
	var icon_edge: = PhoneTheme.HOME_ICON_SIZE * _scale
	var start: = Rect2(start_center - Vector2.ONE * icon_edge * 0.5, Vector2.ONE * icon_edge)
	var full: = Rect2(Vector2.ZERO, area)

	_splash.visible = true
	_splash.modulate = Color.WHITE
	_splash_icon.texture = OsAppCatalog.icon(app_id)
	_splash_spinner.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_splash_spinner.rotation = 0.0
	_apply_splash_step(0.0, start, full)

	_spinner_tween = create_tween().set_loops()
	_spinner_tween.tween_property(_splash_spinner, "rotation", TAU, 0.85).from(0.0)

	_open_tween = PhoneTheme.tween(self)
	_open_tween.tween_method(_apply_splash_step.bind(start, full), 0.0, 1.0, 0.26)
	_open_tween.tween_property(_splash_spinner, "modulate:a", 1.0, 0.14).set_delay(0.22)
	_open_tween.tween_callback( func() -> void :
		if not _current_app_id.is_empty():
			home.visible = false
	).set_delay(0.26)


	_open_tween.tween_property(_screen_slot, "modulate:a", 1.0, 0.18).set_delay(0.5)
	_open_tween.tween_property(_splash, "modulate:a", 0.0, 0.22).set_delay(0.56)
	_open_tween.tween_callback(_end_splash).set_delay(0.8)



func _apply_splash_step(t: float, start: Rect2, full: Rect2) -> void :
	var rect: = Rect2(start.position.lerp(full.position, t), start.size.lerp(full.size, t))
	_splash.position = rect.position
	_splash.size = rect.size
	_splash.add_theme_stylebox_override("panel", PhoneTheme.flat(
		Color(0.045, 0.04, 0.078, 1.0), 
		lerpf(PhoneTheme.HOME_ICON_SIZE * 0.28 * _scale, 0.0, t)))

	var icon_edge: = lerpf(PhoneTheme.HOME_ICON_SIZE, 250.0, t) * _scale
	_splash_icon.size = Vector2.ONE * icon_edge
	_splash_icon.position = (rect.size - _splash_icon.size) * 0.5

	var spin_edge: = 64.0 * _scale
	_splash_spinner.size = Vector2.ONE * spin_edge
	_splash_spinner.pivot_offset = _splash_spinner.size * 0.5
	_splash_spinner.position = Vector2(
		(rect.size.x - spin_edge) * 0.5, 
		rect.size.y * 0.5 + 200.0 * _scale
	)

func _draw_spinner() -> void :
	var radius: = _splash_spinner.size.x * 0.5 - 6.0 * _scale
	if radius <= 0.0:
		return
	_splash_spinner.draw_arc(_splash_spinner.size * 0.5, radius, 0.0, TAU * 0.76, 40, 
		Color(0.72, 0.55, 1.0, 0.95), maxf(5.0 * _scale, 2.0), true)

func _end_splash() -> void :
	if _spinner_tween != null and _spinner_tween.is_valid():
		_spinner_tween.kill()
	if _splash != null:
		_splash.visible = false


func _detach_current() -> void :
	for child in _screen_slot.get_children():
		var control: = child as Control
		if control != null:
			_park(control)

func _mount(screen: Control) -> void :
	if screen.get_parent() != _screen_slot:
		screen.reparent(_screen_slot, false)
	_normalize_screen(screen)
	screen.visible = true

func _park(screen: Control) -> void :
	if screen == null or not is_instance_valid(screen):
		return

	screen.visible = false
	if park_root != null and screen.get_parent() != park_root:
		screen.reparent(park_root, false)




func _normalize_screen(screen: Control) -> void :



	screen.position = Vector2.ZERO
	screen.scale = Vector2.ONE
	screen.modulate = Color.WHITE
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.offset_left = 0.0
	screen.offset_top = 0.0
	screen.offset_right = 0.0
	screen.offset_bottom = 0.0
	for child in screen.get_children():
		var control: = child as Control
		if control == null:
			continue
		if control.anchor_right != 0.0 or control.anchor_bottom != 0.0:
			continue
		if control.size.x < 900.0 or control.size.y < 1400.0:
			continue
		control.set_anchors_preset(Control.PRESET_FULL_RECT)
		control.offset_left = 0.0
		control.offset_top = 0.0
		control.offset_right = 0.0
		control.offset_bottom = 0.0

func _remember(app_id: String) -> void :
	_order.erase(app_id)
	_order.push_front(app_id)


func _on_home_app_activated(app_id: String) -> void :
	close_overlays()

	var tile: Variant = home.app_nodes.get(app_id)
	if tile is Control and is_instance_valid(tile):
		_next_open_origin = (tile as Control).get_global_rect().get_center()\
		- _content_host.get_global_rect().position
		_next_open_origin_at = Time.get_ticks_msec()
	if _open_apps.has(app_id):
		focus_app(app_id)
		return

	app_launch_requested.emit(app_id)

func _on_recents_selected(app_id: String) -> void :
	recents.close()
	focus_app(app_id)


func _input(event: InputEvent) -> void :
	var button_event: = event as InputEventMouseButton
	if button_event == null or not button_event.pressed:
		return

	if status_bar.has_open_flyout() and not status_bar.is_point_in_chrome(button_event.global_position):
		status_bar.close_flyouts()
