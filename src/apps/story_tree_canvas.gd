extends Control
const EndChatTheme = preload("res://src/presentation/endchat_theme.gd")

signal node_selected(node_id: String)
signal zoom_changed

const StoryMapData = preload("res://src/domain/story_map_data.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")

const MIN_ZOOM:= 0.14
const START_ZOOM:= 0.62
const MAX_ZOOM:= 2.2
const ZOOM_STEP:= 1.25
const WHEEL_ZOOM:= 1.12
const DRAG_THRESHOLD:= 10.0
const PAN_STEP:= 160.0
const FOCUS_MARGIN_X:= 140.0
const FOCUS_PADDING:= 40.0

const GRID_STEP:= 80.0
const GRID_COLOR:= Color(1.0, 1.0, 1.0, 0.045)
const GRID_STRONG_COLOR:= Color(1.0, 1.0, 1.0, 0.09)
const BACKDROP:= EndChatTheme.SURFACE_GROUPED

const CARD_RADIUS:= 20
const CARD_BG:= EndChatTheme.SURFACE_RAISED
const CARD_SHADOW:= Color(0.0, 0.0, 0.0, 0.45)
const TITLE_COLOR:= EndChatTheme.LABEL
const SUBTITLE_COLOR:= EndChatTheme.LABEL_TERTIARY
const SELECTION_COLOR:= EndChatTheme.BLUE_TEXT

const EDGE_CHOICE:= EndChatTheme.ORANGE
const EDGE_ROUTE:= EndChatTheme.LABEL_QUATERNARY
const EDGE_CONDITION:= EndChatTheme.PURPLE
const EDGE_DAY:= EndChatTheme.INDIGO
const EDGE_WIDTH:= 3.0

const KIND_COLORS:= {
	"start": Color(0.0, 0.478, 1.0, 1.0),
	"choice": Color(1.0, 0.584, 0.0, 1.0),
	"ending": Color(1.0, 0.231, 0.188, 1.0),
	"idle": Color(0.68, 0.68, 0.7, 1.0),
	"normal": Color(0.204, 0.78, 0.349, 1.0),
}

var tree: Dictionary = {}
var zoom:= 0.7
var offset:= Vector2.ZERO
var selected_node_id:= ""

var _dragging:= false
var _drag_distance:= 0.0
var _last_drag_position:= Vector2.ZERO
var _pending_focus_start:= false

func set_tree(new_tree: Dictionary) -> void:
	tree = new_tree
	selected_node_id = ""
	queue_redraw()

func get_zoom_percent() -> int:
	return int(round(zoom * 100.0))

func zoom_in() -> void:
	_zoom_around(size * 0.5, ZOOM_STEP)

func zoom_out() -> void:
	_zoom_around(size * 0.5, 1.0 / ZOOM_STEP)

func fit_to_view() -> void:
	var bounds:= _tree_bounds()
	if bounds.size.x <= 0.0 or bounds.size.y <= 0.0 or size.x <= 0.0 or size.y <= 0.0:
		return

	var inset_top:= 120.0
	var inset_bottom:= 60.0
	var inset_left:= 40.0
	var inset_right:= 140.0
	var usable:= Vector2(size.x - inset_left - inset_right, size.y - inset_top - inset_bottom)
	if usable.x <= 0.0 or usable.y <= 0.0:
		return

	zoom = clampf(minf(usable.x / bounds.size.x, usable.y / bounds.size.y), MIN_ZOOM, MAX_ZOOM)
	var usable_center:= Vector2(inset_left + usable.x * 0.5, inset_top + usable.y * 0.5)
	offset = usable_center - bounds.get_center() * zoom
	queue_redraw()
	zoom_changed.emit()

func focus_on_start() -> void:
	if not is_inside_tree() or not is_visible_in_tree() or size.x <= 0.0 or size.y <= 0.0:
		_pending_focus_start = true
		return
	_pending_focus_start = false

	var start_node:= _start_node()
	if start_node.is_empty():
		fit_to_view()
		return

	zoom = clampf(START_ZOOM, MIN_ZOOM, MAX_ZOOM)
	var node_position:= Vector2(float(start_node.get("x", 0.0)), float(start_node.get("y", 0.0)))
	var node_center:= node_position + Vector2(StoryMapData.NODE_WIDTH, StoryMapData.NODE_HEIGHT) * 0.5
	var margin_x:= minf(FOCUS_MARGIN_X, maxf(24.0, size.x * 0.12))
	offset = Vector2(
		margin_x - node_position.x * zoom,
		size.y * 0.5 - node_center.y * zoom
	)
	queue_redraw()
	zoom_changed.emit()

func _start_node() -> Dictionary:
	var nodes: Dictionary = tree.get("nodes", {})
	var start_id:= str(tree.get("start_id", ""))
	if nodes.has(start_id) and typeof(nodes[start_id]) == TYPE_DICTIONARY:
		return nodes[start_id]
	var best: Dictionary = {}
	var best_position:= Vector2(INF, INF)
	for node in nodes.values():
		if typeof(node) != TYPE_DICTIONARY or str(node.get("kind", "")) != "start":
			continue
		var position:= Vector2(float(node.get("x", 0.0)), float(node.get("y", 0.0)))
		if position.y < best_position.y or (is_equal_approx(position.y, best_position.y) and position.x < best_position.x):
			best_position = position
			best = node
	return best

func _ready() -> void:
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	resized.connect(_on_resized)
	visibility_changed.connect(_on_visibility_changed)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

	set_meta("ec_owns_drag", true)

func _on_resized() -> void:
	queue_redraw()
	if _pending_focus_start:
		focus_on_start()

func _on_visibility_changed() -> void:
	if _pending_focus_start and is_visible_in_tree():
		focus_on_start()
		grab_focus()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey:
		if _handle_key(event as InputEventKey):
			accept_event()
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_zoom_around(event.position, WHEEL_ZOOM)
			accept_event()
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_zoom_around(event.position, 1.0 / WHEEL_ZOOM)
			accept_event()
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if not has_focus():
					grab_focus()
				_dragging = true
				_drag_distance = 0.0
				_last_drag_position = event.position
			else:
				_dragging = false

				if _drag_distance <= DRAG_THRESHOLD:
					_select_at(event.position)
			accept_event()
			return

	if event is InputEventMouseMotion and _dragging:
		var delta: Vector2 = event.position - _last_drag_position
		_last_drag_position = event.position
		_drag_distance += delta.length()
		offset += delta
		queue_redraw()
		accept_event()
		return

	if event is InputEventMagnifyGesture:
		_zoom_around(event.position, event.factor)
		accept_event()
		return

	if event is InputEventPanGesture:
		offset -= event.delta * 24.0
		queue_redraw()
		accept_event()

func _handle_key(event: InputEventKey) -> bool:
	if not event.pressed:
		return false
	if event.is_action_pressed("ui_left", true):
		offset.x += PAN_STEP
		queue_redraw()
		return true
	if event.is_action_pressed("ui_right", true):
		offset.x -= PAN_STEP
		queue_redraw()
		return true
	if event.is_action_pressed("ui_up", true):
		offset.y += PAN_STEP
		queue_redraw()
		return true
	if event.is_action_pressed("ui_down", true):
		offset.y -= PAN_STEP
		queue_redraw()
		return true
	if event.is_action_pressed("ui_accept"):
		_select_relative(1)
		return true
	if event.is_action_pressed("ui_cancel"):
		if not selected_node_id.is_empty():
			selected_node_id = ""
			queue_redraw()
			node_selected.emit("")
		return true
	if event.keycode == KEY_EQUAL or event.keycode == KEY_PLUS or event.keycode == KEY_KP_ADD:
		zoom_in()
		return true
	if event.keycode == KEY_MINUS or event.keycode == KEY_KP_SUBTRACT:
		zoom_out()
		return true
	return false

func _select_relative(step: int) -> void:
	var nodes: Dictionary = tree.get("nodes", {})
	if nodes.is_empty():
		return

	if selected_node_id.is_empty():
		var start_node:= _start_node()
		if not start_node.is_empty():
			_select_node(str(start_node.get("id", "")))
			return

	var order: Array = []
	for node_id in nodes.keys():
		var node = nodes[node_id]
		if typeof(node) != TYPE_DICTIONARY:
			continue
		order.append([Vector2(float(node.get("x", 0.0)), float(node.get("y", 0.0))), str(node_id)])
	if order.is_empty():
		return
	order.sort_custom(func(left: Array, right: Array) -> bool:
		var left_position: Vector2 = left[0]
		var right_position: Vector2 = right[0]
		if not is_equal_approx(left_position.x, right_position.x):
			return left_position.x < right_position.x
		return left_position.y < right_position.y
	)

	var index:= -1
	for position in range(order.size()):
		if str(order[position][1]) == selected_node_id:
			index = position
			break
	var next_index:= 0 if index < 0 else posmod(index + step, order.size())
	_select_node(str(order[next_index][1]))

func _select_node(node_id: String) -> void:
	var nodes: Dictionary = tree.get("nodes", {})
	var node = nodes.get(node_id, null)
	if typeof(node) != TYPE_DICTIONARY:
		return

	selected_node_id = node_id
	var node_center:= Vector2(float(node.get("x", 0.0)), float(node.get("y", 0.0))) + Vector2(StoryMapData.NODE_WIDTH, StoryMapData.NODE_HEIGHT) * 0.5
	var screen_center:= offset + node_center * zoom
	if not Rect2(Vector2.ZERO, size).grow( - FOCUS_PADDING).has_point(screen_center):
		offset = size * 0.5 - node_center * zoom
	queue_redraw()
	node_selected.emit(node_id)

func _zoom_around(anchor: Vector2, factor: float) -> void:
	var new_zoom:= clampf(zoom * factor, MIN_ZOOM, MAX_ZOOM)
	if is_equal_approx(new_zoom, zoom):
		return

	var world_anchor:= (anchor - offset) / zoom
	zoom = new_zoom
	offset = anchor - world_anchor * zoom
	queue_redraw()
	zoom_changed.emit()

func _select_at(screen_position: Vector2) -> void:
	var world_position:= (screen_position - offset) / zoom
	var nodes: Dictionary = tree.get("nodes", {})
	for node in nodes.values():
		var rect:= Rect2(
			Vector2(float(node.get("x", 0.0)), float(node.get("y", 0.0))),
			Vector2(StoryMapData.NODE_WIDTH, StoryMapData.NODE_HEIGHT)
		)
		if rect.has_point(world_position):
			selected_node_id = str(node.get("id", ""))
			queue_redraw()
			node_selected.emit(selected_node_id)
			return

	selected_node_id = ""
	queue_redraw()
	node_selected.emit("")

func _tree_bounds() -> Rect2:
	var nodes: Dictionary = tree.get("nodes", {})
	if nodes.is_empty():
		return Rect2()

	var minimum:= Vector2(INF, INF)
	var maximum:= Vector2( - INF, - INF)
	for node in nodes.values():
		var position:= Vector2(float(node.get("x", 0.0)), float(node.get("y", 0.0)))
		minimum = minimum.min(position)
		maximum = maximum.max(position + Vector2(StoryMapData.NODE_WIDTH, StoryMapData.NODE_HEIGHT))

	return Rect2(minimum, maximum - minimum)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACKDROP, true)
	_draw_grid()

	draw_set_transform(offset, 0.0, Vector2(zoom, zoom))
	_draw_edges()
	_draw_nodes()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if has_focus():
		draw_rect(Rect2(Vector2(2.0, 2.0), size - Vector2(4.0, 4.0)), EndChatTheme.INDIGO, false, 3.0)

func _draw_grid() -> void:
	var step:= GRID_STEP * zoom
	while step < 26.0:
		step *= 2.0
	while step > 190.0:
		step *= 0.5

	var start_x:= fposmod(offset.x, step)
	var x:= start_x - step
	while x <= size.x:
		var strong:= int(round((x - offset.x) / step)) % 5 == 0
		draw_line(Vector2(x, 0.0), Vector2(x, size.y), GRID_STRONG_COLOR if strong else GRID_COLOR, 1.0)
		x += step

	var y:= fposmod(offset.y, step) - step
	while y <= size.y:
		var strong_row:= int(round((y - offset.y) / step)) % 5 == 0
		draw_line(Vector2(0.0, y), Vector2(size.x, y), GRID_STRONG_COLOR if strong_row else GRID_COLOR, 1.0)
		y += step

func _draw_edges() -> void:
	var nodes: Dictionary = tree.get("nodes", {})
	var font:= ThemeDB.get_fallback_font()
	var pending_labels:= []

	for edge in tree.get("edges", []):
		if typeof(edge) != TYPE_DICTIONARY:
			continue
		var from_node = nodes.get(str(edge.get("from", "")), null)
		var to_node = nodes.get(str(edge.get("to", "")), null)
		if typeof(from_node) != TYPE_DICTIONARY or typeof(to_node) != TYPE_DICTIONARY:
			continue

		var from_x:= float(from_node.get("x", 0.0))
		var to_x:= float(to_node.get("x", 0.0))
		# Snake-band layout lets a branch run right-to-left; attach the curve on
		# the side that faces the target so the arrow enters the card correctly.
		var to_left:= to_x < from_x
		var start:= Vector2(
			from_x + (0.0 if to_left else StoryMapData.NODE_WIDTH),
			float(from_node.get("y", 0.0)) + StoryMapData.NODE_HEIGHT * 0.5
		)
		var end:= Vector2(
			to_x + (StoryMapData.NODE_WIDTH if to_left else 0.0),
			float(to_node.get("y", 0.0)) + StoryMapData.NODE_HEIGHT * 0.5
		)

		var kind:= str(edge.get("kind", "route"))
		var color:= EDGE_CHOICE if kind == "choice" else (EDGE_CONDITION if kind == "condition" else (EDGE_DAY if kind == "day" else EDGE_ROUTE))
		var highlighted:= selected_node_id != "" and (str(edge.get("from", "")) == selected_node_id or str(edge.get("to", "")) == selected_node_id)
		if selected_node_id != "" and not highlighted:
			color = Color(color.r, color.g, color.b, 0.28)

		_draw_branch(start, end, color, EDGE_WIDTH * (1.5 if highlighted else 1.0))

		var label:= str(edge.get("label", ""))
		if not label.is_empty() and zoom >= 0.5:

			pending_labels.append([start.lerp(end, 0.66), label, color])

	for entry in pending_labels:
		var anchor: Vector2 = entry[0]
		var text: String = entry[1]
		var tint: Color = entry[2]
		var trimmed:= text if text.length() <= 26 else text.substr(0, 24) + "…"
		var text_size:= font.get_string_size(trimmed, HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
		var pill:= Rect2(anchor - Vector2(text_size.x * 0.5 + 12.0, 20.0), text_size + Vector2(24.0, 12.0))
		var pill_style:= StyleBoxFlat.new()
		pill_style.bg_color = EndChatTheme.SURFACE_RAISED
		pill_style.border_color = Color(tint.r, tint.g, tint.b, 0.55)
		pill_style.set_border_width_all(1)
		pill_style.set_corner_radius_all(9)
		draw_style_box(pill_style, pill)
		draw_string(font, anchor + Vector2( - text_size.x * 0.5, 0.0), trimmed, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.28, 0.28, 0.3, 1.0))

func _draw_branch(start: Vector2, end: Vector2, color: Color, width: float) -> void:
	var control_distance:= maxf(absf(end.x - start.x) * 0.45, 50.0)
	var travel:= 1.0 if end.x >= start.x else -1.0
	var points:= PackedVector2Array()
	var steps:= 18
	for index in range(steps + 1):
		var t:= float(index) / float(steps)
		points.append(
			start.bezier_interpolate(
				start + Vector2(control_distance * travel, 0.0),
				end - Vector2(control_distance * travel, 0.0),
				end,
				t
			)
		)
	draw_polyline(points, color, width, true)

	var direction:= (points[points.size() - 1] - points[points.size() - 2]).normalized()
	var perpendicular:= Vector2( - direction.y, direction.x)
	var tip:= end
	draw_colored_polygon(
		PackedVector2Array([
			tip,
			tip - direction * 14.0 + perpendicular * 7.0,
			tip - direction * 14.0 - perpendicular * 7.0,
		]),
		color
	)

func _draw_nodes() -> void:
	var font:= ThemeDB.get_fallback_font()
	var nodes: Dictionary = tree.get("nodes", {})

	for node in nodes.values():
		var rect:= Rect2(
			Vector2(float(node.get("x", 0.0)), float(node.get("y", 0.0))),
			Vector2(StoryMapData.NODE_WIDTH, StoryMapData.NODE_HEIGHT)
		)
		var node_id:= str(node.get("id", ""))
		var kind:= str(node.get("kind", "normal"))
		var accent: Color = KIND_COLORS.get(kind, KIND_COLORS["normal"])
		var faded:= selected_node_id != "" and node_id != selected_node_id

		var card:= StyleBoxFlat.new()
		card.bg_color = Color(CARD_BG.r, CARD_BG.g, CARD_BG.b, 0.5 if faded else 1.0)
		card.set_corner_radius_all(CARD_RADIUS)
		card.shadow_color = CARD_SHADOW
		card.shadow_size = 6
		card.shadow_offset = Vector2(0, 3)
		if node_id == selected_node_id:
			card.border_color = SELECTION_COLOR
			card.set_border_width_all(3)
		draw_style_box(card, rect)

		var stripe:= StyleBoxFlat.new()
		stripe.bg_color = Color(accent.r, accent.g, accent.b, 0.35 if faded else 1.0)
		stripe.corner_radius_top_left = CARD_RADIUS
		stripe.corner_radius_top_right = CARD_RADIUS
		draw_style_box(stripe, Rect2(rect.position, Vector2(rect.size.x, 8.0)))

		var text_alpha:= 0.45 if faded else 1.0
		var title:= node_id
		if title.length() > 24:
			title = title.substr(0, 22) + "…"
		draw_string(
			font, rect.position + Vector2(20.0, 44.0), title,
			HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 40.0, 24,
			Color(TITLE_COLOR.r, TITLE_COLOR.g, TITLE_COLOR.b, text_alpha)
		)

		var subtitle:= _text("story_tree.message_count", "%d msg") % int(node.get("message_count", 0))
		var choice_count:= int(node.get("choice_count", 0))
		if choice_count > 0:
			subtitle += " · " + _text("story_tree.choice_count", "%d choices") % choice_count
		draw_string(
			font, rect.position + Vector2(20.0, 76.0), subtitle,
			HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 40.0, 20,
			Color(SUBTITLE_COLOR.r, SUBTITLE_COLOR.g, SUBTITLE_COLOR.b, text_alpha)
		)

		var preview:= str(node.get("preview", ""))
		if not preview.is_empty() and zoom >= 0.45:
			if preview.length() > 34:
				preview = preview.substr(0, 32) + "…"
			draw_string(
				font, rect.position + Vector2(20.0, 106.0), preview,
				HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 40.0, 19,
				Color(SUBTITLE_COLOR.r, SUBTITLE_COLOR.g, SUBTITLE_COLOR.b, text_alpha * 0.85)
			)

func _text(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)
