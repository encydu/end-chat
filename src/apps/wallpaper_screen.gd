class_name WallpaperScreen
extends PanelContainer














const TextCatalog = preload("res://src/services/text_catalog.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")
const CustomWallpapers = preload("res://src/services/custom_wallpapers.gd")

const BG: = Color("0e0a17")
const CARD: = Color("1a1330")
const CARD_HOVER: = Color("241a42")
const LINE: = Color("332552")
const ACCENT: = Color("7c4dff")
const ACCENT_BRIGHT: = Color("a882ff")
const INK: = Color("ede9f7")
const MUTED: = Color("9c93b8")

const COLUMNS: = 5
const TILE_W: = 206.0
const TILE_H: = 116.0

var _engine: StoryEngine
var _compact: = false
var _built: = false

var _expanded: Dictionary = {}

var _tiles: Dictionary = {}
var _preview: Control
var _preview_title: Label
var _preview_sub: Label
var _interval_chips: Dictionary = {}
var _count_label: Label
var _file_dialog: FileDialog
var _import_busy: = false
var _import_status: = ""
var _import_error: = false

func setup(engine: StoryEngine = null) -> void :
	_engine = engine
	if not _built: _build()
	else: _render()

func refresh() -> void :
	if not _built: _build()
	else: _render()

func set_compact_layout(compact: bool) -> void :
	_compact = compact
	if _built: _render()

func _ready() -> void :
	if not _built: _build()
	DesktopAppearanceSettings.events.changed.connect(refresh)



func tile_count() -> int:
	return _tiles.size()

func has_tile(path: String) -> bool:
	return _tiles.has(path)

func choose(path: String) -> void :
	if not TextureProvider.texture_exists(path): return

	UiPreferences.set_wallpaper_interval(0)
	UiPreferences.set_wallpaper_path(path)
	_refresh_shells()
	_render()

func toggle_in_rotation(path: String) -> bool:
	var added: = UiPreferences.toggle_wallpaper_in_playlist(path)
	_refresh_shells()
	_render()
	return added

func set_interval(seconds: int) -> void :
	UiPreferences.set_wallpaper_interval(seconds)
	_refresh_shells()
	_render()



func set_fill(fill: bool) -> void :
	UiPreferences.set_wallpaper_fill(fill)
	_refresh_shells()
	_render()

func clear_rotation() -> void :
	UiPreferences.set_wallpaper_playlist([])
	UiPreferences.set_wallpaper_interval(0)
	_refresh_shells()
	_render()


func disable_halloween() -> void :
	DesktopAppearanceSettings.update({"halloween": false})
	_refresh_shells()
	_render()

func is_desktop_only_notice_shown() -> bool:
	return _compact and _built and _tiles.is_empty()

func open_image_picker() -> void :
	if _compact or _import_busy or OS.has_feature("web"): return
	var picker: = _get_image_picker()
	picker.title = _t("wallpaper.import", "Import an image")
	picker.popup_centered_clamped(Vector2i(900, 600))

func _get_image_picker() -> FileDialog:
	if not is_instance_valid(_file_dialog):
		_file_dialog = FileDialog.new()
		_file_dialog.name = "WallpaperImagePicker"
		_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
		_file_dialog.use_native_dialog = true
		_file_dialog.mode_overrides_title = false
		_file_dialog.filters = PackedStringArray(["*.png,*.jpg,*.jpeg,*.webp ; PNG, JPEG, WebP"])
		_file_dialog.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
		_file_dialog.file_selected.connect(_on_image_selected)
		add_child(_file_dialog)
	return _file_dialog

func _on_image_selected(source: String) -> void :
	if _compact or _import_busy: return
	_import_busy = true
	_import_error = false
	_import_status = _t("wallpaper.importing", "Importing image…")
	_render()

	await get_tree().process_frame
	await get_tree().process_frame
	_import_busy = false
	import_image(source)

func import_image(source: String) -> Dictionary:
	if _compact: return {"error": "desktop"}
	var result: = CustomWallpapers.import_file(source)
	_import_error = result.has("error")
	if _import_error:
		_import_status = _import_error_text(str(result.error))
		_render()
		return result
	UiPreferences.set_wallpaper_interval(0)
	UiPreferences.set_wallpaper_path(str(result.path))
	_expanded["imports"] = true
	_import_status = _t("wallpaper.import_success", "Your image is now the wallpaper. A copy is kept in My imports.")
	_refresh_shells()
	_render()
	return result

func remove_import(path: String) -> void :
	if not CustomWallpapers.remove(path):
		_import_error = true
		_import_status = _t("wallpaper.import_remove_error", "This image could not be removed. Try again in a moment.")
	else:
		UiPreferences.forget_wallpaper_photo(path)
		if UiPreferences.get_chosen_wallpaper() == path: UiPreferences.reset_wallpaper()
		_import_error = false
		_import_status = _t("wallpaper.import_removed", "Image removed from My imports. Your original file is unchanged.")
	_refresh_shells()
	_render()

func _import_error_text(error: String) -> String:
	match error:
		"format": return _t("wallpaper.import_format_error", "Choose a PNG, JPEG or WebP image.")
		"size": return _t("wallpaper.import_size_error", "This image exceeds 32 MB. Choose a smaller file.")
		"dimensions": return _t("wallpaper.import_dimensions_error", "This image is too large. Choose a version of up to 64 megapixels.")
		"read": return _t("wallpaper.import_read_error", "This file could not be read. Make sure it is still available on your computer.")
		"write": return _t("wallpaper.import_write_error", "The image could not be saved. Check your free disk space and the game’s permissions.")
		_: return _t("wallpaper.import_image_error", "This image could not be opened. Try another PNG, JPEG or WebP file.")



func _build() -> void :
	_built = true
	add_theme_stylebox_override("panel", _panel(BG, 0.0))
	clip_contents = true
	_render()

func _render() -> void :

	for child in get_children():
		if child is Control:
			remove_child(child)
			child.queue_free()
	_tiles.clear()
	_interval_chips.clear()
	var frame: = UiKit.pad(self, 18, 14, 18, 14)
	var column: = UiKit.column(frame, 14)

	var header: = UiKit.row(column, 16, true, true)
	var title: = _label(_t("wallpaper.title", "Wallpaper"), 34, INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	if _compact:
		var notice: = UiKit.wrapped_label(_t("wallpaper.desktop_only", "This page only exists on the desktop interface: that's where wallpapers rotate. Switch to desktop mode from Settings → Display."), 15, MUTED)
		column.add_child(notice)
		return
	var import_button: = _chip(_t("wallpaper.import", "Import an image"), true)
	import_button.name = "ImportWallpaper"
	import_button.text = _t("wallpaper.import", "Import an image")
	import_button.disabled = _import_busy or OS.has_feature("web")
	import_button.pressed.connect(open_image_picker)
	header.add_child(import_button)
	if HalloweenTheme.enabled():


		var banner: = UiKit.row(column, 12, true, true)
		var notice: = UiKit.wrapped_label(_t("wallpaper.halloween_notice", "Halloween uses its own wallpaper. Your choice returns when you switch off the theme in Settings → Display."), 14, ACCENT_BRIGHT)
		notice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		banner.add_child(notice)
		var off: = _chip(_t("wallpaper.halloween_off", "Turn off the Halloween theme"), false, "link")
		off.name = "HalloweenOff"
		off.pressed.connect(disable_halloween)
		banner.add_child(off)
	column.add_child(UiKit.wrapped_label(_t("wallpaper.subtitle", "Click a wallpaper to set it. The small dot in the corner keeps it for the slideshow."), 14, MUTED))
	if not _import_status.is_empty():
		var status: = UiKit.wrapped_label(_import_status, 13, Color("ffadb8") if _import_error else ACCENT_BRIGHT)
		status.name = "ImportStatus"
		column.add_child(status)

	var scroll: = UiKit.scroll(column)
	scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var content: = UiKit.column(scroll, 14)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	_build_current(content)
	_build_imports(content)
	_build_section(content, "builtin", _t("wallpaper.section_builtin", "GAME WALLPAPERS"), WallpaperCatalog.in_category(WallpaperCatalog.BUILTIN_CATEGORY))
	for category in WallpaperCatalog.categories():
		_build_section(content, "cat:" + str(category), str(category).to_upper(), WallpaperCatalog.in_category(str(category)))
	_build_photos(content)


func _build_current(content: VBoxContainer) -> void :
	var card: = _card(content, _t("wallpaper.current", "CURRENT"))
	var row: = UiKit.row(card, 18, true)
	row.add_theme_constant_override("separation", 18)
	var pad: = UiKit.pad(row, 10, 10, 0, 10)
	_preview = _thumbnail(UiPreferences.get_wallpaper_path(), Vector2(320, 180), 12)
	pad.add_child(_preview)

	var info: = UiKit.column(null, 6)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(info)
	var chosen: = UiPreferences.get_wallpaper_path()
	_preview_title = _label(_title_of(chosen), 20, INK)
	_preview_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(_preview_title)
	_preview_sub = _label(_category_label(chosen), 13, MUTED)
	info.add_child(_preview_sub)

	var spacer: = Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	info.add_child(spacer)
	info.add_child(_label(_t("wallpaper.display", "Display"), 15, INK))


	var display: = UiKit.row(info, 0, false)
	display.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var fill: = UiPreferences.get_wallpaper_fill()
	var fill_chip: = _segment(_t("wallpaper.fill", "Fill the screen"), fill, true)
	fill_chip.name = "FillScreen"
	fill_chip.pressed.connect(set_fill.bind(true))
	display.add_child(fill_chip)
	var fit_chip: = _segment(_t("wallpaper.fit", "Whole image"), not fill, false)
	fit_chip.name = "FitImage"
	fit_chip.pressed.connect(set_fill.bind(false))
	display.add_child(fit_chip)
	info.add_child(UiKit.wrapped_label(_t("wallpaper.fill_hint", "Fill: no black bars, the image is cropped. Whole image: the entire picture, with black bars."), 12, MUTED))
	var spacer_2: = Control.new()
	spacer_2.custom_minimum_size = Vector2(0, 6)
	info.add_child(spacer_2)
	info.add_child(_label(_t("wallpaper.rotation", "Slideshow"), 15, INK))
	var chips: = UiKit.flow(info, 8, 8)
	var current: = UiPreferences.get_wallpaper_interval()
	for seconds in UiPreferences.WALLPAPER_INTERVALS:
		var chip: = _chip(_interval_label(int(seconds)), int(seconds) == current)
		chip.pressed.connect(set_interval.bind(int(seconds)))
		chips.add_child(chip)
		_interval_chips[int(seconds)] = chip

	var playlist: Array = UiPreferences.get_wallpaper_playlist()
	var status: = _t("wallpaper.selected_count", "{n} wallpapers kept").replace("{n}", str(playlist.size()))
	if current > 0 and playlist.size() < 2:
		status += " — " + _t("wallpaper.need_two", "keep at least two for the slideshow to run.")
	elif current > 0:
		status += " — " + _t("wallpaper.fade_note", "they cross-fade into each other.")
	else:
		status += " — " + _t("wallpaper.selected_hint", "pick an interval to rotate them.")
	_count_label = UiKit.wrapped_label(status, 13, MUTED)
	info.add_child(_count_label)
	if not playlist.is_empty():
		var clear: = _chip(_t("wallpaper.clear", "Clear selection"), false, "secondary")
		clear.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		clear.pressed.connect(clear_rotation)
		info.add_child(clear)

func _build_section(content: VBoxContainer, id: String, heading: String, items: Array, imported: bool = false) -> void :
	if items.is_empty(): return
	var card: = _card(content, heading, items.size())
	var chosen: = UiPreferences.get_chosen_wallpaper()
	for i in items.size():
		if i >= COLUMNS and str((items[i] as Dictionary).get("path", "")) == chosen and not _expanded.has(id): _expanded[id] = true
	var expanded: = bool(_expanded.get(id, false))
	var shown: = items if expanded or items.size() <= COLUMNS else items.slice(0, COLUMNS)
	var grid: = UiKit.flow(card, 12, 14)
	for entry in shown:
		grid.add_child(_tile(str((entry as Dictionary).get("path", "")), str((entry as Dictionary).get("title", "")), imported))
	if items.size() > COLUMNS:
		var more: = _chip(_t("wallpaper.show_less", "Show less") if expanded
			else _t("wallpaper.show_all", "Show all ({n})").replace("{n}", str(items.size())) + " ▾", false, "link")
		more.size_flags_horizontal = Control.SIZE_SHRINK_END
		more.pressed.connect( func() -> void :
			_expanded[id] = not expanded
			_render())
		card.add_child(more)

func _build_imports(content: VBoxContainer) -> void :
	var imports: = CustomWallpapers.entries()
	if imports.is_empty():
		var card: = _card(content, _t("wallpaper.imports", "MY IMPORTS"), 0)
		card.add_child(UiKit.wrapped_label(_t("wallpaper.import_hint", "Use “Import an image” to add a picture from your computer. PNG, JPEG or WebP, up to 32 MB. A copy is kept on this device."), 13, MUTED))
	else:
		_build_section(content, "imports", _t("wallpaper.imports", "MY IMPORTS"), imports, true)


func _build_photos(content: VBoxContainer) -> void :
	var chosen: = UiPreferences.get_chosen_wallpaper()
	if not CustomWallpapers.is_import(chosen) and WallpaperCatalog.find(chosen).is_empty() and ResourceLoader.exists(chosen): UiPreferences.remember_wallpaper_photo(chosen)
	var photos: Array = UiPreferences.get_wallpaper_photos()
	var card: = _card(content, _t("wallpaper.section_photos", "YOUR PHOTOS"), photos.size())
	if photos.is_empty():
		card.add_child(UiKit.wrapped_label(_t("wallpaper.photos_empty", "In the Gallery, open a photo and tap “Wallpaper”: it will show up here, and you can keep it for the slideshow."), 13, MUTED))
		return
	var expanded: = bool(_expanded.get("photos", false))
	var shown: = photos if expanded or photos.size() <= COLUMNS else photos.slice(0, COLUMNS)
	var grid: = UiKit.flow(card, 12, 14)
	for path in shown:
		grid.add_child(_tile(str(path), _photo_title(str(path)), true))
	if photos.size() > COLUMNS:
		var more: = _chip(_t("wallpaper.show_less", "Show less") if expanded
			else _t("wallpaper.show_all", "Show all ({n})").replace("{n}", str(photos.size())) + " ▾", false, "link")
		more.size_flags_horizontal = Control.SIZE_SHRINK_END
		more.pressed.connect( func() -> void :
			_expanded["photos"] = not expanded
			_render())
		card.add_child(more)



func _tile(path: String, title: String, removable: bool = false) -> Control:
	var chosen: = path == UiPreferences.get_chosen_wallpaper()
	var in_rotation: = UiPreferences.get_wallpaper_playlist().has(path)
	var button: = Button.new()
	button.name = "Tile_" + path.get_file().get_basename()
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(TILE_W, TILE_H + 40)
	button.tooltip_text = title
	for state in ["normal", "pressed", "focus"]: button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.add_theme_stylebox_override("hover", _panel(CARD_HOVER, 14.0))
	button.pressed.connect(choose.bind(path))

	var column: = UiKit.column(button, 6)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var holder: = Control.new()
	holder.custom_minimum_size = Vector2(TILE_W, TILE_H)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(holder)
	var thumb: = _thumbnail(path, Vector2(TILE_W, TILE_H), 10, chosen)
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(thumb)
	if chosen:
		var check: = _corner(holder, "✓", ACCENT, Vector2(8, 8))
		check.tooltip_text = _t("wallpaper.in_place", "Current")
	var rotate: = _corner(holder, "●" if in_rotation else "+", ACCENT if in_rotation else Color(0.06, 0.04, 0.1, 0.72), Vector2(TILE_W - 32, 8))
	rotate.tooltip_text = _t("wallpaper.remove_rotation", "Remove from the slideshow") if in_rotation else _t("wallpaper.add_rotation", "Keep for the slideshow")
	rotate.pressed.connect( func() -> void : toggle_in_rotation(path))
	if removable:
		var forget: = _corner(holder, "×", Color(0.06, 0.04, 0.1, 0.72), Vector2(TILE_W - 32, TILE_H - 32))
		if CustomWallpapers.is_import(path):
			forget.tooltip_text = _t("wallpaper.remove_import", "Remove from My imports — keep the original file")
			forget.pressed.connect(remove_import.bind(path))
		else:
			forget.tooltip_text = _t("wallpaper.forget_photo", "Remove from “Your photos”")
			forget.pressed.connect( func() -> void :
				UiPreferences.forget_wallpaper_photo(path)
				_refresh_shells()
				_render())
	var name: = UiKit.wrapped_label(title, 12, INK if chosen else MUTED)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.max_lines_visible = 2
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(name)
	_tiles[path] = button
	return button

const CORNER: = 28.0

func _corner(holder: Control, glyph: String, background: Color, at: Vector2) -> Button:
	var button: = Button.new()
	button.text = glyph
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(CORNER, CORNER)

	button.position = Vector2(at.x - (CORNER - 24.0) if at.x > 24.0 else at.x, at.y - (CORNER - 24.0) if at.y > 24.0 else at.y)
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)

	button.add_theme_stylebox_override("normal", _panel(background, CORNER / 2.0, Color(1, 1, 1, 0.35)))
	button.add_theme_stylebox_override("hover", _panel(ACCENT_BRIGHT, CORNER / 2.0, Color(1, 1, 1, 0.6)))
	button.add_theme_stylebox_override("pressed", _panel(ACCENT, CORNER / 2.0, Color(1, 1, 1, 0.6)))
	holder.add_child(button)
	return button


func _thumbnail(path: String, size: Vector2, radius: float, ring: bool = false) -> Control:
	var frame: = PanelContainer.new()
	frame.custom_minimum_size = size
	frame.clip_contents = true
	var style: = _panel(CARD, radius, ACCENT_BRIGHT if ring else LINE)
	if ring: style.set_border_width_all(3)
	frame.add_theme_stylebox_override("panel", style)
	var image: = TextureRect.new()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if CustomWallpapers.is_import(path): image.texture = CustomWallpapers.texture(path, true)
	elif _compact: TextureProvider.apply_texture(image, path)
	else: OsWallpaper.apply(image, path)
	frame.add_child(image)
	return frame

func _card(parent: VBoxContainer, heading: String, count: int = -1) -> VBoxContainer:
	var head: = UiKit.row(parent, 8, true)
	head.add_child(_label(heading, 12, ACCENT_BRIGHT))
	if count >= 0:
		var n: = _label(str(count), 12, MUTED)
		head.add_child(n)
	var card: = PanelContainer.new()
	card.add_theme_stylebox_override("panel", _panel(CARD, 18.0, LINE))
	parent.add_child(card)
	var pad: = UiKit.pad(card, 14, 12, 14, 12)
	return UiKit.column(pad, 10)








const CHIP_HEIGHT: = 38.0
const CHIP_RADIUS: = 19.0

func _chip(text: String, selected: bool, kind: String = "toggle") -> Button:
	var button: = Button.new()
	button.text = ("✓ " + text) if selected and kind == "toggle" else text
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(0, CHIP_HEIGHT)
	button.add_theme_font_size_override("font_size", 14)
	match kind:
		"link":
			button.add_theme_color_override("font_color", ACCENT_BRIGHT)
			button.add_theme_color_override("font_hover_color", INK)
			button.add_theme_color_override("font_pressed_color", INK)
			button.add_theme_stylebox_override("normal", _chip_style(Color.TRANSPARENT, Color.TRANSPARENT))
			button.add_theme_stylebox_override("hover", _chip_style(CARD_HOVER, Color.TRANSPARENT))
			button.add_theme_stylebox_override("pressed", _chip_style(CARD_HOVER, LINE))
		"secondary":
			button.add_theme_color_override("font_color", MUTED)
			button.add_theme_color_override("font_hover_color", INK)
			button.add_theme_color_override("font_pressed_color", INK)
			button.add_theme_stylebox_override("normal", _chip_style(Color.TRANSPARENT, LINE))
			button.add_theme_stylebox_override("hover", _chip_style(CARD_HOVER, ACCENT_BRIGHT))
			button.add_theme_stylebox_override("pressed", _chip_style(LINE, ACCENT_BRIGHT))
		_:
			button.add_theme_color_override("font_color", Color.WHITE if selected else INK)
			button.add_theme_color_override("font_hover_color", Color.WHITE)
			button.add_theme_color_override("font_pressed_color", Color.WHITE)
			if selected:
				button.add_theme_stylebox_override("normal", _chip_style(ACCENT, ACCENT_BRIGHT))
				button.add_theme_stylebox_override("hover", _chip_style(ACCENT_BRIGHT, ACCENT_BRIGHT))
			else:
				button.add_theme_stylebox_override("normal", _chip_style(CARD_HOVER, LINE))
				button.add_theme_stylebox_override("hover", _chip_style(LINE, ACCENT_BRIGHT))
			button.add_theme_stylebox_override("pressed", _chip_style(ACCENT, ACCENT_BRIGHT))
	return button



func _segment(text: String, selected: bool, left: bool) -> Button:
	var button: = _chip(text, selected, "toggle")
	for state in ["normal", "hover", "pressed"]:
		var style: = button.get_theme_stylebox(state) as StyleBoxFlat
		if style == null: continue
		style = style.duplicate()
		style.corner_radius_top_left = int(CHIP_RADIUS) if left else 0
		style.corner_radius_bottom_left = int(CHIP_RADIUS) if left else 0
		style.corner_radius_top_right = 0 if left else int(CHIP_RADIUS)
		style.corner_radius_bottom_right = 0 if left else int(CHIP_RADIUS)
		button.add_theme_stylebox_override(state, style)
	return button

func _chip_style(background: Color, border: Color) -> StyleBoxFlat:
	var style: = _panel(background, CHIP_RADIUS, border)
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	return style



func _interval_label(seconds: int) -> String:
	match seconds:
		0: return _t("wallpaper.interval_off", "Off")
		10: return _t("wallpaper.interval_10", "10 s")
		30: return _t("wallpaper.interval_30", "30 s")
		60: return _t("wallpaper.interval_60", "1 min")
		300: return _t("wallpaper.interval_300", "5 min")
		_: return _t("wallpaper.interval_3600", "1 h")

func _title_of(path: String) -> String:
	if CustomWallpapers.is_import(path): return CustomWallpapers.title_of(path)
	var entry: = WallpaperCatalog.find(path)
	if not entry.is_empty():
		if str(entry.get("category", "")) == WallpaperCatalog.BUILTIN_CATEGORY:
			return _t("wallpaper.builtin_phone", "Phone") if path == UiPreferences.DEFAULT_PHONE_WALLPAPER else _t("wallpaper.builtin_desktop", "Desktop")
		return str(entry.get("title", ""))
	return _photo_title(path)

func _category_label(path: String) -> String:
	if CustomWallpapers.is_import(path): return _t("wallpaper.imports_one", "My imports")
	var entry: = WallpaperCatalog.find(path)
	if entry.is_empty(): return _t("wallpaper.section_photos_one", "Your photos")
	if str(entry.get("category", "")) == WallpaperCatalog.BUILTIN_CATEGORY: return _t("wallpaper.section_builtin_one", "Game wallpaper")
	return str(entry.get("category", ""))


func _photo_title(path: String) -> String:
	if _engine != null and _engine.repository != null:
		var suffix: String = {"fr": "", "en": "_en", "es": "_es", "pt_br": "_pt_br"}.get(UiPreferences.get_language_id(), "")
		for media_id in _engine.unlocked_media:
			var record: Dictionary = _engine.repository.get_media(str(media_id))
			if str(record.get("path", "")) == path:
				return str(record.get("title" + suffix, record.get("title", media_id)))
	return WallpaperCatalog.title_of(path)

func _refresh_shells() -> void :
	var tree: = get_tree()
	if tree == null or tree.root == null: return
	for node in tree.root.find_children("*", "Control", true, false):
		if node != self and node.has_method("refresh_wallpaper"): node.call("refresh_wallpaper")

func _label(text: String, size: int, color: Color) -> Label:
	return UiKit.plain_label(text, size, color)

func _panel(background: Color, radius: float, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var style: = UiKit.card_style(background, int(radius))
	if border.a > 0.0:
		style.set_border_width_all(1)
		style.border_color = border
	return style

func _t(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)
