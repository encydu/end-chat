class_name SettingsView
extends VBoxContainer

const UiPreferencesScript = preload("res://src/infrastructure/display_preferences.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const PrologueSkipScript = preload("res://src/services/prologue_skip.gd")
const AchievementsScript = preload("res://src/services/achievements.gd")
const SettingsWidgets = preload("res://src/ui/views/settings_view_parts/settings_widgets.gd")
const SettingsSections = preload("res://src/ui/views/settings_view_parts/settings_sections.gd")

const BG:= Color("0e0a17")
const CARD:= Color("1a1330")
const CARD_HOVER:= Color("241a42")
const LINE:= Color("332552")
const ACCENT:= Color("7c4dff")
const ACCENT_BRIGHT:= Color("a882ff")
const INK:= Color("ede9f7")
const MUTED:= Color("9c93b8")
const DANGER:= Color("e0486a")

const PHONE_UI_SCALE:= 1.95

var _repair_note:= ""
var _repair_failed:= false
var _journal_note:= ""

var _skip_name:= ""
var _skip_note:= ""
var _skip_failed:= false
var _route_skip_shown:= false

signal mode_requested(mode: String)
signal reset_requested
signal wipe_requested
signal saves_requested

signal wallpaper_requested
signal display_requested(resolution: Vector2i, fullscreen: bool)

signal close_confirmed

signal restart_requested
signal restart_cancelled

var compact_layout:= false
var _route_skip_running:= false
var _desktop_section:= 0
var _desktop_sections: Array[Control] = []
var _desktop_navigation: Array[Button] = []
var _desktop_sidebar: Control
var _desktop_picker: OptionButton
var _appearance_preview: DesktopAppearancePreview
var _theme_buttons: Dictionary = {}

var _pending: Dictionary = {}
var _apply_button: Button
var _apply_note: Label
var _overlay: Control
var _restart_pending:= false
var _restart_token:= 0

var _autosend_toggle: Button

func _t(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)

func set_compact_layout(value: bool) -> void: compact_layout = value
func setup(_engine: StoryEngine) -> void: _build()

func refresh() -> void:
	if _autosend_toggle == null or not is_instance_valid(_autosend_toggle): return
	var on:= UiPreferences.get_auto_send()
	if _autosend_toggle.button_pressed == on: return
	_autosend_toggle.set_pressed_no_signal(on)
	_style_toggle(_autosend_toggle, on)

func _display_preferences():
	return Engine.get_meta("ec_ui_preferences") if Engine.has_meta("ec_ui_preferences") else null

func _committed(key: String) -> Variant:
	if key.begins_with("desktop_"): return DesktopAppearanceSettings.state().get(key.trim_prefix("desktop_"))
	var prefs = _display_preferences()
	match key:
		"mode": return str(prefs.mode) if prefs != null else UiPreferencesScript.DESKTOP
		"resolution": return prefs.resolution if prefs != null else UiPreferencesScript.DEFAULT_RESOLUTION
		"fullscreen": return bool(prefs.fullscreen) if prefs != null else false
		"volume": return UiPreferences.get_sfx_volume()
		"language": return UiPreferences.get_language_id()
	return null

func _value(key: String) -> Variant:
	return _pending.get(key, _committed(key))

func _stage(key: String, value: Variant) -> void:
	if value == _committed(key):
		_pending.erase(key)
	else:
		_pending[key] = value
	_refresh_apply()
	_refresh_appearance_preview()

func has_unapplied_changes() -> bool:
	return not _pending.is_empty()

func _refresh_apply() -> void:
	if _apply_button == null or not is_instance_valid(_apply_button): return
	var dirty:= has_unapplied_changes()
	_apply_button.disabled = not dirty
	_style_apply(_apply_button, dirty)
	if _apply_note != null and is_instance_valid(_apply_note):
		_apply_note.text = _t("settings.apply_pending", "Some changes are waiting to be applied.") if dirty\
		else _t("settings.apply_clean", "Everything is up to date.")
		_apply_note.add_theme_color_override("font_color", ACCENT_BRIGHT if dirty else MUTED)

func apply_pending() -> void:
	if _pending.is_empty(): return
	var changes:= _pending.duplicate()
	_pending.clear()
	var appearance: Dictionary = {}
	for key in changes:
		if str(key).begins_with("desktop_"): appearance[str(key).trim_prefix("desktop_")] = changes[key]
	if not appearance.is_empty() and not DesktopAppearanceSettings.update(appearance):
		_pending = changes
		_refresh_apply()
		_apply_note.text = _t("settings.appearance_save_failed", "Could not save display settings. Check disk space and try again.")
		return

	if changes.has("volume"):
		UiPreferences.set_sfx_volume(float(changes["volume"]))
	var language_changed:= changes.has("language")
	if language_changed:
		# Mark the restart before touching the mode: set_mode() emits synchronously
		# and main.gd must keep this view alive until the restart overlay is shown.
		_begin_restart()
		if str(changes["language"]) != UiPreferences.get_language_id(): AchievementsScript.bump("language_changes")
		UiPreferences.set_language_id(str(changes["language"]))

	if changes.has("resolution") or changes.has("fullscreen"):
		display_requested.emit(
			changes.get("resolution", _committed("resolution")),
			bool(changes.get("fullscreen", _committed("fullscreen"))))

	if changes.has("mode"):
		if language_changed:
			var prefs = _display_preferences()
			if prefs != null: prefs.set_mode(str(changes["mode"]))
		else:
			mode_requested.emit(str(changes["mode"]))
			return

	if language_changed:
		_announce_restart()
		return
	_rebuild()

func is_restart_pending() -> bool:
	return _restart_pending

func _begin_restart() -> void:
	if _restart_pending: return
	_restart_pending = true
	_restart_token += 1

func cancel_restart() -> void:
	if not _restart_pending: return
	_restart_pending = false
	_restart_token += 1
	_close_overlay()
	restart_cancelled.emit()

func _announce_restart(title_text:= "", body_text:= "") -> void:
	_begin_restart()
	var token:= _restart_token
	var column:= _open_overlay()

	var title:= Label.new()
	title.text = title_text if not title_text.is_empty() else _t("settings.restart_title", "Switching language")
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", _i(17))
	title.add_theme_color_override("font_color", INK)
	column.add_child(title)

	var body:= Label.new()
	body.text = body_text if not body_text.is_empty() else _t("settings.restart_body", "Your game is saved and will restart so everything shows up in the new language.")
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", _i(13))
	body.add_theme_color_override("font_color", MUTED)
	column.add_child(body)

	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", _i(10))
	row.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(row)
	var cancel:= _chip_button(_t("settings.close_cancel", "Stay"))
	cancel.custom_minimum_size = Vector2(_s(120), _s(42))
	cancel.pressed.connect(cancel_restart)
	row.add_child(cancel)

	var tree:= get_tree() if is_inside_tree() else Engine.get_main_loop() as SceneTree
	if tree == null:
		if _restart_pending and token == _restart_token:
			_restart_pending = false
			restart_requested.emit()
		return
	tree.create_timer(1.4).timeout.connect( func() -> void:
		if not is_instance_valid(self): return
		if not _restart_pending or token != _restart_token: return
		_restart_pending = false
		restart_requested.emit())

func discard_pending() -> void:
	_pending.clear()

func _rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_apply_button = null
	_apply_note = null
	_overlay = null
	_build()

func _ui_scale() -> float:
	return PHONE_UI_SCALE if compact_layout else 1.0

func _s(value: float) -> float:
	return value * _ui_scale()

func _i(value: int) -> int:
	return int(round(float(value) * _ui_scale()))

func _build() -> void:
	if not visibility_changed.is_connected(refresh): visibility_changed.connect(refresh)
	if not compact_layout:
		_build_desktop()
		return
	add_theme_constant_override("separation", 0)
	add_theme_stylebox_override("panel", _panel(BG, 0.0))

	var frame:= MarginContainer.new()
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]: frame.add_theme_constant_override("margin_" + side, int(_s(18)))
	for side in ["top", "bottom"]: frame.add_theme_constant_override("margin_" + side, int(_s(14)))
	add_child(frame)

	var column:= VBoxContainer.new()
	column.add_theme_constant_override("separation", _i(16))
	frame.add_child(column)

	var title:= Label.new()
	title.text = _t("settings.title", "Settings")
	title.add_theme_font_size_override("font_size", _i(34))
	title.add_theme_color_override("font_color", INK)
	column.add_child(title)

	var subtitle:= Label.new()
	subtitle.text = _t("settings.subtitle", "Display and sound are set here. Nothing below touches your story, except the last two cards.")
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_size_override("font_size", _i(14))
	subtitle.add_theme_color_override("font_color", MUTED)
	column.add_child(subtitle)

	var scroll:= ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	DragScroll.attach(scroll)
	scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	column.add_child(scroll)
	var content:= VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", _i(14))
	scroll.add_child(content)
	_build_content(content)

	column.add_child(_build_footer())
	_refresh_apply()

func _build_desktop() -> void:
	_appearance_preview = null
	_theme_buttons.clear()
	_desktop_sections.clear()
	_desktop_navigation.clear()
	add_theme_constant_override("separation", 0)
	var margin:= UiKit.pad(self, 24, 24, 24, 20)
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var page:= UiKit.column(margin, 20)
	var heading:= UiKit.row(page, 14)
	var icon:= TextureRect.new()
	icon.texture = OsAppCatalog.icon("settings")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(44, 44)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	heading.add_child(icon)
	var titles:= UiKit.column(heading, 4)
	titles.add_child(UiKit.plain_label(_t("settings.title", "Settings"), 30, OsTheme.TEXT))
	titles.add_child(UiKit.wrapped_label(_t("settings.subtitle", "Display and sound are set here. Nothing below touches your story, except the last two cards."), 13, OsTheme.TEXT_DIM))
	page.add_child(OsTheme.separator())
	var body:= UiKit.row(page, 24)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_desktop_sidebar = UiKit.column(body, 8, false)
	_desktop_sidebar.name = "SettingsNavigation"
	_desktop_sidebar.custom_minimum_size.x = 186
	var detail:= UiKit.column(body, 16)
	_desktop_picker = OptionButton.new()
	_desktop_picker.name = "SettingsSectionPicker"
	_desktop_picker.custom_minimum_size.y = 42
	OsTheme.style_ghost_button(_desktop_picker)
	_desktop_picker.item_selected.connect(_select_desktop_section)
	detail.add_child(_desktop_picker)
	var scroll:= UiKit.scroll(detail)
	scroll.name = "SettingsContent"
	OsTheme.style_scroll(scroll)
	var content:= UiKit.column(scroll, 16)
	_build_content(content)
	detail.add_child(_build_footer())
	_select_desktop_section(_desktop_section)
	if not resized.is_connected(_layout_desktop): resized.connect(_layout_desktop)
	_layout_desktop()
	_refresh_apply()

func _layout_desktop() -> void:
	if compact_layout or not is_instance_valid(_desktop_sidebar): return
	var narrow:= size.x < 920
	_desktop_sidebar.visible = not narrow
	_desktop_picker.visible = narrow

func _select_desktop_section(index: int) -> void:
	_desktop_section = clampi(index, 0, maxi(_desktop_sections.size() - 1, 0))
	for i in range(_desktop_sections.size()):
		_desktop_sections[i].visible = i == _desktop_section
		var button:= _desktop_navigation[i]
		button.set_pressed_no_signal(i == _desktop_section)
		button.add_theme_stylebox_override("normal", OsTheme.flat(OsTheme.ACCENT_WASH if i == _desktop_section else Color.TRANSPARENT, 10, 1, OsTheme.STROKE if i == _desktop_section else Color.TRANSPARENT, 12))
		button.add_theme_stylebox_override("pressed", OsTheme.flat(OsTheme.ACCENT_WASH, 10, 1, OsTheme.STROKE, 12))
		button.add_theme_color_override("font_color", OsTheme.TEXT if i == _desktop_section else OsTheme.TEXT_DIM)
	if is_instance_valid(_desktop_picker): _desktop_picker.select(_desktop_section)
	var scroll:= find_child("SettingsContent", true, false) as ScrollContainer
	if scroll != null: scroll.scroll_vertical = 0

func _build_content(content: VBoxContainer) -> void: SettingsSections.build_content(self, content)

func _add_card(parent: VBoxContainer, heading: String) -> VBoxContainer: return SettingsWidgets.add_card(self, parent, heading)

func _add_separator(parent: VBoxContainer) -> void: SettingsWidgets.add_separator(parent)

func _add_row(parent: VBoxContainer, title: String, help: String, control: Control) -> void: SettingsWidgets.add_row(self, parent, title, help, control)

func _add_soon_row(parent: VBoxContainer, title: String, help: String) -> void: SettingsWidgets.add_soon_row(self, parent, title, help)

func _add_switch_row(parent: VBoxContainer, title: String, help: String, value: bool, callback: Callable) -> Button: return SettingsWidgets.add_switch_row(self, parent, title, help, value, callback)

func _style_toggle(button: Button, enabled: bool) -> void: SettingsWidgets.style_toggle(self, button, enabled)

func _mark_chip(chip: Button, selected: bool) -> void: SettingsWidgets.mark_chip(self, chip, selected)

func _add_slider_row(parent: VBoxContainer, title: String, help: String, minimum: float, maximum: float, current: float, callback: Callable, format: String) -> void: SettingsWidgets.add_slider_row(self, parent, title, help, minimum, maximum, current, callback, format)

func _appearance_values() -> Dictionary: return SettingsSections.appearance_values(self)

func _refresh_appearance_preview() -> void: SettingsSections.refresh_appearance_preview(self)

func _add_desktop_appearance(parent: VBoxContainer) -> void: SettingsSections.add_desktop_appearance(self, parent)

func _add_mode_row(parent: VBoxContainer) -> void: SettingsSections.add_mode_row(self, parent)

func _add_resolution_row(parent: VBoxContainer) -> void: SettingsSections.add_resolution_row(self, parent)

func _add_autosend_row(parent: VBoxContainer) -> void: SettingsSections.add_autosend_row(self, parent)

func _add_achievement_pop_row(parent: VBoxContainer) -> void: SettingsSections.add_achievement_pop_row(self, parent)

func _add_message_motion_row(parent: VBoxContainer) -> void: SettingsSections.add_message_motion_row(self, parent)

func _add_reduced_effects_row(parent: VBoxContainer) -> void: SettingsSections.add_reduced_effects_row(self, parent)

func _add_fullscreen_row(parent: VBoxContainer) -> void: SettingsSections.add_fullscreen_row(self, parent)

func _add_language_row(parent: VBoxContainer) -> void: SettingsSections.add_language_row(self, parent)

func _add_wallpaper_row(parent: VBoxContainer) -> void: SettingsSections.add_wallpaper_row(self, parent)

func _add_saves_row(parent: VBoxContainer) -> void: SettingsSections.add_saves_row(self, parent)

func _add_reset_row(parent: VBoxContainer) -> void: SettingsSections.add_reset_row(self, parent)

func _route_choice_skip_available() -> bool:
	if not Engine.has_meta("ec_route_choice_skip") or not Engine.has_meta("ec_story_engine"): return false
	return PrologueSkipScript.route_choice_available(Engine.get_meta("ec_story_engine"))

func _add_route_choice_row(parent: VBoxContainer) -> void: SettingsSections.add_route_choice_row(self, parent)

func _add_money_row(parent: VBoxContainer) -> void: SettingsSections.add_money_row(self, parent)

func _ask_route_choice_skip() -> void:
	var column:= _open_overlay()
	var title:= Label.new()
	title.text = _t("settings.route_skip_title", "Go to the route choice")
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", _i(17))
	title.add_theme_color_override("font_color", INK)
	column.add_child(title)
	var body:= Label.new()
	body.text = _t("settings.route_skip_confirm", "If you already answered NieR, the story goes back before that decision so you can pick another route. Your money, investments and existing saves are kept. Narrative progress")
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", _i(13))
	body.add_theme_color_override("font_color", MUTED)
	column.add_child(body)
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", _i(12))
	column.add_child(row)
	var cancel:= _chip_button(_t("settings.skip_cancel", "Cancel"))
	cancel.pressed.connect(_close_overlay)
	row.add_child(cancel)
	var confirm:= _chip_button(_t("settings.route_skip_button", "Go to choice"))
	confirm.pressed.connect( func() -> void:
		_close_overlay()
		call_deferred("_run_route_choice_skip"))
	row.add_child(confirm)

func _run_route_choice_skip() -> void:
	if _route_skip_running: return
	_route_skip_running = true
	var loading: DesktopLoadingOverlay
	if not compact_layout:
		loading = DesktopLoadingOverlay.new()
		get_tree().root.add_child(loading)
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().create_timer(0.14).timeout
	var ok:= false
	if Engine.has_meta("ec_route_choice_skip"):
		var skip: Callable = Engine.get_meta("ec_route_choice_skip")
		if skip.is_valid(): ok = bool(skip.call())
	_skip_failed = not ok
	_skip_note = _t("settings.route_skip_done", "NieR is waiting for your answer. Pick your route.") if ok else _t("settings.route_skip_failed", "Could not reach the route choice in this game.")
	_rebuild()
	if is_instance_valid(loading):
		await get_tree().process_frame
		await get_tree().process_frame
		await loading.finish()
	_route_skip_running = false

func _add_skip_row(parent: VBoxContainer) -> void: SettingsSections.add_skip_row(self, parent)

func _skip_available() -> bool:
	if not Engine.has_meta("ec_prologue_skip"): return false
	if not Engine.has_meta("ec_story_engine"): return false
	var engine: Variant = Engine.get_meta("ec_story_engine")
	return engine != null and PrologueSkipScript.is_available(engine)

func _ask_skip() -> void:
	var column:= _open_overlay()

	var title:= Label.new()
	title.text = _t("settings.skip_confirm_title", "Skip the prologue?")
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", _i(17))
	title.add_theme_color_override("font_color", INK)
	column.add_child(title)

	var body:= Label.new()
	body.text = _t("settings.skip_confirm_body", "The game plays the first three days for you and takes you to the Quests. You won’t be able to go back and read them in this playthrough. Your photos, saves and settings stay as they are.")
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", _i(13))
	body.add_theme_color_override("font_color", MUTED)
	column.add_child(body)

	var ask:= Label.new()
	ask.text = _t("settings.skip_name", "Your second line’s first name (the one Lucia will see)")
	ask.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ask.add_theme_font_size_override("font_size", _i(13))
	ask.add_theme_color_override("font_color", MUTED)
	column.add_child(ask)

	var field:= LineEdit.new()
	field.text = _skip_name
	field.max_length = 24
	field.placeholder_text = PrologueSkipScript.DEFAULT_SECOND_NAME
	field.select_all_on_focus = true
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.custom_minimum_size = Vector2(_s(260), _s(44))
	field.add_theme_font_size_override("font_size", _i(15))
	field.add_theme_color_override("font_color", INK)
	field.add_theme_stylebox_override("normal", _panel(Color(1, 1, 1, 0.08), _s(10)))
	field.add_theme_stylebox_override("focus", _panel(Color(ACCENT, 0.3), _s(10)))
	column.add_child(field)

	var row:= BoxContainer.new()
	row.add_theme_constant_override("separation", _i(10))
	row.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(row)

	var cancel:= _chip_button(_t("settings.skip_cancel", "Cancel"))
	cancel.custom_minimum_size = Vector2(_s(130), _s(42))
	cancel.pressed.connect(_close_overlay)
	row.add_child(cancel)

	var confirm:= Button.new()
	confirm.text = _t("settings.skip_confirm", "Skip")
	confirm.focus_mode = Control.FOCUS_NONE
	confirm.custom_minimum_size = Vector2(_s(160), _s(42))
	confirm.add_theme_font_size_override("font_size", _i(14))
	confirm.add_theme_color_override("font_color", Color.WHITE)
	confirm.add_theme_color_override("font_hover_color", Color.WHITE)
	confirm.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35))
	confirm.add_theme_stylebox_override("normal", _panel(ACCENT, _s(12)))
	confirm.add_theme_stylebox_override("hover", _panel(ACCENT.lightened(0.12), _s(12)))
	confirm.add_theme_stylebox_override("pressed", _panel(ACCENT.darkened(0.15), _s(12)))
	confirm.add_theme_stylebox_override("disabled", _panel(Color(ACCENT, 0.22), _s(12)))

	confirm.disabled = _skip_name.strip_edges().is_empty()
	var need:= Label.new()
	need.text = _t("settings.skip_name_required", "Pick a first name to continue.")
	need.add_theme_font_size_override("font_size", _i(13))
	need.add_theme_color_override("font_color", MUTED)
	need.visible = confirm.disabled
	column.add_child(need)
	column.move_child(need, field.get_index() + 1)
	field.text_changed.connect( func(value: String) -> void:
		_skip_name = value
		var vide:= value.strip_edges().is_empty()
		confirm.disabled = vide
		need.visible = vide)

	confirm.pressed.connect( func() -> void:
		if _skip_name.strip_edges().is_empty(): return
		_close_overlay()
		call_deferred("_run_skip"))
	row.add_child(confirm)

func _run_skip() -> void:
	var ok:= false
	if Engine.has_meta("ec_prologue_skip"):
		var skip: Callable = Engine.get_meta("ec_prologue_skip")
		if skip.is_valid(): ok = bool(skip.call(_skip_name))
	_skip_failed = not ok
	_skip_note = _t("settings.skip_done", "Prologue skipped ✔ The Quests are waiting for you.") if ok\
	else _t("settings.skip_failed", "The prologue couldn’t be skipped. Close the conversations in progress and try again.")
	_rebuild()

func _add_wipe_row(parent: VBoxContainer) -> void: SettingsSections.add_wipe_row(self, parent)

func _add_repair_row(parent: VBoxContainer) -> void: SettingsSections.add_repair_row(self, parent)

func _add_journal_row(parent: VBoxContainer) -> void: SettingsSections.add_journal_row(self, parent)

func _make_journal() -> void:
	var journal:= get_node_or_null("/root/GameJournal")
	if journal == null:
		_journal_note = _t("settings.journal_missing", "The log isn't available in this version.")
		_rebuild()
		return
	var written:= str(journal.export_file())
	if written.is_empty():
		_journal_note = _t("settings.journal_failed", "The file couldn't be written. Try “Copy” instead.")
		_rebuild()
		return

	var opened:= bool(journal.reveal())
	_journal_note = (_t("settings.journal_done_open", "File created, its folder just opened:\n%s") if opened\
	else _t("settings.journal_done", "File created:\n%s")) % written
	_rebuild()

func _copy_journal() -> void:
	var journal:= get_node_or_null("/root/GameJournal")
	if journal == null:
		_journal_note = _t("settings.journal_missing", "The log isn't available in this version.")
	else:
		journal.copy_to_clipboard()
		_journal_note = _t("settings.journal_copied", "Journal copied: paste it wherever you like.")
	_rebuild()

func _ask_repair() -> void:
	var column:= _open_overlay()

	var title:= Label.new()
	title.text = _t("settings.repair_confirm_title", "Unblock the story?")
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", _i(17))
	title.add_theme_color_override("font_color", INK)
	column.add_child(title)

	var body:= Label.new()
	body.text = _t("settings.repair_confirm_body", "If the prologue isn’t finished, the game plays it for you: answers are picked automatically and you land straight on the Quests. You won’t be able to come back and read those three days in this playthrough.")
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", _i(13))
	body.add_theme_color_override("font_color", MUTED)
	column.add_child(body)

	var row:= BoxContainer.new()
	row.add_theme_constant_override("separation", _i(10))
	row.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(row)

	var cancel:= _chip_button(_t("settings.repair_cancel", "Cancel"))
	cancel.custom_minimum_size = Vector2(_s(130), _s(42))
	cancel.pressed.connect(_close_overlay)
	row.add_child(cancel)

	var confirm:= Button.new()
	confirm.text = _t("settings.repair_confirm", "Unblock")
	confirm.focus_mode = Control.FOCUS_NONE
	confirm.custom_minimum_size = Vector2(_s(160), _s(42))
	confirm.add_theme_font_size_override("font_size", _i(14))
	confirm.add_theme_color_override("font_color", Color.WHITE)
	confirm.add_theme_color_override("font_hover_color", Color.WHITE)
	confirm.add_theme_stylebox_override("normal", _panel(ACCENT, _s(12)))
	confirm.add_theme_stylebox_override("hover", _panel(ACCENT.lightened(0.12), _s(12)))
	confirm.add_theme_stylebox_override("pressed", _panel(ACCENT.darkened(0.15), _s(12)))

	confirm.pressed.connect( func() -> void:
		_close_overlay()
		call_deferred("_run_repair"))
	row.add_child(confirm)

func _run_repair() -> void:
	var result:= {}
	if Engine.has_meta("ec_repair_story"):
		var repair: Callable = Engine.get_meta("ec_repair_story")
		if repair.is_valid(): result = repair.call()
	var ok:= bool(result.get("ok", false))
	_repair_failed = not ok
	if not ok:
		_repair_note = _t("settings.repair_failed", "Nothing could be unblocked. Close the conversations in progress and try again.")
	elif str(result.get("action", "")) == "prologue":
		_repair_note = _t("settings.repair_done_prologue", "Prologue played ✔ The Quests are waiting for you.")
	else:
		_repair_note = _t("settings.repair_done_quests", "Quests turned back on ✔ Open the Quests app.")
	_rebuild()

func _ask_wipe() -> void:
	var column:= _open_overlay()

	var title:= Label.new()
	title.text = _t("settings.wipe_confirm_title", "Erase everything, really everything?")
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", _i(17))
	title.add_theme_color_override("font_color", INK)
	column.add_child(title)

	var body:= Label.new()
	body.text = _t("settings.wipe_confirm_body", "Your game, your save slots, your unlocked photos, your first name, your language and your settings disappear from this device. The game closes and opens again on the first launch screen. There is no way back.")
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", _i(13))
	body.add_theme_color_override("font_color", MUTED)
	column.add_child(body)

	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", _i(10))
	row.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(row)

	var cancel:= _chip_button(_t("settings.wipe_cancel", "Cancel"))
	cancel.custom_minimum_size = Vector2(_s(130), _s(42))
	cancel.pressed.connect(_close_overlay)
	row.add_child(cancel)

	var confirm:= Button.new()
	confirm.text = _t("settings.wipe_confirm", "Erase everything")
	confirm.focus_mode = Control.FOCUS_NONE
	confirm.custom_minimum_size = Vector2(_s(190), _s(42))
	confirm.add_theme_font_size_override("font_size", _i(14))
	confirm.add_theme_color_override("font_color", Color.WHITE)
	confirm.add_theme_color_override("font_hover_color", Color.WHITE)
	confirm.add_theme_stylebox_override("normal", _panel(DANGER, _s(12)))
	confirm.add_theme_stylebox_override("hover", _panel(DANGER.lightened(0.12), _s(12)))
	confirm.add_theme_stylebox_override("pressed", _panel(DANGER.darkened(0.15), _s(12)))
	confirm.pressed.connect( func() -> void:
		_close_overlay()
		wipe_requested.emit())
	row.add_child(confirm)

func _build_footer() -> Control: return SettingsWidgets.build_footer(self)

func _style_apply(button: Button, dirty: bool) -> void: SettingsWidgets.style_apply(self, button, dirty)

func request_close() -> bool:
	if _restart_pending: return false
	if not has_unapplied_changes(): return true
	if _overlay != null and is_instance_valid(_overlay): return false
	_ask_close()
	return false

func _ask_close() -> void:
	var column:= _open_overlay()

	var title:= Label.new()
	title.text = _t("settings.close_title", "Are you sure you want to close?")
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", _i(17))
	title.add_theme_color_override("font_color", INK)
	column.add_child(title)

	var body:= Label.new()
	body.text = _t("settings.close_body", "Some changes have not been applied. Closing now discards them.")
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", _i(13))
	body.add_theme_color_override("font_color", MUTED)
	column.add_child(body)

	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", _i(10))
	row.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(row)

	var cancel:= _chip_button(_t("settings.close_cancel", "Stay"))
	cancel.custom_minimum_size = Vector2(_s(120), _s(42))
	cancel.pressed.connect(_close_overlay)
	row.add_child(cancel)

	var apply:= _chip_button(_t("settings.close_apply", "Apply and close"))
	apply.custom_minimum_size = Vector2(_s(190), _s(42))
	apply.pressed.connect( func() -> void:
		_close_overlay()
		apply_pending()
		# A language change starts a restart; keep the view until it fires.
		if not is_restart_pending(): close_confirmed.emit())
	row.add_child(apply)

	var leave:= Button.new()
	leave.text = _t("settings.close_discard", "Close without applying")
	leave.focus_mode = Control.FOCUS_NONE
	leave.custom_minimum_size = Vector2(_s(200), _s(42))
	leave.add_theme_font_size_override("font_size", _i(14))
	leave.add_theme_color_override("font_color", Color.WHITE)
	leave.add_theme_color_override("font_hover_color", Color.WHITE)
	leave.add_theme_stylebox_override("normal", _panel(DANGER, _s(12)))
	leave.add_theme_stylebox_override("hover", _panel(DANGER.lightened(0.12), _s(12)))
	leave.add_theme_stylebox_override("pressed", _panel(DANGER.darkened(0.15), _s(12)))
	leave.pressed.connect( func() -> void:
		_close_overlay()
		discard_pending()
		_refresh_apply()
		close_confirmed.emit())
	row.add_child(leave)

func _open_overlay() -> VBoxContainer: return SettingsWidgets.open_overlay(self)

func _close_overlay() -> void: SettingsWidgets.close_overlay(self)

func _place_overlay() -> void: SettingsWidgets.place_overlay(self)

func _process(_delta: float) -> void:
	if _overlay == null or not is_instance_valid(_overlay):
		set_process(false)
		return
	_place_overlay()

func handle_back() -> bool:
	if _overlay != null and is_instance_valid(_overlay):
		if _restart_pending: cancel_restart()
		else: _close_overlay()
		return true
	return not request_close()

func _chip_button(text: String) -> Button: return SettingsWidgets.make_chip_button(self, text)

func _panel(color: Color, radius: float, border: Color = Color.TRANSPARENT) -> StyleBoxFlat: return SettingsWidgets.make_panel(self, color, radius, border)

func _scale_option_popup(picker: OptionButton) -> void: SettingsWidgets.scale_option_popup(self, picker)

func _bar(color: Color) -> StyleBoxFlat: return SettingsWidgets.make_bar(self, color)
