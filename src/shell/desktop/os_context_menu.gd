class_name OsContextMenu
extends Control









const ITEM_HEIGHT: = 30.0
const MIN_WIDTH: = 190.0
const ICON_SIZE: = 18.0

var _panel: PanelContainer
var _column: VBoxContainer

static func open(host: Control, at: Vector2) -> OsContextMenu:
	var menu: = OsContextMenu.new()
	menu.name = "ContextMenu"
	host.add_child(menu)
	menu.move_to_front()
	menu.set_meta("at", at)
	return menu

func _ready() -> void :
	OsTheme.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_STOP

	gui_input.connect(_on_veil_input)
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", OsTheme.elevated(DesktopAppearanceSettings.color(OsTheme.FLYOUT), OsTheme.RADIUS_FLYOUT, 18))
	add_child(_panel)
	var margin: = UiKit.pad(_panel, 5, 5, 5, 5)
	_column = VBoxContainer.new()
	_column.name = "Items"
	_column.add_theme_constant_override("separation", 1)
	margin.add_child(_column)
	_panel.custom_minimum_size = Vector2(MIN_WIDTH, 0.0)


	call_deferred("_place")



func add_item(text: String, action: Callable, icon: Texture2D = null, enabled: bool = true) -> Button:
	var button: = Button.new()
	button.name = "Item_" + text.to_snake_case()
	button.custom_minimum_size = Vector2(0.0, ITEM_HEIGHT)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.disabled = not enabled
	button.text = text
	button.add_theme_font_size_override("font_size", OsTheme.FONT_BODY)
	OsTheme.style_ghost_button(button, OsTheme.RADIUS_CTRL)
	var normal: = OsTheme.flat(Color(0, 0, 0, 0), OsTheme.RADIUS_CTRL)
	var pad_left: = 10.0 + (ICON_SIZE + 8.0 if icon != null else 0.0)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style: StyleBoxFlat = button.get_theme_stylebox(state).duplicate() if button.get_theme_stylebox(state) is StyleBoxFlat else normal.duplicate()
		style.content_margin_left = pad_left
		style.content_margin_right = 14.0
		button.add_theme_stylebox_override(state, style)
	if icon != null:
		var picture: = TextureRect.new()
		picture.texture = icon
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.set_anchors_preset(Control.PRESET_CENTER_LEFT)
		picture.offset_left = 9.0
		picture.offset_right = 9.0 + ICON_SIZE
		picture.offset_top = - ICON_SIZE * 0.5
		picture.offset_bottom = ICON_SIZE * 0.5
		picture.modulate = Color(1, 1, 1, 1.0 if enabled else 0.4)
		button.add_child(picture)
	button.pressed.connect( func() -> void :
		close()
		if action.is_valid():
			action.call())
	_column.add_child(button)
	return button

func add_separator() -> void :
	var wrapper: = MarginContainer.new()
	wrapper.add_theme_constant_override("margin_top", 4)
	wrapper.add_theme_constant_override("margin_bottom", 4)
	wrapper.add_theme_constant_override("margin_left", 6)
	wrapper.add_theme_constant_override("margin_right", 6)
	wrapper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrapper.add_child(OsTheme.separator(false, OsTheme.STROKE_STRONG))
	_column.add_child(wrapper)


func add_heading(text: String) -> void :
	var label: = OsTheme.label(text.to_upper(), OsTheme.FONT_SMALL - 1, OsTheme.TEXT_FAINT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wrapper: = MarginContainer.new()
	wrapper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrapper.add_theme_constant_override("margin_left", 10)
	wrapper.add_theme_constant_override("margin_right", 10)
	wrapper.add_theme_constant_override("margin_top", 6)
	wrapper.add_theme_constant_override("margin_bottom", 2)
	wrapper.add_child(label)
	_column.add_child(wrapper)

func item_count() -> int:
	return _column.get_child_count()




func _place() -> void :
	var at: Vector2 = get_meta("at", Vector2.ZERO)
	var wanted: = _panel.get_combined_minimum_size()
	var bounds: = size
	var pos: = at - global_position
	if pos.y + wanted.y > bounds.y - 8.0:
		pos.y = pos.y - wanted.y
	if pos.x + wanted.x > bounds.x - 8.0:
		pos.x = bounds.x - 8.0 - wanted.x
	pos.x = maxf(pos.x, 8.0)
	pos.y = maxf(pos.y, 8.0)
	_panel.position = pos
	_panel.size = wanted

	_panel.pivot_offset = Vector2(0.0, wanted.y if at.y - global_position.y > pos.y else 0.0)
	_panel.scale = Vector2(0.96, 0.96)
	_panel.modulate.a = 0.0
	var tween: = create_tween().set_parallel(true)
	tween.tween_property(_panel, "scale", Vector2.ONE, 0.1).set_ease(Tween.EASE_OUT)
	tween.tween_property(_panel, "modulate:a", 1.0, 0.1)

func _on_veil_input(event: InputEvent) -> void :
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		accept_event()
		close()

func _unhandled_input(event: InputEvent) -> void :
	if event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()

func close() -> void :
	if is_queued_for_deletion():
		return
	queue_free()
