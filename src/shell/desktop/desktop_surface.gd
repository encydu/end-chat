class_name DesktopSurface
extends Control

















const UiPreferences = preload("res://src/services/ui_preferences.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")
const CryptoWidgetScript = preload("res://src/shell/desktop/crypto_widget.gd")
const CountBadgeScript = preload("res://src/ui/count_badge.gd")
const StoryContext = preload("res://src/services/story_context.gd")

signal app_activated(app_id: String)


signal context_requested(app_id: String, at: Vector2)
signal organization_changed
signal folder_requested(folder_id: String)



const CELL: = Vector2(104.0, 102.0)
const TILE: = Vector2(94.0, 92.0)


const MARGIN_LEFT: = 24.0
const MARGIN_RIGHT: = 18.0
const MARGIN_TOP: = OsTheme.TOP_BAR_HEIGHT + 14.0
const MARGIN_BOTTOM: = OsTheme.DOCK_HEIGHT + OsTheme.DOCK_MARGIN * 2.0 + 10.0




const DEFAULT_COLUMNS: = 2

var app_nodes: Dictionary = {}


var _badges: Dictionary = {}
var _wallpaper: TextureRect
var _icon_layer: Control
var crypto_widget: CryptoWidget

var _slots: Dictionary = {}



var _placed_for: = Vector2i.ZERO


var _built_for: = ""

var _refresh_pending: = false
var _drop_slot: = Vector2i(-1, -1)






const FADE_SECONDS: = 1.5
var _wallpaper_next: TextureRect
var _rotation: Timer
var _rotation_index: = -1
var _fade: Tween

func refresh_wallpaper() -> void :
	if _wallpaper == null: return
	_stop_rotation()
	if _fade != null and _fade.is_valid(): _fade.kill()
	_wallpaper.modulate.a = 1.0
	if _wallpaper_next != null:
		_wallpaper_next.visible = false
		_wallpaper_next.modulate.a = 0.0

	_wallpaper.stretch_mode = UiPreferences.wallpaper_stretch_mode()
	if _wallpaper_next != null: _wallpaper_next.stretch_mode = _wallpaper.stretch_mode
	OsWallpaper.apply(_wallpaper, UiPreferences.get_wallpaper_path())
	if UiPreferences.is_wallpaper_rotating() and not HalloweenTheme.enabled(): _start_rotation()


func current_wallpaper_path() -> String:
	var playlist: Array = UiPreferences.get_wallpaper_playlist()
	if _rotation_index >= 0 and _rotation_index < playlist.size(): return str(playlist[_rotation_index])
	return UiPreferences.get_wallpaper_path()

func is_wallpaper_rotating() -> bool:
	return _rotation != null and not _rotation.is_stopped()

func _start_rotation() -> void :
	var playlist: Array = UiPreferences.get_wallpaper_playlist()

	_rotation_index = maxi(0, playlist.find(UiPreferences.get_wallpaper_path()))
	OsWallpaper.apply(_wallpaper, str(playlist[_rotation_index]))
	if _rotation == null:
		_rotation = Timer.new()
		_rotation.name = "WallpaperRotation"
		_rotation.timeout.connect(advance_wallpaper)
		add_child(_rotation)
	_rotation.wait_time = float(UiPreferences.get_wallpaper_interval())
	_rotation.start()

func _stop_rotation() -> void :
	_rotation_index = -1
	if _rotation != null: _rotation.stop()


func advance_wallpaper() -> void :
	if HalloweenTheme.enabled(): return
	var playlist: Array = UiPreferences.get_wallpaper_playlist()
	if playlist.size() < 2 or _wallpaper == null: return
	_rotation_index = (_rotation_index + 1) % playlist.size()
	var texture: = OsWallpaper.texture(str(playlist[_rotation_index]))
	if texture == null: return
	if _wallpaper_next == null:
		_wallpaper_next = TextureRect.new()
		_wallpaper_next.name = "WallpaperNext"
		_wallpaper_next.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_wallpaper_next.stretch_mode = UiPreferences.wallpaper_stretch_mode()
		_wallpaper_next.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_wallpaper_next.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_wallpaper_next)
		move_child(_wallpaper_next, _wallpaper.get_index() + 1)
	if _fade != null and _fade.is_valid(): _fade.kill()
	_wallpaper_next.texture = texture
	_wallpaper_next.modulate.a = 0.0
	_wallpaper_next.visible = true
	_fade = create_tween()


	_fade.set_parallel(true)
	_fade.tween_property(_wallpaper_next, "modulate:a", 1.0, FADE_SECONDS).set_trans(Tween.TRANS_SINE)
	_fade.tween_property(_wallpaper, "modulate:a", 0.0, FADE_SECONDS).set_trans(Tween.TRANS_SINE)
	_fade.chain().tween_callback( func() -> void :
		if _wallpaper == null or _wallpaper_next == null: return
		_wallpaper.texture = _wallpaper_next.texture
		_wallpaper.modulate.a = 1.0
		_wallpaper_next.visible = false
		_wallpaper_next.modulate.a = 0.0)

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_PASS
	gui_input.connect( func(event: InputEvent) -> void :
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			accept_event()
			context_requested.emit("", event.global_position))
	var backdrop: = ColorRect.new()
	backdrop.name = "WallpaperBackdrop"
	backdrop.color = Color.BLACK
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	_wallpaper = TextureRect.new()
	_wallpaper.name = "Wallpaper"
	_wallpaper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_wallpaper.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_wallpaper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wallpaper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_wallpaper)
	refresh_wallpaper()

	var shade: = ColorRect.new()
	shade.color = Color(0.025, 0.035, 0.07, 0.12)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	add_child(HalloweenAtmosphere.new())

	_icon_layer = Control.new()
	_icon_layer.name = "Icons"
	_icon_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_icon_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_icon_layer)
	_icon_layer.draw.connect(_draw_drop_slot)



	crypto_widget = CryptoWidgetScript.new()
	crypto_widget.name = "CryptoWidget"
	crypto_widget.open_requested.connect( func() -> void : app_activated.emit("crypto"))
	add_child(crypto_widget)
	apply_widget_preference()

	resized.connect(_on_resized)
	DesktopAppearanceSettings.events.changed.connect(apply_appearance)
	DesktopAppearanceSettings.add_palette(self)
	refresh()



func cell_size() -> Vector2: return tile_size() + Vector2(10, 10) * DesktopAppearanceSettings.scale_for("icons")
func tile_size() -> Vector2:
	var factor: = DesktopAppearanceSettings.scale_for("icons")

	var caption_height: = 3 * clampi(roundi(13 * factor), 11, 16)
	return Vector2(TILE.x * factor, maxf(TILE.y * factor, 58 * factor + 4 + caption_height))
func margin_top() -> float: return DesktopAppearanceSettings.top_height() + 14.0
func margin_bottom() -> float: return DesktopAppearanceSettings.dock_reserve() + 10.0

func apply_appearance() -> void :

	refresh_wallpaper()
	_built_for = ""
	refresh()

func columns() -> int:
	return maxi(1, int(floorf((size.x - MARGIN_LEFT - MARGIN_RIGHT) / cell_size().x)))

func rows() -> int:
	return maxi(1, int(floorf((size.y - margin_top() - margin_bottom()) / cell_size().y)))


func cell_origin(slot: Vector2i) -> Vector2:
	return Vector2(
		MARGIN_LEFT + float(slot.x) * cell_size().x, 
		margin_top() + float(slot.y) * cell_size().y)


func slot_at(point: Vector2) -> Vector2i:
	var local: = point - Vector2(MARGIN_LEFT, margin_top())
	return Vector2i(
		clampi(int(roundf(local.x / cell_size().x)), 0, columns() - 1), 
		clampi(int(roundf(local.y / cell_size().y)), 0, rows() - 1))

func _slot_taken(slot: Vector2i, except: String) -> String:
	for app_id in _slots:
		if str(app_id) != except and _slots[app_id] == slot:
			return str(app_id)
	return ""



func _first_free_slot(except: String = "") -> Vector2i:
	var total: = columns() * rows()
	for index in range(total):
		var slot: = _default_slot(index)
		if slot.x < columns() and slot.y < rows() and _slot_taken(slot, except).is_empty():
			return slot

	return Vector2i(columns() - 1, rows() - 1)




func _default_slot(index: int) -> Vector2i:
	var height: = maxi(1, rows())
	var per_block: = DEFAULT_COLUMNS * height
	var block: = index / per_block
	var within: = index % per_block
	return Vector2i(block * DEFAULT_COLUMNS + within % DEFAULT_COLUMNS, within / DEFAULT_COLUMNS)










func sync_apps() -> void :
	if _icon_layer == null: return


	refresh_badges()
	if get_viewport().gui_is_dragging(): return
	if _signature() == _built_for and not _refresh_pending: return
	refresh()

func _signature() -> String:
	return ",".join(OsAppCatalog.desktop_window_ids()) + ":" + str(DesktopOrganization.revision)

func refresh() -> void :
	if _icon_layer == null: return
	if get_viewport().gui_is_dragging():
		_refresh_pending = true
		return
	_refresh_pending = false
	_built_for = _signature()
	app_nodes.clear()
	_badges.clear()
	for child in _icon_layer.get_children():
		_icon_layer.remove_child(child)
		child.queue_free()
	_slots.clear()


	_placed_for = Vector2i.ZERO

	for app_id in DesktopOrganization.visible_items(OsAppCatalog.desktop_window_ids()):
		var id: = str(app_id)
		var tile: = _make_tile(id)
		_icon_layer.add_child(tile)
		app_nodes[id] = tile
	_apply_layout()
	refresh_badges()







func _apply_layout() -> void :
	if _icon_layer == null or app_nodes.is_empty(): return
	if size.x <= 1.0 or size.y <= 1.0: return
	var grid: = Vector2i(columns(), rows())
	if grid == _placed_for:
		_layout_icons()
		return
	if _placed_for == Vector2i.ZERO:
		_assign_slots()
	else:
		_clamp_slots()
	_placed_for = grid
	_layout_icons()


func _assign_slots() -> void :
	var saved: Dictionary = DesktopOrganization.icon_slots(UiPreferences.get_desktop_icon_slots())
	_slots.clear()
	var index: = 0
	for app_id in app_nodes:
		var id: = str(app_id)
		var wanted: Vector2i = saved.get(id, Vector2i(-1, -1))
		var fits: = wanted.x >= 0 and wanted.x < columns() and wanted.y >= 0 and wanted.y < rows()
		if fits and _slot_taken(wanted, id).is_empty():
			_slots[id] = wanted
		else:

			var home: = _default_slot(index)
			var free: = home.x < columns() and home.y < rows() and _slot_taken(home, id).is_empty()
			_slots[id] = home if free else _first_free_slot(id)
		index += 1



func _clamp_slots() -> void :
	var last_column: = columns() - 1
	var last_row: = rows() - 1
	for app_id in _slots.keys():
		var slot: Vector2i = _slots[app_id]
		if slot.x <= last_column and slot.y <= last_row: continue
		var clamped: = Vector2i(mini(slot.x, last_column), mini(slot.y, last_row))
		_slots[app_id] = clamped if _slot_taken(clamped, str(app_id)).is_empty() else _first_free_slot(str(app_id))

func _layout_icons() -> void :
	for app_id in app_nodes:
		var tile: Control = app_nodes[app_id]
		if not is_instance_valid(tile) or not _slots.has(app_id): continue
		tile.position = cell_origin(_slots[app_id]) + (cell_size() - tile_size()) * 0.5
		tile.size = tile_size()








func refresh_badges() -> void :
	for app_id in _badges:
		var badge: Variant = _badges[app_id]
		if badge is CountBadge and is_instance_valid(badge):
			var ids: = DesktopOrganization.app_contents(app_id, OsAppCatalog.desktop_window_ids()) if DesktopOrganization.is_folder(app_id) else [app_id]
			var count: = 0
			var pulse: = false
			for id in ids:
				count += StoryContext.badge_count(str(id))
				pulse = pulse or StoryContext.badge_pulses(str(id))
			(badge as CountBadge).set_count(count)
			(badge as CountBadge).set_pulse(pulse)

func apply_widget_preference() -> void :
	if crypto_widget == null or not is_instance_valid(crypto_widget): return
	crypto_widget.visible = UiPreferences.get_crypto_widget_shown()




func apply_widget_state() -> void :
	apply_widget_preference()
	if crypto_widget != null and is_instance_valid(crypto_widget):
		crypto_widget.apply_saved_state()

func _on_resized() -> void :

	if crypto_widget != null and is_instance_valid(crypto_widget):
		crypto_widget.clamp_into_view()
	_apply_layout()

func _make_tile(app_id: String) -> Control:
	var tile: = OsFileItem.new()
	tile.name = "DesktopItem_" + app_id.replace(":", "_")
	tile.item_id = app_id
	tile.drop_location = app_id
	tile.accepts_files = DesktopOrganization.is_folder(app_id)
	tile.custom_minimum_size = tile_size()
	tile.size = tile_size()
	tile.tooltip_text = NovaFilesView.item_title(app_id)
	tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	OsTheme.style_ghost_button(tile, 12)


	tile.pressed.connect(_activate.bind(app_id))
	tile.gui_input.connect( func(event: InputEvent) -> void :
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			tile.accept_event()
			context_requested.emit(app_id, event.global_position))
	tile.drop_check = func(at: Vector2, data: Variant) -> bool: return _can_drop_data(tile.position + at, data)
	tile.drop_action = func(at: Vector2, data: Variant) -> void : _drop_data(tile.position + at, data)
	var stack: = VBoxContainer.new()
	stack.add_theme_constant_override("separation", 4)
	OsTheme.full_rect(stack)
	tile.add_child(stack)
	var icon: = TextureRect.new()
	icon.texture = NovaFilesView.item_icon(app_id)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var density: = DesktopAppearanceSettings.scale_for("icons")
	icon.custom_minimum_size = Vector2(58, 58) * density
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(icon)
	if DesktopOrganization.is_folder(app_id):
		var previews: = DesktopOrganization.contents(app_id, OsAppCatalog.desktop_window_ids())
		for index in mini(4, previews.size()):
			var preview: = TextureRect.new()
			preview.texture = NovaFilesView.item_icon(previews[index])
			preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			preview.size = Vector2(12, 12) * density
			preview.position = Vector2(16 + (index % 2) * 14, 25 + (index / 2) * 14) * density
			icon.add_child(preview)
	var badge: CountBadge = CountBadgeScript.new()
	badge.configure(maxf(16, 18.0 * density), 11, Color(0.06, 0.05, 0.09, 0.9), Vector2(5.0, -5.0))
	icon.add_child(badge)
	_badges[app_id] = badge
	var label: = Label.new()
	label.text = NovaFilesView.item_title(app_id)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.clip_text = true
	label.max_lines_visible = 2
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_font_size_override("font_size", clampi(roundi(13 * density), 11, 16))

	label.custom_minimum_size.y = 3 * clampi(roundi(13 * density), 11, 16)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 0)
	stack.add_child(label)
	_ignore_tile_mouse(stack)
	return tile

func _ignore_tile_mouse(node: Control) -> void :
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		if child is Control: _ignore_tile_mouse(child)

func _activate(id: String) -> void :
	if DesktopOrganization.is_folder(id) or DesktopOrganization.is_document(id): folder_requested.emit(id)
	else: app_activated.emit(id)

func _save_slots() -> void :

	var saved: = DesktopOrganization.icon_slots(UiPreferences.get_desktop_icon_slots())
	saved.merge(_slots, true)


	if DesktopOrganization.save_icon_slots(saved):
		UiPreferences.set_desktop_icon_slots(saved)


func _file_drop_target(at: Vector2) -> String:
	for id in app_nodes:
		if DesktopOrganization.is_folder(id) and (app_nodes[id] as Control).get_rect().has_point(at): return id
	return ""

func _can_drop_data(at: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.get("nova_files", false)\
	and DesktopOrganization.can_move(str(data.get("id", "")), _file_drop_target(at))

func _drop_data(at: Vector2, data: Variant) -> void :
	if not _can_drop_data(at, data): return


	if get_viewport().gui_is_dragging(): _finish_drop.call_deferred(at, str(data.id), _file_drop_target(at))
	else: _finish_drop(at, str(data.id), _file_drop_target(at))

func _finish_drop(at: Vector2, id: String, target: String) -> void :
	if DesktopOrganization.parent_of(id) != target:
		if not DesktopOrganization.move_item(id, target): return
		refresh()
	if target.is_empty() and _slots.has(id):
		var slot: = slot_at(at - cell_size() * 0.5)
		var occupant: = _slot_taken(slot, id)
		if not occupant.is_empty(): _slots[occupant] = _slots[id]
		_slots[id] = slot
		_layout_icons()
		_save_slots()
	organization_changed.emit()

func _process(_delta: float) -> void :
	var next: = Vector2i(-1, -1)
	if get_viewport().gui_is_dragging():
		var hovered: = get_viewport().gui_get_hovered_control()
		var point: = get_local_mouse_position()
		if (hovered == self or (hovered != null and _icon_layer.is_ancestor_of(hovered)))\
		and _can_drop_data(point, get_viewport().gui_get_drag_data()) and _file_drop_target(point).is_empty():
			next = slot_at(point - cell_size() * 0.5)
	if next != _drop_slot:
		_drop_slot = next
		_icon_layer.queue_redraw()

func _draw_drop_slot() -> void :
	if _drop_slot.x >= 0:
		_icon_layer.draw_style_box(OsTheme.flat(OsTheme.ACCENT_WASH, 12, 2, OsTheme.ACCENT_TEXT), Rect2(cell_origin(_drop_slot), cell_size()))
