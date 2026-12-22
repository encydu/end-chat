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

const CONTENT_GUTTER: = 7.0
const CAPTION_SIZE: = Vector2(44.0, OsTheme.TITLE_BAR_HEIGHT)
const SNAP_HOVER_DELAY: = 0.42






const CONTENT_DESIGN_HEIGHT: = 1920.0
const CONTENT_SCALE_MIN: = 0.3
const CONTENT_SCALE_MAX: = 0.62






const CONTENT_MAX_LOGICAL_WIDTH: = 2200.0



const SPLIT_MIN_PANE: = 300.0
const SPLIT_DIVIDER_HIT: = 7.0
const SPLIT_RATIO_MIN: = 0.22
const SPLIT_RATIO_MAX: = 0.58

var app_id: = ""
var is_maximized: = false
var is_minimized: = false
var is_active: = false
var min_window_size: = OsTheme.WINDOW_MIN_SIZE
var catalog_min_window_size: = OsTheme.WINDOW_MIN_SIZE
var restore_rect: = Rect2()

var snap_zone: = Rect2()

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
var _split_enabled: = false
var _split_ratio: = 0.34
var _divider_dragging: = false

var _dragging: = false
var _drag_offset: = Vector2.ZERO
var _drag_started_maximized: = false
var _resizing: = false
var _resize_direction: = Vector2i.ZERO
var _resize_start_rect: = Rect2()
var _resize_start_pointer: = Vector2.ZERO
var _geometry_tween: Tween
var _pre_minimize_position: = Vector2.ZERO
var _snap_hover_time: = -1.0
var _snap_flyout_open: = false
var _controls_locked: = false

func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_contents = false

func _ready() -> void :
	_build()
	_appearance = OsAppAppearance.new()
	add_child(_appearance)
	_secondary_appearance = OsAppAppearance.new()
	add_child(_secondary_appearance)
	apply_appearance()
	DesktopAppearanceSettings.events.changed.connect(apply_appearance)
	DesktopAppearanceSettings.add_palette(_frame, [_screen_slot, _secondary_slot])
	set_process(true)



func _build() -> void :
	_frame = Panel.new()
	_frame.name = "Frame"
	_frame.mouse_filter = Control.MOUSE_FILTER_STOP
	OsTheme.full_rect(_frame)
	_frame.add_theme_stylebox_override("panel", _make_frame_style(false))
	_frame.gui_input.connect(_on_frame_gui_input)
	add_child(_frame)



	_rounded_clip = Panel.new()
	_rounded_clip.name = "RoundedContentMask"
	_rounded_clip.mouse_filter = Control.MOUSE_FILTER_PASS
	_rounded_clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	_rounded_clip.add_theme_stylebox_override("panel", OsTheme.flat(Color.WHITE, OsTheme.RADIUS_WINDOW - 1))
	OsTheme.full_rect(_rounded_clip)
	_rounded_clip.offset_left = 1
	_rounded_clip.offset_top = 1
	_rounded_clip.offset_right = -1
	_rounded_clip.offset_bottom = -1
	_frame.add_child(_rounded_clip)

	var layout: = VBoxContainer.new()
	layout.name = "Layout"
	layout.mouse_filter = Control.MOUSE_FILTER_PASS
	layout.add_theme_constant_override("separation", 0)
	OsTheme.full_rect(layout)
	_rounded_clip.add_child(layout)

	_build_title_bar(layout)
	_build_content(layout)
	_build_resize_handles()

func apply_appearance() -> void :
	var factor: = DesktopAppearanceSettings.scale_for("titles")
	_title_bar.custom_minimum_size.y = DesktopAppearanceSettings.title_height()
	_back_button.custom_minimum_size = Vector2(34.0, 44.0) * factor
	_icon_rect.custom_minimum_size = Vector2(20, 20) * factor
	_title_label.add_theme_font_size_override("font_size", clampi(roundi(14 * factor), 12, 20))
	for button in _caption_buttons:
		button.custom_minimum_size = Vector2(44, 44) * factor
		var icon: = button.get_node_or_null("Icon") as Control
		if icon != null:
			icon.offset_left = -8 * factor
			icon.offset_top = -8 * factor
			icon.offset_right = 8 * factor
			icon.offset_bottom = 8 * factor
	_apply_content_scale.call_deferred()

func _build_title_bar(layout: VBoxContainer) -> void :
	_title_bar = Panel.new()
	_title_bar.name = "TitleBar"
	_title_bar.custom_minimum_size = Vector2(0.0, OsTheme.TITLE_BAR_HEIGHT)
	_title_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_title_bar.add_theme_stylebox_override("panel", _make_title_style(false))
	_title_bar.gui_input.connect(_on_title_gui_input)
	layout.add_child(_title_bar)
	HalloweenTheme.add_header_wash(_title_bar)

	var row: = HBoxContainer.new()
	row.name = "Row"
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_constant_override("separation", 0)
	OsTheme.full_rect(row)
	_title_bar.add_child(row)

	_back_button = Button.new()
	_back_button.name = "BackButton"
	_back_button.visible = false
	_back_button.custom_minimum_size = Vector2(34.0, OsTheme.TITLE_BAR_HEIGHT)
	_back_button.tooltip_text = OsTheme.tr_os("back", "Back")
	OsTheme.style_ghost_button(_back_button, OsTheme.RADIUS_CTRL)
	_back_button.pressed.connect( func() -> void : back_requested.emit(self))
	_back_button.add_child(_centered_icon("back", 15.0, OsTheme.TEXT))
	row.add_child(_back_button)

	var lead: = Control.new()
	lead.custom_minimum_size = Vector2(12.0, 0.0)
	lead.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lead)

	_icon_rect = TextureRect.new()
	_icon_rect.name = "AppIcon"
	_icon_rect.custom_minimum_size = Vector2(20.0, 20.0)
	_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_icon_rect)

	var gap: = Control.new()
	gap.custom_minimum_size = Vector2(9.0, 0.0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap)

	_title_label = OsTheme.clipped_label("", OsTheme.FONT_BODY, OsTheme.TEXT)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.size_flags_vertical = Control.SIZE_FILL
	row.add_child(_title_label)
	HalloweenTheme.add_title_trim(row)

	var minimize_button: = _make_caption_button("minimize", OsTheme.tr_os("minimize", "Minimize"), false)
	minimize_button.pressed.connect( func() -> void : minimize_requested.emit(self))
	row.add_child(minimize_button)

	_maximize_button = _make_caption_button("maximize", OsTheme.tr_os("maximize", "Maximize"), false)
	_maximize_button.pressed.connect( func() -> void : maximize_toggled.emit(self))
	_maximize_button.mouse_entered.connect(_on_maximize_hover_entered)
	_maximize_button.mouse_exited.connect(_on_maximize_hover_exited)
	_maximize_icon = _maximize_button.get_node("Icon") as OsIcon
	row.add_child(_maximize_button)

	var close_button: = _make_caption_button("close", OsTheme.tr_os("close", "Close"), true)
	close_button.pressed.connect( func() -> void : close_requested.emit(self))
	row.add_child(close_button)

func _build_content(layout: VBoxContainer) -> void :
	var wrapper: = MarginContainer.new()
	wrapper.name = "ContentWrapper"
	wrapper.mouse_filter = Control.MOUSE_FILTER_PASS
	wrapper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wrapper.add_theme_constant_override("margin_left", int(CONTENT_GUTTER))
	wrapper.add_theme_constant_override("margin_right", int(CONTENT_GUTTER))
	wrapper.add_theme_constant_override("margin_bottom", int(CONTENT_GUTTER))
	layout.add_child(wrapper)



	_content_host = Panel.new()
	_content_host.name = "ContentHost"
	_content_host.mouse_filter = Control.MOUSE_FILTER_PASS
	_content_host.clip_contents = true
	_content_host.add_theme_stylebox_override("panel", OsTheme.flat(OsTheme.WINDOW_BODY, 0))
	_content_host.resized.connect(_apply_content_scale)
	wrapper.add_child(_content_host)

	_screen_slot = Control.new()
	_screen_slot.name = "ScreenSlot"
	_screen_slot.mouse_filter = Control.MOUSE_FILTER_PASS
	_screen_slot.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_content_host.add_child(_screen_slot)

	_secondary_slot = Control.new()
	_secondary_slot.name = "SecondarySlot"
	_secondary_slot.visible = false
	_secondary_slot.mouse_filter = Control.MOUSE_FILTER_PASS
	_secondary_slot.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_content_host.add_child(_secondary_slot)

	_build_empty_state()
	_build_divider()

func _build_empty_state() -> void :
	_empty_state = Panel.new()
	_empty_state.name = "EmptyState"
	_empty_state.visible = false
	_empty_state.mouse_filter = Control.MOUSE_FILTER_STOP
	_empty_state.add_theme_stylebox_override("panel", OsTheme.flat(Color(0.086, 0.094, 0.102, 1.0), 0))
	_content_host.add_child(_empty_state)

	var column: = UiKit.column(_empty_state, 14, false)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	OsTheme.full_rect(column)
	column.offset_left = 40.0
	column.offset_right = -40.0

	_empty_icon = TextureRect.new()
	_empty_icon.custom_minimum_size = Vector2(104.0, 104.0)
	_empty_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_empty_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_empty_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_empty_icon.modulate = Color(1.0, 1.0, 1.0, 0.16)
	_empty_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_empty_icon)

	_empty_title = OsTheme.label("", 22, OsTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_empty_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(_empty_title)

	_empty_subtitle = OsTheme.label("", 13, OsTheme.TEXT_FAINT, HORIZONTAL_ALIGNMENT_CENTER)
	_empty_subtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_empty_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_empty_subtitle)

func _build_divider() -> void :
	_divider = Control.new()
	_divider.name = "Divider"
	_divider.visible = false
	_divider.mouse_filter = Control.MOUSE_FILTER_STOP
	_divider.mouse_default_cursor_shape = Control.CURSOR_HSPLIT
	_divider.gui_input.connect(_on_divider_gui_input)
	_content_host.add_child(_divider)

	var line: = ColorRect.new()
	line.color = Color(1.0, 1.0, 1.0, 0.1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	OsTheme.anchor_to(line, Control.PRESET_LEFT_WIDE, (SPLIT_DIVIDER_HIT - 1.0) * 0.5, 0.0, (SPLIT_DIVIDER_HIT + 1.0) * 0.5, 0.0)
	_divider.add_child(line)

func _build_resize_handles() -> void :
	var border: = OsTheme.RESIZE_BORDER
	_add_resize_handle(Vector2i(0, -1), Control.PRESET_TOP_WIDE, Rect2(border, - border, - border * 2.0, border * 2.0), Control.CURSOR_VSIZE)
	_add_resize_handle(Vector2i(0, 1), Control.PRESET_BOTTOM_WIDE, Rect2(border, - border, - border * 2.0, border * 2.0), Control.CURSOR_VSIZE)
	_add_resize_handle(Vector2i(-1, 0), Control.PRESET_LEFT_WIDE, Rect2( - border, border, border * 2.0, - border * 2.0), Control.CURSOR_HSIZE)
	_add_resize_handle(Vector2i(1, 0), Control.PRESET_RIGHT_WIDE, Rect2( - border, border, border * 2.0, - border * 2.0), Control.CURSOR_HSIZE)
	_add_resize_handle(Vector2i(-1, -1), Control.PRESET_TOP_LEFT, Rect2( - border, - border, border * 2.0, border * 2.0), Control.CURSOR_FDIAGSIZE)
	_add_resize_handle(Vector2i(1, 1), Control.PRESET_BOTTOM_RIGHT, Rect2( - border, - border, border * 2.0, border * 2.0), Control.CURSOR_FDIAGSIZE)
	_add_resize_handle(Vector2i(1, -1), Control.PRESET_TOP_RIGHT, Rect2( - border, - border, border * 2.0, border * 2.0), Control.CURSOR_BDIAGSIZE)
	_add_resize_handle(Vector2i(-1, 1), Control.PRESET_BOTTOM_LEFT, Rect2( - border, - border, border * 2.0, border * 2.0), Control.CURSOR_BDIAGSIZE)

func _add_resize_handle(direction: Vector2i, preset: int, insets: Rect2, cursor: int) -> void :
	var handle: = Control.new()
	handle.name = "Resize%d_%d" % [direction.x, direction.y]
	handle.mouse_filter = Control.MOUSE_FILTER_STOP
	handle.mouse_default_cursor_shape = cursor
	OsTheme.anchor_to(
		handle, 
		preset, 
		insets.position.x, 
		insets.position.y, 
		insets.position.x + insets.size.x, 
		insets.position.y + insets.size.y
	)
	if direction.x != 0:
		handle.grow_horizontal = Control.GROW_DIRECTION_BOTH
	if direction.y != 0:
		handle.grow_vertical = Control.GROW_DIRECTION_BOTH
	handle.gui_input.connect(_on_resize_gui_input.bind(direction))
	add_child(handle)

func _make_caption_button(icon_kind: String, tooltip: String, danger: bool) -> Button:
	var button: = Button.new()
	button.name = "Caption_" + icon_kind
	button.custom_minimum_size = CAPTION_SIZE
	button.tooltip_text = tooltip
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_stylebox_override("normal", OsTheme.flat(Color(0.0, 0.0, 0.0, 0.0), 0))
	button.add_theme_stylebox_override("focus", OsTheme.empty_style())
	if danger:
		var danger_style: = OsTheme.flat(OsTheme.DANGER, 0)
		danger_style.corner_radius_top_right = OsTheme.RADIUS_WINDOW
		button.add_theme_stylebox_override("hover", danger_style)
		button.add_theme_stylebox_override("pressed", OsTheme.flat(OsTheme.DANGER_PRESSED, 0))
	else:
		button.add_theme_stylebox_override("hover", OsTheme.flat(OsTheme.HOVER, 0))
		button.add_theme_stylebox_override("pressed", OsTheme.flat(OsTheme.PRESSED, 0))
	var icon: = _centered_icon(icon_kind, 16.0, OsTheme.TEXT)
	icon.name = "Icon"
	button.add_child(icon)
	_caption_buttons.append(button)
	return button

func _centered_icon(kind: String, box: float, color: Color) -> OsIcon:
	var icon: = OsIcon.create(kind, box, color)
	OsTheme.anchor_to(icon, Control.PRESET_CENTER, - box * 0.5, - box * 0.5, box * 0.5, box * 0.5)
	return icon


func _make_frame_style(active: bool) -> StyleBoxFlat:
	var style: = OsTheme.flat(OsTheme.WINDOW_BODY, OsTheme.RADIUS_WINDOW, 1, OsTheme.STROKE_ACTIVE if active else OsTheme.STROKE)
	style.shadow_color = Color(0.01, 0.015, 0.03, 0.44 if active else 0.22)
	style.shadow_size = 28 if active else 16
	style.shadow_offset = Vector2(0, 10)
	return style

func _make_title_style(active: bool) -> StyleBoxFlat:
	var style: = OsTheme.flat(OsTheme.TITLE_ACTIVE if active else OsTheme.TITLE_INACTIVE, 0)
	style.corner_radius_top_left = OsTheme.RADIUS_WINDOW
	style.corner_radius_top_right = OsTheme.RADIUS_WINDOW
	return style


func configure(id: String, title: String, icon: Texture2D, minimum: Vector2) -> void :
	app_id = id
	if id == "files": _title_bar.hide()
	catalog_min_window_size = Vector2(maxf(minimum.x, OsTheme.WINDOW_MIN_SIZE.x), maxf(minimum.y, OsTheme.WINDOW_MIN_SIZE.y))
	if OsAppCatalog.is_image_window(id): catalog_min_window_size = minimum
	min_window_size = catalog_min_window_size
	set_title(title)
	set_icon(icon)

func fit_minimum_to(available: Vector2) -> void :
	min_window_size = Vector2(
		minf(catalog_min_window_size.x, maxf(available.x, 1.0)), 
		minf(catalog_min_window_size.y, maxf(available.y, 1.0))
	)

func set_title(title: String) -> void :
	if _title_label != null:
		_title_label.text = title

func get_title() -> String:
	return _title_label.text if _title_label != null else ""

func set_icon(icon: Texture2D) -> void :
	if _icon_rect != null:
		_icon_rect.texture = icon
		_icon_rect.theme_changed.emit()

func get_icon() -> Texture2D:
	return _icon_rect.texture if _icon_rect != null else null

func set_back_available(available: bool) -> void :
	if _back_button != null:
		_back_button.visible = available


func set_controls_locked(locked: bool) -> void :
	_controls_locked = locked
	for button in _caption_buttons:
		button.disabled = locked
		button.modulate.a = 0.35 if locked else 1.0
	if _back_button != null:
		_back_button.disabled = locked

func is_controls_locked() -> bool:
	return _controls_locked

func mount_screen(screen: Control) -> void :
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
	var previous: = _screen
	_screen = null
	return previous

func get_screen() -> Control:
	return _screen

func get_content_host() -> Control:
	return _content_host

func get_frame_rect() -> Rect2:
	return Rect2(position, size)

func set_frame_rect(rect: Rect2) -> void :
	position = rect.position
	size = rect.size
	geometry_changed.emit(self)

func set_active(active: bool) -> void :
	if is_active == active:
		return

	is_active = active
	_frame.add_theme_stylebox_override("panel", _make_frame_style(active))
	_title_bar.add_theme_stylebox_override("panel", _make_title_style(active))
	_title_label.add_theme_color_override("font_color", OsTheme.TEXT if active else OsTheme.TEXT_DIM)


func animate_to(rect: Rect2, duration: float = OsTheme.EASE_TIME) -> void :
	_kill_geometry_tween()
	if duration <= 0.0:
		set_frame_rect(rect)
		return

	_geometry_tween = OsTheme.tween(self)
	_geometry_tween.tween_property(self, "position", rect.position, duration)
	_geometry_tween.tween_property(self, "size", rect.size, duration)
	_geometry_tween.finished.connect( func() -> void : geometry_changed.emit(self))

func play_open(from_scale: float = 0.94) -> void :
	pivot_offset = size * 0.5
	scale = Vector2(from_scale, from_scale)
	modulate = Color(1.0, 1.0, 1.0, 0.0)
	var tween: = OsTheme.tween(self)
	tween.tween_property(self, "scale", Vector2.ONE, OsTheme.EASE_TIME)
	tween.tween_property(self, "modulate:a", 1.0, OsTheme.EASE_TIME_FAST)

func play_close() -> void :
	pivot_offset = size * 0.5
	var tween: = OsTheme.tween(self)
	tween.tween_property(self, "scale", Vector2(0.94, 0.94), OsTheme.EASE_TIME_FAST)
	tween.tween_property(self, "modulate:a", 0.0, OsTheme.EASE_TIME_FAST)
	await tween.finished

func play_minimize(target: Vector2) -> void :
	is_minimized = true
	_pre_minimize_position = position
	pivot_offset = size * 0.5
	var tween: = OsTheme.tween(self)
	tween.tween_property(self, "scale", Vector2(0.55, 0.55), OsTheme.EASE_TIME)
	tween.tween_property(self, "modulate:a", 0.0, OsTheme.EASE_TIME)
	tween.tween_property(self, "position", target - size * 0.275, OsTheme.EASE_TIME)
	await tween.finished
	visible = false

func play_restore(from: Vector2) -> void :
	if not is_minimized:
		return

	is_minimized = false
	visible = true
	pivot_offset = size * 0.5
	scale = Vector2(0.55, 0.55)
	modulate = Color(1.0, 1.0, 1.0, 0.0)
	position = from - size * 0.275
	var tween: = OsTheme.tween(self)
	tween.tween_property(self, "scale", Vector2.ONE, OsTheme.EASE_TIME)
	tween.tween_property(self, "modulate:a", 1.0, OsTheme.EASE_TIME)
	tween.tween_property(self, "position", _pre_minimize_position, OsTheme.EASE_TIME)

func set_maximized_state(maximized: bool) -> void :
	is_maximized = maximized
	if _maximize_icon != null:
		_maximize_icon.kind = "restore" if maximized else "maximize"
	if _maximize_button != null:
		_maximize_button.tooltip_text = OsTheme.tr_os("restore", "Restore") if maximized else OsTheme.tr_os("maximize", "Maximize")

func _kill_geometry_tween() -> void :
	if _geometry_tween != null and _geometry_tween.is_valid():
		_geometry_tween.kill()
	_geometry_tween = null


func _apply_content_scale() -> void :
	if _screen_slot == null or _content_host == null:
		return

	var host_size: = _content_host.size
	if host_size.x <= 1.0 or host_size.y <= 1.0:
		return

	var native_layout: = _screen != null and bool(_screen.get_meta("desktop_native_layout", false))
	var content_scale: = 1.0 if native_layout else clampf(host_size.y / CONTENT_DESIGN_HEIGHT, CONTENT_SCALE_MIN, CONTENT_SCALE_MAX)


	if app_id in ["wallet", "mail", "browser", "crypto", "wixel"]:
		content_scale = 0.64
	if not _split_enabled:
		_divider.visible = false
		_secondary_slot.visible = false
		_empty_state.visible = false
		_layout_pane(_screen_slot, Rect2(Vector2.ZERO, host_size), content_scale, _screen)
		return

	var pane_width: = clampf(
		host_size.x * _split_ratio, 
		minf(SPLIT_MIN_PANE, host_size.x * 0.5), 
		maxf(host_size.x - SPLIT_MIN_PANE, host_size.x * 0.5)
	)
	_layout_pane(_screen_slot, Rect2(0.0, 0.0, pane_width, host_size.y), content_scale, _screen)

	_divider.visible = true
	_divider.position = Vector2(pane_width - SPLIT_DIVIDER_HIT * 0.5, 0.0)
	_divider.size = Vector2(SPLIT_DIVIDER_HIT, host_size.y)

	var right: = Rect2(pane_width, 0.0, maxf(host_size.x - pane_width, 1.0), host_size.y)
	var has_secondary: = _secondary_screen != null and is_instance_valid(_secondary_screen)
	_secondary_slot.visible = has_secondary
	_empty_state.visible = not has_secondary
	if has_secondary:
		_layout_pane(_secondary_slot, right, content_scale, _secondary_screen)
	else:
		_empty_state.position = right.position
		_empty_state.size = right.size

func _layout_pane(slot: Control, rect: Rect2, content_scale: float, screen: Control = null) -> void :
	var logical: = Vector2(
		minf(rect.size.x / content_scale, _max_logical_width(screen)), 
		rect.size.y / content_scale
	)
	slot.scale = Vector2(content_scale, content_scale)
	slot.size = logical
	slot.position = rect.position + Vector2((rect.size.x - logical.x * content_scale) * 0.5, 0.0)


func _max_logical_width(screen: Control) -> float:
	if screen != null and screen.has_method("get_max_logical_width"):
		return maxf(float(screen.call("get_max_logical_width")), CONTENT_MAX_LOGICAL_WIDTH)
	return CONTENT_MAX_LOGICAL_WIDTH


func enable_split(enabled: bool, ratio: float = 0.34) -> void :
	if _split_enabled == enabled:
		return

	_split_enabled = enabled
	if enabled:
		_split_ratio = clampf(ratio, SPLIT_RATIO_MIN, SPLIT_RATIO_MAX)
	_apply_content_scale()

func is_split_enabled() -> bool:
	return _split_enabled

func mount_secondary_screen(screen: Control) -> void :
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
	var previous: = _secondary_screen
	_secondary_screen = null
	_apply_content_scale()
	return previous

func get_secondary_screen() -> Control:
	return _secondary_screen

func set_empty_state(title: String, subtitle: String, icon: Texture2D) -> void :
	if _empty_title != null:
		_empty_title.text = title
	if _empty_subtitle != null:
		_empty_subtitle.text = subtitle
	if _empty_icon != null:
		_empty_icon.texture = icon

func _on_divider_gui_input(event: InputEvent) -> void :
	if event is InputEventMouseButton:
		var button_event: = event as InputEventMouseButton
		if button_event.button_index != MOUSE_BUTTON_LEFT:
			return

		_divider_dragging = button_event.pressed
		focus_requested.emit(self)
		accept_event()
	elif event is InputEventMouseMotion and _divider_dragging:
		var local: = _content_host.get_local_mouse_position()
		_split_ratio = clampf(local.x / maxf(_content_host.size.x, 1.0), SPLIT_RATIO_MIN, SPLIT_RATIO_MAX)
		_apply_content_scale()
		accept_event()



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


func _on_frame_gui_input(event: InputEvent) -> void :
	if event is InputEventMouseButton and event.pressed:
		focus_requested.emit(self)

func _on_title_gui_input(event: InputEvent) -> void :
	if event is InputEventMouseButton:
		var button_event: = event as InputEventMouseButton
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
		var pointer: = get_global_mouse_position()
		if _drag_started_maximized:

			_drag_started_maximized = false
			var ratio: = clampf(_drag_offset.x / maxf(size.x, 1.0), 0.05, 0.95)
			var target_size: = restore_rect.size if restore_rect.size.x > 0.0 else min_window_size * 1.6
			maximize_toggled.emit(self)
			_drag_offset = Vector2(target_size.x * ratio, minf(_drag_offset.y, DesktopAppearanceSettings.title_height() * 0.5))
		position = pointer - _drag_offset
		drag_moved.emit(self, pointer)
		accept_event()

func _on_resize_gui_input(event: InputEvent, direction: Vector2i) -> void :
	if is_maximized:
		return

	if event is InputEventMouseButton:
		var button_event: = event as InputEventMouseButton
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

func _apply_resize(delta: Vector2) -> void :
	var rect: = _resize_start_rect
	var new_position: = rect.position
	var new_size: = rect.size

	if _resize_direction.x < 0:
		var width: = maxf(rect.size.x - delta.x, min_window_size.x)
		new_position.x = rect.position.x + (rect.size.x - width)
		new_size.x = width
	elif _resize_direction.x > 0:
		new_size.x = maxf(rect.size.x + delta.x, min_window_size.x)

	if _resize_direction.y < 0:
		var height: = maxf(rect.size.y - delta.y, min_window_size.y)
		new_position.y = rect.position.y + (rect.size.y - height)
		new_size.y = height
	elif _resize_direction.y > 0:
		new_size.y = maxf(rect.size.y + delta.y, min_window_size.y)

	position = new_position
	size = new_size
	geometry_changed.emit(self)


func _process(delta: float) -> void :
	if _snap_hover_time < 0.0:
		return

	_snap_hover_time += delta
	if _snap_hover_time >= SNAP_HOVER_DELAY and not _snap_flyout_open:
		_snap_flyout_open = true
		snap_layouts_requested.emit(self, Rect2(_maximize_button.global_position, _maximize_button.size))

func _on_maximize_hover_entered() -> void :
	if _controls_locked:
		return
	_snap_hover_time = 0.0

func _on_maximize_hover_exited() -> void :
	_snap_hover_time = -1.0
	if _snap_flyout_open:
		_snap_flyout_open = false
		snap_layouts_dismissed.emit(self)

func notify_snap_flyout_closed() -> void :
	_snap_flyout_open = false
	_snap_hover_time = -1.0
