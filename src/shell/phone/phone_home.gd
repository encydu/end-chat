class_name PhoneHome
extends Control













signal app_activated(app_id: String)

const TextureProvider = preload("res://src/services/texture_provider.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")
const StoryContext = preload("res://src/services/story_context.gd")
const CountBadgeScript = preload("res://src/ui/count_badge.gd")

const CLOCK_FONT: = 132
const DATE_FONT: = 34




const DOCK_APPS: = ["messages", "gallery", "quests", "settings"]

var app_nodes: Dictionary = {}

var _wallpaper: TextureRect
var _scrim: ColorRect
var _clock_label: Label
var _date_label: Label
var _pager: PhonePager
var _dots: HBoxContainer
var _dock: PanelContainer
var _dock_row: HBoxContainer
var _badges: Dictionary = {}
var _last_signature: = ""
var _rows_per_page: = 0



const WALLPAPER_OVERSCAN: = 60.0
var _drift: = 0.0

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_PASS
	_build()
	refresh()
	set_process(true)

func _process(delta: float) -> void :
	_refresh_clock()
	_drift_wallpaper(delta)




func _drift_wallpaper(delta: float) -> void :
	if _wallpaper == null or not is_visible_in_tree():
		return
	_drift += delta
	var parallax: = _pager.scroll_progress() * 26.0 if _pager != null else 0.0
	_wallpaper.position = Vector2(
		- WALLPAPER_OVERSCAN + sin(_drift * 0.31) * (WALLPAPER_OVERSCAN * 0.42) + parallax, 
		- WALLPAPER_OVERSCAN + cos(_drift * 0.23) * (WALLPAPER_OVERSCAN * 0.36)
	)

func _build() -> void :
	_wallpaper = TextureRect.new()
	_wallpaper.name = "Wallpaper"
	_wallpaper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wallpaper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_wallpaper.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_full_rect(_wallpaper)

	_wallpaper.offset_left = - WALLPAPER_OVERSCAN
	_wallpaper.offset_top = - WALLPAPER_OVERSCAN
	_wallpaper.offset_right = WALLPAPER_OVERSCAN
	_wallpaper.offset_bottom = WALLPAPER_OVERSCAN
	add_child(_wallpaper)


	_scrim = ColorRect.new()
	_scrim.name = "Scrim"
	_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scrim.color = Color(0.031, 0.024, 0.063, 0.52)
	_full_rect(_scrim)
	add_child(_scrim)
	add_child(HalloweenAtmosphere.new())

	var column: = VBoxContainer.new()
	column.name = "Column"
	column.mouse_filter = Control.MOUSE_FILTER_PASS
	column.add_theme_constant_override("separation", 0)
	_full_rect(column)
	column.offset_left = PhoneTheme.HOME_MARGIN
	column.offset_right = - PhoneTheme.HOME_MARGIN
	column.offset_top = 96.0
	column.offset_bottom = -56.0
	add_child(column)

	_clock_label = PhoneTheme.label("", CLOCK_FONT, PhoneTheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_clock_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(_clock_label)

	_date_label = PhoneTheme.label("", DATE_FONT, PhoneTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_date_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(_date_label)

	column.add_child(_gap(48.0))

	_pager = PhonePager.new()
	_pager.name = "AppPager"
	_pager.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pager.page_changed.connect( func(_index: int) -> void : _refresh_dots())


	_pager.resized.connect(_on_pager_resized)
	column.add_child(_pager)

	column.add_child(_gap(16.0))

	_dots = HBoxContainer.new()
	_dots.name = "PageDots"
	_dots.mouse_filter = Control.MOUSE_FILTER_PASS
	_dots.alignment = BoxContainer.ALIGNMENT_CENTER
	_dots.add_theme_constant_override("separation", int(PhoneTheme.HOME_DOT_GAP))
	_dots.custom_minimum_size = Vector2(0.0, PhoneTheme.HOME_DOT_SIZE + 12.0)
	column.add_child(_dots)

	column.add_child(_gap(28.0))

	_dock = PanelContainer.new()
	_dock.name = "Dock"
	_dock.mouse_filter = Control.MOUSE_FILTER_PASS
	_dock.custom_minimum_size = Vector2(0.0, PhoneTheme.HOME_DOCK_HEIGHT)
	_dock.add_theme_stylebox_override("panel", PhoneTheme.flat(
		Color(1.0, 1.0, 1.0, 0.1), PhoneTheme.HOME_DOCK_RADIUS))
	column.add_child(_dock)

	_dock_row = HBoxContainer.new()
	_dock_row.name = "DockRow"
	_dock_row.mouse_filter = Control.MOUSE_FILTER_PASS
	_dock_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_dock_row.add_theme_constant_override("separation", int(PhoneTheme.HOME_DOCK_GAP))
	_dock.add_child(_dock_row)

func _gap(height: float) -> Control:
	var spacer: = Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.custom_minimum_size = Vector2(0.0, height)
	return spacer

func _full_rect(control: Control) -> void :
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	control.offset_left = 0.0
	control.offset_top = 0.0
	control.offset_right = 0.0
	control.offset_bottom = 0.0


func refresh() -> void :
	_refresh_wallpaper()
	_refresh_clock()
	_rebuild_grid_if_needed()
	refresh_pending_badges()



func sync_apps() -> void :
	_rebuild_grid_if_needed()





func _directory() -> Node:
	if not is_inside_tree(): return null
	var tree: = get_tree()
	return tree.root.get_node_or_null("DeviceDirectory") if tree != null and tree.root != null else null

func _active_apps() -> Dictionary:
	var directory: = _directory()
	return directory.applications_for_current_device() if directory != null else {}



func refresh_pending_badges() -> void :
	var active_apps: = _active_apps()
	for app_id in _badges:
		var badge: Variant = _badges[app_id]
		if not (badge is CountBadge) or not is_instance_valid(badge):
			continue
		var waiting: = StoryContext.badge_count(str(app_id)) if bool(active_apps.get(app_id, false)) else 0
		(badge as CountBadge).set_count(waiting)
		(badge as CountBadge).set_pulse(waiting > 0 and StoryContext.badge_pulses(str(app_id)))


func refresh_wallpaper() -> void :
	_refresh_wallpaper()

func _refresh_wallpaper() -> void :
	_wallpaper.stretch_mode = UiPreferences.wallpaper_stretch_mode()
	var directory: = _directory()
	TextureProvider.apply_texture(_wallpaper, str(directory.current_wallpaper_path()) if directory != null else "")

func _refresh_clock() -> void :
	if _clock_label == null:
		return

	var story_time: = StoryContext.story_time()
	if story_time.is_empty():
		var now: = Time.get_datetime_dict_from_system()
		story_time = "%02d:%02d" % [int(now.hour), int(now.minute)]
	_clock_label.text = story_time

	var date: Dictionary = StoryContext.get_story_date()
	if date.is_empty():
		date = Time.get_datetime_dict_from_system()
	_date_label.text = "%02d/%02d/%04d" % [int(date.day), int(date.month), int(date.year)]






func _rebuild_grid_if_needed() -> void :
	var ids: = _visible_app_ids()
	var rows: = _compute_rows()
	var signature: = "%s|rows=%d" % [",".join(ids), rows]
	if signature == _last_signature:
		return

	_last_signature = signature
	_rows_per_page = rows
	_badges.clear()
	app_nodes.clear()
	UiKit.clear(_dock_row)

	var dock_ids: = _dock_app_ids(ids)
	for app_id in dock_ids:
		var dock_tile: = _make_icon_button(app_id)
		dock_tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_dock_row.add_child(dock_tile)
		app_nodes[app_id] = dock_tile

	var grid_ids: = []
	for app_id in ids:
		if not dock_ids.has(app_id):
			grid_ids.append(app_id)

	var per_page: = maxi(rows, 1) * PhoneTheme.HOME_COLUMNS
	var pages: = []
	var index: = 0
	while index < grid_ids.size():
		var page: = _make_page(grid_ids.slice(index, index + per_page))
		pages.append(page)
		index += per_page
	_pager.set_pages(pages)
	_refresh_dots()







const MAX_PAGE_ROWS: = 3

func _compute_rows() -> int:
	if _pager == null or _pager.size.y <= 1.0:
		return 0
	var tile_height: = PhoneTheme.HOME_TILE_SIZE.y + PhoneTheme.HOME_SEPARATION
	return clampi(int(floor((_pager.size.y + PhoneTheme.HOME_SEPARATION) / tile_height)), 1, MAX_PAGE_ROWS)

func _on_pager_resized() -> void :
	if _compute_rows() != _rows_per_page:
		_rebuild_grid_if_needed()

func _dock_app_ids(active_ids: Array) -> Array:
	var dock_ids: = []
	for app_id in DOCK_APPS:
		if active_ids.has(app_id):
			dock_ids.append(app_id)
	return dock_ids

func _make_page(ids: Array) -> Control:
	var page: = Control.new()
	page.name = "Page"
	page.mouse_filter = Control.MOUSE_FILTER_PASS




	var holder: = VBoxContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_PASS
	_full_rect(holder)
	page.add_child(holder)

	var centre: = CenterContainer.new()
	centre.mouse_filter = Control.MOUSE_FILTER_PASS
	centre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.add_child(centre)

	var grid: = GridContainer.new()
	grid.name = "AppGrid"
	grid.columns = PhoneTheme.HOME_COLUMNS
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_theme_constant_override("h_separation", int(PhoneTheme.HOME_SEPARATION))
	grid.add_theme_constant_override("v_separation", int(PhoneTheme.HOME_SEPARATION))
	centre.add_child(grid)

	for app_id in ids:
		var tile: = _make_tile(app_id)
		grid.add_child(tile)
		app_nodes[app_id] = tile

	return page

func _visible_app_ids() -> Array:
	var active_apps: = _active_apps()
	var ids: = []
	for app_id in OsAppCatalog.ordered_ids():
		if bool(active_apps.get(app_id, false)):
			ids.append(app_id)
	return ids


func _make_icon_button(app_id: String) -> Button:
	var button: = Button.new()
	button.name = "%sButton" % app_id.capitalize()
	button.custom_minimum_size = Vector2(PhoneTheme.HOME_ICON_SIZE, PhoneTheme.HOME_ICON_SIZE)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	PhoneTheme.style_touch_button(button, PhoneTheme.HOME_ICON_SIZE * 0.28, PhoneTheme.TEXT, PhoneTheme.SURFACE)
	button.pressed.connect( func() -> void : app_activated.emit(app_id))

	button.button_down.connect( func() -> void :
		button.pivot_offset = button.size * 0.5
		PhoneTheme.tween(button).tween_property(button, "scale", Vector2(0.88, 0.88), 0.09)
	)
	button.button_up.connect( func() -> void :
		var tween: = button.create_tween()
		tween.set_trans(Tween.TRANS_BACK)
		tween.set_ease(Tween.EASE_OUT)
		tween.tween_property(button, "scale", Vector2.ONE, 0.26)
	)

	var icon: = TextureRect.new()
	icon.name = "Icon"
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture = OsAppCatalog.icon(app_id)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	UiKit.inset(icon, 14.0, 14.0, 14.0, 14.0)
	button.add_child(icon)

	var badge: CountBadge = CountBadgeScript.new()
	badge.name = "PendingBadge"
	badge.configure(46.0, 26, Color(1.0, 1.0, 1.0, 0.9), Vector2(10.0, -10.0))
	button.add_child(badge)
	_badges[app_id] = badge

	return button

func _make_tile(app_id: String) -> Control:
	var tile: = VBoxContainer.new()
	tile.name = "%sApp" % app_id.capitalize()
	tile.custom_minimum_size = PhoneTheme.HOME_TILE_SIZE
	tile.add_theme_constant_override("separation", 14)

	tile.add_child(_make_icon_button(app_id))

	var label: = PhoneTheme.label(
		OsAppCatalog.title(app_id), 
		PhoneTheme.HOME_LABEL_FONT, 
		PhoneTheme.TEXT, 
		HORIZONTAL_ALIGNMENT_CENTER
	)





	var fitted: = _fit_label(label.text)
	label.text = str(fitted[0])
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_constant_override("line_spacing", -6)
	label.add_theme_font_size_override("font_size", int(fitted[1]))
	tile.add_child(label)

	return tile

const HOME_LABEL_MIN_FONT: = 21



func _fit_label(text: String) -> Array:
	var font: = ThemeDB.fallback_font
	var room: = PhoneTheme.HOME_TILE_SIZE.x - 6.0
	var font_size: = PhoneTheme.HOME_LABEL_FONT
	if font == null:
		return [text, font_size]
	var width: = func(line: String, at: int) -> float:
		return font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, at).x
	if width.call(text, font_size) <= room:
		return [text, font_size]
	var lines: = text
	var words: = text.split(" ", false)
	if words.size() > 1:
		var best: = INF
		for cut in range(1, words.size()):
			var a: = " ".join(words.slice(0, cut))
			var b: = " ".join(words.slice(cut))
			var widest: = maxf(width.call(a, font_size), width.call(b, font_size))
			if widest < best:
				best = widest
				lines = a + "\n" + b
	while font_size > HOME_LABEL_MIN_FONT:
		var fits: = true
		for line in lines.split("\n"):
			if width.call(line, font_size) > room:
				fits = false
				break
		if fits:
			break
		font_size -= 1
	return [lines, font_size]


func _refresh_dots() -> void :
	if _dots == null:
		return
	UiKit.clear(_dots)
	var count: = _pager.page_count()
	_dots.visible = count > 1
	if count < 2:
		return
	for page_index in count:
		_dots.add_child(_make_dot(page_index))

func _make_dot(page_index: int) -> Control:
	var dot: = Button.new()
	dot.name = "Dot%d" % page_index
	dot.focus_mode = Control.FOCUS_NONE
	dot.custom_minimum_size = Vector2(PhoneTheme.HOME_DOT_SIZE, PhoneTheme.HOME_DOT_SIZE)
	dot.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	dot.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	dot.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	dot.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	dot.pressed.connect( func() -> void : _pager.go_to(page_index))
	dot.draw.connect( func() -> void :
		var active: = page_index == _pager.current_index()
		var radius: = PhoneTheme.HOME_DOT_SIZE * 0.5
		dot.draw_circle(dot.size * 0.5, radius * (1.0 if active else 0.72), 
			PhoneTheme.TEXT if active else Color(1.0, 1.0, 1.0, 0.35))
	)
	return dot




func focus_app_icons(app_ids: Array) -> void :
	if _pager == null:
		return
	for app_id in app_ids:
		var node: Variant = app_nodes.get(str(app_id))
		if not (node is Control) or not is_instance_valid(node):
			continue
		var page: = _pager.page_of(node)
		if page >= 0:
			_pager.go_to(page)
			return
