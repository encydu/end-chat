class_name OsFileItem
extends Button


var item_id: = ""
var drop_location: = ""
var accepts_files: = false
var can_drag: = true
var move_requested: Callable
var drop_check: Callable
var drop_action: Callable
var _drop_highlight: = false

func _ready() -> void :
	set_process(false)

func _get_drag_data(_at: Vector2) -> Variant:
	if not can_drag or item_id.is_empty(): return null
	var preview: = Control.new()
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card: = PanelContainer.new()
	card.position = Vector2(16, 14)
	card.add_theme_stylebox_override("panel", OsTheme.elevated(OsTheme.FLYOUT, 12, 12))
	preview.add_child(card)
	var row: = UiKit.row(UiKit.pad_all(card, 10), 10)
	var picture: = TextureRect.new()
	picture.texture = NovaFilesView.item_icon(item_id)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(34, 34)
	row.add_child(picture)
	var label: = OsTheme.clipped_label(NovaFilesView.item_title(item_id), 14)
	label.custom_minimum_size.x = minf(220, label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 4)
	row.add_child(label)
	set_drag_preview(preview)
	modulate.a = 0.45
	return {"nova_files": true, "id": item_id}

func _can_drop_data(at: Vector2, data: Variant) -> bool:
	if drop_check.is_valid(): return drop_check.call(at, data)
	return accepts_files and data is Dictionary and data.get("nova_files", false)\
	and DesktopOrganization.can_move(str(data.get("id", "")), drop_location)

func _drop_data(at: Vector2, data: Variant) -> void :
	if not _can_drop_data(at, data): return
	if drop_action.is_valid(): drop_action.call(at, data)
	elif move_requested.is_valid(): move_requested.call(str(data.get("id", "")), drop_location)

func _notification(what: int) -> void :
	if what == NOTIFICATION_DRAG_BEGIN: set_process(true)
	elif what == NOTIFICATION_DRAG_END:
		modulate.a = 1.0
		_drop_highlight = false
		queue_redraw()
		set_process(false)

func _process(_delta: float) -> void :
	var hovered: = get_viewport().gui_get_hovered_control()
	var active: = is_visible_in_tree() and accepts_files and (item_id.is_empty() or DesktopOrganization.is_folder(item_id)) and (hovered == self or (hovered != null and is_ancestor_of(hovered)))\
	and _can_drop_data(get_local_mouse_position(), get_viewport().gui_get_drag_data())
	if active != _drop_highlight:
		_drop_highlight = active
		queue_redraw()

func _draw() -> void :
	if _drop_highlight:
		draw_style_box(OsTheme.flat(OsTheme.ACCENT_WASH, 9, 2, OsTheme.ACCENT_TEXT), Rect2(Vector2.ONE, size - Vector2(2, 2)))
