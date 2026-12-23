extends Control

const StoryMapData = preload("res://src/domain/story_map_data.gd")
const CanvasScript = preload("res://src/apps/story_tree_canvas.gd")
const EndChatTheme = preload("res://src/presentation/endchat_theme.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")

const TEXT_PRIMARY:= EndChatTheme.LABEL
const TEXT_MUTED:= EndChatTheme.LABEL_TERTIARY
const CARD_BG:= EndChatTheme.SURFACE_RAISED
const TOUCH_MIN:= 96.0
const CONTROL_SIZE:= Vector2(TOUCH_MIN, TOUCH_MIN)
const CONTROL_GAP:= 12.0
const CONTROL_MARGIN:= 12.0
const ZOOM_COLUMN_HEIGHT:= TOUCH_MIN * 3.0 + CONTROL_GAP * 2.0
const ZOOM_LABEL_WIDTH:= 96.0
const ZOOM_LABEL_HEIGHT:= 34.0
const SHEET_MAX_HEIGHT:= 520.0
const SHEET_RIGHT_OFFSET:= CONTROL_MARGIN + CONTROL_SIZE.x + 8.0 + ZOOM_LABEL_WIDTH + 12.0
const MESSAGE_KINDS:= ["message", "image", "link", "notice", "monologue", "vn_scene", "call"]
const KIND_FALLBACKS:= {
	"start": "start",
	"choice": "choice",
	"ending": "ending",
	"normal": "scene",
	"idle": "idle",
}

const LEGEND:= [
	["start", Color(0.0, 0.478, 1.0, 1.0)],
	["choice", Color(1.0, 0.584, 0.0, 1.0)],
	["ending", Color(1.0, 0.231, 0.188, 1.0)],
]

@onready var canvas_host: Control = %CanvasHost

var _canvas: Control
var _summary_label: Label
var _sheet: PanelContainer
var _sheet_title: Label
var _sheet_subtitle: Label
var _sheet_list: VBoxContainer
var _zoom_label: Label
var _tree: Dictionary = {}

func _ready() -> void:
	EndChatTheme.paint_screen(self, "story_tree")

	var header_title:= get_node_or_null("Header/Title")
	if header_title is Label:
		header_title.text = TextCatalog.ui_text("app.story_tree", "Story tree")
	_canvas = CanvasScript.new()
	_canvas.name = "TreeCanvas"
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.node_selected.connect(_on_node_selected)
	_canvas.zoom_changed.connect(_refresh_zoom_label)
	canvas_host.add_child(_canvas)

	_build_summary()
	_build_zoom_controls()
	_build_sheet()

func refresh() -> void:
	EndChatTheme.paint_screen(self, "story_tree")
	_tree = _build_tree()
	_canvas.set_tree(_tree)
	_hide_sheet()
	_refresh_summary()
	_refresh_zoom_label()

	await get_tree().process_frame
	if not is_inside_tree():
		return
	_canvas.focus_on_start()
	_refresh_zoom_label()

func _build_tree() -> Dictionary:
	var tree: Dictionary = StoryMapData.build_tree(StoryMapData.get_active_story_id())
	_augment_tree(tree)
	return tree

func _augment_tree(tree: Dictionary) -> void:
	for edge in tree.get("edges", []):
		if typeof(edge) != TYPE_DICTIONARY:
			continue
		if str(edge.get("kind", "")) != "condition":
			continue
		var label:= str(edge.get("label", ""))
		if label == "si":
			edge["label"] = _text("story_tree.condition_then", "if")
		elif label == "sinon":
			edge["label"] = _text("story_tree.condition_else", "otherwise")

	var flow: Dictionary = {}
	var engine = Engine.get_meta("ec_story_engine") if Engine.has_meta("ec_story_engine") else null
	if engine != null:
		var repository = engine.get("repository")
		if repository != null:
			flow = repository.flow
	var start_id:= str(flow.get("start_block", ""))
	if not start_id.is_empty():
		tree["start_id"] = start_id

	var blocks: Dictionary = flow.get("blocks", {})
	var nodes: Dictionary = tree.get("nodes", {})
	for block_id in nodes.keys():
		var node = nodes[block_id]
		if typeof(node) != TYPE_DICTIONARY:
			continue
		if blocks.has(block_id):
			var message_count:= 0
			var preview:= ""
			for raw in blocks.get(block_id, []):
				if not raw is Dictionary:
					continue
				var step: Dictionary = raw
				if not MESSAGE_KINDS.has(str(step.get("kind", ""))):
					continue
				message_count += 1
				if preview.is_empty():
					preview = _step_preview(step)
			node["message_count"] = message_count
			node["preview"] = preview
		if str(block_id).ends_with("_END"):
			node["kind"] = "ending"

func _step_preview(step: Dictionary) -> String:
	var kind:= str(step.get("kind", ""))
	if kind == "vn_scene" or kind == "call":
		var lines: Array = step.get("lines", [])
		if not lines.is_empty() and typeof(lines[0]) == TYPE_DICTIONARY:
			var line_text:= str(lines[0].get("body", "")).strip_edges()
			if not line_text.is_empty():
				return line_text
		var caption:= str(step.get("caption", "")).strip_edges()
		if not caption.is_empty():
			return caption
	return str(step.get("body", step.get("title", ""))).strip_edges()

func _build_summary() -> void:
	var panel:= PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _make_pill_style())
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.offset_left = 26.0
	panel.offset_top = 22.0
	canvas_host.add_child(panel)

	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)

	_summary_label = Label.new()
	_summary_label.add_theme_color_override("font_color", TEXT_PRIMARY)
	_summary_label.add_theme_font_size_override("font_size", 25)
	_summary_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_summary_label)

	for entry in LEGEND:
		var dot:= PanelContainer.new()
		dot.custom_minimum_size = Vector2(20, 20)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style:= StyleBoxFlat.new()
		style.bg_color = entry[1]
		style.set_corner_radius_all(10)
		dot.add_theme_stylebox_override("panel", style)
		row.add_child(dot)

		var label:= Label.new()
		label.text = _text("story_tree.legend_%s" % str(entry[0]), str(entry[0]))
		label.add_theme_color_override("font_color", TEXT_MUTED)
		label.add_theme_font_size_override("font_size", 23)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(label)

func _refresh_summary() -> void:
	var counts: Dictionary = _tree.get("counts", {})
	_summary_label.text = _text("story_tree.summary", "%d blocks · %d branches · %d choices") % [
		int(counts.get("blocks", 0)),
		int(counts.get("branches", 0)),
		int(counts.get("choices", 0)),
	]

func _build_zoom_controls() -> void:
	var column:= VBoxContainer.new()
	column.name = "ZoomControls"
	column.add_theme_constant_override("separation", int(CONTROL_GAP))
	column.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	column.offset_left = - CONTROL_SIZE.x - CONTROL_MARGIN
	column.offset_top = - (ZOOM_COLUMN_HEIGHT + CONTROL_MARGIN)
	column.offset_right = -CONTROL_MARGIN
	column.offset_bottom = -CONTROL_MARGIN
	column.z_index = 2
	canvas_host.add_child(column)

	column.add_child(_make_round_button("+", _canvas.zoom_in))
	column.add_child(_make_round_button("⤢", _fit_view))
	column.add_child(_make_round_button("−", _canvas.zoom_out))

	_zoom_label = Label.new()
	_zoom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_zoom_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_zoom_label.add_theme_color_override("font_color", TEXT_MUTED)
	_zoom_label.add_theme_font_size_override("font_size", 22)
	_zoom_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zoom_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_zoom_label.offset_right = - (CONTROL_MARGIN + CONTROL_SIZE.x + 8.0)
	_zoom_label.offset_left = _zoom_label.offset_right - ZOOM_LABEL_WIDTH
	_zoom_label.offset_bottom = - (CONTROL_MARGIN + (CONTROL_SIZE.y - ZOOM_LABEL_HEIGHT) * 0.5)
	_zoom_label.offset_top = _zoom_label.offset_bottom - ZOOM_LABEL_HEIGHT
	_zoom_label.z_index = 2
	canvas_host.add_child(_zoom_label)

func _make_round_button(glyph: String, action: Callable) -> Button:
	var button:= Button.new()
	button.text = glyph
	button.custom_minimum_size = CONTROL_SIZE
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", 38)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, TEXT_PRIMARY)
	button.add_theme_stylebox_override("normal", _make_round_style(CARD_BG))
	button.add_theme_stylebox_override("hover", _make_round_style(EndChatTheme.SURFACE_HOVER))
	button.add_theme_stylebox_override("pressed", _make_round_style(EndChatTheme.SURFACE_PRESSED))
	button.add_theme_stylebox_override("focus", _focus_style())
	button.pressed.connect(action)
	return button

func _fit_view() -> void:
	_canvas.fit_to_view()

func _refresh_zoom_label() -> void:
	if _zoom_label != null:
		_zoom_label.text = "%d%%" % _canvas.get_zoom_percent()

func _build_sheet() -> void:
	_sheet = PanelContainer.new()
	_sheet.visible = false
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_sheet.offset_left = 24.0
	_sheet.offset_right = - SHEET_RIGHT_OFFSET
	_sheet.offset_top = - SHEET_MAX_HEIGHT
	_sheet.offset_bottom = -24.0
	_sheet.add_theme_stylebox_override("panel", _make_sheet_style())
	canvas_host.add_child(_sheet)

	var column:= UiKit.column(_sheet, 14, false)
	var header:= UiKit.row(column, 16)
	var titles:= UiKit.column(header, 2)

	_sheet_title = Label.new()
	_sheet_title.add_theme_color_override("font_color", TEXT_PRIMARY)
	_sheet_title.add_theme_font_size_override("font_size", 34)
	titles.add_child(_sheet_title)

	_sheet_subtitle = Label.new()
	_sheet_subtitle.add_theme_color_override("font_color", TEXT_MUTED)
	_sheet_subtitle.add_theme_font_size_override("font_size", 25)
	titles.add_child(_sheet_subtitle)

	var close_button:= Button.new()
	close_button.text = "✕"
	close_button.custom_minimum_size = CONTROL_SIZE
	close_button.focus_mode = Control.FOCUS_ALL
	close_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close_button.add_theme_font_size_override("font_size", 28)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		close_button.add_theme_color_override(state, TEXT_MUTED)
	close_button.add_theme_stylebox_override("normal", _make_round_style(EndChatTheme.FILL))
	close_button.add_theme_stylebox_override("hover", _make_round_style(EndChatTheme.SURFACE_HOVER))
	close_button.add_theme_stylebox_override("pressed", _make_round_style(Color(0.79, 0.79, 0.82, 1.0)))
	close_button.add_theme_stylebox_override("focus", _focus_style())
	close_button.pressed.connect(_hide_sheet)
	header.add_child(close_button)

	var scroll:= UiKit.scroll(column)
	_sheet_list = UiKit.column(scroll, 10)

func _on_node_selected(node_id: String) -> void:
	if node_id.is_empty():
		_hide_sheet()
		return

	var nodes: Dictionary = _tree.get("nodes", {})
	var node = nodes.get(node_id, null)
	if typeof(node) != TYPE_DICTIONARY:
		_hide_sheet()
		return

	_sheet_title.text = node_id
	var parts:= []
	var kind:= str(node.get("kind", "normal"))
	parts.append(_text("story_tree.kind_%s" % kind, str(KIND_FALLBACKS.get(kind, kind))))
	parts.append(_text("story_tree.messages", "%d messages") % int(node.get("message_count", 0)))
	_sheet_subtitle.text = " · ".join(parts)

	UiKit.clear(_sheet_list)

	var preview:= str(node.get("preview", ""))
	if not preview.is_empty():
		_sheet_list.add_child(_make_sheet_line("“%s”" % preview, "", TEXT_MUTED))

	var outgoing:= 0
	for edge in _tree.get("edges", []):
		if typeof(edge) != TYPE_DICTIONARY or str(edge.get("from", "")) != node_id:
			continue
		outgoing += 1
		var label:= str(edge.get("label", ""))
		if label.is_empty():
			label = _text("story_tree.continues", "continues to")
		_sheet_list.add_child(_make_sheet_line(label, str(edge.get("to", "")), TEXT_PRIMARY))

	if outgoing == 0:
		_sheet_list.add_child(_make_sheet_line(_text("story_tree.no_exit", "End of this branch"), "", TEXT_MUTED))

	_sheet.visible = true
	_resize_sheet_to_content()

func _make_sheet_line(label_text: String, target_text: String, color: Color) -> Control:
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)

	var label:= UiKit.wrapped_label(label_text, 26, color)
	row.add_child(label)

	if not target_text.is_empty():
		var target:= Label.new()
		target.text = "→ %s" % target_text
		target.add_theme_color_override("font_color", Color(0.0, 0.478, 1.0, 1.0))
		target.add_theme_font_size_override("font_size", 25)
		row.add_child(target)

	return row

func _hide_sheet() -> void:
	if _sheet != null:
		_sheet.visible = false
	if _canvas != null and is_instance_valid(_canvas) and _canvas.is_visible_in_tree():
		_canvas.grab_focus()

func _make_pill_style() -> StyleBoxFlat:
	var style:= UiKit.card_style(EndChatTheme.SURFACE_RAISED, 22, 6, Color(0, 0, 0, 0.1))
	style.shadow_offset = Vector2.ZERO
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style

func _make_round_style(color: Color) -> StyleBoxFlat:
	return UiKit.card_style(color, int(CONTROL_SIZE.x * 0.5), 6, Color(0, 0, 0, 0.14))

func _focus_style() -> StyleBoxFlat:
	var style:= UiKit.card_style(Color(0.0, 0.0, 0.0, 0.0), int(CONTROL_SIZE.x * 0.5), 0)
	style.border_color = EndChatTheme.INDIGO
	style.set_border_width_all(3)
	return style

func _make_sheet_style() -> StyleBoxFlat:

	var style:= UiKit.card_style(CARD_BG, 28, 14, Color(0, 0, 0, 0.18))
	style.shadow_offset = Vector2(0, -2)
	style.set_content_margin_all(26)
	return style

func _text(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)

func _resize_sheet_to_content() -> void:
	await get_tree().process_frame
	var needed:= _sheet.get_combined_minimum_size().y
	_sheet.offset_top = - clampf(needed, 220.0, SHEET_MAX_HEIGHT)
