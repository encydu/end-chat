extends Control

const BrowserStateScript = preload("res://src/domain/browser_state.gd")
const SecondLineProfile = preload("res://src/domain/second_line_profile.gd")
const WalletStateScript = preload("res://src/domain/wallet_state.gd")
const FreelanceStateScript = preload("res://src/domain/freelance_state.gd")
const FreelanceDataScript = preload("res://src/domain/freelance_data.gd")
const EndChatTheme = preload("res://src/presentation/endchat_theme.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const StoryContextScript = preload("res://src/services/story_context.gd")

const TEXT_PRIMARY:= EndChatTheme.LABEL
const TEXT_SECONDARY:= EndChatTheme.LABEL_SECONDARY
const TEXT_MUTED:= EndChatTheme.LABEL_TERTIARY
const CHROME_BG:= Color(0.129, 0.133, 0.145, 1.0)
const PAGE_BG:= Color(0.106, 0.11, 0.12, 1.0)
const CARD_BG:= EndChatTheme.SURFACE_RAISED
const RULE:= EndChatTheme.SEPARATOR
const ACCENT:= EndChatTheme.BLUE_TEXT

const LOAD_FAST_SECONDS:= 0.28
const LOAD_FAST_TARGET:= 0.76
const LOAD_TAIL_SECONDS:= 0.34
const LOAD_FADE_SECONDS:= 0.22
const STATUS_SECONDS:= 4.0
const DOWNLOAD_SECONDS:= 1.4

signal ghostlink_installed

@onready var root: VBoxContainer = %Root

var _built:= false
var _url:= ""
var _page:= "home"
var _site:= ""
var _query:= ""
var _onezone_department:= ""
var _back_stack: Array = []
var _forward_stack: Array = []

var _loading:= false
var _load_progress:= 0.0
var _load_elapsed:= 0.0
var _load_fade:= 0.0
var _pending: Dictionary = {}
var _status_timer:= 0.0
var _downloads_in_progress: Dictionary = {}
var _last_revision:= -1

var _doubleline_fields: Dictionary = {}
var _doubleline_error:= ""

var _back_button: Button
var _forward_button: Button
var _reload_button: Button
var _address_field: LineEdit
var _bookmark_button: Button
var _progress_fill: PanelContainer
var _progress_track: Control
var _bookmark_bar: HBoxContainer
var _page_root: VBoxContainer
var _width_capped_rows: Array = []
var _page_holder: MarginContainer
var _status_label: Label
var _status_message: Label

func get_max_logical_width() -> float:
	return 3600.0

func _ready() -> void:
	EndChatTheme.paint_screen(self, "browser")
	resized.connect(_apply_width_caps)

func _register_width_capped(control: Control, preferred: float) -> void:
	_width_capped_rows.append({"node": control, "width": preferred})
	_apply_width_caps()

func _apply_width_caps() -> void:
	var available:= maxf(size.x - 120.0, 320.0)
	for index in range(_width_capped_rows.size() - 1, -1, -1):
		var entry: Dictionary = _width_capped_rows[index]
		if not is_instance_valid(entry.get("node", null)):
			_width_capped_rows.remove_at(index)
			continue
		var node: Control = entry.get("node", null)
		node.custom_minimum_size.x = minf(float(entry.get("width", 0.0)), available)

func _prune_width_capped_rows() -> void:
	for index in range(_width_capped_rows.size() - 1, -1, -1):
		var entry: Dictionary = _width_capped_rows[index]
		var candidate = entry.get("node", null)
		if not is_instance_valid(candidate) or not _page_root.is_ancestor_of(candidate):
			_width_capped_rows.remove_at(index)

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return

	if _status_timer > 0.0:
		_status_timer -= delta
		if _status_timer <= 0.0 and _status_message != null:
			_status_message.text = ""

	_update_loading(delta)

	var revision:= BrowserStateScript.get_revision() + SecondLineProfile.get_revision()
	if revision != _last_revision and not _loading:
		_last_revision = revision
		_render_page()

func refresh() -> void:
	EndChatTheme.paint_screen(self, "browser")
	if not _built:
		_build()
		_built = true
	if _url.is_empty():
		_navigate(BrowserStateScript.HOME_URL, false)
	else:
		_render_page()
	_refresh_chrome()

func open_url(url: String) -> void:
	if not _built:
		_build()
		_built = true

	_navigate(url, true)

func _build() -> void:
	UiKit.clear(root)

	root.add_child(_build_toolbar())
	root.add_child(_build_progress_bar())
	root.add_child(_build_bookmark_bar())
	root.add_child(_make_rule())

	var page_panel:= PanelContainer.new()
	page_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_panel.add_theme_stylebox_override("panel", _panel_style(PAGE_BG))
	root.add_child(page_panel)

	var scroll:= ScrollContainer.new()
	DragScroll.attach(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page_panel.add_child(scroll)

	_page_holder = MarginContainer.new()
	_page_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_holder.add_theme_constant_override("margin_left", 40)
	_page_holder.add_theme_constant_override("margin_right", 40)
	_page_holder.add_theme_constant_override("margin_top", 30)
	_page_holder.add_theme_constant_override("margin_bottom", 40)
	scroll.add_child(_page_holder)

	_page_root = VBoxContainer.new()
	_page_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_root.add_theme_constant_override("separation", 22)
	_page_holder.add_child(_page_root)

	root.add_child(_make_rule())
	root.add_child(_build_status_bar())
	EndChatTheme.style_scroll_bars(self)

func _build_toolbar() -> Control:
	var bar:= PanelContainer.new()
	bar.custom_minimum_size = Vector2(0, 106)
	bar.add_theme_stylebox_override("panel", _panel_style(CHROME_BG))

	var margin:= UiKit.pad(bar, 22, 16, 22, 16)

	var row:= UiKit.row(margin, 12)

	var title:= _make_label(_text("browser.title", "Browser"), 32, TEXT_PRIMARY)
	title.name = "BrowserTitle"
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# P1-09/P1-12: judul boleh menyusut (elipsis); fs 32 = 20.48 px pada content_scale 0.64.
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_fit_label_width(title)
	row.add_child(title)

	_back_button = _make_round_button("‹", _text("browser.back", "Back"))
	_back_button.pressed.connect(_go_back)
	row.add_child(_back_button)

	_forward_button = _make_round_button("›", _text("browser.forward", "Forward"))
	_forward_button.pressed.connect(_go_forward)
	row.add_child(_forward_button)

	_reload_button = _make_round_button("⟳", _text("browser.reload", "Reload"))
	_reload_button.pressed.connect(_reload)
	row.add_child(_reload_button)

	_address_field = LineEdit.new()
	_address_field.name = "AddressField"
	_address_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_address_field.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_address_field.placeholder_text = _text("browser.address_placeholder", "Search Gogole or type a site name")
	_address_field.add_theme_font_size_override("font_size", 27)
	EndChatTheme.apply_line_edit(_address_field)
	_address_field.text_submitted.connect(_on_address_submitted)
	row.add_child(_address_field)

	_bookmark_button = _make_round_button("☆", _text("browser.bookmark", "Bookmark this page"))
	_bookmark_button.name = "BookmarkButton"
	_bookmark_button.pressed.connect(_toggle_bookmark)
	row.add_child(_bookmark_button)

	return bar

func _build_progress_bar() -> Control:
	_progress_track = Control.new()
	_progress_track.custom_minimum_size = Vector2(0, 5)
	_progress_track.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var row:= HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress_track.add_child(row)

	_progress_fill = PanelContainer.new()
	_progress_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress_fill.size_flags_stretch_ratio = 0.001
	_progress_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress_fill.add_theme_stylebox_override("panel", _panel_style(ACCENT))
	_progress_fill.modulate = Color(1, 1, 1, 0)
	row.add_child(_progress_fill)

	var rest:= Control.new()
	rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rest.size_flags_stretch_ratio = 0.999
	rest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(rest)

	return _progress_track

func _build_bookmark_bar() -> Control:
	var bar:= PanelContainer.new()
	bar.name = "BookmarkBar"
	bar.custom_minimum_size = Vector2(0, 66)
	bar.add_theme_stylebox_override("panel", _panel_style(CHROME_BG))

	var margin:= UiKit.pad(bar, 22, 6, 22, 6)

	_bookmark_bar = HBoxContainer.new()
	_bookmark_bar.add_theme_constant_override("separation", 8)
	margin.add_child(_bookmark_bar)
	return bar

func _build_status_bar() -> Control:
	var bar:= PanelContainer.new()
	bar.custom_minimum_size = Vector2(0, 52)
	bar.add_theme_stylebox_override("panel", _panel_style(CHROME_BG))

	var margin:= MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 26)
	margin.add_theme_constant_override("margin_right", 26)
	bar.add_child(margin)

	var row:= UiKit.row(margin, 18)

	_status_label = _make_label("", 23, TEXT_MUTED)
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# P0-07: URL sangat panjang (1375-1411 px) tidak boleh mendorong lebar minimum layar.
	_status_label.custom_minimum_size = Vector2(0, 0)
	_status_label.clip_text = true
	_status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_status_label.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_child(_status_label)

	_status_message = _make_label("", 23, ACCENT)
	_status_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_status_message)
	return bar

func _on_address_submitted(text: String) -> void:
	_navigate(text, true)

func open_site(url: String) -> void:
	refresh()
	_navigate(url, true)

func _navigate(query: String, remember: bool = true) -> void:
	var destination:= BrowserStateScript.resolve(query)
	if remember and not _url.is_empty():
		_back_stack.push_back(_current_entry())
		_forward_stack.clear()

	_pending = destination
	_start_loading()

func _go_back() -> void:
	if _back_stack.is_empty():
		return

	_forward_stack.push_back(_current_entry())
	_pending = _back_stack.pop_back()
	_start_loading()

func _go_forward() -> void:
	if _forward_stack.is_empty():
		return

	_back_stack.push_back(_current_entry())
	_pending = _forward_stack.pop_back()
	_start_loading()

func _reload() -> void:
	_pending = _current_entry()
	_start_loading()

func _current_entry() -> Dictionary:
	return {"url": _url, "page": _page, "site": _site, "query": _query}

func _start_loading() -> void:
	_loading = true
	_load_progress = 0.0
	_load_elapsed = 0.0
	_load_fade = 1.0
	_progress_fill.modulate = Color(1, 1, 1, 1)
	_apply_progress()
	_refresh_chrome()
	_status_label.text = "%s %s" % [_text("browser.loading", "Loading"), str(_pending.get("url", ""))]
	_status_label.tooltip_text = _status_label.text

func _update_loading(delta: float) -> void:
	if not _loading:
		if _load_fade > 0.0:

			_load_fade = maxf(_load_fade - delta / LOAD_FADE_SECONDS, 0.0)
			_progress_fill.modulate = Color(1, 1, 1, _load_fade)
		return

	_load_elapsed += delta
	if _load_elapsed <= LOAD_FAST_SECONDS:
		_load_progress = LOAD_FAST_TARGET * (_load_elapsed / LOAD_FAST_SECONDS)
	else:
		var tail:= clampf((_load_elapsed - LOAD_FAST_SECONDS) / LOAD_TAIL_SECONDS, 0.0, 1.0)
		_load_progress = LOAD_FAST_TARGET + (1.0 - LOAD_FAST_TARGET) * tail
	_apply_progress()

	if _load_progress < 1.0:
		return

	_loading = false
	_commit_pending()

func _apply_progress() -> void:
	if _progress_fill != null:
		_progress_fill.size_flags_stretch_ratio = maxf(_load_progress, 0.001)
		_progress_fill.get_parent().queue_sort()

func _commit_pending() -> void:
	_url = str(_pending.get("url", BrowserStateScript.HOME_URL))
	_page = str(_pending.get("page", "home"))
	_site = str(_pending.get("site", ""))
	_query = str(_pending.get("query", ""))
	_pending = {}

	BrowserStateScript.push_history(DeviceDirectory.current_device_id(), _url, _page_title())
	_last_revision = BrowserStateScript.get_revision() + SecondLineProfile.get_revision()
	_render_page()
	_refresh_chrome()

func _refresh_chrome() -> void:
	if not _built:
		return

	var device_id:= DeviceDirectory.current_device_id()
	_address_field.text = _url
	_back_button.disabled = _back_stack.is_empty()
	_forward_button.disabled = _forward_stack.is_empty()
	_reload_button.text = "✕" if _loading else "⟳"

	var known:= BrowserStateScript.is_known_site(_url)
	_bookmark_button.disabled = not known
	var bookmarked:= known and BrowserStateScript.is_bookmarked(device_id, _url)
	_bookmark_button.text = "★" if bookmarked else "☆"
	_bookmark_button.add_theme_color_override("font_color", EndChatTheme.YELLOW if bookmarked else TEXT_SECONDARY)

	_refresh_bookmark_bar(device_id)
	if not _loading:
		_status_label.text = "%s · %s" % [_url, _text("browser.loaded", "loaded")]
		# B6: URL panjang di status bar dipotong elipsis (disengaja); tooltip menampilkan teks utuh.
		_status_label.tooltip_text = _status_label.text

func _refresh_bookmark_bar(device_id: String) -> void:
	for child in _bookmark_bar.get_children():
		_bookmark_bar.remove_child(child)
		child.queue_free()

	for raw_url in BrowserStateScript.get_bookmarks(device_id):
		var url:= str(raw_url)
		var site:= BrowserStateScript.get_site(url)
		if site.is_empty():
			continue

		var button:= Button.new()
		button.text = "  ★  %s" % str(site.get("name", url))
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(0, 52)
		button.add_theme_font_size_override("font_size", 24)
		button.tooltip_text = url
		_style_flat_button(button, url == _site)
		button.pressed.connect(_navigate.bind(url, true))
		_bookmark_bar.add_child(button)

	var spacer:= Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bookmark_bar.add_child(spacer)

	var history_count:= BrowserStateScript.get_history(device_id).size()
	var downloads_count:= BrowserStateScript.get_downloads(device_id).size()
	var counter:= _make_label("%s %d · %s %d" % [
		_text("browser.history", "History"),
		history_count,
		_text("browser.downloads", "Downloads"),
		downloads_count,
	], 22, TEXT_MUTED)
	counter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bookmark_bar.add_child(counter)

func _page_title() -> String:
	match _page:
		"results":
			return "%s — Gogole" % _query
		"not_found":
			return _text("browser.not_found_title", "Site not found")
		_:
			var site:= BrowserStateScript.get_site(_site)
			return str(site.get("title", _url))

func _render_page() -> void:
	if _page_root == null:
		return

	for field_id in _doubleline_fields.keys():
		var edit: LineEdit = _doubleline_fields.get(field_id)
		if edit != null and is_instance_valid(edit) and edit.get_parent() != null:
			edit.get_parent().remove_child(edit)

	for child in _page_root.get_children():
		_page_root.remove_child(child)
		child.queue_free()
	_prune_width_capped_rows()

	match _page:
		"results":
			_render_gogole_results()
		"not_found":
			_render_not_found()
		_:
			if _site == "onezone.com":
				_render_onezone()
			elif _site == "lamazone.com":
				_render_lamazone()
			elif _site == "doubleline.app":
				_render_doubleline()
			elif _site == "ghostlink.app":
				_render_ghostlink()
			elif _site == "lustfit.club":
				_render_lustfit()
			elif _site == "kittycoffee.fr":
				_render_kittycoffee()
			elif _site == "fivurr.com":
				_render_fivurr()
			else:
				_render_gogole_home()

	EndChatTheme.style_scroll_bars(self)

func _render_lustfit() -> void:
	var accent: Color = BrowserStateScript.SITES["lustfit.club"]["accent"]

	var banner:= PanelContainer.new()
	banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner.add_theme_stylebox_override("panel", _panel_style(Color(0.16, 0.09, 0.08, 1.0), EndChatTheme.CORNER_LARGE, 26))
	_page_root.add_child(banner)
	var identity:= UiKit.column(banner, 4, false)
	identity.add_child(_make_label("LUSTFIT CLUB", 46, accent))
	identity.add_child(_make_label(_text("browser.lustfit.tagline", "Train. Sweat. Repeat."), 24, TEXT_MUTED))

	var photo_path:= "res://assets/sites/lustfit_gym.png"
	if ResourceLoader.exists(photo_path):
		var photo:= TextureRect.new()
		photo.texture = load(photo_path)
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		photo.custom_minimum_size = Vector2(0, 320)
		photo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_page_root.add_child(photo)

	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _panel_style(CARD_BG, EndChatTheme.CORNER_LARGE, 30))
	_page_root.add_child(card)
	var column:= UiKit.column(card, 14, false)
	var pitch:= _make_label(_text("browser.lustfit.pitch", "A gym built to let you progress at your own pace."), 30, TEXT_PRIMARY)
	pitch.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(pitch)
	for line in [
		_text("browser.lustfit.item_weights", "Weight training"),
		_text("browser.lustfit.item_cardio", "Cardio"),
		_text("browser.lustfit.item_functional", "Functional training area"),
		_text("browser.lustfit.item_lockers", "Locker rooms"),
		_text("browser.lustfit.item_coaching", "Coaching"),
		_text("browser.lustfit.item_open", "Open 7 days a week"),
	]:
		column.add_child(_make_label("•  " + str(line), 23, TEXT_SECONDARY))
	column.add_child(_make_label(_text("browser.lustfit.free_visit", "First visit is free"), 24, accent))
	column.add_child(_make_label("38 avenue des Ormes", 22, TEXT_MUTED))
	var button:= UiKit.sized_button(_text("browser.lustfit.discover", "Discover the gym"), Vector2(320, 72), 26)
	EndChatTheme.apply_accent_button(button, accent)
	button.pressed.connect( func() -> void:
		_show_status(_text("browser.lustfit.discover_status", "Come by any afternoon. The first visit is on us.")))
	column.add_child(button)

const KITTY_URL:= "kittycoffee.fr"
const KITTY_LOGO:= "res://assets/sites/kittycoffee_logo.png"
const KITTY_BANNER:= "res://assets/sites/kittycoffee_banner.png"
const KITTY_ADDRESS:= "14 rue des Lanternes"
const KITTY_PHONE:= "06 18 44 20 07"
const KITTY_SHARE_THREAD:= "mc_lucia"
const KITTY_FLAG_SEARCH:= "lina_job_search_started"
const KITTY_FLAG_SHARED:= "lina_kittycoffee_shared"
const KITTY_PAPER:= Color(1.0, 0.98, 0.955, 1.0)
const KITTY_CREAM:= Color(0.965, 0.92, 0.865, 1.0)
const KITTY_INK:= Color(0.4, 0.27, 0.21, 1.0)
const KITTY_SOFT:= Color(0.62, 0.47, 0.38, 1.0)
const KITTY_PINK:= Color(0.97, 0.8, 0.82, 1.0)
const KITTY_GOLD:= Color(0.8, 0.64, 0.42, 1.0)

static var _raw_textures: Dictionary = {}

func _render_kittycoffee() -> void:
	var accent: Color = BrowserStateScript.SITES[KITTY_URL]["accent"]

	var sheet:= PanelContainer.new()
	sheet.name = "KittySheet"
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.add_theme_stylebox_override("panel", _panel_style(KITTY_PAPER, EndChatTheme.CORNER_LARGE, 0))
	_page_root.add_child(sheet)
	var page:= UiKit.column(sheet, 0, false)

	var hero:= _site_image(KITTY_BANNER)
	if hero != null:
		var photo:= TextureRect.new()
		photo.name = "KittyBanner"
		photo.texture = hero
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		photo.custom_minimum_size = Vector2(0, 460)
		photo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.add_child(photo)
	else:
		var band:= PanelContainer.new()
		band.add_theme_stylebox_override("panel", _panel_style(KITTY_CREAM, 0, 70))
		var mark:= _make_label("☕  🐈  ☕", 52, accent)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		band.add_child(mark)
		page.add_child(band)

	var header:= PanelContainer.new()
	header.add_theme_stylebox_override("panel", _panel_style(KITTY_PAPER, 0, 28))
	page.add_child(header)
	var head_row:= UiKit.row(header, 30)
	var logo:= _site_image(KITTY_LOGO)
	if logo != null:
		var picture:= TextureRect.new()
		picture.name = "KittyLogo"
		picture.texture = logo
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2(170, 170)
		picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head_row.add_child(picture)
	else:
		var mark:= _make_label("🐱", 88, accent)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head_row.add_child(mark)
	var identity:= UiKit.column(head_row, 8)
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	identity.add_child(_make_label("KittyCoffee", 58, KITTY_INK))
	identity.add_child(_make_label(_text("browser.kittycoffee.tagline", "café · cats · all white"), 25, KITTY_SOFT))
	var pills:= HBoxContainer.new()
	pills.add_theme_constant_override("separation", 10)
	identity.add_child(pills)
	pills.add_child(_kitty_pill(_text("browser.kittycoffee.hiring_pill", "We're hiring!"), KITTY_PINK))
	pills.add_child(_kitty_pill("📍 " + KITTY_ADDRESS, KITTY_CREAM))
	pills.add_child(_kitty_pill("🕗 " + _text("browser.kittycoffee.hours", "8am – 7pm, 7 days a week"), KITTY_CREAM))

	var about:= _kitty_card(page, KITTY_PAPER)
	about.add_child(_make_label(_text("browser.kittycoffee.about_title", "The café"), 32, KITTY_INK))
	var pitch:= _make_label(_text("browser.kittycoffee.pitch", "An all-white room, hanging plants, paw-shaped cushions, and a cat asleep on the windowsill. You come for the latte with the foam heart, you stay for the quiet."), 23, KITTY_SOFT)
	pitch.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.add_child(pitch)
	for line in [
		_text("browser.kittycoffee.item_latte", "Latte art, a heart in every cup"),
		_text("browser.kittycoffee.item_pastry", "Homemade pastries, cheesecake of the day"),
		_text("browser.kittycoffee.item_cats", "A cat corner, with real ones"),
		_text("browser.kittycoffee.item_plants", "Plants everywhere, light everywhere"),
		_text("browser.kittycoffee.item_quiet", "Quiet, even on Saturdays"),
	]:
		about.add_child(_make_label("•  " + str(line), 22, KITTY_INK))

	var menu:= _kitty_card(page, KITTY_CREAM)
	menu.add_child(_make_label(_text("browser.kittycoffee.menu_title", "The menu"), 32, KITTY_INK))
	for pair in [
		[_text("browser.kittycoffee.menu_latte", "Heart latte"), "4,50 €"],
		[_text("browser.kittycoffee.menu_cappuccino", "Cappuccino"), "4,20 €"],
		[_text("browser.kittycoffee.menu_matcha", "Matcha latte"), "5,00 €"],
		[_text("browser.kittycoffee.menu_chocolate", "Hot chocolate"), "4,00 €"],
		[_text("browser.kittycoffee.menu_cheesecake", "Cheesecake of the day"), "5,50 €"],
		[_text("browser.kittycoffee.menu_cookie", "Cat-paw cookie"), "2,50 €"],
	]:
		var line:= HBoxContainer.new()
		line.add_theme_constant_override("separation", 16)
		var item_name:= _make_label(str(pair[0]), 23, KITTY_INK)
		item_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(item_name)
		var price:= _make_label(str(pair[1]), 23, KITTY_GOLD)
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(price)
		menu.add_child(line)

	var cats:= _kitty_card(page, KITTY_PAPER)
	cats.add_child(_make_label(_text("browser.kittycoffee.cats_title", "The house cats"), 32, KITTY_INK))
	for line in [
		_text("browser.kittycoffee.cat_mochi", "Mochi — sleeps on the windowsill, wakes up for no one"),
		_text("browser.kittycoffee.cat_latte", "Latte — keeps an eye on the pastry case"),
		_text("browser.kittycoffee.cat_nuage", "Nuage — picks her lap, not the other way round"),
	]:
		var cat:= _make_label("🐾  " + str(line), 22, KITTY_SOFT)
		cat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cats.add_child(cat)

	var info:= _kitty_card(page, KITTY_CREAM)
	info.add_child(_make_label(_text("browser.kittycoffee.info_title", "Practical info"), 30, KITTY_INK))
	info.add_child(_make_label("📍  " + KITTY_ADDRESS, 23, KITTY_INK))
	info.add_child(_make_label("📞  " + KITTY_PHONE, 23, KITTY_INK))
	info.add_child(_make_label("🕗  " + _text("browser.kittycoffee.hours", "8am – 7pm, 7 days a week"), 23, KITTY_INK))
	info.add_child(_make_label("🚏  " + _text("browser.kittycoffee.transit", "Ten minutes from the centre, Lanternes stop"), 22, KITTY_SOFT))

	var hiring:= _kitty_card(page, KITTY_PAPER)
	hiring.add_child(_make_label(_text("browser.kittycoffee.hiring_pill", "We're hiring!"), 32, accent))
	var body:= _make_label(_text("browser.kittycoffee.hiring_body", "Waiter or barista, beginners welcome, part-time possible. Drop by with a CV, or without one: we'll make the coffee together."), 23, KITTY_SOFT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hiring.add_child(body)
	var share:= UiKit.sized_button("", Vector2(360, 74), 26)
	share.name = "ShareKitty"
	EndChatTheme.apply_accent_button(share, accent)
	if StoryContextScript.story_flag(KITTY_FLAG_SHARED):
		share.text = _text("browser.kittycoffee.shared", "Sent to Lucia ✓")
		share.disabled = true
	elif StoryContextScript.story_flag(KITTY_FLAG_SEARCH):
		share.text = _text("browser.kittycoffee.share_lina", "Share with Lucia")
		share.pressed.connect(_share_kittycoffee)
	else:
		share.text = _text("browser.kittycoffee.share", "Share")
		share.pressed.connect( func() -> void:
			_show_status(_text("browser.kittycoffee.copied_status", "Link copied: kittycoffee.fr")))
	hiring.add_child(share)

	var foot:= _make_label("KittyCoffee · " + KITTY_ADDRESS + " · " + KITTY_PHONE, 18, KITTY_SOFT)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var foot_box:= PanelContainer.new()
	foot_box.add_theme_stylebox_override("panel", _panel_style(KITTY_CREAM, 0, 18))
	foot_box.add_child(foot)
	page.add_child(foot_box)

func _kitty_pill(text: String, background: Color) -> Control:
	var pill:= PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pill.add_theme_stylebox_override("panel", _panel_style(background, 18, 9))
	pill.add_child(_make_label("  " + text + "  ", 19, KITTY_INK))
	return pill

func _kitty_card(parent: Control, background: Color) -> VBoxContainer:
	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _panel_style(background, 0, 28))
	parent.add_child(card)
	return UiKit.column(card, 12, false)

func _share_kittycoffee() -> void:
	var engine:= StoryContextScript._engine()
	if engine == null:
		return
	engine.share_link(KITTY_SHARE_THREAD, KITTY_URL, "KittyCoffee")
	engine.raise_flag(KITTY_FLAG_SHARED)
	_show_status(_text("browser.kittycoffee.shared_status", "Sent to Lucia. Go back to the conversation."))
	_render_page()

func _site_image(path: String) -> Texture2D:
	if _raw_textures.has(path):
		return _raw_textures[path]
	var texture: Texture2D = null
	if ResourceLoader.exists(path):
		texture = load(path) as Texture2D
	elif FileAccess.file_exists(path):
		var image:= Image.new()
		if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) == OK:
			texture = ImageTexture.create_from_image(image)
	if texture != null:
		_raw_textures[path] = texture
	return texture

func _render_gogole_home() -> void:
	var spacer:= Control.new()
	spacer.custom_minimum_size = Vector2(0, 90)
	_page_root.add_child(spacer)

	var logo:= _make_gogole_logo(96)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_page_root.add_child(logo)

	var search_row:= HBoxContainer.new()
	search_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	search_row.add_theme_constant_override("separation", 12)
	_page_root.add_child(search_row)
	_register_width_capped(search_row, 1100.0)

	var field:= LineEdit.new()
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.placeholder_text = _text("browser.gogole.search_placeholder", "Search for an app, a site, anything")
	field.add_theme_font_size_override("font_size", 28)
	EndChatTheme.apply_line_edit(field)
	field.text_submitted.connect(_on_search_submitted)
	search_row.add_child(field)

	var button:= Button.new()
	button.text = _text("browser.gogole.search", "Search")
	button.custom_minimum_size = Vector2(200, 72)
	button.add_theme_font_size_override("font_size", 26)
	EndChatTheme.apply_accent_button(button, BrowserStateScript.SITES["gogole.com"]["accent"])
	button.pressed.connect( func() -> void: _on_search_submitted(field.text))
	search_row.add_child(button)

	var hint:= _make_label(_text("browser.gogole.hint", "Downloads install straight onto this phone."), 23, TEXT_MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_root.add_child(hint)

	var section_spacer:= Control.new()
	section_spacer.custom_minimum_size = Vector2(0, 40)
	_page_root.add_child(section_spacer)

	_page_root.add_child(_make_label(_text("browser.gogole.useful", "Useful links"), 30, TEXT_PRIMARY))

	var featured:= BrowserStateScript.get_featured_results()
	for result in featured:
		_page_root.add_child(_make_result_card(result))

func _on_search_submitted(text: String) -> void:
	var clean:= text.strip_edges()
	if clean.is_empty():
		return

	_navigate(clean, true)

func _render_gogole_results() -> void:
	var header:= UiKit.row(_page_root, 20)
	header.add_child(_make_gogole_logo(34))

	var field:= LineEdit.new()
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	field.text = _query
	field.add_theme_font_size_override("font_size", 26)
	EndChatTheme.apply_line_edit(field)
	field.text_submitted.connect(_on_search_submitted)
	header.add_child(field)

	_page_root.add_child(_make_rule())

	var results:= BrowserStateScript.search(_query)
	_page_root.add_child(_make_label(
		_text("browser.gogole.result_count", "%d results for “%s”") % [results.size(), _query],
		23,
		TEXT_MUTED
	))

	if results.is_empty():
		_page_root.add_child(_make_empty_card(
			_text("browser.gogole.no_result_title", "Nothing found"),
			_text("browser.gogole.no_result_body", "Try a site name, like onezone.")
		))
		return

	for result in results:
		_page_root.add_child(_make_result_card(result))

func _make_result_card(result: Dictionary) -> Control:
	var kind:= str(result.get("kind", "note"))
	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _panel_style(CARD_BG, EndChatTheme.CORNER_MEDIUM, 22))

	var row:= UiKit.row(card, 20)
	var texts:= UiKit.column(row, 4)

	texts.add_child(_make_label(str(result.get("url", "")), 21, TEXT_MUTED))
	var title:= _make_label(str(result.get("title", "")), 28, ACCENT)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(title)
	var snippet:= _make_label(str(result.get("snippet", "")), 23, TEXT_SECONDARY)
	snippet.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(snippet)

	if kind == "app":
		texts.add_child(_make_label("%s · %.1f ★ · %.1f MB" % [
			str(result.get("developer", "")),
			float(result.get("rating", 0.0)),
			float(result.get("size_mb", 0.0)),
		], 21, TEXT_MUTED))

	var action:= VBoxContainer.new()
	action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	action.custom_minimum_size = Vector2(260, 0)
	row.add_child(action)

	match kind:
		"app":
			action.add_child(_make_download_control(result))
		"link":
			var open_button:= Button.new()
			open_button.text = _text("browser.open", "Open")
			open_button.custom_minimum_size = Vector2(0, 66)
			open_button.add_theme_font_size_override("font_size", 24)
			EndChatTheme.apply_control_button(open_button)
			open_button.pressed.connect(_navigate.bind(str(result.get("url", "")), true))
			action.add_child(open_button)

	return card

func _make_download_control(result: Dictionary) -> Control:
	var device_id:= DeviceDirectory.current_device_id()
	var result_id:= str(result.get("id", ""))
	var app_id:= str(result.get("app_id", ""))
	var installed:= bool(DeviceDirectory.find_device(device_id).get("apps", {}).get(app_id, false))

	if installed:
		var label:= _make_label(_text("browser.installed", "Installed"), 24, EndChatTheme.GREEN)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		return label

	if _downloads_in_progress.has(result_id):
		var progress:= ProgressBar.new()
		progress.custom_minimum_size = Vector2(0, 34)
		progress.min_value = 0.0
		progress.max_value = 1.0
		progress.value = float(_downloads_in_progress.get(result_id, 0.0))
		progress.show_percentage = true
		return progress

	var button:= Button.new()
	button.text = _text("browser.download", "Download")
	button.custom_minimum_size = Vector2(0, 66)
	button.add_theme_font_size_override("font_size", 24)
	EndChatTheme.apply_accent_button(button, BrowserStateScript.SITES["gogole.com"]["accent"])
	button.pressed.connect(_start_download.bind(result))
	return button

func _start_download(result: Dictionary) -> void:
	var result_id:= str(result.get("id", ""))
	if _downloads_in_progress.has(result_id):
		return

	_downloads_in_progress[result_id] = 0.0
	_render_page()
	_run_download(result_id, result)

func _run_download(result_id: String, result: Dictionary) -> void:
	var elapsed:= 0.0
	while elapsed < DOWNLOAD_SECONDS:
		await get_tree().create_timer(0.1).timeout
		if not is_instance_valid(self):
			return

		elapsed += 0.1
		_downloads_in_progress[result_id] = clampf(elapsed / DOWNLOAD_SECONDS, 0.0, 1.0)
		if _page == "results" or _page == "home":
			_render_page()

	_downloads_in_progress.erase(result_id)
	var outcome:= BrowserStateScript.install(DeviceDirectory.current_device_id(), result_id)
	if bool(outcome.get("ok", false)):
		_show_status("%s %s" % [_text("browser.installed", "Installed"), str(result.get("title", ""))])
	else:
		_show_status(_text("browser.download_failed", "Download failed."))
	_render_page()
	_refresh_chrome()

func _make_gogole_logo(font_size: int) -> Control:
	const LETTER_COLORS:= [
		Color(0.259, 0.522, 0.957, 1.0),
		Color(0.918, 0.263, 0.208, 1.0),
		Color(0.984, 0.737, 0.02, 1.0),
		Color(0.259, 0.522, 0.957, 1.0),
		Color(0.204, 0.659, 0.325, 1.0),
		Color(0.918, 0.263, 0.208, 1.0),
	]
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	var letters:= "Gogole"
	for index in range(letters.length()):
		row.add_child(_make_label(letters[index], font_size, LETTER_COLORS[index % LETTER_COLORS.size()]))
	return row

func _render_onezone() -> void:
	var device_id:= DeviceDirectory.current_device_id()
	var accent: Color = BrowserStateScript.SITES["onezone.com"]["accent"]

	var banner:= PanelContainer.new()
	banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner.add_theme_stylebox_override("panel", _panel_style(Color(0.106, 0.129, 0.161, 1.0), EndChatTheme.CORNER_LARGE, 26))
	_page_root.add_child(banner)

	var banner_row:= UiKit.row(banner, 22)
	var identity:= UiKit.column(banner_row, 2, true, true)
	identity.add_child(_make_label("Onezone", 46, accent))
	identity.add_child(_make_label(_text("browser.onezone.tagline", "Buy something for the people who matter."), 24, TEXT_MUTED))

	var wallet_box:= UiKit.column(banner_row, 2, false, true)
	var balance_caption:= _make_label(_text("browser.onezone.balance", "Your balance"), 21, TEXT_MUTED)
	balance_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	wallet_box.add_child(balance_caption)
	var balance:= _make_label(
		WalletStateScript.format_amount(WalletStateScript.get_balance(device_id), WalletStateScript.get_currency(device_id)),
		32,
		TEXT_PRIMARY
	)
	balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	wallet_box.add_child(balance)

	var departments:= UiKit.row(_page_root, 10)
	for department in BrowserStateScript.get_departments():
		var department_id:= str(department.get("id", ""))
		var chip:= Button.new()
		chip.text = _text(str(department.get("key", "")), str(department.get("label", "")))
		chip.focus_mode = Control.FOCUS_NONE
		chip.custom_minimum_size = Vector2(0, 58)
		chip.add_theme_font_size_override("font_size", 23)
		if department_id == _onezone_department:
			EndChatTheme.apply_accent_button(chip, accent)
		else:
			EndChatTheme.apply_control_button(chip)
		chip.pressed.connect(_select_onezone_department.bind(department_id))
		departments.add_child(chip)

	var items:= BrowserStateScript.get_items(_onezone_department)
	if items.is_empty():
		if _onezone_department.is_empty():
			_page_root.add_child(_make_empty_card(
				_text("browser.onezone.empty_title", "The shelves are empty"),
				_text("browser.onezone.empty_body", "Onezone has not stocked anything yet. Come back when the story gives you something to buy.")
			))
		else:
			_page_root.add_child(_make_empty_card(
				_text("browser.onezone.empty_department", "This department is empty for now."),
				""
			))
	else:
		for item in items:
			_page_root.add_child(_make_item_card(item))

	var orders:= BrowserStateScript.get_orders(device_id)
	if orders.is_empty():
		return

	_page_root.add_child(_make_label(_text("browser.onezone.orders", "Your orders"), 30, TEXT_PRIMARY))
	for order in orders:
		var row:= HBoxContainer.new()
		row.custom_minimum_size = Vector2(0, 66)
		row.add_theme_constant_override("separation", 16)
		_page_root.add_child(row)
		var title:= _make_label(str(order.get("title", "")), 24, TEXT_SECONDARY)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(title)
		row.add_child(_make_label(
			WalletStateScript.format_amount(float(order.get("price", 0.0)), WalletStateScript.get_currency(device_id)),
			24,
			TEXT_PRIMARY
		))

func _select_onezone_department(department_id: String) -> void:
	# B6: filter departemen Onezone memakai BrowserStateScript.get_items(department_id).
	# Klik chip yang sama sekali lagi mengembalikan daftar ke semua departemen.
	_onezone_department = "" if _onezone_department == department_id else department_id
	_render_page()

func _make_item_card(item: Dictionary) -> Control:
	var device_id:= DeviceDirectory.current_device_id()
	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _panel_style(CARD_BG, EndChatTheme.CORNER_MEDIUM, 22))

	var row:= UiKit.row(card, 20)
	var texts:= UiKit.column(row, 4)
	texts.add_child(_make_label(str(item.get("title", "")), 28, TEXT_PRIMARY))
	var description:= _make_label(str(item.get("description", "")), 23, TEXT_MUTED)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(description)

	var action:= VBoxContainer.new()
	action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	action.custom_minimum_size = Vector2(240, 0)
	action.add_theme_constant_override("separation", 8)
	row.add_child(action)
	var price:= _make_label(
		WalletStateScript.format_amount(float(item.get("price", 0.0)), WalletStateScript.get_currency(device_id)),
		28,
		TEXT_PRIMARY
	)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	action.add_child(price)

	var buy:= Button.new()
	buy.text = _text("browser.onezone.buy", "Buy")
	buy.custom_minimum_size = Vector2(0, 62)
	buy.add_theme_font_size_override("font_size", 24)
	EndChatTheme.apply_accent_button(buy, BrowserStateScript.SITES["onezone.com"]["accent"])
	buy.pressed.connect(_buy_item.bind(str(item.get("id", ""))))
	action.add_child(buy)

	return card

func _buy_item(item_id: String) -> void:
	var result:= BrowserStateScript.buy_item(DeviceDirectory.current_device_id(), item_id)
	if bool(result.get("ok", false)):
		_show_status(_text("browser.onezone.ordered", "Order placed."))
	else:
		_show_status(_reason_label(str(result.get("reason", ""))))
	_render_page()

func _render_lamazone() -> void:
	var accent: Color = BrowserStateScript.SITES["lamazone.com"]["accent"]

	var banner:= PanelContainer.new()
	banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner.add_theme_stylebox_override("panel", _panel_style(Color(0.075, 0.098, 0.129, 1.0), EndChatTheme.CORNER_LARGE, 22))
	_page_root.add_child(banner)
	var banner_row:= UiKit.row(banner, 26, false, true)
	var logo:= VBoxContainer.new()
	logo.add_theme_constant_override("separation", -16)
	logo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	banner_row.add_child(logo)
	logo.add_child(_make_label("Lamazone", 40, TEXT_PRIMARY))
	var smile:= _make_label("⌣", 30, accent)
	smile.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.add_child(smile)

	var search_field:= LineEdit.new()
	search_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search_field.placeholder_text = _text("browser.lamazone.search_placeholder", "Search Lamazone")
	search_field.add_theme_font_size_override("font_size", 24)
	EndChatTheme.apply_line_edit(search_field)
	search_field.text_submitted.connect( func(_query: String) -> void:
		_show_status(_text("browser.lamazone.no_results", "No other items match.")))
	banner_row.add_child(search_field)

	var orders_hint:= _make_label(_text("browser.lamazone.orders_hint", "Returns & Orders"), 20, TEXT_MUTED)
	orders_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner_row.add_child(orders_hint)
	banner_row.add_child(_make_label("🛒 " + _text("browser.lamazone.cart", "Cart"), 24, TEXT_PRIMARY))

	_page_root.add_child(_make_label(
		_text("browser.lamazone.breadcrumb", "Clothing › Cosplay & Costumes › Maid outfits"), 21, TEXT_MUTED))

	var sheet:= PanelContainer.new()
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.add_theme_stylebox_override("panel", _panel_style(CARD_BG, EndChatTheme.CORNER_LARGE, 26))
	_page_root.add_child(sheet)
	var sheet_row:= UiKit.row(sheet, 30)

	var photo:= TextureRect.new()
	photo.texture = load("res://assets/sites/lamazone_article.png")
	photo.custom_minimum_size = Vector2(420, 620)
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	photo.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	sheet_row.add_child(photo)

	var details:= UiKit.column(sheet_row, 10, true)
	var title:= _make_label(_text("browser.lamazone.product_title",
		"Complete French Maid Outfit — satin dress, lace apron, fishnet stockings & headpiece — Night Edition"), 29, TEXT_PRIMARY)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(title)
	details.add_child(_make_label(_text("browser.lamazone.brand", "Brand: MaidCouture"), 21, ACCENT))
	var stars:= UiKit.row(details, 10)
	stars.add_child(_make_label("★★★★☆", 24, EndChatTheme.YELLOW))
	var rating:= _make_label(_text("browser.lamazone.rating", "4.3 · 1,284 ratings"), 21, TEXT_MUTED)
	rating.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stars.add_child(rating)
	details.add_child(_make_rule())
	details.add_child(_make_label(WalletStateScript.format_amount(167.0, "€"), 42, TEXT_PRIMARY))
	details.add_child(_make_label(_text("browser.lamazone.delivery", "FREE delivery tomorrow before 10 pm"), 22, EndChatTheme.GREEN))
	details.add_child(_make_rule())
	for bullet_key in ["bullet_1", "bullet_2", "bullet_3", "bullet_4", "bullet_5"]:
		var bullet:= _make_label("•  " + _text("browser.lamazone." + bullet_key, ""), 22, TEXT_SECONDARY)
		bullet.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		details.add_child(bullet)

	var buy_box:= PanelContainer.new()
	buy_box.custom_minimum_size = Vector2(300, 0)
	buy_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	buy_box.add_theme_stylebox_override("panel", _panel_style(Color(1, 1, 1, 0.04), EndChatTheme.CORNER_MEDIUM, 20))
	sheet_row.add_child(buy_box)
	var buy_column:= UiKit.column(buy_box, 12, false)
	buy_column.add_child(_make_label(WalletStateScript.format_amount(167.0, "€"), 30, TEXT_PRIMARY))
	buy_column.add_child(_make_label(_text("browser.lamazone.stock", "In stock"), 22, EndChatTheme.GREEN))
	buy_column.add_child(_make_label(_text("browser.lamazone.quantity", "Quantity: 1"), 21, TEXT_MUTED))
	var add_cart:= Button.new()
	add_cart.text = _text("browser.lamazone.add_cart", "Add to cart")
	add_cart.custom_minimum_size = Vector2(0, 58)
	add_cart.add_theme_font_size_override("font_size", 22)
	EndChatTheme.apply_accent_button(add_cart, Color(1.0, 0.83, 0.25, 1.0))
	add_cart.pressed.connect(_show_status.bind(_text("browser.lamazone.added", "Added to cart.")))
	buy_column.add_child(add_cart)
	var buy_now:= Button.new()
	buy_now.text = _text("browser.lamazone.buy_now", "Buy now")
	buy_now.custom_minimum_size = Vector2(0, 58)
	buy_now.add_theme_font_size_override("font_size", 22)
	EndChatTheme.apply_accent_button(buy_now, accent)
	buy_now.pressed.connect(_show_status.bind(_text("browser.lamazone.ordered", "Order reserved — settle the transfer in Messages.")))
	buy_column.add_child(buy_now)
	var sold_by:= _make_label(_text("browser.lamazone.sold_by", "Sold by MaidCouture — Shipped by Lamazone"), 19, TEXT_MUTED)
	sold_by.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	buy_column.add_child(sold_by)

	_page_root.add_child(_make_label(_text("browser.lamazone.reviews", "Customer reviews"), 28, TEXT_PRIMARY))
	for review in [
		["★★★★★", _text("browser.lamazone.review_1", "“Great quality, arrived in one day. My girlfriend refuses to take it off.”"), _text("browser.lamazone.review_1_author", "Kevin — Verified purchase")],
		["★★★★☆", _text("browser.lamazone.review_2", "“The headpiece is fragile but the dress is gorgeous. Order one size up.”"), _text("browser.lamazone.review_2_author", "Élodie — Verified purchase")],
	]:
		var card:= PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _panel_style(CARD_BG, EndChatTheme.CORNER_MEDIUM, 20))
		_page_root.add_child(card)
		var review_column:= UiKit.column(card, 6, false)
		review_column.add_child(_make_label(str(review[0]), 20, EndChatTheme.YELLOW))
		var review_body:= _make_label(str(review[1]), 22, TEXT_SECONDARY)
		review_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		review_column.add_child(review_body)
		review_column.add_child(_make_label(str(review[2]), 19, TEXT_MUTED))

func _render_doubleline() -> void:
	var device_id:= DeviceDirectory.current_device_id()
	var accent: Color = BrowserStateScript.SITES["doubleline.app"]["accent"]

	var banner:= PanelContainer.new()
	banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner.add_theme_stylebox_override("panel", _panel_style(Color(0.098, 0.141, 0.118, 1.0), EndChatTheme.CORNER_LARGE, 26))
	_page_root.add_child(banner)

	var identity:= UiKit.column(banner, 4, false)
	identity.add_child(_make_label("DoubleLine", 46, accent))
	var tagline:= _make_label(
		_text("browser.doubleline.tagline", "One phone, two numbers. Nobody has to know about the second one."),
		24,
		TEXT_MUTED
	)
	tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	identity.add_child(tagline)
	identity.add_child(_make_label(_text("browser.doubleline.author", "Made by NieR. Version 1.0. No licence, no support, no refunds."), 21, TEXT_MUTED))

	if SecondLineProfile.is_configured(device_id):
		_render_doubleline_summary(device_id)
		return

	if SecondLineProfile.is_installed(device_id):
		_render_doubleline_form(device_id, accent)
		return

	_render_doubleline_install(accent)

func _render_doubleline_install(accent: Color) -> void:
	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _panel_style(CARD_BG, EndChatTheme.CORNER_LARGE, 30))
	_page_root.add_child(card)

	var column:= UiKit.column(card, 16, false)

	column.add_child(_make_label(_text("browser.doubleline.install_title", "Install DoubleLine"), 32, TEXT_PRIMARY))
	var body:= _make_label(
		_text("browser.doubleline.install_body", "The app opens a second line on this phone. You keep your number, you get another one, and you switch between them whenever you want. Nothing is shared between the two."),
		24,
		TEXT_SECONDARY
	)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(body)

	var button:= UiKit.sized_button(_text("browser.doubleline.install", "Install"), Vector2(300, 72), 26)
	EndChatTheme.apply_accent_button(button, accent)
	button.pressed.connect(_install_doubleline)
	column.add_child(button)

func _install_doubleline() -> void:
	var result:= SecondLineProfile.install(DeviceDirectory.current_device_id())
	if bool(result.get("ok", false)):
		_show_status(_text("browser.doubleline.installed", "DoubleLine installed. Set the line up below."))
	else:
		_show_status(_text("wallet.error_generic", "Operation refused."))
	_render_page()

func _render_doubleline_form(device_id: String, accent: Color) -> void:
	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _panel_style(CARD_BG, EndChatTheme.CORNER_LARGE, 30))
	_page_root.add_child(card)

	var column:= UiKit.column(card, 14, false)

	column.add_child(_make_label(_text("browser.doubleline.form_title", "Set up your second number"), 32, TEXT_PRIMARY))
	var body:= _make_label(
		_text("browser.doubleline.form_body", "The operator needs a name and a date of birth to open a line. The password locks the second account so nobody opens it but you."),
		23,
		TEXT_MUTED
	)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(body)

	for field in SecondLineProfile.FIELDS:
		var field_id:= str(field.get("id", ""))
		var row:= UiKit.column(column, 6, false)
		row.add_child(_make_label(_text(str(field.get("key", "")), str(field.get("label", ""))), 22, TEXT_SECONDARY))

		var edit: LineEdit = _doubleline_fields.get(field_id)
		if edit == null or not is_instance_valid(edit):
			edit = LineEdit.new()
			edit.add_theme_font_size_override("font_size", 26)
			edit.secret = bool(field.get("secret", false))
			edit.placeholder_text = _doubleline_placeholder(field_id)
			EndChatTheme.apply_line_edit(edit)
			edit.text_submitted.connect( func(_text: String) -> void: _submit_doubleline_form())
			_doubleline_fields[field_id] = edit
		elif edit.get_parent() != null:
			edit.get_parent().remove_child(edit)

		edit.custom_minimum_size = Vector2(0, 68)
		row.add_child(edit)

	if not _doubleline_error.is_empty():
		column.add_child(_make_label(_doubleline_error, 22, EndChatTheme.RED))

	var submit:= Button.new()
	submit.text = _text("browser.doubleline.open_line", "Open the line")
	submit.custom_minimum_size = Vector2(320, 72)
	submit.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	submit.add_theme_font_size_override("font_size", 26)
	EndChatTheme.apply_accent_button(submit, accent)
	submit.pressed.connect(_submit_doubleline_form)
	column.add_child(submit)

func _doubleline_placeholder(field_id: String) -> String:
	match field_id:
		"birth_date":
			return _text("browser.doubleline.birth_hint", "DD/MM/YYYY")
		"password":
			return _text("browser.doubleline.password_hint", "At least 4 characters")
		_:
			return ""

func _submit_doubleline_form() -> void:
	var device_id:= DeviceDirectory.current_device_id()
	var values:= {}
	for field_id in _doubleline_fields.keys():
		var edit: LineEdit = _doubleline_fields.get(field_id)
		if edit != null and is_instance_valid(edit):
			values[str(field_id)] = edit.text

	var result:= SecondLineProfile.configure(device_id, values)
	if bool(result.get("ok", false)):
		_doubleline_error = ""
		_doubleline_fields.clear()
		_show_status(_text("browser.doubleline.line_open", "Second line open."))
	else:
		_doubleline_error = _doubleline_error_label(str(result.get("reason", "")))
	_render_page()

func _doubleline_error_label(reason: String) -> String:
	match reason:
		"missing_field":
			return _text("browser.doubleline.error_missing", "Fill in every field.")
		"weak_password":
			return _text("browser.doubleline.error_password", "The password is too short.")
		"bad_birth_date":
			return _text("browser.doubleline.error_birth", "Write the date of birth as DD/MM/YYYY.")
		"not_installed":
			return _text("browser.doubleline.error_install", "Install DoubleLine first.")
		_:
			return _text("wallet.error_generic", "Operation refused.")

func _render_doubleline_summary(device_id: String) -> void:
	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _panel_style(CARD_BG, EndChatTheme.CORNER_LARGE, 30))
	_page_root.add_child(card)

	var column:= UiKit.column(card, 12, false)

	column.add_child(_make_label(_text("browser.doubleline.live_title", "Your second line is live"), 32, EndChatTheme.GREEN))
	column.add_child(_make_label(SecondLineProfile.get_number(device_id), 40, TEXT_PRIMARY))
	column.add_child(_make_label(SecondLineProfile.get_display_name(device_id), 25, TEXT_SECONDARY))
	column.add_child(_make_label(
		_text("browser.doubleline.born", "Date of birth: %s") % SecondLineProfile.get_field(device_id, "birth_date"),
		22,
		TEXT_MUTED
	))

	var hint:= _make_label(
		_text("browser.doubleline.switch_hint", "Switch between your two numbers from the phone button at the top of the screen."),
		23,
		TEXT_MUTED
	)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(hint)

func _render_not_found() -> void:
	var spacer:= Control.new()
	spacer.custom_minimum_size = Vector2(0, 120)
	_page_root.add_child(spacer)

	var icon:= _make_label("⚠", 96, TEXT_MUTED)
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_root.add_child(icon)

	var title:= _make_label(_text("browser.not_found_title", "Site not found"), 38, TEXT_PRIMARY)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_root.add_child(title)

	var body:= _make_label(
		_text("browser.not_found_body", "%s does not answer. Only Onezone and Gogole exist in this game.") % _url,
		24,
		TEXT_MUTED
	)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_page_root.add_child(body)

	var button:= UiKit.sized_button(_text("browser.search_instead", "Search on Gogole instead"), Vector2(420, 68), 24, Control.SIZE_SHRINK_CENTER)
	EndChatTheme.apply_control_button(button)
	button.pressed.connect( func() -> void: _navigate(_url, true))
	_page_root.add_child(button)

const GHOSTLINK_ART:= "   ██████╗ ██╗\n  ██╔════╝ ██║\n  ██║  ███╗██║\n  ██║   ██║██║\n  ╚██████╔╝███████╗\n   ╚═════╝ ╚══════╝"

var _ghostlink_stage:= 0
var _ghostlink_running:= false

const GHOSTLINK_LINES:= [
	"establishing secure connection…",
	"retrieving package…",
	"verifying build…",
	"installing…",
	"complete.",
]

func _ghostlink_flag(flag: String) -> bool:
	if not Engine.has_meta("ec_story_engine"): return false
	var engine: Variant = Engine.get_meta("ec_story_engine")
	if engine == null or not is_instance_valid(engine): return false
	return bool(engine.get("flags").get(flag, false)) if engine.get("flags") is Dictionary else false

func _ghostlink_installed() -> bool:
	return _ghostlink_flag("ghostlink_installed")\
	or _ghostlink_flag("lnr_ghostlink_installed")

func _ghostlink_access_granted() -> bool:
	if _ghostlink_flag("laura_spy_app_accepted")\
	or _ghostlink_installed():
		return true

	var engine: Variant = Engine.get_meta("ec_story_engine", null)
	if not engine is StoryEngine or not is_instance_valid(engine): return false
	for thread_id in engine.histories:
		for item: Dictionary in engine.get_history(str(thread_id)):
			if str(item.get("kind", "")) == "link"\
			and str(BrowserStateScript.get_site(str(item.get("url", ""))).get("id", "")) == "ghostlink":
				return true
	return false

func _ghostlink_mono() -> SystemFont:
	var font:= SystemFont.new()
	font.font_names = PackedStringArray(["Menlo", "Consolas", "DejaVu Sans Mono", "monospace"])
	return font

func _ghostlink_label(text: String, font_size: int, color: Color) -> Label:
	var label:= Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", _ghostlink_mono())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _render_ghostlink() -> void:
	if not _ghostlink_access_granted():
		_render_not_found()
		return

	if _ghostlink_stage > 0 and not _ghostlink_running\
	and not _ghostlink_installed():
		_ghostlink_stage = 0
	var night:= Color(0.024, 0.051, 0.035, 1.0)
	var phosphor:= Color(0.325, 0.949, 0.573, 1.0)
	var dim:= Color(0.18, 0.48, 0.31, 1.0)

	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _panel_style(night, EndChatTheme.CORNER_LARGE, 40))
	_page_root.add_child(card)

	var column:= UiKit.column(card, 14, false)
	column.alignment = BoxContainer.ALIGNMENT_CENTER

	column.add_child(_ghostlink_label(GHOSTLINK_ART, 20, dim))
	column.add_child(_ghostlink_label("GHOSTLINK", 52, phosphor))
	column.add_child(_ghostlink_label("PRIVATE BUILD", 22, dim))
	column.add_child(_ghostlink_label("ACCESS GRANTED", 22, phosphor))

	var gap:= Control.new()
	gap.custom_minimum_size = Vector2(0, 26)
	column.add_child(gap)

	if _ghostlink_installed():
		column.add_child(_ghostlink_label("INSTALLATION COMPLETE", 26, phosphor))
		column.add_child(_ghostlink_label("build already present on this device", 18, dim))
		return

	if _ghostlink_stage == 0:
		var button:= UiKit.sized_button("[ DOWNLOAD ]", Vector2(360, 84), 28)
		button.add_theme_font_override("font", _ghostlink_mono())
		EndChatTheme.apply_accent_button(button, phosphor)
		button.pressed.connect(_ghostlink_download)
		column.add_child(button)
		return

	for index in mini(_ghostlink_stage, GHOSTLINK_LINES.size()):
		column.add_child(_ghostlink_label("> " + str(GHOSTLINK_LINES[index]), 18, dim))
	var bar:= ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(420, 14)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.max_value = float(GHOSTLINK_LINES.size())
	bar.value = float(mini(_ghostlink_stage, GHOSTLINK_LINES.size()))
	bar.add_theme_stylebox_override("background", _panel_style(Color(1, 1, 1, 0.06), 7))
	bar.add_theme_stylebox_override("fill", _panel_style(phosphor, 7))
	column.add_child(bar)
	if _ghostlink_stage > GHOSTLINK_LINES.size():
		column.add_child(_ghostlink_label("INSTALLATION COMPLETE", 26, phosphor))

func _ghostlink_download() -> void:
	if _ghostlink_running: return
	_ghostlink_running = true
	while _ghostlink_stage < GHOSTLINK_LINES.size():
		_ghostlink_stage += 1
		if _site == "ghostlink.app" and is_inside_tree(): _render_page()
		await get_tree().create_timer(0.55).timeout
		if not is_inside_tree() or not _ghostlink_access_granted():

			_ghostlink_stage = 0
			_ghostlink_running = false
			return
	await get_tree().create_timer(0.6).timeout
	_ghostlink_stage = GHOSTLINK_LINES.size() + 1
	if _site == "ghostlink.app" and is_inside_tree(): _render_page()
	await get_tree().create_timer(1.0).timeout
	_ghostlink_running = false
	if not _ghostlink_access_granted():
		_ghostlink_stage = 0
		return
	ghostlink_installed.emit()

func _toggle_bookmark() -> void:
	var device_id:= DeviceDirectory.current_device_id()
	if not BrowserStateScript.is_known_site(_url):
		return

	var added:= BrowserStateScript.toggle_bookmark(device_id, _url)
	_show_status(_text("browser.bookmark_added", "Added to bookmarks.") if added else _text("browser.bookmark_removed", "Removed from bookmarks."))
	_refresh_chrome()

func _show_status(message: String) -> void:
	if _status_message == null:
		return
	_status_message.text = message
	_status_timer = STATUS_SECONDS

func _reason_label(reason: String) -> String:
	match reason:
		"card_frozen":
			return _text("wallet.error_frozen", "Card frozen: unfreeze it first.")
		"insufficient_funds":
			return _text("wallet.error_funds", "Not enough money.")
		"limit_reached":
			return _text("wallet.error_limit", "Card limit reached.")
		_:
			return _text("wallet.error_generic", "Operation refused.")

const FIVURR_INK:= Color(0.976, 0.98, 0.988, 1.0)
const FIVURR_SURFACE:= Color(0.114, 0.118, 0.141, 1.0)
const FIVURR_HAIR:= Color(1.0, 1.0, 1.0, 0.07)

func _render_fivurr() -> void:

	if Engine.has_meta("ec_nova_hint"):
		var hint: Callable = Engine.get_meta("ec_nova_hint")
		if hint.is_valid(): hint.call("fivurr")

	var device_id:= DeviceDirectory.current_device_id()
	var accent: Color = BrowserStateScript.SITES["fivurr.com"]["accent"]
	var published:= FreelanceStateScript.is_published(device_id)

	_page_root.add_child(_make_fivurr_masthead(accent, published))
	_page_root.add_child(_make_fivurr_gig_card(device_id, accent, published))
	if published:
		_page_root.add_child(_make_fivurr_stats(device_id, accent))
	_page_root.add_child(_make_fivurr_how(device_id, accent))
	_page_root.add_child(_make_fivurr_categories())

func _make_fivurr_masthead(accent: Color, published: bool) -> Control:
	var row:= HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 18)

	var brand:= UiKit.column(row, 1, true, true)
	brand.add_child(_make_label("Fivurr", 40, accent))
	var tagline:= _make_label(
		_text("browser.fivurr.tagline", "Put your skills online and let the briefs come to you."),
		21,
		TEXT_MUTED
	)
	tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	brand.add_child(tagline)

	var pill:= PanelContainer.new()
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tint:= accent if published else TEXT_MUTED
	pill.add_theme_stylebox_override("panel", _panel_style(Color(tint, 0.16), 18, 0))
	var pill_row:= UiKit.pad(pill, 18, 9, 18, 9)
	var pill_box:= UiKit.row(pill_row, 10)

	var dot:= Panel.new()
	dot.custom_minimum_size = Vector2(10, 10)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.add_theme_stylebox_override("panel", _panel_style(tint, 5, 0))
	pill_box.add_child(dot)
	pill_box.add_child(_make_label(
		_text("browser.fivurr.status_live", "Online") if published else _text("browser.fivurr.status_off", "Offline"),
		21,
		tint
	))
	row.add_child(pill)

	return row

func _make_fivurr_gig_card(device_id: String, accent: Color, published: bool) -> Control:
	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _panel_style(FIVURR_SURFACE, EndChatTheme.CORNER_LARGE, 30))

	var column:= UiKit.column(card, 22)
	var seller:= UiKit.row(column, 16)

	var avatar:= PanelContainer.new()
	avatar.custom_minimum_size = Vector2(64, 64)
	avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	avatar.add_theme_stylebox_override("panel", _panel_style(Color(accent, 0.22), 32, 0))
	seller.add_child(avatar)
	var seller_name:= DeviceDirectory.device_display_name(device_id)
	var initial:= _make_label(seller_name.substr(0, 1).to_upper() if not seller_name.is_empty() else "?", 27, accent)
	initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	avatar.add_child(initial)

	var seller_text:= UiKit.column(seller, 1, true, true)
	seller_text.add_child(_make_label(seller_name, 25, FIVURR_INK))

	var meta:= UiKit.row(seller_text, 10)
	meta.add_child(_make_label("@%s" % FreelanceStateScript.player_handle(seller_name), 20, Color(accent, 0.9)))
	var ratings:= FreelanceStateScript.rating_count(device_id)
	if ratings <= 0:
		meta.add_child(_make_label(_text("browser.fivurr.seller_level", "New seller"), 20, TEXT_MUTED))
	else:
		var average:= FreelanceStateScript.average_stars(device_id)
		meta.add_child(_make_label("★ %.1f" % average, 20, accent))
		meta.add_child(_make_label(_text("browser.fivurr.reviews", "%d reviews") % ratings, 20, TEXT_MUTED))

	var title:= _make_label(_text("browser.fivurr.gig_title", FreelanceStateScript.AD_TITLE), 31, FIVURR_INK)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(title)

	var body:= _make_label(
		_text(
			"browser.fivurr.gig_body",
			"Tell me your trade, your two colours and the shape of the page. You get a site that loads before anyone loses patience."
		),
		22,
		TEXT_SECONDARY
	)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(body)

	var footer:= UiKit.row(column, 24)
	var price_box:= UiKit.column(footer, 1, true, true)
	var currency:= WalletStateScript.get_currency(device_id)
	var band:= FreelanceStateScript.budget_range(device_id)
	price_box.add_child(_make_label(_text("browser.fivurr.price_from", "Starting at"), 20, TEXT_MUTED))
	var price_row:= UiKit.row(price_box, 10)
	price_row.add_child(_make_label(
		WalletStateScript.format_amount(FreelanceStateScript.ad_price_from(device_id), currency),
		32,
		FIVURR_INK
	))
	price_row.add_child(_make_label(
		_text("browser.fivurr.price_up_to", "up to %s") % WalletStateScript.format_amount(float(band[1]), currency),
		20,
		TEXT_MUTED
	))

	var action:= Button.new()
	action.custom_minimum_size = Vector2(280, 66)
	action.add_theme_font_size_override("font_size", 23)
	action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if published:
		action.text = _text("browser.fivurr.pause", "Take the listing down")
		EndChatTheme.apply_control_button(action)
		action.pressed.connect(_on_fivurr_unpublish)
	else:
		action.text = _text("browser.fivurr.publish", "Publish the listing")
		EndChatTheme.apply_accent_button(action, accent)
		action.pressed.connect(_on_fivurr_publish)
	footer.add_child(action)

	return card

func _make_fivurr_stats(device_id: String, accent: Color) -> Control:
	var stats:= FreelanceStateScript.get_stats(device_id)
	var currency:= WalletStateScript.get_currency(device_id)

	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _panel_style(FIVURR_SURFACE, EndChatTheme.CORNER_LARGE, 24))

	var row:= UiKit.row(card, 0)

	var entries:= [
		[_text("browser.fivurr.stat_open", "Open briefs"), str(int(stats.get("pending", 0)))],
		[_text("browser.fivurr.stat_done", "Delivered"), str(int(stats.get("completed", 0)))],
		[
			_text("browser.fivurr.stat_earned", "Earned"),
			WalletStateScript.format_amount(float(stats.get("earned", 0.0)), currency),
		],
		[
			_text("browser.fivurr.stat_rating", "Rating"),
			("★ %.1f" % float(stats.get("average_stars", 0.0))) if int(stats.get("ratings", 0)) > 0 else "—",
		],
	]

	for index in range(entries.size()):
		if index > 0:
			var divider:= ColorRect.new()
			divider.color = FIVURR_HAIR
			divider.custom_minimum_size = Vector2(1, 46)
			divider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(divider)

		var cell:= UiKit.column(row, 3, true, true)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var value:= _make_label(str(entries[index][1]), 29, accent)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(value)
		var caption:= _make_label(str(entries[index][0]), 19, TEXT_MUTED)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(caption)

	return card

func _make_fivurr_how(device_id: String, accent: Color) -> Control:
	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _panel_style(FIVURR_SURFACE, EndChatTheme.CORNER_LARGE, 28))

	var column:= UiKit.column(card, 18)
	column.add_child(_make_label(_text("browser.fivurr.how", "How it works"), 25, FIVURR_INK))

	var steps:= [
		_text("browser.fivurr.step_1", "Publish once. One or two clients write to Mail every day."),
		_text("browser.fivurr.step_2", "Accept a brief. One project at a time, and the offer expires after %d days.") % FreelanceStateScript.EMAIL_LIFETIME_DAYS,
		_text("browser.fivurr.step_3", "Build it in Wixel against a %d second clock.") % int(FreelanceStateScript.BUILD_SECONDS),
		_text("browser.fivurr.step_4", "Deliver once. No mistake pays in full, each one costs you."),
	]

	for index in range(steps.size()):
		var line:= UiKit.row(column, 16)

		var badge:= PanelContainer.new()
		badge.custom_minimum_size = Vector2(34, 34)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge.add_theme_stylebox_override("panel", _panel_style(Color(accent, 0.18), 17, 0))
		var number:= _make_label(str(index + 1), 20, accent)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.add_child(number)
		line.add_child(badge)

		var text:= _make_label(str(steps[index]), 22, TEXT_SECONDARY)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(text)

	return card

func _make_fivurr_categories() -> Control:
	var column:= UiKit.column(null, 14)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(_make_label(_text("browser.fivurr.demand", "Who is hiring"), 25, FIVURR_INK))

	var flow:= HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 10)
	column.add_child(flow)

	for category_id in FreelanceDataScript.CATEGORY_ORDER:
		flow.add_child(_make_fivurr_category_chip(str(category_id)))

	return column

func _make_fivurr_category_chip(category_id: String) -> Control:
	var accent:= FreelanceDataScript.category_accent(category_id)

	var chip:= PanelContainer.new()
	chip.add_theme_stylebox_override("panel", _panel_style(Color(accent, 0.14), 18, 0))

	var row:= UiKit.row(UiKit.pad(chip, 16, 9, 18, 9), 10)

	var dot:= Panel.new()
	dot.custom_minimum_size = Vector2(11, 11)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.add_theme_stylebox_override("panel", _panel_style(accent, 6, 0))
	row.add_child(dot)
	row.add_child(_make_label(FreelanceDataScript.category_label(category_id), 21, FIVURR_INK))

	return chip

func _on_fivurr_publish() -> void:
	var device_id:= DeviceDirectory.current_device_id()
	FreelanceStateScript.publish(device_id)

	DeviceDirectory.set_application_enabled(device_id, "mail", true)
	DeviceDirectory.set_application_enabled(device_id, "wixel", true)
	_show_status(_text("browser.fivurr.published", "Listing online. Mail and Wixel are now on your device."))
	_render_page()

func _on_fivurr_unpublish() -> void:
	FreelanceStateScript.unpublish(DeviceDirectory.current_device_id())
	_show_status(_text("browser.fivurr.unpublished", "Listing taken down. No new briefs will come in."))
	_render_page()

func _make_round_button(glyph: String, tooltip: String) -> Button:
	var button:= Button.new()
	button.text = glyph
	button.tooltip_text = tooltip
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(66, 66)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 30)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, TEXT_SECONDARY)
	button.add_theme_color_override("font_disabled_color", EndChatTheme.LABEL_QUATERNARY)
	button.add_theme_stylebox_override("normal", _round_style(Color(1, 1, 1, 0)))
	button.add_theme_stylebox_override("hover", _round_style(Color(1, 1, 1, 0.08)))
	button.add_theme_stylebox_override("pressed", _round_style(Color(1, 1, 1, 0.12)))
	button.add_theme_stylebox_override("disabled", _round_style(Color(1, 1, 1, 0)))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return button

func _round_style(color: Color) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(33)
	style.anti_aliasing = true
	return style

func _style_flat_button(button: Button, active: bool) -> void:
	var background:= Color(1, 1, 1, 0.09) if active else Color(1, 1, 1, 0)
	button.add_theme_stylebox_override("normal", _panel_style(background, EndChatTheme.CORNER_SMALL, 0))
	button.add_theme_stylebox_override("hover", _panel_style(Color(1, 1, 1, 0.12), EndChatTheme.CORNER_SMALL, 0))
	button.add_theme_stylebox_override("pressed", _panel_style(Color(1, 1, 1, 0.16), EndChatTheme.CORNER_SMALL, 0))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, TEXT_PRIMARY if active else TEXT_SECONDARY)

func _make_empty_card(title: String, body: String) -> Control:
	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 240)
	card.add_theme_stylebox_override("panel", _panel_style(CARD_BG, EndChatTheme.CORNER_LARGE, 30))

	var column:= VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 10)
	card.add_child(column)

	var title_label:= _make_label(title, 30, TEXT_PRIMARY)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title_label)

	var body_label:= _make_label(body, 24, TEXT_MUTED)
	body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(body_label)
	return card

func _fit_label_width(label: Label, minimum: float = 0.0) -> Label:
	# P1-09/P1-12: clip_text pada Label menjatuhkan lebar minimum ke 1 px sehingga judul dapat
	# diremuk oleh row; lebar teks nyata dipakai sebagai minimum agar judul tidak pernah kolaps.
	if label == null:
		return label
	var font: Font = label.get_theme_font("font")
	var font_size: int = label.get_theme_font_size("font_size")
	var text_width:= font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x if font != null else 0.0
	label.custom_minimum_size.x = maxf(minimum, ceilf(text_width))
	return label

func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label:= Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _panel_style(background: Color, radius: int = 0, padding: int = 0) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = background
	style.set_corner_radius_all(radius)
	if padding > 0:
		style.set_content_margin_all(padding)
	return style

func _make_rule() -> Control:
	var rule:= ColorRect.new()
	rule.color = RULE
	rule.custom_minimum_size = Vector2(0, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule

func _text(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)
