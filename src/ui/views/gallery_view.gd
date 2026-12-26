class_name GalleryView
extends VBoxContainer

const MediaViewerScript = preload("res://src/ui/overlays/media_viewer.gd")
const ChatGlyphScript = preload("res://src/ui/chat/chat_glyph.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")
const DragScrollScript = preload("res://src/ui/drag_scroll.gd")
const ContentAudienceScript = preload("res://src/services/content_audience.gd")

const Cards = preload("res://src/ui/views/gallery_view_parts/gallery_cards.gd")

const BG:= Color("0e0a17")
const SURFACE:= Color("1a1330")
const SURFACE_HOVER:= Color("241a42")
const LOCKED:= Color("140f24")
const LINE:= Color("332552")
const ACCENT:= Color("7c4dff")
const ACCENT_BRIGHT:= Color("a882ff")
const INK:= Color("ede9f7")
const MUTED:= Color("9c93b8")
const GOLD:= Color("ffcb6b")

const PLAYTEST_TINT:= Color("7de2b0")

const TIER_TINTS:= {"incoming": Color("6aa9ff"), "supporter": Color("ff5f9e")}

const ALL_LIBRARIES:= "Toutes"

const PHONE_UI_SCALE:= 1.95

const BLUR_WIDTH:= 10

static var _blur_cache: Dictionary = {}

const FILL_BATCH:= 4
var _fill_generation:= 0
var _loading: Control
var _loading_label: Label
var _loading_bar: ProgressBar
var _loading_spinner: Control
var _loading_angle:= 0.0

var engine: StoryEngine

var _quiet_change:= false

var _stale:= false

var _refresh_queued:= false
var query:= ""
var selected_library:= ALL_LIBRARIES
var favorites_only:= false
var grid: GridContainer
var library_row: HBoxContainer
var progress_label: Label
var progress_bar: ProgressBar
var empty_label: Label
var search_edit: LineEdit
var phone_layout:= false
var compact_layout_forced:= false

func _ui_scale() -> float:
	return PHONE_UI_SCALE if phone_layout else 1.0

func _s(value: float) -> float:
	return value * _ui_scale()

func _i(value: int) -> int:
	return int(round(float(value) * _ui_scale()))

func _t(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)

func set_compact_layout(enabled: bool) -> void:
	phone_layout = enabled
	compact_layout_forced = enabled

func setup(value: StoryEngine) -> void:
	engine = value
	phone_layout = compact_layout_forced or get_viewport_rect().size.x < 700.0
	_build()
	engine.changed.connect(_on_engine_changed)
	get_viewport().size_changed.connect(_on_viewport_changed)
	resized.connect(_on_desktop_resized)
	refresh()

func _on_engine_changed() -> void:
	if _quiet_change or _refresh_queued:
		return
	_refresh_queued = true
	call_deferred("_queued_refresh")

func _queued_refresh() -> void:
	_refresh_queued = false
	refresh()

func _notification(what: int) -> void:
	if (what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_ENTER_TREE) and _stale:
		call_deferred("_catch_up")

func _catch_up() -> void:
	if _stale and is_visible_in_tree():
		refresh()

func _build() -> void:
	add_theme_constant_override("separation", 0)
	add_theme_stylebox_override("panel", _panel(BG, 0.0))

	var frame_margin:= MarginContainer.new()
	frame_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var side_pad:= _i(16) if phone_layout else 28
	var edge_pad:= int(_s(14)) if phone_layout else 24
	frame_margin.add_theme_constant_override("margin_left", side_pad)
	frame_margin.add_theme_constant_override("margin_right", side_pad)
	frame_margin.add_theme_constant_override("margin_top", edge_pad)
	frame_margin.add_theme_constant_override("margin_bottom", edge_pad)
	add_child(frame_margin)
	var column:= VBoxContainer.new()
	column.add_theme_constant_override("separation", _i(14) if phone_layout else 18)
	frame_margin.add_child(column)

	var header:= HBoxContainer.new()
	header.add_theme_constant_override("separation", _i(12))
	column.add_child(header)

	var heading_box:= VBoxContainer.new()
	heading_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading_box.add_theme_constant_override("separation", _i(6))
	header.add_child(heading_box)
	var title:= Label.new()
	title.text = _t("gallery.title", "Memories")
	title.add_theme_font_size_override("font_size", _i(34))
	title.add_theme_color_override("font_color", INK)
	heading_box.add_child(title)
	progress_label = Label.new()
	progress_label.add_theme_font_size_override("font_size", _i(13))
	progress_label.add_theme_color_override("font_color", MUTED)
	heading_box.add_child(progress_label)

	var favorite_button:= Button.new()
	favorite_button.text = _t("gallery.favorites", "★ Favourites")
	favorite_button.toggle_mode = true
	favorite_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_style_chip(favorite_button, false)
	favorite_button.toggled.connect( func(enabled: bool) -> void:
		favorites_only = enabled
		_style_chip(favorite_button, enabled)
		refresh()
	)
	header.add_child(favorite_button)

	progress_bar = ProgressBar.new()
	progress_bar.custom_minimum_size.y = _s(6)
	progress_bar.show_percentage = false

	progress_bar.add_theme_stylebox_override("background", _bar(Color(1.0, 1.0, 1.0, 0.07)))
	progress_bar.add_theme_stylebox_override("fill", _bar(ACCENT))
	column.add_child(progress_bar)

	search_edit = LineEdit.new()
	search_edit.placeholder_text = _t("gallery.search", "Search a photo or a character…")
	search_edit.clear_button_enabled = true
	search_edit.custom_minimum_size.y = _s(46)
	search_edit.add_theme_font_size_override("font_size", _i(15))
	search_edit.add_theme_stylebox_override("normal", _panel(SURFACE, _s(14), LINE))
	search_edit.add_theme_stylebox_override("focus", _panel(SURFACE_HOVER, _s(14), ACCENT))
	search_edit.add_theme_color_override("font_color", INK)
	search_edit.add_theme_color_override("font_placeholder_color", MUTED)
	search_edit.add_theme_color_override("caret_color", ACCENT_BRIGHT)
	search_edit.text_changed.connect( func(value: String) -> void:
		query = value.strip_edges().to_lower()
		refresh()
	)
	column.add_child(search_edit)

	var library_scroll:= ScrollContainer.new()
	library_scroll.custom_minimum_size.y = _s(54)
	library_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	library_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	library_scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	column.add_child(library_scroll)

	DragScrollScript.attach(library_scroll, Callable(), true)
	library_row = HBoxContainer.new()
	library_row.add_theme_constant_override("separation", _i(8))
	library_scroll.add_child(library_row)

	var host:= Control.new()
	host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(host)
	var scroll:= ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	host.add_child(scroll)
	_build_loading(host)

	DragScrollScript.attach(scroll)
	grid = GridContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.columns = _column_count()

	var gap:= 6 if phone_layout else _i(14)
	grid.add_theme_constant_override("h_separation", gap)
	grid.add_theme_constant_override("v_separation", gap)
	scroll.add_child(grid)

	empty_label = Label.new()
	empty_label.text = _t("gallery.empty", "No photo matches these filters.")
	empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty_label.add_theme_font_size_override("font_size", _i(15))
	empty_label.add_theme_color_override("font_color", MUTED)

func _build_loading(host: Control) -> void:
	Cards.build_loading(self, host)

func _draw_spinner() -> void:
	Cards.draw_spinner(self)

func _process(delta: float) -> void:
	if _loading != null and _loading.visible and _loading_spinner != null:
		_loading_angle = fmod(_loading_angle + delta * 5.2, TAU)
		_loading_spinner.queue_redraw()

func _show_loading(done: int, total: int) -> void:
	Cards.show_loading(self, done, total)

func is_loading() -> bool:
	return _loading != null and is_instance_valid(_loading) and _loading.visible

func refresh() -> void:
	if not is_instance_valid(grid):
		return

	if _quiet_change:
		return

	if not is_visible_in_tree():
		_stale = true
		return
	_stale = false
	_update_progress()
	_rebuild_libraries()

	if empty_label.get_parent() == grid:
		grid.remove_child(empty_label)
	UiKit.clear(grid)
	var shown:= _filtered_items()

	var viewer_items: Array = shown.filter( func(id): return engine.unlocked_media.has(str(id)))
	_fill_generation += 1
	if shown.is_empty():
		_show_loading(0, 0)
		grid.add_child(empty_label)
		return
	_fill(shown, viewer_items, _fill_generation)

func _fill(shown: Array, viewer_items: Array, generation: int) -> void:
	_show_loading(0, shown.size())
	var done:= 0
	for media_id in shown:
		if generation != _fill_generation or not is_instance_valid(grid):
			return
		_add_media_card(str(media_id), viewer_items)
		done += 1
		if done % FILL_BATCH == 0 and done < shown.size():
			_show_loading(done, shown.size())
			await get_tree().process_frame

			while is_instance_valid(grid) and is_inside_tree() and not can_process() and generation == _fill_generation:
				await get_tree().process_frame
	if generation == _fill_generation:
		_show_loading(shown.size(), shown.size())

func _rebuild_libraries() -> void:
	UiKit.clear(library_row)
	var totals: Dictionary = {}
	var opened: Dictionary = {}
	for media_id in _catalog():
		var library:= _library_of(str(media_id))
		totals[library] = int(totals.get(library, 0)) + 1
		if engine.unlocked_media.has(str(media_id)):
			opened[library] = int(opened.get(library, 0)) + 1
	var names: Array = totals.keys()
	names.sort()
	names.push_front(ALL_LIBRARIES)
	totals[ALL_LIBRARIES] = _catalog().size()
	opened[ALL_LIBRARIES] = engine.unlocked_media.size()
	for library in names:
		var name:= str(library)
		var button:= Button.new()

		var shown_name:= _t("gallery.all", "All") if name == ALL_LIBRARIES else name
		button.text = "%s  %d/%d" % [shown_name, int(opened.get(name, 0)), int(totals.get(name, 0))]
		button.toggle_mode = true
		button.button_pressed = name == selected_library
		_style_chip(button, button.button_pressed)
		button.pressed.connect(_select_library.bind(name))
		library_row.add_child(button)

func _select_library(library: String) -> void:
	selected_library = library
	refresh()

func _library_of(media_id: String) -> String:
	return str(engine.repository.get_media(media_id).get("collection", "Photos"))

func _catalog() -> Array:
	var ids: Array = engine.repository.gallery_media.keys()
	for media_id in engine.unlocked_media:
		var id:= str(media_id)
		if not ids.has(id) and engine.repository.media.has(id):
			ids.append(id)
	return ids

func _filtered_items() -> Array:
	var result: Array = []
	for media_id in _catalog():
		var id:= str(media_id)
		var unlocked:= engine.unlocked_media.has(id)
		if favorites_only and not engine.favorite_media.has(id):
			continue
		if selected_library != ALL_LIBRARIES and _library_of(id) != selected_library:
			continue
		if not query.is_empty():

			var record:= engine.repository.get_media(id)
			var searchable:= "%s %s %s %s" % [record.get("title", ""), TextCatalog.content_field(record, "title", ""), record.get("collection", ""), id] if unlocked else _library_of(id)
			if not searchable.to_lower().contains(query):
				continue
		result.append(id)
	return result

func _add_media_card(media_id: String, viewer_items: Array) -> void:
	Cards.add_media_card(self, media_id, viewer_items)

func _add_phone_tile(media_id: String, viewer_items: Array, unlocked: bool, record: Dictionary) -> void:
	Cards.add_phone_tile(self, media_id, viewer_items, unlocked, record)

func _paint_star(button: Button, starred: bool) -> void:
	Cards.paint_star(self, button, starred)

func _toggle_favorite(media_id: String, button: Button) -> void:
	_quiet_change = true

	if engine.unlocked_media.has(media_id):
		GalleryCollection.record_favorite_choice(media_id, not engine.favorite_media.has(media_id))
	engine.toggle_media_favorite(media_id)
	_quiet_change = false

	var starred:= engine.favorite_media.has(media_id)
	if is_instance_valid(button):
		_paint_star(button, starred)
	_update_progress()
	if favorites_only and not starred and is_instance_valid(button):
		var card: Node = button
		while card != null and card.get_parent() != grid:
			card = card.get_parent()
		if card != null:
			grid.remove_child(card)
			card.queue_free()
		if grid.get_child_count() == 0:
			grid.add_child(empty_label)

func _update_progress() -> void:
	Cards.update_progress(self)

func _content_seal(record: Dictionary) -> Control:
	return Cards.content_seal(self, record)

func _tier_tag(media_id: String, top: bool = false) -> Control:
	return Cards.tier_tag(self, media_id, top)

func _build_locked_preview(frame: Control, record: Dictionary) -> void:
	Cards.build_locked_preview(self, frame, record)

func _blurred_texture(path: String) -> Texture2D:
	return Cards.blurred_texture(self, _blur_cache, path)

func _open_viewer(media_id: String, viewer_items: Array) -> void:
	var viewer: MediaViewer = MediaViewerScript.new()
	get_tree().root.add_child(viewer)
	viewer.open(engine, media_id, viewer_items)

func _panel(color: Color, radius: float, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	return Cards.panel(self, color, radius, border)

func _bar(color: Color) -> StyleBoxFlat:
	return Cards.bar(color)

func _style_chip(button: Button, active: bool) -> void:
	Cards.style_chip(self, button, active)

func _column_count() -> int:
	return Cards.column_count(self)

func _on_desktop_resized() -> void:
	if not phone_layout and is_instance_valid(grid): grid.columns = _column_count()

func _on_viewport_changed() -> void:
	var next_phone:= compact_layout_forced or get_viewport_rect().size.x < 700.0
	grid.columns = _column_count()
	if next_phone != phone_layout:
		phone_layout = next_phone
		refresh()
