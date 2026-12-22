extends Control













signal finished
signal app_open_requested(app_id: String)
signal app_close_requested(app_id: String)

const MascotTutorialScript = preload("res://src/onboarding/mascot_tutorial.gd")
const EndChatTheme = preload("res://src/presentation/endchat_theme.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")
const DisplayMode = preload("res://src/onboarding/ui_mode.gd")

const SCRIM_COLOR: = Color(0.02, 0.02, 0.05, 0.72)
const SPOT_PADDING: = 14.0
const SPOT_RADIUS: = 18.0
const SPOT_LINE: = 3.0
const SPOT_COLOR: = Color(0.62, 0.36, 0.98, 1.0)
const BUBBLE_BG: = Color(0.12, 0.11, 0.16, 0.97)
const BUBBLE_BORDER: = Color(0.62, 0.36, 0.98, 0.85)



const MASCOT_HEIGHT_RATIO: = 0.62
const MASCOT_MIN_HEIGHT: = 420.0
const MASCOT_MAX_HEIGHT: = 900.0
const BUBBLE_MAX_WIDTH: = 720.0





const MASCOT_PHONE_HEIGHT_RATIO: = 0.3
const MASCOT_PHONE_MIN_HEIGHT: = 260.0
const MASCOT_PHONE_MAX_HEIGHT: = 520.0
const MASCOT_PHONE_MAX_WIDTH_RATIO: = 0.46
const BUBBLE_PHONE_MAX_WIDTH: = 560.0



const TYPE_SPEED: = 62.0

var _index: = -1
var _steps: Array = []
var _spot_rects: Array = []
var _spot_apps: Array = []
var _spot_node_names: Array = []



var _spot_nodes: Dictionary = {}
var _typing: = false
var _typed: = 0.0

var _mascot: TextureRect
var _bubble: PanelContainer
var _bubble_label: RichTextLabel
var _hint_label: Label
var _skip_button: Button
var _icon_source: Node




var _applied_unit: = 0.0

func _ready() -> void :
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 600
	set_process(false)
	_build()



func start(icon_source: Node) -> void :
	start_steps(icon_source, MascotTutorialScript.get_steps())




func start_steps(icon_source: Node, steps: Array) -> void :
	_icon_source = icon_source
	_steps = steps
	if _steps.is_empty():
		finished.emit()
		return

	visible = true
	set_process(true)
	_index = -1
	_advance()

func _build() -> void :
	_mascot = TextureRect.new()
	_mascot.name = "Mascot"
	_mascot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mascot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mascot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_mascot)

	_bubble = PanelContainer.new()
	_bubble.name = "Bubble"
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bubble_style: = StyleBoxFlat.new()
	bubble_style.bg_color = BUBBLE_BG
	bubble_style.border_color = BUBBLE_BORDER
	bubble_style.set_border_width_all(2)
	bubble_style.set_corner_radius_all(22)
	bubble_style.set_content_margin_all(26)
	bubble_style.shadow_color = Color(0, 0, 0, 0.5)
	bubble_style.shadow_size = 18
	_bubble.add_theme_stylebox_override("panel", bubble_style)
	add_child(_bubble)

	var column: = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 12)
	_bubble.add_child(column)

	var name_label: = Label.new()
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.text = _text("mascot.name", "Nova")
	name_label.add_theme_color_override("font_color", SPOT_COLOR)
	name_label.add_theme_font_size_override("font_size", 26)
	column.add_child(name_label)

	_bubble_label = RichTextLabel.new()
	_bubble_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble_label.bbcode_enabled = false
	_bubble_label.fit_content = true
	_bubble_label.scroll_active = false
	_bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble_label.custom_minimum_size = Vector2(BUBBLE_MAX_WIDTH, 0)
	_bubble_label.add_theme_color_override("default_color", Color.WHITE)
	_bubble_label.add_theme_font_size_override("normal_font_size", 30)
	column.add_child(_bubble_label)

	_hint_label = Label.new()
	_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_label.text = _text("mascot.hint", "Click to continue")
	_hint_label.add_theme_color_override("font_color", Color("c9c7d3"))
	_hint_label.add_theme_font_size_override("font_size", 21)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(_hint_label)

	_skip_button = Button.new()
	_skip_button.name = "SkipButton"
	_skip_button.text = _text("mascot.skip", "Skip")
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.custom_minimum_size = Vector2(160, 56)
	_skip_button.add_theme_font_size_override("font_size", 24)
	EndChatTheme.apply_control_button(_skip_button)
	_skip_button.pressed.connect(_finish)
	add_child(_skip_button)

func _process(delta: float) -> void :
	if _typing:
		_typed += delta * TYPE_SPEED
		var total: = _bubble_label.get_total_character_count()
		_bubble_label.visible_characters = int(_typed)
		if _typed >= float(total):
			_typing = false
			_bubble_label.visible_characters = -1

	_refresh_spot_rects()
	_layout()
	queue_redraw()



func _gui_input(event: InputEvent) -> void :
	if not (event is InputEventMouseButton):
		return

	var mouse_event: = event as InputEventMouseButton
	if mouse_event.button_index != MOUSE_BUTTON_LEFT or not mouse_event.pressed:
		return

	accept_event()

	if _typing:
		_typing = false
		_bubble_label.visible_characters = -1
		return

	_advance()

func _advance() -> void :
	_index += 1
	if _index >= _steps.size():
		_finish()
		return

	var step: Dictionary = _steps[_index]

	var close_app: = str(step.get("close", "")).strip_edges()
	if not close_app.is_empty():
		app_close_requested.emit(close_app)



	var step_apps: Variant = step.get("apps", [])
	if _icon_source != null and _icon_source.has_method("focus_app_icons")\
	and typeof(step_apps) == TYPE_ARRAY and not (step_apps as Array).is_empty():
		_icon_source.call("focus_app_icons", step_apps)

	var open_app: = str(step.get("open", "")).strip_edges()
	if not open_app.is_empty():
		app_open_requested.emit(open_app)

	_mascot.texture = load(MascotTutorialScript.get_pose_path(str(step.get("pose", ""))))
	_bubble_label.text = _translate_step(step)
	_bubble_label.visible_characters = 0
	_typed = 0.0
	_typing = true
	_spot_apps = step.get("apps", [])
	_spot_node_names = step.get("nodes", [])
	_spot_nodes.clear()
	_refresh_spot_rects()
	_layout()

func _finish() -> void :
	set_process(false)
	visible = false
	_spot_rects = []
	_spot_apps = []
	_spot_node_names = []
	_spot_nodes.clear()
	finished.emit()



func _refresh_spot_rects() -> void :
	var rects: = _collect_spot_rects(_spot_apps)
	rects.append_array(_collect_node_rects(_spot_node_names))
	_spot_rects = rects






func _collect_spot_rects(app_ids) -> Array:
	var rects: = []
	if _icon_source == null or typeof(app_ids) != TYPE_ARRAY:
		return rects

	var nodes: Dictionary = _icon_source.get("app_nodes")
	if nodes == null:
		return rects

	for app_id in app_ids:
		var node = nodes.get(str(app_id))
		if node == null or not (node is Control):
			continue

		var tile: Control = node
		if not tile.is_visible_in_tree():
			continue

		rects.append(tile.get_global_rect().grow(SPOT_PADDING))
	return rects




func _collect_node_rects(node_names) -> Array:
	var rects: = []
	if typeof(node_names) != TYPE_ARRAY:
		return rects

	for raw_name in node_names:
		var node_name: = str(raw_name)
		var found: Control = _spot_nodes.get(node_name)
		if found == null or not is_instance_valid(found):
			found = _find_named_control(get_tree().root, node_name)
			if found == null:
				continue
			_spot_nodes[node_name] = found

		if not found.is_visible_in_tree():
			continue

		rects.append(found.get_global_rect().grow(SPOT_PADDING * 0.6))
	return rects

func _find_named_control(node: Node, target: String) -> Control:
	if node.name == target and node is Control:
		return node as Control

	for child in node.get_children():
		var found: = _find_named_control(child, target)
		if found != null:
			return found

	return null

func _draw() -> void :
	var screen: = Rect2(Vector2.ZERO, size)
	if _spot_rects.is_empty():
		draw_rect(screen, SCRIM_COLOR)
		return



	var hole: Rect2 = _spot_rects[0]
	for index in range(1, _spot_rects.size()):
		hole = hole.merge(_spot_rects[index])
	hole = hole.intersection(screen)

	draw_rect(Rect2(0.0, 0.0, size.x, hole.position.y), SCRIM_COLOR)
	draw_rect(Rect2(0.0, hole.end.y, size.x, size.y - hole.end.y), SCRIM_COLOR)
	draw_rect(Rect2(0.0, hole.position.y, hole.position.x, hole.size.y), SCRIM_COLOR)
	draw_rect(Rect2(hole.end.x, hole.position.y, size.x - hole.end.x, hole.size.y), SCRIM_COLOR)


	draw_rect(hole.grow(4.0), Color(SPOT_COLOR.r, SPOT_COLOR.g, SPOT_COLOR.b, 0.22), false, SPOT_LINE * 3.0)
	draw_rect(hole, SPOT_COLOR, false, SPOT_LINE)



func _layout() -> void :
	if _mascot == null or _mascot.texture == null:
		return



	var area: = _stage_rect()
	var phone: = DisplayMode.is_phone()



	var unit: = clampf(area.size.x / 720.0, 1.0, 2.4) if phone else 1.0
	_apply_unit(unit)

	var mascot_height: = clampf(
		area.size.y * (MASCOT_PHONE_HEIGHT_RATIO if phone else MASCOT_HEIGHT_RATIO), 
		(MASCOT_PHONE_MIN_HEIGHT * unit) if phone else MASCOT_MIN_HEIGHT, 
		(MASCOT_PHONE_MAX_HEIGHT * unit) if phone else MASCOT_MAX_HEIGHT
	)
	var texture_size: = _mascot.texture.get_size()
	var aspect: = texture_size.x / maxf(texture_size.y, 1.0)
	var mascot_width: = mascot_height * aspect

	var width_limit: = area.size.x * MASCOT_PHONE_MAX_WIDTH_RATIO
	if phone and mascot_width > width_limit:
		mascot_width = width_limit
		mascot_height = mascot_width / maxf(aspect, 0.01)




	var overhang: = 0.0 if phone else mascot_width * 0.06
	_mascot.size = Vector2(mascot_width, mascot_height)
	_mascot.position = Vector2(
		area.position.x + area.size.x - mascot_width + overhang, 
		area.position.y + area.size.y - mascot_height
	)

	_bubble_label.custom_minimum_size = Vector2(
		minf((BUBBLE_PHONE_MAX_WIDTH * unit) if phone else BUBBLE_MAX_WIDTH, maxf(area.size.x - 96.0, 240.0)), 
		0.0
	)
	_bubble.reset_size()
	var bubble_size: = _bubble.size


	var beside: = area.size.x - mascot_width - bubble_size.x > 24.0
	var bubble_x: = _mascot.position.x - bubble_size.x + mascot_width * 0.04 if beside else area.position.x + (area.size.x - bubble_size.x) * 0.5
	var bubble_y: = _mascot.position.y + mascot_height * 0.12 if beside else _mascot.position.y - bubble_size.y - 16.0
	_bubble.position = Vector2(
		clampf(bubble_x, area.position.x + 24.0, maxf(area.end.x - bubble_size.x - 24.0, area.position.x + 24.0)), 
		clampf(bubble_y, area.position.y + 24.0, maxf(area.end.y - bubble_size.y - 24.0, area.position.y + 24.0))
	)

	_skip_button.reset_size()
	_skip_button.position = Vector2(area.end.x - _skip_button.size.x - 28.0, area.position.y + 28.0)




func _apply_unit(unit: float) -> void :
	if absf(unit - _applied_unit) < 0.01:
		return
	_applied_unit = unit

	_bubble_label.add_theme_font_size_override("normal_font_size", int(round(30.0 * unit)))
	_hint_label.add_theme_font_size_override("font_size", int(round(21.0 * unit)))
	var name_label: = _bubble_label.get_parent().get_child(0) as Label
	if name_label != null:
		name_label.add_theme_font_size_override("font_size", int(round(26.0 * unit)))
	(_bubble_label.get_parent() as VBoxContainer).add_theme_constant_override("separation", int(round(12.0 * unit)))

	var bubble_style: = StyleBoxFlat.new()
	bubble_style.bg_color = BUBBLE_BG
	bubble_style.border_color = BUBBLE_BORDER
	bubble_style.set_border_width_all(int(round(2.0 * unit)))
	bubble_style.set_corner_radius_all(int(round(22.0 * unit)))
	bubble_style.set_content_margin_all(26.0 * unit)
	bubble_style.shadow_color = Color(0, 0, 0, 0.5)
	bubble_style.shadow_size = int(round(18.0 * unit))
	_bubble.add_theme_stylebox_override("panel", bubble_style)

	_skip_button.custom_minimum_size = Vector2(160.0 * unit, 56.0 * unit)
	_skip_button.add_theme_font_size_override("font_size", int(round(24.0 * unit)))



func _stage_rect() -> Rect2:
	var parent: = get_parent()
	if parent != null and parent.has_method("get_phone_device_rect"):
		var device: Rect2 = parent.call("get_phone_device_rect")
		if device.size.x > 1.0 and device.size.y > 1.0:
			return device
	return Rect2(Vector2.ZERO, size)

func _text(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)

func _translate_step(step: Dictionary) -> String:
	var step_id: = str(step.get("id", "")).strip_edges()
	return _text("mascot.step.%s" % step_id, str(step.get("text", "")))
