class_name GalleryView
extends VBoxContainer













const MediaViewerScript = preload("res://src/ui/overlays/media_viewer.gd")
const ChatGlyphScript = preload("res://src/ui/chat/chat_glyph.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")
const DragScrollScript = preload("res://src/ui/drag_scroll.gd")
const ContentAudienceScript = preload("res://src/services/content_audience.gd")

const BG: = Color("0e0a17")
const SURFACE: = Color("1a1330")
const SURFACE_HOVER: = Color("241a42")
const LOCKED: = Color("140f24")
const LINE: = Color("332552")
const ACCENT: = Color("7c4dff")
const ACCENT_BRIGHT: = Color("a882ff")
const INK: = Color("ede9f7")
const MUTED: = Color("9c93b8")
const GOLD: = Color("ffcb6b")


const PLAYTEST_TINT: = Color("7de2b0")


const TIER_TINTS: = {"incoming": Color("6aa9ff"), "supporter": Color("ff5f9e")}

const ALL_LIBRARIES: = "Toutes"



const PHONE_UI_SCALE: = 1.95


const BLUR_WIDTH: = 10

static var _blur_cache: Dictionary = {}




const FILL_BATCH: = 4
var _fill_generation: = 0
var _loading: Control
var _loading_label: Label
var _loading_bar: ProgressBar
var _loading_spinner: Control
var _loading_angle: = 0.0

var engine: StoryEngine

var _quiet_change: = false


var _stale: = false

var _refresh_queued: = false
var query: = ""
var selected_library: = ALL_LIBRARIES
var favorites_only: = false
var grid: GridContainer
var library_row: HBoxContainer
var progress_label: Label
var progress_bar: ProgressBar
var empty_label: Label
var search_edit: LineEdit
var phone_layout: = false
var compact_layout_forced: = false




func _ui_scale() -> float:
	return PHONE_UI_SCALE if phone_layout else 1.0

func _s(value: float) -> float:
	return value * _ui_scale()

func _i(value: int) -> int:
	return int(round(float(value) * _ui_scale()))



func _t(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)

func set_compact_layout(enabled: bool) -> void :
	phone_layout = enabled
	compact_layout_forced = enabled

func setup(value: StoryEngine) -> void :
	engine = value
	phone_layout = compact_layout_forced or get_viewport_rect().size.x < 700.0
	_build()
	engine.changed.connect(_on_engine_changed)
	get_viewport().size_changed.connect(_on_viewport_changed)
	resized.connect(_on_desktop_resized)
	refresh()





func _on_engine_changed() -> void :
	if _quiet_change or _refresh_queued:
		return
	_refresh_queued = true
	call_deferred("_queued_refresh")

func _queued_refresh() -> void :
	_refresh_queued = false
	refresh()




func _notification(what: int) -> void :
	if (what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_ENTER_TREE) and _stale:
		call_deferred("_catch_up")

func _catch_up() -> void :
	if _stale and is_visible_in_tree():
		refresh()



func _build() -> void :
	add_theme_constant_override("separation", 0)
	add_theme_stylebox_override("panel", _panel(BG, 0.0))





	var frame_margin: = MarginContainer.new()
	frame_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL


	var side_pad: = _i(16) if phone_layout else 28
	var edge_pad: = int(_s(14)) if phone_layout else 24
	frame_margin.add_theme_constant_override("margin_left", side_pad)
	frame_margin.add_theme_constant_override("margin_right", side_pad)
	frame_margin.add_theme_constant_override("margin_top", edge_pad)
	frame_margin.add_theme_constant_override("margin_bottom", edge_pad)
	add_child(frame_margin)
	var column: = VBoxContainer.new()
	column.add_theme_constant_override("separation", _i(14) if phone_layout else 18)
	frame_margin.add_child(column)

	var header: = HBoxContainer.new()
	header.add_theme_constant_override("separation", _i(12))
	column.add_child(header)

	var heading_box: = VBoxContainer.new()
	heading_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading_box.add_theme_constant_override("separation", _i(6))
	header.add_child(heading_box)
	var title: = Label.new()
	title.text = _t("gallery.title", "Memories")
	title.add_theme_font_size_override("font_size", _i(34))
	title.add_theme_color_override("font_color", INK)
	heading_box.add_child(title)
	progress_label = Label.new()
	progress_label.add_theme_font_size_override("font_size", _i(13))
	progress_label.add_theme_color_override("font_color", MUTED)
	heading_box.add_child(progress_label)

	var favorite_button: = Button.new()
	favorite_button.text = _t("gallery.favorites", "★ Favourites")
	favorite_button.toggle_mode = true
	favorite_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_style_chip(favorite_button, false)
	favorite_button.toggled.connect( func(enabled: bool) -> void :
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
	search_edit.text_changed.connect( func(value: String) -> void :
		query = value.strip_edges().to_lower()
		refresh()
	)
	column.add_child(search_edit)

	var library_scroll: = ScrollContainer.new()
	library_scroll.custom_minimum_size.y = _s(54)
	library_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	library_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	library_scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	column.add_child(library_scroll)



	DragScrollScript.attach(library_scroll, Callable(), true)
	library_row = HBoxContainer.new()
	library_row.add_theme_constant_override("separation", _i(8))
	library_scroll.add_child(library_row)



	var host: = Control.new()
	host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(host)
	var scroll: = ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	host.add_child(scroll)
	_build_loading(host)




	DragScrollScript.attach(scroll)
	grid = GridContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.columns = _column_count()


	var gap: = 6 if phone_layout else _i(14)
	grid.add_theme_constant_override("h_separation", gap)
	grid.add_theme_constant_override("v_separation", gap)
	scroll.add_child(grid)

	empty_label = Label.new()
	empty_label.text = _t("gallery.empty", "No photo matches these filters.")
	empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty_label.add_theme_font_size_override("font_size", _i(15))
	empty_label.add_theme_color_override("font_color", MUTED)





func _build_loading(host: Control) -> void :
	_loading = PanelContainer.new()
	_loading.name = "Loading"
	_loading.visible = false
	_loading.mouse_filter = Control.MOUSE_FILTER_STOP
	_loading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_loading.add_theme_stylebox_override("panel", _panel(Color(BG, 0.92), 0.0))
	host.add_child(_loading)
	var center: = CenterContainer.new()
	_loading.add_child(center)
	var box: = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", _i(14))
	center.add_child(box)
	_loading_spinner = Control.new()
	_loading_spinner.name = "Spinner"
	_loading_spinner.custom_minimum_size = Vector2(_s(44), _s(44))
	_loading_spinner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_loading_spinner.draw.connect(_draw_spinner)
	box.add_child(_loading_spinner)
	var title: = Label.new()
	title.text = _t("gallery.loading", "Loading the gallery…")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", _i(16))
	title.add_theme_color_override("font_color", INK)
	box.add_child(title)
	_loading_label = Label.new()
	_loading_label.name = "LoadingCount"
	_loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_label.add_theme_font_size_override("font_size", _i(12))
	_loading_label.add_theme_color_override("font_color", MUTED)
	box.add_child(_loading_label)
	_loading_bar = ProgressBar.new()
	_loading_bar.name = "LoadingBar"
	_loading_bar.show_percentage = false
	_loading_bar.custom_minimum_size = Vector2(_s(220), _s(6))
	_loading_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_loading_bar.add_theme_stylebox_override("background", _panel(LINE, _s(3)))
	_loading_bar.add_theme_stylebox_override("fill", _panel(ACCENT_BRIGHT, _s(3)))
	box.add_child(_loading_bar)

func _draw_spinner() -> void :
	var c: = _loading_spinner.size * 0.5
	var r: = minf(c.x, c.y) - _s(3)
	_loading_spinner.draw_arc(c, r, 0.0, TAU, 48, Color(LINE, 0.9), _s(4), true)
	_loading_spinner.draw_arc(c, r, _loading_angle, _loading_angle + TAU * 0.28, 24, ACCENT_BRIGHT, _s(4), true)

func _process(delta: float) -> void :
	if _loading != null and _loading.visible and _loading_spinner != null:
		_loading_angle = fmod(_loading_angle + delta * 5.2, TAU)
		_loading_spinner.queue_redraw()

func _show_loading(done: int, total: int) -> void :
	if _loading == null or not is_instance_valid(_loading):
		return
	_loading.visible = done < total
	_loading_bar.max_value = maxf(float(total), 1.0)
	_loading_bar.value = float(done)
	_loading_label.text = _t("gallery.loading_count", "%d / %d pictures") % [done, total]

func is_loading() -> bool:
	return _loading != null and is_instance_valid(_loading) and _loading.visible



func refresh() -> void :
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
	var shown: = _filtered_items()


	var viewer_items: Array = shown.filter( func(id): return engine.unlocked_media.has(str(id)))
	_fill_generation += 1
	if shown.is_empty():
		_show_loading(0, 0)
		grid.add_child(empty_label)
		return
	_fill(shown, viewer_items, _fill_generation)




func _fill(shown: Array, viewer_items: Array, generation: int) -> void :
	_show_loading(0, shown.size())
	var done: = 0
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



func _rebuild_libraries() -> void :
	UiKit.clear(library_row)
	var totals: Dictionary = {}
	var opened: Dictionary = {}
	for media_id in _catalog():
		var library: = _library_of(str(media_id))
		totals[library] = int(totals.get(library, 0)) + 1
		if engine.unlocked_media.has(str(media_id)):
			opened[library] = int(opened.get(library, 0)) + 1
	var names: Array = totals.keys()
	names.sort()
	names.push_front(ALL_LIBRARIES)
	totals[ALL_LIBRARIES] = _catalog().size()
	opened[ALL_LIBRARIES] = engine.unlocked_media.size()
	for library in names:
		var name: = str(library)
		var button: = Button.new()

		var shown_name: = _t("gallery.all", "All") if name == ALL_LIBRARIES else name
		button.text = "%s  %d/%d" % [shown_name, int(opened.get(name, 0)), int(totals.get(name, 0))]
		button.toggle_mode = true
		button.button_pressed = name == selected_library
		_style_chip(button, button.button_pressed)
		button.pressed.connect(_select_library.bind(name))
		library_row.add_child(button)

func _select_library(library: String) -> void :
	selected_library = library
	refresh()

func _library_of(media_id: String) -> String:
	return str(engine.repository.get_media(media_id).get("collection", "Photos"))





func _catalog() -> Array:
	var ids: Array = engine.repository.gallery_media.keys()
	for media_id in engine.unlocked_media:
		var id: = str(media_id)
		if not ids.has(id) and engine.repository.media.has(id):
			ids.append(id)
	return ids




func _filtered_items() -> Array:
	var result: Array = []
	for media_id in _catalog():
		var id: = str(media_id)
		var unlocked: = engine.unlocked_media.has(id)
		if favorites_only and not engine.favorite_media.has(id):
			continue
		if selected_library != ALL_LIBRARIES and _library_of(id) != selected_library:
			continue
		if not query.is_empty():


			var record: = engine.repository.get_media(id)
			var searchable: = "%s %s %s %s" % [record.get("title", ""), TextCatalog.content_field(record, "title", ""), record.get("collection", ""), id] if unlocked else _library_of(id)
			if not searchable.to_lower().contains(query):
				continue
		result.append(id)
	return result



func _add_media_card(media_id: String, viewer_items: Array) -> void :
	var unlocked: = engine.unlocked_media.has(media_id)
	var record: = engine.repository.get_media(media_id)
	if phone_layout:
		_add_phone_tile(media_id, viewer_items, unlocked, record)
		return
	var card: = PanelContainer.new()
	card.custom_minimum_size = Vector2(_s(230), _s(285))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _panel(SURFACE if unlocked else LOCKED, _s(18), LINE))
	grid.add_child(card)

	var box: = VBoxContainer.new()
	box.add_theme_constant_override("separation", _i(10))
	card.add_child(box)

	var frame: = Control.new()
	frame.custom_minimum_size = Vector2(0, _s(205))
	frame.clip_contents = true
	box.add_child(frame)

	if unlocked:
		var image_button: = TextureButton.new()
		image_button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		image_button.ignore_texture_size = true
		image_button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		var path: = str(record.get("path", ""))
		if ResourceLoader.exists(path):
			image_button.texture_normal = TextureProvider.media_texture(record)
		image_button.pressed.connect(_open_viewer.bind(media_id, viewer_items))
		frame.add_child(image_button)
		var seal: = _content_seal(record)
		if seal != null:
			frame.add_child(seal)
	else:
		_build_locked_preview(frame, record)
	var tag: = _tier_tag(media_id)
	if tag != null:
		frame.add_child(tag)

	var footer: = HBoxContainer.new()
	box.add_child(footer)
	var labels: = VBoxContainer.new()
	labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	labels.add_theme_constant_override("separation", _i(2))
	footer.add_child(labels)
	var title: = Label.new()
	title.text = TextCatalog.content_field(record, "title", media_id) if unlocked else _t("gallery.locked", "Locked photo")
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.add_theme_font_size_override("font_size", _i(16))
	title.add_theme_color_override("font_color", INK if unlocked else MUTED)
	labels.add_child(title)
	var caption: = Label.new()
	var fresh: = unlocked and not engine.viewed_media.has(media_id)
	caption.text = _library_of(media_id) + (("  ·  " + _t("gallery.new", "New")) if fresh else "")
	caption.add_theme_font_size_override("font_size", _i(12))
	caption.add_theme_color_override("font_color", ACCENT_BRIGHT if fresh else MUTED)
	labels.add_child(caption)

	if unlocked:
		var favorite: = Button.new()
		favorite.name = "FavoriteStar"
		favorite.focus_mode = Control.FOCUS_NONE
		favorite.custom_minimum_size = Vector2(_s(44), _s(44))
		favorite.add_theme_font_size_override("font_size", _i(18))
		favorite.add_theme_color_override("font_hover_color", GOLD)
		favorite.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		favorite.add_theme_stylebox_override("hover", _panel(SURFACE_HOVER, _s(12)))
		favorite.add_theme_stylebox_override("pressed", _panel(SURFACE_HOVER, _s(12)))
		_paint_star(favorite, engine.favorite_media.has(media_id))
		favorite.pressed.connect(_toggle_favorite.bind(media_id, favorite))
		footer.add_child(favorite)





func _add_phone_tile(media_id: String, viewer_items: Array, unlocked: bool, record: Dictionary) -> void :


	var edge: = floorf((1080.0 - 16.0 - 12.0) / 3.0)
	var tile: = Control.new()
	tile.custom_minimum_size = Vector2(0.0, edge)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.clip_contents = true
	grid.add_child(tile)

	if not unlocked:
		_build_locked_preview(tile, record)
		var locked_tag: = _tier_tag(media_id)
		if locked_tag != null:
			tile.add_child(locked_tag)
		return

	var photo: = TextureButton.new()
	photo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	photo.ignore_texture_size = true
	photo.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_COVERED
	var path: = str(record.get("path", ""))
	if ResourceLoader.exists(path):
		photo.texture_normal = TextureProvider.media_texture(record)
	photo.pressed.connect(_open_viewer.bind(media_id, viewer_items))
	tile.add_child(photo)
	var seal: = _content_seal(record)
	if seal != null:
		tile.add_child(seal)
	var tag: = _tier_tag(media_id, true)
	if tag != null:
		tile.add_child(tag)

	if not engine.viewed_media.has(media_id):
		var fresh_dot: = Panel.new()
		fresh_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fresh_dot.set_anchors_preset(Control.PRESET_TOP_LEFT)
		fresh_dot.offset_left = 14.0
		fresh_dot.offset_top = 14.0
		fresh_dot.offset_right = 36.0
		fresh_dot.offset_bottom = 36.0
		fresh_dot.add_theme_stylebox_override("panel", _panel(ACCENT_BRIGHT, 11.0))
		tile.add_child(fresh_dot)

	var favorite: = Button.new()
	favorite.name = "FavoriteStar"
	favorite.focus_mode = Control.FOCUS_NONE
	favorite.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	favorite.offset_left = -78.0
	favorite.offset_top = -78.0
	favorite.offset_right = -10.0
	favorite.offset_bottom = -10.0
	favorite.add_theme_font_size_override("font_size", 34)
	favorite.add_theme_color_override("font_pressed_color", GOLD)
	var badge_style: = _panel(Color(0.0, 0.0, 0.0, 0.38), 34.0)
	badge_style.set_content_margin_all(0.0)
	for state in ["normal", "hover", "pressed"]:
		favorite.add_theme_stylebox_override(state, badge_style)
	_paint_star(favorite, engine.favorite_media.has(media_id))
	favorite.pressed.connect(_toggle_favorite.bind(media_id, favorite))
	tile.add_child(favorite)



func _paint_star(button: Button, starred: bool) -> void :
	button.text = "★" if starred else "☆"
	if phone_layout:


		var tint: = GOLD if starred else Color(1.0, 1.0, 1.0, 0.85)
		button.add_theme_color_override("font_color", tint)
		button.add_theme_color_override("font_hover_color", tint)
		button.add_theme_color_override("font_hover_pressed_color", GOLD)
		return
	button.tooltip_text = _t("gallery.unfavorite", "Remove from favourites") if starred else _t("gallery.favorite", "Add to favourites")
	button.add_theme_color_override("font_color", GOLD if starred else MUTED)





func _toggle_favorite(media_id: String, button: Button) -> void :
	_quiet_change = true


	if engine.unlocked_media.has(media_id):
		GalleryCollection.record_favorite_choice(media_id, not engine.favorite_media.has(media_id))
	engine.toggle_media_favorite(media_id)
	_quiet_change = false


	var starred: = engine.favorite_media.has(media_id)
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

func _update_progress() -> void :
	var total: = _catalog().size()
	var unlocked: = engine.unlocked_media.size()
	progress_label.text = _t("gallery.progress", "%d of %d unlocked  ·  %d favourites") % [unlocked, total, engine.favorite_media.size()]
	progress_bar.max_value = maxf(float(total), 1.0)
	progress_bar.value = float(unlocked)




func _content_seal(record: Dictionary) -> Control:
	var playtest: = bool(record.get("playtest", false))
	if not playtest and not bool(record.get("premium", false)):
		return null
	var tint: = PLAYTEST_TINT if playtest else GOLD
	var seal: = PanelContainer.new()
	seal.name = "PlaytestSeal" if playtest else "PremiumSeal"
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var seal_style: = _panel(Color(0.09, 0.07, 0.16, 0.92), _s(10), Color(tint, 0.55))
	seal_style.set_content_margin_all(_s(5))
	seal.add_theme_stylebox_override("panel", seal_style)
	seal.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	seal.grow_horizontal = Control.GROW_DIRECTION_END
	seal.grow_vertical = Control.GROW_DIRECTION_BEGIN
	seal.offset_left = _s(8)
	seal.offset_bottom = - _s(8)
	if playtest:
		var glyph: = ChatGlyphScript.new()
		glyph.kind = "flask"
		glyph.color = tint
		glyph.custom_minimum_size = Vector2(_s(20), _s(20))
		seal.add_child(glyph)
	else:
		var icon: = TextureRect.new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture = load("res://assets/ui/icons/premium_content.png")
		icon.custom_minimum_size = Vector2(_s(20), _s(20))
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		seal.add_child(icon)
	return seal







func _tier_tag(media_id: String, top: bool = false) -> Control:
	var audience: = ContentAudienceScript.photo_audience(media_id)
	if not TIER_TINTS.has(audience):
		return null
	var tint: Color = TIER_TINTS[audience]
	var tag: = PanelContainer.new()
	tag.name = "TierTag"
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: = _panel(Color(0.09, 0.07, 0.16, 0.92), _s(10), Color(tint, 0.7))
	style.content_margin_left = _s(8)
	style.content_margin_right = _s(8)
	style.content_margin_top = _s(3)
	style.content_margin_bottom = _s(3)
	tag.add_theme_stylebox_override("panel", style)
	tag.set_anchors_preset(Control.PRESET_TOP_RIGHT if top else Control.PRESET_BOTTOM_RIGHT)
	tag.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tag.grow_vertical = Control.GROW_DIRECTION_END if top else Control.GROW_DIRECTION_BEGIN
	tag.offset_right = - _s(8)
	if top:
		tag.offset_top = _s(8)
	else:
		tag.offset_bottom = - _s(8)
	var label: = Label.new()
	label.text = ContentAudienceScript.label(audience)
	label.add_theme_font_size_override("font_size", _i(12))
	label.add_theme_color_override("font_color", tint)
	tag.add_child(label)
	return tag




func _build_locked_preview(frame: Control, record: Dictionary) -> void :
	var path: = str(record.get("path", ""))
	var blurred: = TextureRect.new()
	blurred.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blurred.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	blurred.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	blurred.texture = _blurred_texture(path)
	blurred.modulate = Color(0.62, 0.58, 0.78)
	frame.add_child(blurred)

	var veil: = ColorRect.new()
	veil.color = Color(0.055, 0.04, 0.1, 0.55)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_child(veil)

	var center: = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_child(center)
	var medallion: = PanelContainer.new()
	medallion.custom_minimum_size = Vector2(_s(58), _s(58))
	medallion.add_theme_stylebox_override("panel", _panel(Color(0.09, 0.07, 0.16, 0.92), _s(29), Color(ACCENT_BRIGHT, 0.55)))
	center.add_child(medallion)
	var padlock: = ChatGlyphScript.new()
	padlock.kind = "lock"
	padlock.color = ACCENT_BRIGHT
	padlock.custom_minimum_size = Vector2(_s(24), _s(24))
	medallion.add_child(padlock)

	var seal: = _content_seal(record)
	if seal != null:
		frame.add_child(seal)

func _blurred_texture(path: String) -> Texture2D:
	if _blur_cache.has(path):
		return _blur_cache[path]
	var texture: Texture2D = load(path) if ResourceLoader.exists(path) else null
	if texture == null:
		_blur_cache[path] = null
		return null
	var image: = texture.get_image()
	if image == null:
		_blur_cache[path] = null
		return null

	if image.is_compressed():
		image.decompress()
	var height: = maxi(int(round(float(BLUR_WIDTH) * float(image.get_height()) / maxf(float(image.get_width()), 1.0))), 1)
	image.resize(BLUR_WIDTH, height, Image.INTERPOLATE_LANCZOS)
	var blurred: = ImageTexture.create_from_image(image)
	_blur_cache[path] = blurred
	return blurred

func _open_viewer(media_id: String, viewer_items: Array) -> void :
	var viewer: MediaViewer = MediaViewerScript.new()
	get_tree().root.add_child(viewer)
	viewer.open(engine, media_id, viewer_items)



func _panel(color: Color, radius: float, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var box: = StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(int(radius))
	if border.a > 0.0:
		box.set_border_width_all(1)
		box.border_color = border
	box.content_margin_left = _s(14)
	box.content_margin_top = _s(12)
	box.content_margin_right = _s(14)
	box.content_margin_bottom = _s(12)
	return box

func _bar(color: Color) -> StyleBoxFlat:
	var box: = StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(3)
	return box

func _style_chip(button: Button, active: bool) -> void :
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = _s(44)
	button.add_theme_font_size_override("font_size", _i(14))
	button.add_theme_color_override("font_color", Color.WHITE if active else MUTED)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_stylebox_override("normal", _panel(ACCENT if active else SURFACE, _s(22), ACCENT_BRIGHT if active else LINE))
	button.add_theme_stylebox_override("hover", _panel(ACCENT_BRIGHT if active else SURFACE_HOVER, _s(22), ACCENT_BRIGHT))
	button.add_theme_stylebox_override("pressed", _panel(ACCENT, _s(22), ACCENT_BRIGHT))



func _column_count() -> int:

	if compact_layout_forced:
		return 3
	if not phone_layout and size.x > 0:
		return clampi(int((size.x - 56 + 14) / 244), 1, 5)
	var width: = get_viewport_rect().size.x
	if width < 980.0:
		return 2
	return 3

func _on_desktop_resized() -> void :
	if not phone_layout and is_instance_valid(grid): grid.columns = _column_count()

func _on_viewport_changed() -> void :
	var next_phone: = compact_layout_forced or get_viewport_rect().size.x < 700.0
	grid.columns = _column_count()
	if next_phone != phone_layout:
		phone_layout = next_phone
		refresh()
