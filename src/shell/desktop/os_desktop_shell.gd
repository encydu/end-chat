class_name OsDesktopShell
extends Control








signal app_launch_requested(app_id: String)
signal quick_action(action_id: String, value: Variant)
signal power_action(action_id: String)
signal notification_activated(payload: Dictionary)
signal focus_changed(app_id: String)

@onready var screen_root: Control = $Stage

var window_manager: OsWindowManager
var dock: OsDock
var top_bar: OsTopBar
var start_menu: OsStartMenu
var task_view: OsTaskView
var organizer: OsDesktopOrganizer
var files_view: NovaFilesView
var _image_serial: = 0

var _backdrop: TextureRect
var _recent_ids: Array[String] = []
var _desktop_screen: Control

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_PASS
	OsTheme.full_rect(self)
	_build()
	_connect_signals()
	_refresh_work_area()
	get_viewport().size_changed.connect(_refresh_work_area)
	DesktopAppearanceSettings.events.changed.connect(_apply_appearance)
	for chrome in [dock, top_bar, start_menu, task_view, organizer]: DesktopAppearanceSettings.add_palette(chrome)
	DesktopAppearanceSettings.add_palette(window_manager, [window_manager._window_layer])
	HalloweenTheme.add_trim(top_bar._bar, 340.0)
	refresh()

func _build() -> void :
	_backdrop = TextureRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	_backdrop.texture = _make_backdrop_texture()
	OsTheme.full_rect(_backdrop)
	add_child(_backdrop)
	move_child(_backdrop, 0)

	window_manager = OsWindowManager.new()
	window_manager.name = "WindowManager"
	window_manager.park_root = screen_root
	add_child(window_manager)

	start_menu = OsStartMenu.new()
	start_menu.name = "StartMenu"
	add_child(start_menu)

	task_view = OsTaskView.new()
	task_view.name = "TaskView"
	add_child(task_view)

	dock = OsDock.new()
	dock.name = "Dock"
	add_child(dock)

	top_bar = OsTopBar.new()
	top_bar.name = "TopBar"
	add_child(top_bar)
	organizer = OsDesktopOrganizer.new()
	organizer.name = "DesktopOrganizer"
	add_child(organizer)
	organizer.changed.connect(_organization_changed)
	organizer.app_requested.connect(_on_app_launch_requested)

	window_manager.dock_anchor = func(id: String) -> Vector2: return dock.get_icon_center("image_viewer" if OsAppCatalog.is_image_window(id) else id)

func _apply_appearance() -> void :
	_backdrop.texture = _make_backdrop_texture()
	_refresh_work_area()
	task_view._center.offset_top = DesktopAppearanceSettings.top_height()
	task_view._center.offset_bottom = - DesktopAppearanceSettings.dock_reserve()

func _make_backdrop_texture() -> Texture2D:
	var gradient: = Gradient.new()
	gradient.set_color(0, DesktopAppearanceSettings.color(OsTheme.DESKTOP_TOP))
	gradient.set_color(1, DesktopAppearanceSettings.color(OsTheme.DESKTOP_BOTTOM))
	var texture: = GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 16
	texture.height = 256
	texture.fill_from = Vector2(0.0, 0.0)
	texture.fill_to = Vector2(0.0, 1.0)
	return texture

func _connect_signals() -> void :
	dock.start_pressed.connect(toggle_start_menu)
	dock.task_view_pressed.connect(toggle_task_view)
	dock.show_desktop_pressed.connect(show_desktop)
	dock.app_activated.connect(_on_dock_app_activated)
	dock.app_close_requested.connect(_on_dock_app_close)

	start_menu.app_launched.connect(_on_app_launch_requested)
	start_menu.power_action.connect( func(action_id: String) -> void : power_action.emit(action_id))

	task_view.window_selected.connect(_on_app_launch_requested)
	task_view.window_close_requested.connect( func(app_id: String) -> void : window_manager.close_app(app_id))
	task_view.show_desktop_requested.connect(show_desktop)

	top_bar.quick_action.connect(_on_quick_action)
	top_bar.notification_activated.connect( func(payload: Dictionary) -> void : notification_activated.emit(payload))

	window_manager.windows_changed.connect(refresh)
	window_manager.focus_changed.connect(_on_focus_changed)
	window_manager.window_opened.connect(_remember_recent)


func _refresh_work_area() -> void :
	var viewport_size: = get_viewport_rect().size
	var dock_reserve: = DesktopAppearanceSettings.dock_reserve()
	window_manager.set_work_area(Rect2(
		0.0, 
		DesktopAppearanceSettings.top_height(), 
		viewport_size.x, 
		maxf(viewport_size.y - DesktopAppearanceSettings.top_height() - dock_reserve, 200.0)
	))

func get_dock_top() -> float:
	return get_viewport_rect().size.y - (DesktopAppearanceSettings.dock_reserve())



func set_desktop_screen(screen: Control) -> void :
	_desktop_screen = screen
	if screen == null:
		return

	screen.visible = true
	if screen.has_signal("context_requested") and not screen.context_requested.is_connected(_on_desktop_context):
		screen.context_requested.connect(_on_desktop_context)
	if screen is DesktopSurface:
		if not screen.folder_requested.is_connected(_open_folder): screen.folder_requested.connect(_open_folder)
		if not screen.organization_changed.is_connected(_organization_changed): screen.organization_changed.connect(_organization_changed)
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.offset_left = 0.0
	screen.offset_top = 0.0
	screen.offset_right = 0.0
	screen.offset_bottom = 0.0
	screen.position = Vector2.ZERO

func open_app(app_id: String, screen: Control, title: String = "") -> OsWindow:
	close_overlays()
	return window_manager.open_app(app_id, screen, title)


func open_split_app(app_id: String, screen: Control, title: String = "", empty_state: Dictionary = {}) -> OsWindow:
	close_overlays()
	return window_manager.open_split_app(app_id, screen, title, empty_state)

func set_split_secondary(app_id: String, screen: Control) -> void :
	window_manager.set_split_secondary(app_id, screen)

func focus_app(app_id: String) -> void :
	window_manager.focus_app(app_id)

func close_app(app_id: String) -> void :
	window_manager.close_app(app_id)

func is_app_open(app_id: String) -> bool:
	return window_manager.has_window(app_id)





func get_app_screen(app_id: String) -> Control:
	var window: = window_manager.get_app_window(app_id)
	return window.get_screen() if window != null else null

func close_all_apps() -> void :
	window_manager.close_all()

func add_status_widget(widget: Control) -> void :
	top_bar.add_status_widget(widget)

func add_flyout(panel: Control) -> void :
	if panel == null:
		return

	if panel.get_parent() != null:
		panel.reparent(top_bar, false)
	else:
		top_bar.add_child(panel)
	top_bar.register_flyout(panel)





func add_overlay(node: Control) -> void :
	if node == null:
		return
	top_bar.add_child(node)

func position_flyout(panel: Control, anchor: Rect2) -> void :
	if panel == null:
		return

	panel.reset_size()
	var viewport_width: = get_viewport_rect().size.x
	panel.global_position = Vector2(
		clampf(
			anchor.position.x + anchor.size.x * 0.5 - panel.size.x * 0.5, 
			8.0, 
			maxf(viewport_width - panel.size.x - 8.0, 8.0)
		), 
		DesktopAppearanceSettings.top_height() + 6.0
	)

func get_focused_screen() -> Control:
	var window: = window_manager.get_focused_window()
	if window == null:
		return null

	var secondary: = window.get_secondary_screen()
	return secondary if secondary != null else window.get_screen()

func show_desktop() -> void :
	close_overlays()
	window_manager.show_desktop()

func notify(entry: Dictionary) -> void :
	top_bar.push_notification(entry)

func refresh() -> void :
	var dock_ids: Array = []
	for id in window_manager.get_open_ids():
		var dock_id: String = "image_viewer" if OsAppCatalog.is_image_window(id) else id
		if not dock_ids.has(dock_id): dock_ids.append(dock_id)
	var focused: = window_manager.get_focused_id()
	dock.refresh(dock_ids, "image_viewer" if OsAppCatalog.is_image_window(focused) else focused)


	if _desktop_screen != null and is_instance_valid(_desktop_screen)\
	and _desktop_screen.has_method("sync_apps"):
		_desktop_screen.call("sync_apps")

func set_window_controls_locked(app_id: String, locked: bool) -> void :
	var window: = window_manager.get_app_window(app_id)
	if window != null:
		window.set_controls_locked(locked)

func lock_all_window_controls(locked: bool) -> void :
	for id in window_manager.get_open_ids():
		set_window_controls_locked(id, locked)


func toggle_start_menu() -> void :
	top_bar.close_flyouts()
	task_view.close()
	start_menu.toggle(_recent_ids, get_dock_top())

func toggle_task_view() -> void :
	top_bar.close_flyouts()
	start_menu.close()
	await task_view.toggle(window_manager.get_visible_windows())

func close_overlays() -> bool:
	var closed: = top_bar.close_flyouts()
	if organizer != null and organizer._overlay != null:
		organizer.close()
		closed = true
	if start_menu.visible:
		start_menu.close()
		closed = true
	if task_view.visible:
		task_view.close()
		closed = true
	if dock != null:
		dock.close_menu()
	return closed




func _on_desktop_context(app_id: String, at: Vector2) -> void :
	close_overlays()
	var menu: = OsContextMenu.open(self, at)
	if app_id.is_empty():
		menu.add_item(OsTheme.tr_os("new_folder", "New folder"), organizer.edit_name, null, DesktopOrganization.folders().size() < DesktopOrganization.LIMIT)
		menu.add_separator()
		menu.add_item("Nova Files", _on_app_launch_requested.bind("files"), OsAppCatalog.icon("files"))
		menu.add_item(OsAppCatalog.title("settings"), _on_app_launch_requested.bind("settings"), OsAppCatalog.icon("settings"))
		menu.add_item(OsAppCatalog.title("wallpaper"), _on_app_launch_requested.bind("wallpaper"), OsAppCatalog.icon("wallpaper"))
		dock.adopt_menu(menu)
		return
	if DesktopOrganization.is_document(app_id):
		menu.add_item(OsTheme.tr_os("open", "Open"), _open_folder.bind(app_id))
		menu.add_item(OsTheme.tr_os("rename", "Rename"), organizer.edit_name.bind(app_id))
		menu.add_item(OsTheme.tr_os("move_to_folder", "Move to folder"), organizer.choose_folder.bind(app_id))
		dock.adopt_menu(menu)
		return
	if DesktopOrganization.is_folder(app_id):
		menu.add_item(OsTheme.tr_os("open", "Open"), _open_folder.bind(app_id))
		menu.add_item(OsTheme.tr_os("rename", "Rename"), organizer.edit_name.bind(app_id))
		menu.add_item(OsTheme.tr_os("move_to_folder", "Move to folder"), organizer.choose_folder.bind(app_id))
		menu.add_separator()
		menu.add_item(OsTheme.tr_os("files_remove_folder", "Remove folder · keep contents"), func() -> void :
			if DesktopOrganization.dissolve(app_id): _organization_changed())
		dock.adopt_menu(menu)
		return
	menu.add_item(OsTheme.tr_os("open", "Open"), func() -> void : _on_app_launch_requested(app_id), OsAppCatalog.icon(app_id))
	menu.add_item(OsTheme.tr_os("rename", "Rename"), organizer.edit_name.bind(app_id))
	if not DesktopOrganization.label(app_id).is_empty():
		menu.add_item(OsTheme.tr_os("restore_app_name", "Restore original name"), func() -> void :
			if DesktopOrganization.rename(app_id, ""): _organization_changed())
	menu.add_item(OsTheme.tr_os("move_to_folder", "Move to folder"), organizer.choose_folder.bind(app_id))
	menu.add_separator()
	if dock.is_pinned(app_id):
		menu.add_item(OsTheme.tr_os("unpin", "Unpin from taskbar"), func() -> void : dock.set_pinned(app_id, false))
	else:
		menu.add_item(OsTheme.tr_os("pin", "Pin to taskbar"), func() -> void : dock.set_pinned(app_id, true))
	menu.add_item(OsTheme.tr_os("close_window", "Close window"), func() -> void : window_manager.close_app(app_id), null, window_manager.has_window(app_id))
	dock.adopt_menu(menu)

func _open_folder(id: String) -> void :
	open_files(DesktopOrganization.parent_of(id) if DesktopOrganization.is_document(id) else id)
	if DesktopOrganization.is_document(id): files_view._open_document(id)

func open_files(location: String = "") -> void :
	close_overlays()
	if not is_instance_valid(files_view):
		files_view = NovaFilesView.new()
		files_view.name = "NovaFiles"
		screen_root.add_child(files_view)
		files_view.app_requested.connect(_on_app_launch_requested)
		files_view.image_requested.connect(open_image)
		files_view.changed.connect(_organization_changed)
		files_view.window_action.connect( func(action: String) -> void :
			var current: = window_manager.get_app_window("files")
			if current == null: return
			if action == "close": current.close_requested.emit(current)
			elif action == "minimize": current.minimize_requested.emit(current)
			elif action == "maximize": current.maximize_toggled.emit(current))
		files_view.title_input.connect( func(event: InputEvent) -> void :
			var current: = window_manager.get_app_window("files")
			if current != null: current._on_title_gui_input(event))
	window_manager.open_app("files", files_view, "Nova Files")
	files_view.navigate(location)


func open_image(id: String) -> OsWindow:
	if DesktopImageLibrary.record(id).is_empty(): return null
	close_overlays()
	_image_serial += 1
	var view: = DesktopImageView.new()
	view.image_id = id
	view.name = "ImageViewer_" + str(_image_serial)
	screen_root.add_child(view)
	var instance_id: = OsAppCatalog.IMAGE_WINDOW_PREFIX + str(_image_serial)
	return window_manager.open_app(instance_id, view, DesktopImageLibrary.filename(id))


func _organization_changed() -> void :
	refresh()
	for id in window_manager.get_open_ids():
		var window: = window_manager.get_app_window(id)
		if window != null and not OsAppCatalog.is_image_window(id): window.set_title(OsAppCatalog.desktop_title(id))
	_on_focus_changed(window_manager.get_focused_id())


func _on_dock_app_activated(app_id: String) -> void :
	close_overlays()
	if app_id == "image_viewer":


		var images: = window_manager.get_open_ids().filter( func(id): return OsAppCatalog.is_image_window(id))
		for id in images:
			if window_manager.get_app_window(id).is_minimized:
				window_manager.focus_app(id)
				return
		if not images.is_empty():
			if images.size() > 1 and window_manager.get_focused_id() == images[0]: window_manager.focus_app(images.back())
			else: window_manager.toggle_app(images[0])
		return
	if not window_manager.toggle_app(app_id):
		_on_app_launch_requested(app_id)

func _on_dock_app_close(app_id: String) -> void :
	if app_id == "image_viewer":
		for id in window_manager.get_open_ids():
			if OsAppCatalog.is_image_window(id): window_manager.close_app(id)
	else: window_manager.close_app(app_id)

func _on_app_launch_requested(app_id: String) -> void :
	if app_id == "image_viewer":
		_on_dock_app_activated(app_id)
		return
	if app_id == "files":
		open_files()
		return
	close_overlays()
	if window_manager.has_window(app_id):
		window_manager.focus_app(app_id)
		return

	app_launch_requested.emit(app_id)

func _on_focus_changed(app_id: String) -> void :
	top_bar.set_focused_app(app_id, OsAppCatalog.desktop_title(app_id) if not app_id.is_empty() else "")
	focus_changed.emit(app_id)

func _on_quick_action(action_id: String, value: Variant) -> void :
	quick_action.emit(action_id, value)



func _input(event: InputEvent) -> void :
	var button_event: = event as InputEventMouseButton
	if button_event == null or not button_event.pressed:
		return

	if top_bar.has_open_flyout() and not top_bar.is_point_in_chrome(button_event.global_position):
		top_bar.close_flyouts()

func _remember_recent(app_id: String) -> void :
	if OsAppCatalog.is_image_window(app_id) or app_id == "image_viewer": return
	_recent_ids.erase(app_id)
	_recent_ids.push_front(app_id)
	while _recent_ids.size() > 8:
		_recent_ids.pop_back()


func _unhandled_key_input(event: InputEvent) -> void :
	var key_event: = event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return

	if _handle_shortcut(key_event):
		get_viewport().set_input_as_handled()

func _handle_shortcut(event: InputEventKey) -> bool:
	var meta: = event.meta_pressed or (event.ctrl_pressed and event.keycode == KEY_ESCAPE)

	if event.keycode == KEY_ESCAPE:
		if event.ctrl_pressed:
			toggle_start_menu()
			return true
		return close_overlays()

	if event.alt_pressed and event.keycode == KEY_TAB:
		window_manager.focus_next_window(event.shift_pressed)
		return true

	if event.alt_pressed and event.keycode == KEY_F4:
		var focused: = window_manager.get_focused_window()
		if focused != null:
			window_manager.close_window(focused)
			return true
		return false

	if not meta:
		return false

	match event.keycode:
		KEY_D:
			show_desktop()
			return true
		KEY_TAB:
			toggle_task_view()
			return true
		KEY_LEFT:
			return _snap_focused(Rect2(0.0, 0.0, 0.5, 1.0))
		KEY_RIGHT:
			return _snap_focused(Rect2(0.5, 0.0, 0.5, 1.0))
		KEY_UP:
			var focused_up: = window_manager.get_focused_window()
			if focused_up != null and not focused_up.is_maximized:
				window_manager.toggle_maximize(focused_up)
				return true
			return false
		KEY_DOWN:
			var focused_down: = window_manager.get_focused_window()
			if focused_down == null:
				return false
			if focused_down.is_maximized:
				window_manager.toggle_maximize(focused_down)
			else:
				window_manager.minimize_window(focused_down)
			return true
	return false

func _snap_focused(zone: Rect2) -> bool:
	var focused: = window_manager.get_focused_window()
	if focused == null:
		return false

	window_manager.apply_normalized_snap(focused, zone)
	return true
