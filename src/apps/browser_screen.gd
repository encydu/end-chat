extends Control

const BrowserSitesA = preload("res://src/apps/browser_screen_parts/browser_sites_a.gd")
const BrowserSitesB = preload("res://src/apps/browser_screen_parts/browser_sites_b.gd")
const BrowserSitesC = preload("res://src/apps/browser_screen_parts/browser_sites_c.gd")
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
	BrowserSitesA._render_lustfit(self)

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
	BrowserSitesA._render_kittycoffee(self)

func _kitty_pill(text: String, background: Color) -> Control:
	return BrowserSitesA._kitty_pill(self, text, background)

func _kitty_card(parent: Control, background: Color) -> VBoxContainer:
	return BrowserSitesA._kitty_card(self, parent, background)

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
	BrowserSitesA._render_gogole_home(self)

func _on_search_submitted(text: String) -> void:
	var clean:= text.strip_edges()
	if clean.is_empty():
		return

	_navigate(clean, true)

func _render_gogole_results() -> void:
	BrowserSitesA._render_gogole_results(self)

func _make_result_card(result: Dictionary) -> Control:
	return BrowserSitesA._make_result_card(self, result)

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
	return BrowserSitesA._make_gogole_logo(self, font_size)

func _render_onezone() -> void:
	BrowserSitesB._render_onezone(self)

func _select_onezone_department(department_id: String) -> void:
	# B6: filter departemen Onezone memakai BrowserStateScript.get_items(department_id).
	# Klik chip yang sama sekali lagi mengembalikan daftar ke semua departemen.
	_onezone_department = "" if _onezone_department == department_id else department_id
	_render_page()

func _make_item_card(item: Dictionary) -> Control:
	return BrowserSitesB._make_item_card(self, item)

func _buy_item(item_id: String) -> void:
	var result:= BrowserStateScript.buy_item(DeviceDirectory.current_device_id(), item_id)
	if bool(result.get("ok", false)):
		_show_status(_text("browser.onezone.ordered", "Order placed."))
	else:
		_show_status(_reason_label(str(result.get("reason", ""))))
	_render_page()

func _render_lamazone() -> void:
	BrowserSitesB._render_lamazone(self)

func _render_doubleline() -> void:
	BrowserSitesB._render_doubleline(self)

func _render_doubleline_install(accent: Color) -> void:
	BrowserSitesB._render_doubleline_install(self, accent)

func _install_doubleline() -> void:
	var result:= SecondLineProfile.install(DeviceDirectory.current_device_id())
	if bool(result.get("ok", false)):
		_show_status(_text("browser.doubleline.installed", "DoubleLine installed. Set the line up below."))
	else:
		_show_status(_text("wallet.error_generic", "Operation refused."))
	_render_page()

func _render_doubleline_form(device_id: String, accent: Color) -> void:
	BrowserSitesB._render_doubleline_form(self, device_id, accent)

func _doubleline_placeholder(field_id: String) -> String:
	return BrowserSitesB._doubleline_placeholder(self, field_id)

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
	return BrowserSitesB._doubleline_error_label(self, reason)

func _render_doubleline_summary(device_id: String) -> void:
	BrowserSitesB._render_doubleline_summary(self, device_id)

func _render_not_found() -> void:
	BrowserSitesB._render_not_found(self)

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
	return BrowserSitesC._ghostlink_mono(self)

func _ghostlink_label(text: String, font_size: int, color: Color) -> Label:
	return BrowserSitesC._ghostlink_label(self, text, font_size, color)

func _render_ghostlink() -> void:
	BrowserSitesC._render_ghostlink(self)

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
	BrowserSitesC._render_fivurr(self)

func _make_fivurr_masthead(accent: Color, published: bool) -> Control:
	return BrowserSitesC._make_fivurr_masthead(self, accent, published)

func _make_fivurr_gig_card(device_id: String, accent: Color, published: bool) -> Control:
	return BrowserSitesC._make_fivurr_gig_card(self, device_id, accent, published)

func _make_fivurr_stats(device_id: String, accent: Color) -> Control:
	return BrowserSitesC._make_fivurr_stats(self, device_id, accent)

func _make_fivurr_how(device_id: String, accent: Color) -> Control:
	return BrowserSitesC._make_fivurr_how(self, device_id, accent)

func _make_fivurr_categories() -> Control:
	return BrowserSitesC._make_fivurr_categories(self)

func _make_fivurr_category_chip(category_id: String) -> Control:
	return BrowserSitesC._make_fivurr_category_chip(self, category_id)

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
	return BrowserSitesC._make_round_button(self, glyph, tooltip)

func _round_style(color: Color) -> StyleBoxFlat:
	return BrowserSitesC._round_style(self, color)

func _style_flat_button(button: Button, active: bool) -> void:
	BrowserSitesC._style_flat_button(self, button, active)

func _make_empty_card(title: String, body: String) -> Control:
	return BrowserSitesC._make_empty_card(self, title, body)

func _fit_label_width(label: Label, minimum: float = 0.0) -> Label:
	return BrowserSitesC._fit_label_width(self, label, minimum)

func _make_label(text: String, font_size: int, color: Color) -> Label:
	return BrowserSitesC._make_label(self, text, font_size, color)

func _panel_style(background: Color, radius: int = 0, padding: int = 0) -> StyleBoxFlat:
	return BrowserSitesC._panel_style(self, background, radius, padding)

func _make_rule() -> Control:
	return BrowserSitesC._make_rule(self)

func _text(key: String, fallback: String) -> String:
	return BrowserSitesC._text(self, key, fallback)
