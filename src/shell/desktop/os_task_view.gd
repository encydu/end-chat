class_name OsTaskView
extends Control






signal window_selected(app_id: String)
signal window_close_requested(app_id: String)
signal show_desktop_requested
signal dismissed

const CARD_SIZE: = Vector2(288.0, 208.0)
const PREVIEW_HEIGHT: = 162.0

var _scrim: ColorRect
var _center: CenterContainer
var _column: VBoxContainer
var _grid: GridContainer
var _empty: VBoxContainer

func _ready() -> void :
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	OsTheme.full_rect(self)
	_build()

func _build() -> void :
	_scrim = ColorRect.new()
	_scrim.name = "Scrim"
	_scrim.color = Color(0.02, 0.03, 0.05, 0.82)
	_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	OsTheme.full_rect(_scrim)
	_scrim.gui_input.connect(_on_scrim_input)
	add_child(_scrim)

	_center = CenterContainer.new()
	_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	OsTheme.full_rect(_center)
	_center.offset_top = DesktopAppearanceSettings.top_height()
	_center.offset_bottom = - (DesktopAppearanceSettings.dock_reserve())
	add_child(_center)

	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 22)
	_column.alignment = BoxContainer.ALIGNMENT_CENTER
	_center.add_child(_column)

	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 18)
	_grid.add_theme_constant_override("v_separation", 18)
	_column.add_child(_grid)

	_empty = VBoxContainer.new()
	_empty.alignment = BoxContainer.ALIGNMENT_CENTER
	_empty.add_theme_constant_override("separation", 8)
	_column.add_child(_empty)

	var empty_title: = OsTheme.label(OsTheme.tr_os("no_open_windows", "No open windows"), OsTheme.FONT_HEADING, OsTheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	empty_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_empty.add_child(empty_title)

	var empty_body: = OsTheme.label(OsTheme.tr_os("no_open_windows_hint", "Open an app from the Start menu or the taskbar."), OsTheme.FONT_SMALL, OsTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	empty_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_empty.add_child(empty_body)

	var desktop_button: = Button.new()
	desktop_button.text = OsTheme.tr_os("show_desktop", "Show desktop")
	desktop_button.custom_minimum_size = Vector2(190.0, 36.0)
	desktop_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	desktop_button.add_theme_font_size_override("font_size", OsTheme.FONT_SMALL)
	OsTheme.style_ghost_button(desktop_button, OsTheme.RADIUS_CTRL, OsTheme.TEXT, OsTheme.CARD_HOVER, OsTheme.PRESSED, OsTheme.CARD)
	desktop_button.pressed.connect( func() -> void :
		close()
		show_desktop_requested.emit()
	)
	_column.add_child(desktop_button)


func open(windows: Array) -> void :
	var capture: = await _capture_viewport()
	_rebuild(windows, capture)

	visible = true
	modulate.a = 0.0
	var tween: = OsTheme.tween(self)
	tween.tween_property(self, "modulate:a", 1.0, OsTheme.EASE_TIME)

func close() -> void :
	if not visible:
		return

	visible = false
	dismissed.emit()

func toggle(windows: Array) -> void :
	if visible:
		close()
	else:
		await open(windows)

func _capture_viewport() -> Dictionary:



	await get_tree().process_frame
	var viewport: = get_viewport()
	if viewport == null:
		return {}

	var texture: = viewport.get_texture()
	if texture == null:
		return {}

	var image: = texture.get_image()
	if image == null or image.is_empty():
		return {}

	var canvas_size: = get_viewport_rect().size
	var pixel_scale: = Vector2(
		float(image.get_width()) / maxf(canvas_size.x, 1.0), 
		float(image.get_height()) / maxf(canvas_size.y, 1.0)
	)
	return {"image": image, "scale": pixel_scale}

func _rebuild(windows: Array, capture: Dictionary) -> void :
	UiKit.clear(_grid)

	var count: = 0
	for entry in windows:
		var window: = entry as OsWindow
		if window == null or not is_instance_valid(window):
			continue

		_grid.add_child(_make_card(window, capture))
		count += 1

	_grid.columns = clampi(count, 1, 4)
	_grid.visible = count > 0
	_empty.visible = count == 0

func _make_card(window: OsWindow, capture: Dictionary) -> Control:
	var card: = Button.new()
	card.custom_minimum_size = CARD_SIZE
	card.tooltip_text = window.get_title()
	OsTheme.style_ghost_button(card, OsTheme.RADIUS_CARD, OsTheme.TEXT, OsTheme.CARD_HOVER, OsTheme.PRESSED, OsTheme.CARD)
	var app_id: = window.app_id
	card.pressed.connect( func() -> void :
		close()
		window_selected.emit(app_id)
	)

	var column: = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 0)
	OsTheme.full_rect(column)
	column.offset_left = 8.0
	column.offset_right = -8.0
	column.offset_top = 8.0
	column.offset_bottom = -8.0
	card.add_child(column)

	var preview: = TextureRect.new()
	preview.custom_minimum_size = Vector2(0.0, PREVIEW_HEIGHT)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.texture = _crop_preview(window, capture)
	column.add_child(preview)

	var footer: = HBoxContainer.new()
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.custom_minimum_size = Vector2(0.0, 28.0)
	footer.add_theme_constant_override("separation", 8)
	column.add_child(footer)

	var icon: = TextureRect.new()
	icon.texture = window.get_icon()
	icon.custom_minimum_size = Vector2(16.0, 16.0)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(icon)

	var title: = OsTheme.clipped_label(window.get_title(), OsTheme.FONT_SMALL, OsTheme.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(title)

	var close_button: = Button.new()
	close_button.custom_minimum_size = Vector2(24.0, 24.0)
	close_button.tooltip_text = OsTheme.tr_os("close", "Close")
	close_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	OsTheme.style_ghost_button(close_button, OsTheme.RADIUS_CTRL, OsTheme.TEXT, OsTheme.DANGER, OsTheme.DANGER_PRESSED)
	close_button.pressed.connect( func() -> void :
		window_close_requested.emit(app_id)
		close()
	)
	var close_icon: = OsIcon.create("close", 11.0, OsTheme.TEXT)
	OsTheme.anchor_to(close_icon, Control.PRESET_CENTER, -5.5, -5.5, 5.5, 5.5)
	close_button.add_child(close_icon)
	footer.add_child(close_button)
	return card

func _crop_preview(window: OsWindow, capture: Dictionary) -> Texture2D:
	if capture.is_empty():
		return null

	var image: Image = capture.get("image", null)
	var pixel_scale: Vector2 = capture.get("scale", Vector2.ONE)
	if image == null:
		return null

	var rect: = Rect2i(
		Vector2i((window.position * pixel_scale).round()), 
		Vector2i((window.size * pixel_scale).round())
	)
	rect = rect.intersection(Rect2i(Vector2i.ZERO, Vector2i(image.get_width(), image.get_height())))
	if rect.size.x < 4 or rect.size.y < 4:
		return null

	return ImageTexture.create_from_image(image.get_region(rect))

func _on_scrim_input(event: InputEvent) -> void :
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		close()
