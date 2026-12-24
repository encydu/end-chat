class_name OsStartMenu
extends Control

signal app_launched(app_id: String)
signal power_action(action_id: String)
signal dismissed

const StoryContext = preload("res://src/services/story_context.gd")

const PANEL_SIZE:= Vector2(620.0, 600.0)
const GRID_COLUMNS:= 6
const TILE_SIZE:= Vector2(91.0, 96.0)

var _scrim: Control
var _panel: PanelContainer
var _search: LineEdit
var _grid: GridContainer
var _empty_label: Label
var _recent_row: HBoxContainer
var _recent_section: VBoxContainer
var _user_label: Label
var _power_menu: PanelContainer

var _recent_ids: Array[String] = []
var _filter:= ""

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	OsTheme.full_rect(self)
	_build()

func _build() -> void:
	_scrim = Control.new()
	_scrim.name = "Scrim"
	_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	OsTheme.full_rect(_scrim)
	_scrim.gui_input.connect(_on_scrim_input)
	add_child(_scrim)

	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.custom_minimum_size = PANEL_SIZE
	_panel.add_theme_stylebox_override("panel", OsTheme.elevated(OsTheme.FLYOUT, 20, 34))
	add_child(_panel)

	var margin:= UiKit.pad(_panel, 22, 20, 22, 16)

	var column:= UiKit.column(margin, 14, false)

	_build_search(column)
	_build_pinned(column)
	_build_recent(column)
	column.add_child(OsTheme.separator())
	_build_footer(column)
	_build_power_menu()

func _build_search(column: VBoxContainer) -> void:
	var search_row:= PanelContainer.new()
	search_row.custom_minimum_size = Vector2(0.0, 44.0)
	search_row.add_theme_stylebox_override("panel", OsTheme.flat(Color(1.0, 1.0, 1.0, 0.05), OsTheme.RADIUS_CTRL, 1, OsTheme.STROKE))
	column.add_child(search_row)

	var row:= UiKit.row(search_row, 8)

	var lead:= Control.new()
	lead.custom_minimum_size = Vector2(6.0, 0.0)
	lead.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lead)

	var icon:= OsIcon.create("search", 15.0, OsTheme.TEXT_DIM)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)

	_search = LineEdit.new()
	_search.placeholder_text = OsTheme.tr_os("search_apps", "Search apps")
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	OsTheme.style_line_edit(_search)
	_search.add_theme_stylebox_override("normal", OsTheme.empty_style())
	_search.add_theme_stylebox_override("focus", OsTheme.empty_style())
	_search.text_changed.connect(_on_search_changed)
	_search.text_submitted.connect(_on_search_submitted)
	row.add_child(_search)

func _build_pinned(column: VBoxContainer) -> void:
	var header:= HBoxContainer.new()
	column.add_child(header)
	var title:= OsTheme.label(OsTheme.tr_os("pinned", "Pinned"), OsTheme.FONT_HEADING, OsTheme.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var scroll:= ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0.0, 300.0)
	DragScroll.attach(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	OsTheme.style_scroll(scroll)
	column.add_child(scroll)

	var holder:= UiKit.column(scroll, -1)
	_grid = UiKit.grid(holder, GRID_COLUMNS, 4, 4)

	_empty_label = OsTheme.label(OsTheme.tr_os("no_matching_apps", "No matching apps"), OsTheme.FONT_SMALL, OsTheme.TEXT_FAINT, HORIZONTAL_ALIGNMENT_CENTER)
	_empty_label.visible = false
	_empty_label.custom_minimum_size = Vector2(0.0, 70.0)
	_empty_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.add_child(_empty_label)

func _build_recent(column: VBoxContainer) -> void:
	_recent_section = VBoxContainer.new()
	_recent_section.add_theme_constant_override("separation", 8)
	column.add_child(_recent_section)

	_recent_section.add_child(OsTheme.label(OsTheme.tr_os("recent", "Recent"), OsTheme.FONT_HEADING, OsTheme.TEXT))

	_recent_row = HBoxContainer.new()
	_recent_row.add_theme_constant_override("separation", 6)
	_recent_section.add_child(_recent_row)

func _build_footer(column: VBoxContainer) -> void:
	var footer:= UiKit.row(column, 10)

	var user_button:= Button.new()
	user_button.custom_minimum_size = Vector2(0.0, 38.0)
	user_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	user_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	user_button.text = "      "
	OsTheme.style_ghost_button(user_button, OsTheme.RADIUS_CTRL)
	user_button.pressed.connect( func() -> void: _emit_launch("settings"))
	footer.add_child(user_button)

	var avatar:= OsIcon.create("user", 17.0, OsTheme.TEXT_DIM)
	OsTheme.anchor_to(avatar, Control.PRESET_CENTER_LEFT, 10.0, -8.5, 27.0, 8.5)
	user_button.add_child(avatar)

	_user_label = OsTheme.clipped_label("", OsTheme.FONT_SMALL, OsTheme.TEXT)
	OsTheme.anchor_to(_user_label, Control.PRESET_FULL_RECT, 36.0, 0.0, -8.0, 0.0)
	user_button.add_child(_user_label)

	var power_button:= Button.new()
	power_button.custom_minimum_size = Vector2(38.0, 38.0)
	power_button.tooltip_text = OsTheme.tr_os("power_options", "Power options")
	OsTheme.style_ghost_button(power_button, OsTheme.RADIUS_CTRL)
	power_button.pressed.connect(_toggle_power_menu)
	var power_icon:= OsIcon.create("power", 17.0, OsTheme.TEXT)
	OsTheme.anchor_to(power_icon, Control.PRESET_CENTER, -8.5, -8.5, 8.5, 8.5)
	power_button.add_child(power_icon)
	footer.add_child(power_button)

func _build_power_menu() -> void:
	_power_menu = PanelContainer.new()
	_power_menu.name = "PowerMenu"
	_power_menu.visible = false
	_power_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	_power_menu.custom_minimum_size = Vector2(190.0, 0.0)
	_power_menu.add_theme_stylebox_override("panel", OsTheme.elevated(OsTheme.FLYOUT, OsTheme.RADIUS_FLYOUT, 22))
	add_child(_power_menu)

	var margin:= UiKit.pad(_power_menu, 6, 6, 6, 6)

	var column:= UiKit.column(margin, 2, false)

	for entry in [
		["save_game", OsTheme.tr_os("save_game", "Save")],
		["load_game", OsTheme.tr_os("load_game", "Load")],
		["quit", OsTheme.tr_os("quit", "Quit")],
	]:
		var button:= Button.new()
		button.text = str(entry[1])
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(0.0, 34.0)
		button.add_theme_font_size_override("font_size", OsTheme.FONT_SMALL)
		OsTheme.style_ghost_button(button, OsTheme.RADIUS_CTRL)
		button.pressed.connect(_on_power_pressed.bind(str(entry[0])))
		column.add_child(button)

func _rebuild_grid() -> void:
	UiKit.clear(_grid)

	var matches:= 0
	for app_id in OsAppCatalog.ordered_ids():
		if not _passes_filter(app_id):
			continue

		_grid.add_child(_make_tile(app_id))
		matches += 1

	_empty_label.visible = matches == 0

func _passes_filter(app_id: String) -> bool:
	if not OsAppCatalog.desktop_window_ids().has(app_id):
		return false
	if _filter.is_empty():
		return true

	return OsAppCatalog.desktop_title(app_id).to_lower().contains(_filter) or OsAppCatalog.title(app_id).to_lower().contains(_filter)

func _make_tile(app_id: String) -> Control:
	var button:= Button.new()
	button.custom_minimum_size = TILE_SIZE
	button.tooltip_text = OsAppCatalog.desktop_title(app_id)
	OsTheme.style_ghost_button(button, OsTheme.RADIUS_CARD)
	button.pressed.connect(_emit_launch.bind(app_id))

	var column:= VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 6)
	OsTheme.full_rect(column)
	column.offset_top = 10.0
	column.offset_bottom = -8.0
	button.add_child(column)

	var icon:= TextureRect.new()
	icon.texture = OsAppCatalog.icon(app_id)
	icon.custom_minimum_size = Vector2(34.0, 34.0)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(icon)

	var label:= OsTheme.label(OsAppCatalog.desktop_title(app_id), OsTheme.FONT_SMALL, OsTheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(label)
	return button

func _rebuild_recent() -> void:
	UiKit.clear(_recent_row)

	var shown:= 0
	for app_id in _recent_ids:
		if not OsAppCatalog.has_app(app_id) or OsAppCatalog.is_external(app_id) or OsAppCatalog.NEXT_UPDATE_APPS.has(app_id):
			continue

		_recent_row.add_child(_make_recent_chip(app_id))
		shown += 1
		if shown >= 4:
			break

	_recent_section.visible = shown > 0 and _filter.is_empty()

func _make_recent_chip(app_id: String) -> Control:
	var button:= Button.new()
	button.custom_minimum_size = Vector2(140.0, 44.0)
	button.tooltip_text = OsAppCatalog.desktop_title(app_id)
	OsTheme.style_ghost_button(button, OsTheme.RADIUS_CARD, OsTheme.TEXT, OsTheme.CARD_HOVER, OsTheme.PRESSED, OsTheme.CARD)
	button.pressed.connect(_emit_launch.bind(app_id))

	var row:= HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 9)
	OsTheme.full_rect(row)
	row.offset_left = 10.0
	row.offset_right = -10.0
	button.add_child(row)

	var icon:= TextureRect.new()
	icon.texture = OsAppCatalog.icon(app_id)
	icon.custom_minimum_size = Vector2(22.0, 22.0)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)

	var label:= OsTheme.clipped_label(OsAppCatalog.desktop_title(app_id), OsTheme.FONT_SMALL, OsTheme.TEXT)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	return button

func open(recent_ids: Array, dock_top: float) -> void:
	_recent_ids.clear()
	for app_id in recent_ids:
		_recent_ids.append(str(app_id))

	_filter = ""
	_search.text = ""
	_user_label.text = _account_name()
	_rebuild_grid()
	_rebuild_recent()

	visible = true
	_power_menu.visible = false
	_panel.reset_size()
	var panel_size:= Vector2(maxf(_panel.size.x, PANEL_SIZE.x), maxf(_panel.size.y, PANEL_SIZE.y))
	_panel.size = panel_size
	var target_y:= dock_top - panel_size.y - 10.0
	_panel.position = Vector2((size.x - panel_size.x) * 0.5, target_y + 22.0)
	_panel.modulate.a = 0.0
	var tween:= OsTheme.tween(_panel)
	tween.tween_property(_panel, "position:y", target_y, OsTheme.EASE_TIME_SLOW)
	tween.tween_property(_panel, "modulate:a", 1.0, OsTheme.EASE_TIME)
	_search.grab_focus()

func _account_name() -> String:
	return StoryContext.get_player_display_name()

func close() -> void:
	if not visible:
		return

	_power_menu.visible = false
	visible = false
	dismissed.emit()

func toggle(recent_ids: Array, dock_top: float) -> void:
	if visible:
		close()
	else:
		open(recent_ids, dock_top)

func _on_scrim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		close()

func _on_search_changed(new_text: String) -> void:
	_filter = new_text.strip_edges().to_lower()
	_rebuild_grid()
	_rebuild_recent()

func _on_search_submitted(_new_text: String) -> void:
	for app_id in OsAppCatalog.ordered_ids():
		if _passes_filter(app_id):
			_emit_launch(app_id)
			return

func _emit_launch(app_id: String) -> void:
	close()
	app_launched.emit(app_id)

func _toggle_power_menu() -> void:
	if _power_menu.visible:
		_power_menu.visible = false
		return

	_power_menu.visible = true
	_power_menu.reset_size()
	_power_menu.position = Vector2(
		_panel.position.x + _panel.size.x - _power_menu.size.x - 20.0,
		_panel.position.y + _panel.size.y - _power_menu.size.y - 58.0
	)

func _on_power_pressed(action_id: String) -> void:
	_power_menu.visible = false
	close()
	power_action.emit(action_id)
