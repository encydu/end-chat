extends RefCounted
## Window chrome builders, style factories, geometry and animation helpers split
## out of os_window.gd. Static functions take the window as `host` and mirror
## the original methods one-to-one: same node order, names and style boxes.
## Settings, input handlers and _apply_content_scale stay on the window.

static func build(host) -> void:
	host._frame = Panel.new()
	host._frame.name = "Frame"
	host._frame.mouse_filter = Control.MOUSE_FILTER_STOP
	OsTheme.full_rect(host._frame)
	host._frame.add_theme_stylebox_override("panel", host._make_frame_style(false))
	host._frame.gui_input.connect(host._on_frame_gui_input)
	host.add_child(host._frame)

	host._rounded_clip = Panel.new()
	host._rounded_clip.name = "RoundedContentMask"
	host._rounded_clip.mouse_filter = Control.MOUSE_FILTER_PASS
	host._rounded_clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	host._rounded_clip.add_theme_stylebox_override("panel", OsTheme.flat(Color.WHITE, OsTheme.RADIUS_WINDOW - 1))
	OsTheme.full_rect(host._rounded_clip)
	host._rounded_clip.offset_left = 1
	host._rounded_clip.offset_top = 1
	host._rounded_clip.offset_right = -1
	host._rounded_clip.offset_bottom = -1
	host._frame.add_child(host._rounded_clip)

	var layout:= VBoxContainer.new()
	layout.name = "Layout"
	layout.mouse_filter = Control.MOUSE_FILTER_PASS
	layout.add_theme_constant_override("separation", 0)
	OsTheme.full_rect(layout)
	host._rounded_clip.add_child(layout)

	host._build_title_bar(layout)
	host._build_content(layout)
	host._build_resize_handles()

static func build_title_bar(host, layout: VBoxContainer) -> void:
	host._title_bar = Panel.new()
	host._title_bar.name = "TitleBar"
	host._title_bar.custom_minimum_size = Vector2(0.0, OsTheme.TITLE_BAR_HEIGHT)
	host._title_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	host._title_bar.add_theme_stylebox_override("panel", host._make_title_style(false))
	host._title_bar.gui_input.connect(host._on_title_gui_input)
	layout.add_child(host._title_bar)
	HalloweenTheme.add_header_wash(host._title_bar)

	var row:= HBoxContainer.new()
	row.name = "Row"
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_constant_override("separation", 0)
	OsTheme.full_rect(row)
	host._title_bar.add_child(row)

	host._back_button = Button.new()
	host._back_button.name = "BackButton"
	host._back_button.visible = false
	host._back_button.custom_minimum_size = Vector2(34.0, OsTheme.TITLE_BAR_HEIGHT)
	host._back_button.tooltip_text = OsTheme.tr_os("back", "Back")
	OsTheme.style_ghost_button(host._back_button, OsTheme.RADIUS_CTRL)
	host._back_button.pressed.connect( func() -> void: host.back_requested.emit(host))
	host._back_button.add_child(host._centered_icon("back", 15.0, OsTheme.TEXT))
	row.add_child(host._back_button)

	var lead:= Control.new()
	lead.custom_minimum_size = Vector2(12.0, 0.0)
	lead.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lead)

	host._icon_rect = TextureRect.new()
	host._icon_rect.name = "AppIcon"
	host._icon_rect.custom_minimum_size = Vector2(20.0, 20.0)
	host._icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	host._icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	host._icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host._icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(host._icon_rect)

	var gap:= Control.new()
	gap.custom_minimum_size = Vector2(9.0, 0.0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap)

	host._title_label = OsTheme.clipped_label("", OsTheme.FONT_BODY, OsTheme.TEXT)
	host._title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._title_label.size_flags_vertical = Control.SIZE_FILL
	row.add_child(host._title_label)
	HalloweenTheme.add_title_trim(row)

	var minimize_button: Button = host._make_caption_button("minimize", OsTheme.tr_os("minimize", "Minimize"), false)
	minimize_button.pressed.connect( func() -> void: host.minimize_requested.emit(host))
	row.add_child(minimize_button)

	host._maximize_button = host._make_caption_button("maximize", OsTheme.tr_os("maximize", "Maximize"), false)
	host._maximize_button.pressed.connect( func() -> void: host.maximize_toggled.emit(host))
	host._maximize_button.mouse_entered.connect(host._on_maximize_hover_entered)
	host._maximize_button.mouse_exited.connect(host._on_maximize_hover_exited)
	host._maximize_icon = host._maximize_button.get_node("Icon") as OsIcon
	row.add_child(host._maximize_button)

	var close_button: Button = host._make_caption_button("close", OsTheme.tr_os("close", "Close"), true)
	close_button.pressed.connect( func() -> void: host.close_requested.emit(host))
	row.add_child(close_button)

static func build_content(host, layout: VBoxContainer) -> void:
	var wrapper:= MarginContainer.new()
	wrapper.name = "ContentWrapper"
	wrapper.mouse_filter = Control.MOUSE_FILTER_PASS
	wrapper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wrapper.add_theme_constant_override("margin_left", int(host.CONTENT_GUTTER))
	wrapper.add_theme_constant_override("margin_right", int(host.CONTENT_GUTTER))
	wrapper.add_theme_constant_override("margin_bottom", int(host.CONTENT_GUTTER))
	layout.add_child(wrapper)

	host._content_host = Panel.new()
	host._content_host.name = "ContentHost"
	host._content_host.mouse_filter = Control.MOUSE_FILTER_PASS
	host._content_host.clip_contents = true
	host._content_host.add_theme_stylebox_override("panel", OsTheme.flat(OsTheme.WINDOW_BODY, 0))
	host._content_host.resized.connect(host._apply_content_scale)
	wrapper.add_child(host._content_host)

	host._screen_slot = Control.new()
	host._screen_slot.name = "ScreenSlot"
	host._screen_slot.mouse_filter = Control.MOUSE_FILTER_PASS
	host._screen_slot.set_anchors_preset(Control.PRESET_TOP_LEFT)
	host._content_host.add_child(host._screen_slot)

	host._secondary_slot = Control.new()
	host._secondary_slot.name = "SecondarySlot"
	host._secondary_slot.visible = false
	host._secondary_slot.mouse_filter = Control.MOUSE_FILTER_PASS
	host._secondary_slot.set_anchors_preset(Control.PRESET_TOP_LEFT)
	host._content_host.add_child(host._secondary_slot)

	host._build_empty_state()
	host._build_divider()

static func build_empty_state(host) -> void:
	host._empty_state = Panel.new()
	host._empty_state.name = "EmptyState"
	host._empty_state.visible = false
	host._empty_state.mouse_filter = Control.MOUSE_FILTER_STOP
	host._empty_state.add_theme_stylebox_override("panel", OsTheme.flat(Color(0.086, 0.094, 0.102, 1.0), 0))
	host._content_host.add_child(host._empty_state)

	var column:= UiKit.column(host._empty_state, 14, false)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	OsTheme.full_rect(column)
	column.offset_left = 40.0
	column.offset_right = -40.0

	host._empty_icon = TextureRect.new()
	host._empty_icon.custom_minimum_size = Vector2(104.0, 104.0)
	host._empty_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	host._empty_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	host._empty_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	host._empty_icon.modulate = Color(1.0, 1.0, 1.0, 0.16)
	host._empty_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(host._empty_icon)

	host._empty_title = OsTheme.label("", 22, OsTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	host._empty_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(host._empty_title)

	host._empty_subtitle = OsTheme.label("", 13, OsTheme.TEXT_FAINT, HORIZONTAL_ALIGNMENT_CENTER)
	host._empty_subtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._empty_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(host._empty_subtitle)

static func build_divider(host) -> void:
	host._divider = Control.new()
	host._divider.name = "Divider"
	host._divider.visible = false
	host._divider.mouse_filter = Control.MOUSE_FILTER_STOP
	host._divider.mouse_default_cursor_shape = Control.CURSOR_HSPLIT
	host._divider.gui_input.connect(host._on_divider_gui_input)
	host._content_host.add_child(host._divider)

	var line:= ColorRect.new()
	line.color = Color(1.0, 1.0, 1.0, 0.1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	OsTheme.anchor_to(line, Control.PRESET_LEFT_WIDE, (host.SPLIT_DIVIDER_HIT - 1.0) * 0.5, 0.0, (host.SPLIT_DIVIDER_HIT + 1.0) * 0.5, 0.0)
	host._divider.add_child(line)

static func build_resize_handles(host) -> void:
	var border:= OsTheme.RESIZE_BORDER
	host._add_resize_handle(Vector2i(0, -1), Control.PRESET_TOP_WIDE, Rect2(border, - border, - border * 2.0, border * 2.0), Control.CURSOR_VSIZE)
	host._add_resize_handle(Vector2i(0, 1), Control.PRESET_BOTTOM_WIDE, Rect2(border, - border, - border * 2.0, border * 2.0), Control.CURSOR_VSIZE)
	host._add_resize_handle(Vector2i(-1, 0), Control.PRESET_LEFT_WIDE, Rect2( - border, border, border * 2.0, - border * 2.0), Control.CURSOR_HSIZE)
	host._add_resize_handle(Vector2i(1, 0), Control.PRESET_RIGHT_WIDE, Rect2( - border, border, border * 2.0, - border * 2.0), Control.CURSOR_HSIZE)
	host._add_resize_handle(Vector2i(-1, -1), Control.PRESET_TOP_LEFT, Rect2( - border, - border, border * 2.0, border * 2.0), Control.CURSOR_FDIAGSIZE)
	host._add_resize_handle(Vector2i(1, 1), Control.PRESET_BOTTOM_RIGHT, Rect2( - border, - border, border * 2.0, border * 2.0), Control.CURSOR_FDIAGSIZE)
	host._add_resize_handle(Vector2i(1, -1), Control.PRESET_TOP_RIGHT, Rect2( - border, - border, border * 2.0, border * 2.0), Control.CURSOR_BDIAGSIZE)
	host._add_resize_handle(Vector2i(-1, 1), Control.PRESET_BOTTOM_LEFT, Rect2( - border, - border, border * 2.0, border * 2.0), Control.CURSOR_BDIAGSIZE)

static func add_resize_handle(host, direction: Vector2i, preset: int, insets: Rect2, cursor: int) -> void:
	var handle:= Control.new()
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
	handle.gui_input.connect(host._on_resize_gui_input.bind(direction))
	host.add_child(handle)

static func make_caption_button(host, icon_kind: String, tooltip: String, danger: bool) -> Button:
	var button:= Button.new()
	button.name = "Caption_" + icon_kind
	button.custom_minimum_size = host.CAPTION_SIZE
	button.tooltip_text = tooltip
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_stylebox_override("normal", OsTheme.flat(Color(0.0, 0.0, 0.0, 0.0), 0))
	button.add_theme_stylebox_override("focus", OsTheme.empty_style())
	if danger:
		var danger_style:= OsTheme.flat(OsTheme.DANGER, 0)
		danger_style.corner_radius_top_right = OsTheme.RADIUS_WINDOW
		button.add_theme_stylebox_override("hover", danger_style)
		button.add_theme_stylebox_override("pressed", OsTheme.flat(OsTheme.DANGER_PRESSED, 0))
	else:
		button.add_theme_stylebox_override("hover", OsTheme.flat(OsTheme.HOVER, 0))
		button.add_theme_stylebox_override("pressed", OsTheme.flat(OsTheme.PRESSED, 0))
	var icon: OsIcon = host._centered_icon(icon_kind, 16.0, OsTheme.TEXT)
	icon.name = "Icon"
	button.add_child(icon)
	host._caption_buttons.append(button)
	return button

static func centered_icon(kind: String, box: float, color: Color) -> OsIcon:
	var icon:= OsIcon.create(kind, box, color)
	OsTheme.anchor_to(icon, Control.PRESET_CENTER, - box * 0.5, - box * 0.5, box * 0.5, box * 0.5)
	return icon

static func make_frame_style(active: bool) -> StyleBoxFlat:
	var style:= OsTheme.flat(OsTheme.WINDOW_BODY, OsTheme.RADIUS_WINDOW, 1, OsTheme.STROKE_ACTIVE if active else OsTheme.STROKE)
	style.shadow_color = Color(0.01, 0.015, 0.03, 0.44 if active else 0.22)
	style.shadow_size = 28 if active else 16
	style.shadow_offset = Vector2(0, 10)
	return style

static func make_title_style(active: bool) -> StyleBoxFlat:
	var style:= OsTheme.flat(OsTheme.TITLE_ACTIVE if active else OsTheme.TITLE_INACTIVE, 0)
	style.corner_radius_top_left = OsTheme.RADIUS_WINDOW
	style.corner_radius_top_right = OsTheme.RADIUS_WINDOW
	return style

static func normalize_screen(screen: Control) -> void:
	screen.position = Vector2.ZERO
	screen.scale = Vector2.ONE
	screen.modulate = Color.WHITE
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.offset_left = 0.0
	screen.offset_top = 0.0
	screen.offset_right = 0.0
	screen.offset_bottom = 0.0
	for child in screen.get_children():
		var control:= child as Control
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

static func layout_pane(host, slot: Control, rect: Rect2, content_scale: float, screen: Control = null) -> void:
	var logical:= Vector2(
		minf(rect.size.x / content_scale, max_logical_width(host, screen)),
		rect.size.y / content_scale
	)
	slot.scale = Vector2(content_scale, content_scale)
	slot.size = logical
	slot.position = rect.position + Vector2((rect.size.x - logical.x * content_scale) * 0.5, 0.0)

static func max_logical_width(host, screen: Control) -> float:
	if screen != null and screen.has_method("get_max_logical_width"):
		return maxf(float(screen.call("get_max_logical_width")), host.CONTENT_MAX_LOGICAL_WIDTH)
	return host.CONTENT_MAX_LOGICAL_WIDTH

static func animate_to(host, rect: Rect2, duration: float = OsTheme.EASE_TIME) -> void:
	host._kill_geometry_tween()
	if duration <= 0.0:
		host.set_frame_rect(rect)
		return

	host._geometry_tween = OsTheme.tween(host)
	host._geometry_tween.tween_property(host, "position", rect.position, duration)
	host._geometry_tween.tween_property(host, "size", rect.size, duration)
	host._geometry_tween.finished.connect( func() -> void: host.geometry_changed.emit(host))

static func play_open(host, from_scale: float = 0.94) -> void:
	host.pivot_offset = host.size * 0.5
	host.scale = Vector2(from_scale, from_scale)
	host.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var tween:= OsTheme.tween(host)
	tween.tween_property(host, "scale", Vector2.ONE, OsTheme.EASE_TIME)
	tween.tween_property(host, "modulate:a", 1.0, OsTheme.EASE_TIME_FAST)

static func play_close(host) -> void:
	host.pivot_offset = host.size * 0.5
	var tween:= OsTheme.tween(host)
	tween.tween_property(host, "scale", Vector2(0.94, 0.94), OsTheme.EASE_TIME_FAST)
	tween.tween_property(host, "modulate:a", 0.0, OsTheme.EASE_TIME_FAST)
	await tween.finished

static func play_minimize(host, target: Vector2) -> void:
	host.is_minimized = true
	host._pre_minimize_position = host.position
	host.pivot_offset = host.size * 0.5
	var tween:= OsTheme.tween(host)
	tween.tween_property(host, "scale", Vector2(0.55, 0.55), OsTheme.EASE_TIME)
	tween.tween_property(host, "modulate:a", 0.0, OsTheme.EASE_TIME)
	tween.tween_property(host, "position", target - host.size * 0.275, OsTheme.EASE_TIME)
	await tween.finished
	host.visible = false

static func play_restore(host, from: Vector2) -> void:
	if not host.is_minimized:
		return

	host.is_minimized = false
	host.visible = true
	host.pivot_offset = host.size * 0.5
	host.scale = Vector2(0.55, 0.55)
	host.modulate = Color(1.0, 1.0, 1.0, 0.0)
	host.position = from - host.size * 0.275
	var tween:= OsTheme.tween(host)
	tween.tween_property(host, "scale", Vector2.ONE, OsTheme.EASE_TIME)
	tween.tween_property(host, "modulate:a", 1.0, OsTheme.EASE_TIME)
	tween.tween_property(host, "position", host._pre_minimize_position, OsTheme.EASE_TIME)

static func kill_geometry_tween(host) -> void:
	if host._geometry_tween != null and host._geometry_tween.is_valid():
		host._geometry_tween.kill()
	host._geometry_tween = null

static func apply_resize(host, delta: Vector2) -> void:
	var rect: Rect2 = host._resize_start_rect
	var new_position:= rect.position
	var new_size:= rect.size

	if host._resize_direction.x < 0:
		var width:= maxf(rect.size.x - delta.x, host.min_window_size.x)
		new_position.x = rect.position.x + (rect.size.x - width)
		new_size.x = width
	elif host._resize_direction.x > 0:
		new_size.x = maxf(rect.size.x + delta.x, host.min_window_size.x)

	if host._resize_direction.y < 0:
		var height:= maxf(rect.size.y - delta.y, host.min_window_size.y)
		new_position.y = rect.position.y + (rect.size.y - height)
		new_size.y = height
	elif host._resize_direction.y > 0:
		new_size.y = maxf(rect.size.y + delta.y, host.min_window_size.y)

	host.position = new_position
	host.size = new_size
	host.geometry_changed.emit(host)

static func set_active(host, active: bool) -> void:
	if host.is_active == active:
		return

	host.is_active = active
	host._frame.add_theme_stylebox_override("panel", host._make_frame_style(active))
	host._title_bar.add_theme_stylebox_override("panel", host._make_title_style(active))
	host._title_label.add_theme_color_override("font_color", OsTheme.TEXT if active else OsTheme.TEXT_DIM)

static func set_controls_locked(host, locked: bool) -> void:
	host._controls_locked = locked
	for button in host._caption_buttons:
		button.disabled = locked
		button.modulate.a = 0.35 if locked else 1.0
	if host._back_button != null:
		host._back_button.disabled = locked

static func set_maximized_state(host, maximized: bool) -> void:
	host.is_maximized = maximized
	if host._maximize_icon != null:
		host._maximize_icon.kind = "restore" if maximized else "maximize"
	if host._maximize_button != null:
		host._maximize_button.tooltip_text = OsTheme.tr_os("restore", "Restore") if maximized else OsTheme.tr_os("maximize", "Maximize")

static func set_empty_state(host, title: String, subtitle: String, icon: Texture2D) -> void:
	if host._empty_title != null:
		host._empty_title.text = title
	if host._empty_subtitle != null:
		host._empty_subtitle.text = subtitle
	if host._empty_icon != null:
		host._empty_icon.texture = icon

static func apply_appearance(host) -> void:
	var factor:= DesktopAppearanceSettings.scale_for("titles")
	host._title_bar.custom_minimum_size.y = DesktopAppearanceSettings.title_height()
	host._back_button.custom_minimum_size = Vector2(34.0, 44.0) * factor
	host._icon_rect.custom_minimum_size = Vector2(20, 20) * factor
	host._title_label.add_theme_font_size_override("font_size", clampi(roundi(16 * factor), 14, 22))
	for button in host._caption_buttons:
		button.custom_minimum_size = Vector2(44, 44) * factor
		var icon:= button.get_node_or_null("Icon") as Control
		if icon != null:
			icon.offset_left = -8 * factor
			icon.offset_top = -8 * factor
			icon.offset_right = 8 * factor
			icon.offset_bottom = 8 * factor
	host._apply_content_scale.call_deferred()

static func fit_minimum_to(host, available: Vector2) -> void:
	host.min_window_size = Vector2(
		minf(host.catalog_min_window_size.x, maxf(available.x, 1.0)),
		minf(host.catalog_min_window_size.y, maxf(available.y, 1.0))
	)
