class_name NovaFilesView
extends Control

signal app_requested(id: String)
signal image_requested(id: String)
signal changed
signal window_action(action: String)
signal title_input(event: InputEvent)

const SIDE: = Color("21172f")
const BODY: = Color("181020")
const TOOLBAR: = Color("291d39")
var location: = ""
var _history: Array[String] = [""]
var _history_index: = 0
var _selected: = ""
var _view_mode: = "icons"
var _sort: = "name"
var _descending: = false
var _query: = ""
var _revision: = -1
var _rows: Dictionary = {}
var _sidebar: PanelContainer
var _places: VBoxContainer
var _heading: Label
var _back: Button
var _forward: Button
var _search: LineEdit
var _list_button: Button
var _icons_button: Button
var _scroll: ScrollContainer
var _content: VBoxContainer
var _grid: GridContainer
var _crumbs: HBoxContainer
var _status: Label
var _dialog: Control
var _note_id: = ""
var _editor: TextEdit
var _note_status: Label
var _note_dirty: = false
var _save_timer: Timer
var _header_box: VBoxContainer
var _drop_frame: Panel
var _drop_caption: Label
var _status_text: = ""
var _create_button: Button
var _search_row: Control
var _path_scroll: ScrollContainer
var _last_narrow: = false
var _last_gutter: = -1
var _images_signature: = ""
var _images_check_time: = 0.0
var _toolbar: PanelContainer
var _toolbar_padding: MarginContainer
var _traffic_row: HBoxContainer
var _toolbar_buttons: Array[Button] = []

static func item_title(id: String) -> String:
	if id.is_empty(): return OsTheme.tr_os("files_desktop", "Desktop")
	if id == DesktopImageLibrary.LOCATION: return _t("files_images", "Images")
	if id == DesktopImageLibrary.CARDS: return _t("files_cards", "Card collection")
	if DesktopImageLibrary.is_image(id): return DesktopImageLibrary.filename(id)
	return DesktopOrganization.label(id, OsAppCatalog.title(id))

static func item_icon(id: String) -> Texture2D:
	if DesktopImageLibrary.is_virtual_location(id) or DesktopImageLibrary.is_image(id): return load("res://assets/ui/desktop/images.svg")
	if DesktopOrganization.is_document(id): return load("res://assets/ui/desktop/document.svg")
	if DesktopOrganization.is_folder(id) or id == DesktopOrganization.DOCUMENTS: return load("res://assets/ui/desktop/folder.svg")
	if id.is_empty(): return load("res://assets/ui/desktop/nova_files.svg")
	return OsAppCatalog.icon(id)

func _init() -> void :
	set_meta("desktop_native_layout", true)

func _ready() -> void :
	_view_mode = str(DesktopOrganization.preference("mode", "icons"))
	_sort = str(DesktopOrganization.preference("sort", "name"))
	_descending = bool(DesktopOrganization.preference("descending", false))
	_build()
	_apply_appearance()
	DesktopAppearanceSettings.events.changed.connect(_apply_appearance)
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.wait_time = 0.7
	_save_timer.timeout.connect(_flush_note)
	add_child(_save_timer)
	resized.connect(_responsive)
	visibility_changed.connect( func() -> void :
		if not is_visible_in_tree(): _flush_note())
	navigate(location, false)

func get_max_logical_width() -> float:
	return 5000.0

func _build() -> void :
	var base: = HBoxContainer.new()
	base.add_theme_constant_override("separation", 0)
	OsTheme.full_rect(base)
	add_child(base)
	_sidebar = PanelContainer.new()
	_sidebar.custom_minimum_size.x = 204
	_sidebar.add_theme_stylebox_override("panel", OsTheme.flat(SIDE, 0))
	base.add_child(_sidebar)
	var sidebar: = UiKit.column(UiKit.pad(_sidebar, 14, 10, 14, 16), 8)
	var lights: = UiKit.row(sidebar, 8)
	_traffic_row = lights
	lights.custom_minimum_size.y = 44
	lights.gui_input.connect( func(event: InputEvent) -> void : title_input.emit(event))
	for spec in [["close", Color("ff5f67")], ["minimize", Color("febc2e")], ["maximize", Color("32c951")]]:
		var b: = Button.new()
		b.name = "Traffic_" + spec[0]
		b.custom_minimum_size = Vector2(13, 13)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.tooltip_text = OsTheme.tr_os(spec[0], spec[0].capitalize())
		for state in ["normal", "hover", "pressed"]:
			var color: Color = spec[1]
			b.add_theme_stylebox_override(state, OsTheme.flat(color.lightened(0.2) if state == "hover" else color, 16))
		b.add_theme_stylebox_override("focus", OsTheme.flat(Color.TRANSPARENT, 16, 2, OsTheme.TEXT))
		b.pressed.connect( func() -> void :
			if _flush_note(): window_action.emit(spec[0]))
		lights.add_child(b)
	var brand: = OsTheme.label("NOVA FILES", 11, OsTheme.TEXT_FAINT)
	brand.add_theme_constant_override("outline_size", 0)
	sidebar.add_child(brand)
	var label: = OsTheme.label(_t("files_favorites", "Favorites"), 12, OsTheme.TEXT_FAINT)
	label.custom_minimum_size.y = 30
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	sidebar.add_child(label)
	var places_scroll: = ScrollContainer.new()
	places_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	places_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	OsTheme.style_scroll(places_scroll)
	sidebar.add_child(places_scroll)
	_places = UiKit.column(places_scroll, 4)
	var hint: = OsTheme.label(_t("files_local", "Your own little workspace."), 12, OsTheme.TEXT_FAINT)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sidebar.add_child(hint)

	var body_panel: = PanelContainer.new()
	body_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_panel.add_theme_stylebox_override("panel", OsTheme.flat(BODY, 0))
	base.add_child(body_panel)
	var body: = UiKit.column(body_panel, 0)
	var bar: = PanelContainer.new()
	_toolbar = bar
	bar.custom_minimum_size.y = 64
	bar.add_theme_stylebox_override("panel", OsTheme.flat(TOOLBAR, 0))
	bar.gui_input.connect( func(event: InputEvent) -> void : title_input.emit(event))
	body.add_child(bar)
	HalloweenTheme.add_header_wash(bar)
	_toolbar_padding = UiKit.pad(bar, 16, 10, 16, 10)
	var tools: = UiKit.row(_toolbar_padding, 8)
	_back = _icon_button("back", _t("back", "Back"))
	_back.name = "FilesBack"
	_back.pressed.connect(_go_history.bind(-1))
	tools.add_child(_back)
	_forward = _icon_button("chevron_right", _t("files_forward", "Forward"))
	_forward.pressed.connect(_go_history.bind(1))
	tools.add_child(_forward)
	_heading = OsTheme.clipped_label("", 18)
	_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_heading.mouse_filter = Control.MOUSE_FILTER_PASS
	_heading.gui_input.connect( func(event: InputEvent) -> void : title_input.emit(event))
	tools.add_child(_heading)
	HalloweenTheme.add_title_trim(tools)
	var modes: = PanelContainer.new()
	modes.add_theme_stylebox_override("panel", OsTheme.flat(Color(0, 0, 0, 0.18), 9, 1, OsTheme.STROKE, 3))
	tools.add_child(modes)
	var mode_row: = UiKit.row(modes, 2)
	_icons_button = _icon_button("grid", _t("files_icons", "Icon view"))
	_icons_button.name = "FilesIcons"
	_icons_button.pressed.connect(_set_mode.bind("icons"))
	mode_row.add_child(_icons_button)
	_list_button = _icon_button("list", _t("files_list", "List view"))
	_list_button.name = "FilesList"
	_list_button.pressed.connect(_set_mode.bind("list"))
	mode_row.add_child(_list_button)
	var more: = _icon_button("more", _t("files_actions", "Actions"))
	more.pressed.connect( func() -> void : _open_menu(_selected, more.global_position + Vector2(0, 40)))
	tools.add_child(more)
	_toolbar_buttons.assign([_back, _forward, _icons_button, _list_button, more])

	var search_row: = UiKit.row(UiKit.pad(body, 20, 12, 20, 12), 10)
	_search_row = search_row.get_parent()
	_search = LineEdit.new()
	_search.name = "FilesSearch"
	_search.placeholder_text = _t("files_search", "Search this folder")
	_search.custom_minimum_size.y = 34
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.clear_button_enabled = true
	OsTheme.style_line_edit(_search)
	for state in ["normal", "focus"]:
		_search.add_theme_stylebox_override(state, OsTheme.flat(Color("21172f"), 8, 1, OsTheme.ACCENT if state == "focus" else OsTheme.STROKE, 10))
	_search.text_changed.connect( func(text: String) -> void :
		_query = text
		_render_items())
	search_row.add_child(_search)
	var create: = _text_button("+ " + _t("new_folder", "New folder"))
	_create_button = create
	OsTheme.style_ghost_button(create, 8, OsTheme.ACCENT_TEXT, OsTheme.HOVER, OsTheme.PRESSED, OsTheme.ACCENT_WASH)
	create.name = "FilesNewFolder"
	create.pressed.connect(_name_dialog.bind("", false))
	search_row.add_child(create)

	_header_box = UiKit.column(UiKit.pad(body, 16, 0, 16, 0), 0)
	_scroll = ScrollContainer.new()
	_scroll.name = "FilesScroll"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	OsTheme.style_scroll(_scroll)
	_scroll.resized.connect(_responsive)
	_scroll.set_drag_forwarding(Callable(), _can_drop_content, _drop_content)
	body.add_child(_scroll)
	_content = UiKit.column(UiKit.pad(_scroll, 16, 0, 16, 16), 0)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.get_child(0).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.get_child(0).mouse_filter = Control.MOUSE_FILTER_PASS
	_content.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.gui_input.connect( func(event: InputEvent) -> void :
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			_scroll.accept_event()
			_open_menu("", event.global_position)
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_select(""))
	body.add_child(OsTheme.separator())
	var footer: = UiKit.row(UiKit.pad(body, 16, 7, 20, 7), 14)
	_path_scroll = ScrollContainer.new()
	_path_scroll.name = "FilesPath"
	_path_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_path_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_path_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	footer.add_child(_path_scroll)
	_crumbs = UiKit.row(_path_scroll, 4)
	_status = OsTheme.clipped_label("", 12, OsTheme.TEXT_FAINT)
	_status.custom_minimum_size.x = 84
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	footer.add_child(_status)
	_drop_frame = Panel.new()
	_drop_frame.name = "FilesDropTarget"
	_drop_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drop_frame.add_theme_stylebox_override("panel", OsTheme.flat(Color(0.55, 0.3, 0.95, 0.07), 12, 2, OsTheme.ACCENT_TEXT))
	_drop_frame.hide()
	add_child(_drop_frame)
	_drop_caption = OsTheme.clipped_label("", 13, OsTheme.ACCENT_TEXT)
	_drop_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drop_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_drop_caption.add_theme_stylebox_override("normal", OsTheme.flat(TOOLBAR, 8, 1, OsTheme.ACCENT, 10))
	_drop_caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_drop_caption.offset_left = 14
	_drop_caption.offset_right = -14
	_drop_caption.offset_top = -48
	_drop_caption.offset_bottom = -14
	_drop_frame.add_child(_drop_caption)

func _apply_appearance() -> void :
	var factor: = DesktopAppearanceSettings.scale_for("titles")
	_toolbar.custom_minimum_size.y = 64 * factor
	_traffic_row.custom_minimum_size.y = 44 * factor
	for side in ["top", "bottom"]: _toolbar_padding.add_theme_constant_override("margin_" + side, roundi(10 * factor))
	_heading.add_theme_font_size_override("font_size", roundi(18 * factor))
	for button in _toolbar_buttons:
		button.custom_minimum_size = Vector2(36, 36) * factor
		for icon in button.find_children("*", "Control", true, false):
			if icon is OsIcon: icon.custom_minimum_size = Vector2(19, 19) * factor
	for light in _traffic_row.get_children(): light.custom_minimum_size = Vector2(13, 13) * factor

func _sidebar_places() -> void :
	_clear(_places)
	for id in ["", DesktopOrganization.DOCUMENTS, DesktopImageLibrary.LOCATION, DesktopImageLibrary.CARDS]:
		_places.add_child(_place_button(id))
	var top_folders: = DesktopOrganization.contents("", []).filter( func(id): return DesktopOrganization.is_folder(id))
	if not top_folders.is_empty():
		var label: = OsTheme.label(_t("files_folders", "My folders"), 12, OsTheme.TEXT_FAINT)
		label.custom_minimum_size.y = 36
		label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_places.add_child(label)
		for id in top_folders: _places.add_child(_place_button(id))

func _place_button(id: String) -> Button:
	var b: = OsFileItem.new()
	b.can_drag = false
	b.accepts_files = not DesktopImageLibrary.is_virtual_location(id)
	b.drop_location = id
	b.move_requested = _move
	b.text = item_title(id)
	b.icon = item_icon(id)
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", 22)
	b.add_theme_constant_override("h_separation", 10)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.clip_text = true
	b.custom_minimum_size = Vector2(0, 36)
	b.tooltip_text = _path_label(id)
	OsTheme.style_ghost_button(b, 8, OsTheme.ACCENT_TEXT if location == id else OsTheme.TEXT_DIM, 
		OsTheme.HOVER, OsTheme.PRESSED, OsTheme.ACCENT_WASH if location == id else Color.TRANSPARENT)
	b.pressed.connect(navigate.bind(id))
	return b

func navigate(id: String, remember: bool = true) -> void :
	if not _flush_note(): return
	if not DesktopOrganization.is_location(id) and not DesktopImageLibrary.is_virtual_location(id): id = ""
	_note_id = ""
	location = id
	_view_mode = str(DesktopOrganization.preference("mode:" + location, DesktopOrganization.preference("mode", "icons")))
	_selected = ""
	_query = ""
	if _search != null: _search.text = ""
	if remember:
		_history.resize(_history_index + 1)
		if _history.back() != id: _history.append(id)
		_history_index = _history.size() - 1
	DesktopOrganization.set_preference("location", id)
	_render_items()

func _go_history(direction: int) -> void :
	if not _flush_note(): return
	var index: = clampi(_history_index + direction, 0, _history.size() - 1)
	if index == _history_index: return
	_history_index = index
	navigate(_history[index], false)

func _render_items() -> void :
	if _content == null or not _note_id.is_empty() or get_viewport().gui_is_dragging(): return
	_revision = DesktopOrganization.revision
	_editor = null
	_rows.clear()
	_grid = null
	_clear(_content)
	_heading.text = item_title(location)
	_heading.tooltip_text = _path_label(location)
	_search_row.show()
	_create_button.visible = not DesktopImageLibrary.is_virtual_location(location)
	_images_signature = DesktopImageLibrary.signature() if DesktopImageLibrary.is_virtual_location(location) else ""
	_clear(_header_box)
	_header_box.get_parent().visible = _view_mode == "list"
	_back.disabled = _history_index == 0
	_forward.disabled = _history_index >= _history.size() - 1
	_sidebar_places()
	_breadcrumbs()
	_style_mode()
	var items: = DesktopImageLibrary.items() if location == DesktopImageLibrary.LOCATION\
	else DesktopImageLibrary.card_items() if location == DesktopImageLibrary.CARDS\
	else DesktopOrganization.contents(location, OsAppCatalog.desktop_window_ids())
	items = items.filter( func(id): return _query.is_empty() or item_title(id).to_lower().contains(_query.to_lower()))
	items.sort_custom( func(a, b):
		if DesktopOrganization.is_folder(a) != DesktopOrganization.is_folder(b): return DesktopOrganization.is_folder(a)
		var comparison: = item_title(a).naturalnocasecmp_to(item_title(b))
		if _sort == "modified" and DesktopOrganization.modified(a) != DesktopOrganization.modified(b):
			comparison = -1 if DesktopOrganization.modified(a) < DesktopOrganization.modified(b) else 1
		if _sort == "kind" and _kind(a) != _kind(b): comparison = _kind(a).naturalnocasecmp_to(_kind(b))
		if _sort == "size" and _bytes(a) != _bytes(b): comparison = -1 if _bytes(a) < _bytes(b) else 1
		if comparison == 0: comparison = str(a).naturalnocasecmp_to(str(b))
		return comparison > 0 if _descending else comparison < 0)
	_status_text = _t("files_count", "%d items") % items.size()
	_status.text = _status_text
	if _view_mode == "list": _list_header()
	if items.is_empty():
		_empty()
		return
	if _view_mode == "list":
		for index in items.size(): _content.add_child(_list_item(items[index], index))
	else:
		_grid = GridContainer.new()
		_grid.name = "FilesGrid"
		_grid.mouse_filter = Control.MOUSE_FILTER_PASS
		_grid.add_theme_constant_override("h_separation", 10)
		_grid.add_theme_constant_override("v_separation", 12)
		_content.add_child(_grid)
		for id in items: _grid.add_child(_icon_item(id))
	_responsive()

func _empty() -> void :
	var center: = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	center.custom_minimum_size.y = 280
	_content.add_child(center)
	var stack: = UiKit.column(center, 14)
	stack.mouse_filter = Control.MOUSE_FILTER_PASS
	var icon: = TextureRect.new()
	icon.texture = item_icon(location if DesktopImageLibrary.is_virtual_location(location) else DesktopOrganization.DOCUMENTS)
	icon.custom_minimum_size = Vector2(80, 72)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.modulate.a = 0.8
	stack.add_child(icon)
	var title: = _t("files_empty", "A little space for your ideas.") if _query.is_empty() else _t("files_no_results", "No matching items")
	if _query.is_empty() and location == DesktopImageLibrary.LOCATION: title = _t("images_empty", "Your memories will appear here")
	if _query.is_empty() and location == DesktopImageLibrary.CARDS: title = _t("cards_empty", "Your Nova cards will appear here")
	stack.add_child(OsTheme.label(title, 17, OsTheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var detail: = _t("files_drop_hint", "Drag apps or folders here to organize them.") if _query.is_empty() else _t("files_search_hint", "Try another name or clear your search.")
	if _query.is_empty() and location == DesktopImageLibrary.LOCATION: detail = _t("images_empty_hint", "Photos you unlock in the story appear here automatically.")
	if _query.is_empty() and location == DesktopImageLibrary.CARDS: detail = _t("cards_empty_hint", "Cards you win in the NovaShop appear here automatically.")
	var hint: = OsTheme.label(detail, 12, OsTheme.TEXT_FAINT, HORIZONTAL_ALIGNMENT_CENTER)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size.x = 220
	stack.add_child(hint)
	if not _query.is_empty() or DesktopImageLibrary.is_virtual_location(location): return
	var note: = _text_button(_t("files_new_note", "New document"))
	note.name = "FilesEmptyNewNote"
	note.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	note.pressed.connect(_name_dialog.bind("", true))
	stack.add_child(note)


func _table_row(parent: Control, top: int, bottom: int) -> HBoxContainer:
	var pad: = UiKit.pad(parent, 12, top, 12, bottom)
	if parent is Button: OsTheme.full_rect(pad)
	return UiKit.row(pad, 16)

func _list_header() -> void :
	var row: = _table_row(_header_box, 0, 0)
	row.custom_minimum_size.y = 36
	for spec in [["name", "Name", 0], ["modified", "Date modified", 144], ["size", "Size", 68], ["kind", "Kind", 108]]:
		var b: = _text_button(_t("files_" + spec[0], spec[1]) + (("  ↓" if _descending else "  ↑") if _sort == spec[0] else ""))
		b.name = "FilesColumn_" + spec[0]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 11)
		b.clip_text = true
		for state in ["normal", "hover", "pressed", "focus"]:
			var style: = b.get_theme_stylebox(state).duplicate() as StyleBoxFlat
			style.content_margin_left = 40 if spec[0] == "name" else 0
			style.content_margin_right = 0
			b.add_theme_stylebox_override(state, style)
		if spec[2] == 0: b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else: b.custom_minimum_size.x = spec[2]
		if spec[0] in ["modified", "size"]: b.visible = size.x >= 860
		b.pressed.connect( func() -> void :
			var sort_key: String = spec[0]
			_descending = not _descending if _sort == sort_key else sort_key == "modified"
			_sort = sort_key
			DesktopOrganization.set_preference("sort", _sort)
			DesktopOrganization.set_preference("descending", _descending)
			_render_items())
		row.add_child(b)
	_header_box.add_child(OsTheme.separator())

func _entry(id: String) -> OsFileItem:
	var b: = OsFileItem.new()
	b.name = "FileItem_" + id.replace(":", "_")
	b.item_id = id
	b.can_drag = not DesktopImageLibrary.is_image(id)
	b.drop_location = id if DesktopOrganization.is_folder(id) else location
	b.accepts_files = not DesktopImageLibrary.is_virtual_location(location)
	b.move_requested = _move
	b.tooltip_text = item_title(id)
	b.pressed.connect(_select.bind(id))
	b.gui_input.connect( func(event: InputEvent) -> void :
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_RIGHT:
				b.accept_event()
				_select(id)
				_open_menu(id, event.global_position)
			elif event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
				b.accept_event()
				_activate.call_deferred(id))
	_rows[id] = b
	return b

func _list_item(id: String, index: int) -> Control:
	var b: = _entry(id)
	b.custom_minimum_size.y = 48
	b.set_meta("stripe", index % 2 == 0)
	_style_entry(b, id)
	var row: = _table_row(b, 8, 8)
	var name_cell: = UiKit.row(row, 12)
	name_cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var icon: TextureRect = DesktopImageThumbnail.new() if DesktopImageLibrary.is_image(id) else TextureRect.new()
	if icon is DesktopImageThumbnail: icon.image_id = id
	icon.texture = item_icon(id)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(28, 28)
	name_cell.add_child(icon)
	var label: = OsTheme.clipped_label(item_title(id), 13)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_cell.add_child(label)
	for spec in [["modified", _date(id), 144], ["size", _size_label(id), 68], ["kind", _kind(id), 108]]:
		var cell: = OsTheme.clipped_label(spec[1], 12, OsTheme.TEXT_FAINT)
		cell.name = "FileColumn_" + spec[0]
		cell.custom_minimum_size.x = spec[2]
		if spec[0] in ["modified", "size"]: cell.visible = size.x >= 860
		row.add_child(cell)
	_ignore_mouse(row.get_parent())
	return b

func _icon_item(id: String) -> Control:
	var b: = _entry(id)
	b.custom_minimum_size = Vector2(108, 144)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_entry(b, id)
	var pad: = UiKit.pad(b, 8, 12, 8, 8)
	OsTheme.full_rect(pad)
	var stack: = UiKit.column(pad, 9)
	var icon: TextureRect = DesktopImageThumbnail.new() if DesktopImageLibrary.is_image(id) else TextureRect.new()
	if icon is DesktopImageThumbnail: icon.image_id = id
	icon.texture = item_icon(id)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(58, 58)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(icon)
	var label: = OsTheme.label(item_title(id), 13)
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.max_lines_visible = 2
	label.custom_minimum_size.y = 40
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(label)
	if DesktopOrganization.is_folder(id):
		var count: = DesktopOrganization.contents(id, OsAppCatalog.desktop_window_ids()).size()
		stack.add_child(OsTheme.label(_t("files_count", "%d items") % count, 11, OsTheme.TEXT_FAINT, HORIZONTAL_ALIGNMENT_CENTER))
	_ignore_mouse(pad)
	return b

func _style_entry(b: Button, id: String) -> void :
	var color: = Color(1, 1, 1, 0.028) if b.get_meta("stripe", false) else Color.TRANSPARENT
	OsTheme.style_ghost_button(b, 7, OsTheme.TEXT, OsTheme.HOVER, OsTheme.ACCENT_WASH, OsTheme.ACCENT_WASH if _selected == id else color)
	if _selected == id: b.add_theme_stylebox_override("normal", OsTheme.flat(OsTheme.ACCENT_WASH, 7, 1, Color(OsTheme.ACCENT, 0.45)))

func _select(id: String) -> void :
	_selected = id
	for key in _rows: _style_entry(_rows[key], key)

func _activate(id: String) -> void :
	if DesktopImageLibrary.is_image(id):
		if not DesktopImageLibrary.record(id).is_empty(): image_requested.emit(id)
	elif DesktopOrganization.is_folder(id): navigate(id)
	elif DesktopOrganization.is_document(id): _open_document(id)
	elif OsAppCatalog.desktop_window_ids().has(id): app_requested.emit(id)

func _move(id: String, target: String) -> void :
	if get_viewport().gui_is_dragging():
		_move.call_deferred(id, target)
		return
	if not DesktopOrganization.can_move(id, target): return
	if DesktopOrganization.parent_of(id) == target: return
	if DesktopOrganization.move_item(id, target):
		_selected = id if target == location else ""
		if target == location:
			_query = ""
			_search.text = ""
		changed.emit()
		_render_items()
	else: _status.text = _t("desktop_write_error", "Your desktop could not be saved. Please try again.")

func _open_menu(id: String, at: Vector2) -> void :
	var menu: = OsContextMenu.open(self, at)
	if DesktopImageLibrary.is_virtual_location(location):
		if not id.is_empty(): menu.add_item(_t("open", "Open"), _activate.bind(id))
		menu.add_item(_t("files_icons", "Icon view"), _set_mode.bind("icons"))
		menu.add_item(_t("files_list", "List view"), _set_mode.bind("list"))
		return
	if not id.is_empty():
		menu.add_item(_t("open", "Open"), _activate.bind(id))
		menu.add_item(_t("rename", "Rename"), _name_dialog.bind(id, false))
		menu.add_item(_t("move_to_folder", "Move to folder"), _move_dialog.bind(id))
		if parent_of_selection(id) != "": menu.add_item(_t("move_to_desktop", "Move to desktop"), _move.bind(id, ""))
		if DesktopOrganization.is_folder(id):
			menu.add_item(_t("files_remove_folder", "Remove folder · keep contents"), func() -> void :
				if DesktopOrganization.dissolve(id): changed.emit();_render_items())
		if DesktopOrganization.is_document(id): menu.add_item(_t("files_delete", "Delete document…"), _delete_dialog.bind(id))
		menu.add_separator()
	menu.add_item(_t("new_folder", "New folder"), _name_dialog.bind("", false), null, DesktopOrganization.folders().size() < DesktopOrganization.LIMIT)
	menu.add_item(_t("files_new_note", "New document"), _name_dialog.bind("", true))
	menu.add_separator()
	menu.add_item(_t("files_icons", "Icon view"), _set_mode.bind("icons"))
	menu.add_item(_t("files_list", "List view"), _set_mode.bind("list"))

func parent_of_selection(id: String) -> String:
	return DesktopOrganization.parent_of(id)

func _default_name(note: bool) -> String:
	var base: = _t("files_untitled", "Untitled document") if note else _t("folder", "Folder")
	var names: = DesktopOrganization.contents(location, OsAppCatalog.desktop_window_ids()).map( func(id): return item_title(id).to_lower())
	var candidate: = base
	var index: = 2
	while names.has(candidate.to_lower()):
		candidate = "%s %d" % [base, index]
		index += 1
	return candidate

func _name_dialog(id: String, note: bool) -> void :
	if DesktopImageLibrary.is_virtual_location(location) or DesktopImageLibrary.is_image(id): return
	var body: = _modal(_t("rename", "Rename") if not id.is_empty() else (_t("files_new_note", "New document") if note else _t("new_folder", "New folder")))
	var input: = LineEdit.new()
	input.name = "FilesNameInput"
	input.max_length = 60
	input.custom_minimum_size.y = 40
	OsTheme.style_line_edit(input)
	input.text = item_title(id) if not id.is_empty() else _default_name(note)
	body.add_child(input)
	var error: = OsTheme.label("", 12, Color("ff9aaf"))
	body.add_child(error)
	var actions: = UiKit.row(body, 10)
	actions.alignment = BoxContainer.ALIGNMENT_END
	var cancel: = _text_button(_t("cancel", "Cancel"))
	cancel.pressed.connect(_close_dialog)
	actions.add_child(cancel)
	var save: = _text_button(_t("confirm_name", "Save name"))
	OsTheme.style_accent_button(save)
	actions.add_child(save)
	var submit: = func() -> void :
		var created: = ""
		var ok: = false
		if not id.is_empty(): ok = DesktopOrganization.rename(id, input.text)
		elif note:
			created = DesktopOrganization.create_document(input.text, location)
			ok = not created.is_empty()
		else:
			created = DesktopOrganization.create_folder(input.text, location)
			ok = not created.is_empty()
		if not ok:
			error.text = _t("desktop_write_error", "Your desktop could not be saved. Please try again.")
			return
		_close_dialog()
		changed.emit()
		_render_items()
		if note and not created.is_empty(): _open_document(created)
	save.pressed.connect(submit)
	input.text_submitted.connect( func(_text: String) -> void : submit.call())
	input.grab_focus.call_deferred()
	input.select_all.call_deferred()

func _move_dialog(id: String) -> void :
	var body: = _modal(_t("move_to_folder", "Move to folder"))
	var scroll: = ScrollContainer.new()
	scroll.custom_minimum_size.y = 240
	OsTheme.style_scroll(scroll)
	body.add_child(scroll)
	var list: = UiKit.column(scroll, 5)
	var locations: Array = ["", DesktopOrganization.DOCUMENTS]
	locations.append_array(DesktopOrganization.folders().keys())
	for target in locations:
		if not DesktopOrganization.can_move(id, target): continue
		var b: = _text_button(_path_label(target))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect( func() -> void : _close_dialog();_move(id, target))
		list.add_child(b)

func _delete_dialog(id: String) -> void :
	var body: = _modal(_t("files_delete", "Delete document…"))
	var message: = OsTheme.label(_t("files_delete_confirm", "Delete “%s”? Its text will be removed.") % item_title(id), 15)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(message)
	var actions: = UiKit.row(body, 10)
	var cancel: = _text_button(_t("cancel", "Cancel"))
	cancel.pressed.connect(_close_dialog)
	actions.add_child(cancel)
	var remove: = _text_button(_t("files_delete", "Delete document…"))
	remove.pressed.connect( func() -> void :
		if DesktopOrganization.remove_document(id):
			_close_dialog()
			changed.emit()
			_render_items())
	actions.add_child(remove)

func _open_document(id: String) -> void :
	if not _flush_note(): return
	var doc: = DesktopOrganization.document(id)
	if doc.is_empty(): return
	_note_id = id
	_search_row.hide()
	_header_box.get_parent().hide()
	_editor = null
	_grid = null
	_rows.clear()
	_clear(_content)
	_heading.text = item_title(id)
	var toolbar: = UiKit.row(_content, 12)
	var back: = _text_button("‹ " + item_title(location))
	back.pressed.connect(navigate.bind(location, false))
	toolbar.add_child(back)
	_note_status = OsTheme.label(_t("files_saved", "Saved"), 12, OsTheme.TEXT_FAINT)
	_note_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_child(_note_status)
	_editor = TextEdit.new()
	_editor.name = "DocumentEditor"
	_editor.custom_minimum_size.y = maxf(220, _scroll.size.y - 80)
	_editor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_editor.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_editor.text = str(doc.body)
	_editor.add_theme_color_override("font_color", OsTheme.TEXT)
	_editor.add_theme_font_size_override("font_size", 16)
	_editor.add_theme_stylebox_override("normal", OsTheme.flat(Color("21172f"), 10, 0, OsTheme.STROKE, 16))
	_editor.add_theme_stylebox_override("focus", OsTheme.flat(Color("21172f"), 10, 1, OsTheme.ACCENT, 16))
	_editor.text_changed.connect( func() -> void :
		_note_dirty = true
		_note_status.text = _t("files_saving", "Saving…")
		_save_timer.start())
	_editor.focus_exited.connect(_flush_note)
	_content.add_child(_editor)
	_status.text = _t("files_note_hint", "Your documents are saved automatically on this device.")
	_editor.grab_focus.call_deferred()

func _flush_note() -> bool:
	if not _note_dirty or not is_instance_valid(_editor): return true
	if not DesktopOrganization.write_document(_note_id, _editor.text):
		if is_instance_valid(_note_status): _note_status.text = _t("desktop_write_error", "Your desktop could not be saved. Please try again.")
		return false
	_note_dirty = false
	if is_instance_valid(_note_status): _note_status.text = _t("files_saved", "Saved")
	return true

func _modal(title: String) -> VBoxContainer:
	_close_dialog()
	_dialog = Control.new()
	_dialog.name = "FilesDialog"
	OsTheme.full_rect(_dialog)
	add_child(_dialog)
	var shade: = ColorRect.new()
	shade.color = Color(0.02, 0.01, 0.05, 0.65)
	OsTheme.full_rect(shade)
	_dialog.add_child(shade)
	var center: = CenterContainer.new()
	OsTheme.full_rect(center)
	_dialog.add_child(center)
	var panel: = PanelContainer.new()
	panel.custom_minimum_size.x = minf(430, size.x - 40)
	panel.add_theme_stylebox_override("panel", OsTheme.elevated(OsTheme.FLYOUT, 16, 24))
	center.add_child(panel)
	var body: = UiKit.column(UiKit.pad_all(panel, 22), 14)
	body.add_child(OsTheme.label(title, 20))
	return body

func _close_dialog() -> void :
	if is_instance_valid(_dialog):
		remove_child(_dialog)
		_dialog.queue_free()
	_dialog = null

func _set_mode(mode: String) -> void :
	if not _flush_note(): return
	_note_id = ""
	_view_mode = mode
	DesktopOrganization.set_preference("mode", mode)
	DesktopOrganization.set_preference("mode:" + location, mode)
	_render_items()

func _style_mode() -> void :
	for entry in [[_icons_button, "icons"], [_list_button, "list"]]:
		var b: Button = entry[0]
		b.add_theme_stylebox_override("normal", OsTheme.flat(OsTheme.ACCENT_WASH if entry[1] == _view_mode else Color.TRANSPARENT, 8))

func _breadcrumb_ids(id: String) -> Array:
	var result: Array = [id]
	while DesktopOrganization.is_folder(id):
		id = DesktopOrganization.parent_of(id)
		result.push_front(id)
	return result

func _path_label(id: String) -> String:
	var names: Array[String] = []
	for part in _breadcrumb_ids(id): names.append(item_title(part))
	return " / ".join(names)

func _breadcrumbs() -> void :
	_clear(_crumbs)
	var ids: = _breadcrumb_ids(location)
	for index in ids.size():
		if index > 0: _crumbs.add_child(OsIcon.create("chevron_right", 12, OsTheme.TEXT_FAINT))
		var b: = _place_button(ids[index])
		b.icon = null
		b.tooltip_text = _path_label(ids[index])
		b.add_theme_font_size_override("font_size", 12)
		b.clip_text = true
		b.custom_minimum_size = Vector2(clampf(b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 12, 40, 160), 28)
		_crumbs.add_child(b)
	_path_scroll.set_deferred("scroll_horizontal", 100000)

func _date(id: String) -> String:
	var stamp: = DesktopOrganization.modified(id)
	if stamp <= 0: return "—"
	return Time.get_datetime_string_from_unix_time(stamp + int(Time.get_time_zone_from_system().bias) * 60, true).substr(0, 16)

func _bytes(id: String) -> int:
	return str(DesktopOrganization.document(id).get("body", "")).to_utf8_buffer().size()

func _size_label(id: String) -> String:
	if not DesktopOrganization.is_document(id): return "—"
	var amount: = _bytes(id)
	return str(amount) + " B" if amount < 1024 else "%.1f KB" % (amount / 1024.0)

func _kind(id: String) -> String:
	if DesktopImageLibrary.is_image(id): return _t("image_png", "PNG image")
	if DesktopOrganization.is_folder(id): return _t("folder", "Folder")
	if DesktopOrganization.is_document(id): return _t("files_document", "Document")
	return _t("files_application", "Application")

func _responsive() -> void :
	_sidebar.custom_minimum_size.x = 164 if size.x < 860 else 204
	if is_instance_valid(_grid):
		_grid.columns = maxi(1, int((_scroll.size.x - 36) / 118))
	var narrow: = size.x < 860
	if narrow != _last_narrow:
		_last_narrow = narrow
		if _view_mode == "list": _render_items.call_deferred()

func _process(_delta: float) -> void :
	if not is_visible_in_tree(): return
	var gutter: = ceili(_scroll.get_v_scroll_bar().size.x) if _scroll.get_v_scroll_bar().visible else 0
	if gutter != _last_gutter:
		_last_gutter = gutter
		_header_box.get_parent().add_theme_constant_override("margin_right", 16 + gutter)
	_update_drop_feedback()
	if get_viewport().gui_is_dragging(): return
	_images_check_time += _delta
	if DesktopImageLibrary.is_virtual_location(location) and _images_check_time >= 0.5:
		_images_check_time = 0
		if _images_signature != DesktopImageLibrary.signature(): _render_items()
	if _revision != DesktopOrganization.revision and _note_id.is_empty():
		if not DesktopOrganization.is_location(location) and not DesktopImageLibrary.is_virtual_location(location): location = ""
		_render_items()

func _can_drop_content(_at: Vector2, data: Variant) -> bool:
	return not DesktopImageLibrary.is_virtual_location(location) and _note_id.is_empty() and data is Dictionary and data.get("nova_files", false)\
	and DesktopOrganization.can_move(str(data.get("id", "")), location)

func _drop_content(at: Vector2, data: Variant) -> void :
	if _can_drop_content(at, data): _move(str(data.id), location)

func _update_drop_feedback() -> void :
	if _drop_frame == null: return
	var show_target: = false
	if get_viewport().gui_is_dragging() and _note_id.is_empty():
		var hovered: = get_viewport().gui_get_hovered_control()
		var data: Variant = get_viewport().gui_get_drag_data()
		if hovered != null and (hovered == _scroll or _scroll.is_ancestor_of(hovered)) and _can_drop_content(Vector2.ZERO, data):

			show_target = not hovered is OsFileItem or (hovered.drop_location == location and hovered._can_drop_data(Vector2.ZERO, data))
	_drop_frame.visible = show_target
	if show_target:
		_drop_frame.position = get_global_transform().affine_inverse() * _scroll.global_position + Vector2(6, 4)
		_drop_frame.size = _scroll.size - Vector2(12, 10)
		_drop_caption.text = _t("files_drop_into", "Move to %s") % item_title(location)

func _clear(parent: Node) -> void :
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func _unhandled_key_input(event: InputEvent) -> void :
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo: return

	var window: Node = get_parent()
	while window != null and not window is OsWindow: window = window.get_parent()
	if window is OsWindow and not window.is_active: return
	var owner: = get_viewport().gui_get_focus_owner()
	if owner != null and not is_ancestor_of(owner): return
	if event.keycode == KEY_ESCAPE and is_instance_valid(_dialog):
		_close_dialog()
	elif (event.ctrl_pressed or event.meta_pressed) and event.keycode == KEY_F:
		_search.grab_focus()
	elif (event.ctrl_pressed or event.meta_pressed) and event.shift_pressed and event.keycode == KEY_N:
		_name_dialog("", false)
	elif owner is LineEdit or owner is TextEdit: return
	elif event.keycode == KEY_F2 and not _selected.is_empty(): _name_dialog(_selected, false)
	elif event.keycode in [KEY_ENTER, KEY_KP_ENTER] and not _selected.is_empty(): _activate(_selected)
	elif event.keycode == KEY_BACKSPACE and not location.is_empty(): navigate(DesktopOrganization.parent_of(location))
	else: return
	get_viewport().set_input_as_handled()

func _exit_tree() -> void :
	_flush_note()

func _icon_button(kind: String, title: String) -> Button:
	var b: = _text_button("")
	b.custom_minimum_size = Vector2(36, 36)
	b.tooltip_text = title
	var center: = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	OsTheme.full_rect(center)
	b.add_child(center)
	center.add_child(OsIcon.create(kind, 19))
	return b

func _text_button(text: String) -> Button:
	var b: = Button.new()
	b.text = text
	b.custom_minimum_size.y = 34
	b.add_theme_font_size_override("font_size", 13)
	OsTheme.style_ghost_button(b, 8, OsTheme.TEXT_DIM)
	return b

static func _t(key: String, fallback: String) -> String:
	return OsTheme.tr_os(key, fallback)

func _ignore_mouse(node: Node) -> void :
	if node is Control: node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children(): _ignore_mouse(child)
