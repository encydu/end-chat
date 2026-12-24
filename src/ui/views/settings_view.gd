class_name SettingsView
extends VBoxContainer

const UiPreferencesScript = preload("res://src/infrastructure/display_preferences.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const PrologueSkipScript = preload("res://src/services/prologue_skip.gd")
const AchievementsScript = preload("res://src/services/achievements.gd")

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

func _build_content(content: VBoxContainer) -> void:
	var display:= _add_card(content, _t("settings.section_display", "DISPLAY"))
	_add_mode_row(display)
	_add_separator(display)
	var halloween_toggle:= _add_switch_row(display,
		_t("settings.halloween", "Halloween theme"),
		_t("settings.halloween_help", "Haunted scenery, icons and costumes on desktop and phone. Turn it off to restore your usual theme and wallpaper."),
		bool(_value("desktop_halloween")), func(on: bool) -> void: _stage("desktop_halloween", on))
	halloween_toggle.name = "HalloweenToggle"
	_add_separator(display)
	_add_achievement_pop_row(display)
	_add_separator(display)
	_add_message_motion_row(display)
	_add_separator(display)
	_add_reduced_effects_row(display)
	_add_separator(display)
	_add_wallpaper_row(display)
	_add_separator(display)
	if not compact_layout:
		_add_desktop_appearance(display)
		_add_separator(display)

	if UiKit.is_mobile():
		var trailing:= display.get_child(display.get_child_count() - 1)
		display.remove_child(trailing)
		trailing.queue_free()
	else:
		_add_resolution_row(display)
		_add_separator(display)
		_add_fullscreen_row(display)

	var chat:= _add_card(content, _t("settings.section_chat", "CONVERSATIONS"))
	_add_slider_row(chat, _t("settings.volume", "Effects volume"), _t("settings.volume_help", "Sound for incoming messages and notifications."),
		0.0, 100.0, float(_value("volume")) * 100.0,
		func(value: float) -> void: _stage("volume", value / 100.0), "%d %%")
	_add_separator(chat)
	_add_autosend_row(chat)
	_add_separator(chat)
	_add_soon_row(chat,
		_t("settings.influence", "Show the weight of choices"),
		_t("settings.influence_help", "Flags the replies that shape what comes next."))

	var language:= _add_card(content, _t("settings.section_language", "LANGUAGE"))
	_add_language_row(language)

	var progression:= _add_card(content, _t("settings.section_progress", "PROGRESS"))
	_add_saves_row(progression)
	_add_separator(progression)
	_add_route_choice_row(progression)
	_add_money_row(progression)
	_add_skip_row(progression)
	_add_reset_row(progression)
	_add_wipe_row(progression)

	var repair:= _add_card(content, _t("settings.section_repair", "TROUBLESHOOTING"))
	_add_repair_row(repair)
	_add_journal_row(repair)

func _add_card(parent: VBoxContainer, heading: String) -> VBoxContainer:
	if not compact_layout:
		var section:= UiKit.column(parent, 16)
		var index:= _desktop_sections.size()
		_desktop_sections.append(section)
		var title:= UiKit.plain_label(heading.capitalize(), 24, OsTheme.TEXT)
		section.add_child(title)
		var button:= Button.new()
		button.text = heading.capitalize()
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(186, 46)
		button.toggle_mode = true
		button.icon = OsAppCatalog.icon(["wallpaper", "messages", "browser", "saves", "settings"][index])
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 22)
		button.add_theme_constant_override("h_separation", 10)
		button.add_theme_font_size_override("font_size", 14)
		OsTheme.style_ghost_button(button, 10)
		button.pressed.connect(_select_desktop_section.bind(index))
		_desktop_sidebar.add_child(button)
		_desktop_navigation.append(button)
		_desktop_picker.add_item(heading.capitalize())
		var panel:= PanelContainer.new()
		panel.add_theme_stylebox_override("panel", _panel(OsTheme.WINDOW_BODY.lightened(0.035), 14, OsTheme.STROKE))
		section.add_child(panel)
		return UiKit.column(panel, 8)
	var label:= Label.new()
	label.text = heading
	label.add_theme_font_size_override("font_size", _i(13))
	label.add_theme_color_override("font_color", ACCENT_BRIGHT)
	parent.add_child(label)

	var card:= PanelContainer.new()
	card.add_theme_stylebox_override("panel", _panel(CARD, _s(18), LINE))
	parent.add_child(card)
	var column:= VBoxContainer.new()
	column.add_theme_constant_override("separation", _i(4))
	card.add_child(column)
	return column

func _add_separator(parent: VBoxContainer) -> void:
	var line:= ColorRect.new()
	line.color = LINE
	line.custom_minimum_size.y = 1
	parent.add_child(line)

func _add_row(parent: VBoxContainer, title: String, help: String, control: Control) -> void:
	var padding:= MarginContainer.new()
	for side in ["top", "bottom"]: padding.add_theme_constant_override("margin_" + side, _i(8))
	parent.add_child(padding)

	var row:= BoxContainer.new()
	row.vertical = compact_layout
	if not compact_layout:
		row.resized.connect( func() -> void: row.vertical = row.size.x < 620)
	row.add_theme_constant_override("separation", _i(12))
	padding.add_child(row)

	var labels:= VBoxContainer.new()
	labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	labels.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	labels.add_theme_constant_override("separation", _i(2))
	row.add_child(labels)

	var name_label:= Label.new()
	name_label.text = title
	if not compact_layout: name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.add_theme_font_size_override("font_size", _i(16))
	name_label.add_theme_color_override("font_color", INK)
	labels.add_child(name_label)

	var help_label:= Label.new()
	help_label.text = help
	help_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help_label.add_theme_font_size_override("font_size", _i(13))
	help_label.add_theme_color_override("font_color", MUTED)
	labels.add_child(help_label)

	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(control)

func _add_soon_row(parent: VBoxContainer, title: String, help: String) -> void:
	var badge:= Label.new()
	badge.text = _t("settings.soon", "Soon")
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.custom_minimum_size = Vector2(_s(120), _s(44))
	badge.add_theme_font_size_override("font_size", _i(14))
	badge.add_theme_color_override("font_color", ACCENT_BRIGHT)
	badge.add_theme_stylebox_override("normal", _panel(CARD_HOVER, _s(22), LINE))
	_add_row(parent, title, help, badge)

	var row:= parent.get_child(parent.get_child_count() - 1) as Control
	row.modulate.a = 0.55
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _add_switch_row(parent: VBoxContainer, title: String, help: String, value: bool, callback: Callable) -> Button:
	var toggle:= Button.new()
	toggle.toggle_mode = true
	toggle.button_pressed = value
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.custom_minimum_size = Vector2(_s(120), _s(44))
	toggle.add_theme_font_size_override("font_size", _i(14))
	_style_toggle(toggle, value)
	toggle.toggled.connect( func(enabled: bool) -> void:
		_style_toggle(toggle, enabled)
		callback.call(enabled)
	)
	_add_row(parent, title, help, toggle)
	return toggle

func _style_toggle(button: Button, enabled: bool) -> void:
	button.text = _t("settings.on", "On") if enabled else _t("settings.off", "Off")
	button.add_theme_color_override("font_color", Color.WHITE if enabled else MUTED)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	var box:= _panel(ACCENT if enabled else CARD_HOVER, _s(22), ACCENT_BRIGHT if enabled else LINE)
	for state in ["normal", "pressed"]:
		button.add_theme_stylebox_override(state, box)
	button.add_theme_stylebox_override("hover", _panel(ACCENT_BRIGHT if enabled else CARD_HOVER, _s(22), ACCENT_BRIGHT))

func _mark_chip(chip: Button, selected: bool) -> void:
	chip.add_theme_color_override("font_color", Color.WHITE if selected else INK)
	chip.add_theme_stylebox_override("normal", _panel(ACCENT if selected else CARD_HOVER, _s(22), ACCENT_BRIGHT if selected else LINE))

func _add_slider_row(parent: VBoxContainer, title: String, help: String, minimum: float, maximum: float, current: float, callback: Callable, format: String) -> void:
	var holder:= HBoxContainer.new()
	holder.add_theme_constant_override("separation", _i(10))
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL if compact_layout else Control.SIZE_SHRINK_END

	var slider:= HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = 1.0 if maximum > 10.0 else 0.1
	slider.value = current
	slider.custom_minimum_size.x = _s(200)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.add_theme_stylebox_override("slider", _bar(Color(1.0, 1.0, 1.0, 0.09)))
	slider.add_theme_stylebox_override("grabber_area", _bar(ACCENT))
	slider.add_theme_stylebox_override("grabber_area_highlight", _bar(ACCENT_BRIGHT))
	holder.add_child(slider)

	var value_label:= Label.new()
	value_label.text = format % current
	value_label.custom_minimum_size.x = _s(64)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.add_theme_font_size_override("font_size", _i(14))
	value_label.add_theme_color_override("font_color", ACCENT_BRIGHT)
	holder.add_child(value_label)
	slider.value_changed.connect( func(value: float) -> void:
		value_label.text = format % value
		callback.call(value)
	)
	_add_row(parent, title, help, holder)

func _appearance_values() -> Dictionary:
	var values:= DesktopAppearanceSettings.state()
	for key in values: values[key] = _value("desktop_" + key)
	return values

func _refresh_appearance_preview() -> void:
	if not is_instance_valid(_appearance_preview): return
	var values:= _appearance_values()
	_appearance_preview.configure(values)
	for id in _theme_buttons:
		var button: Button = _theme_buttons[id]
		var selected: bool = id == values.theme
		var background:= DesktopAppearanceSettings.color(Color("291d39"), id)
		var accent:= DesktopAppearanceSettings.color(Color("c7aaff"), id)
		button.set_pressed_no_signal(selected)
		button.add_theme_stylebox_override("normal", OsTheme.flat(background, 9, 2 if selected else 1, accent if selected else Color(1, 1, 1, 0.12), 6))
		button.add_theme_stylebox_override("hover", OsTheme.flat(background.lightened(0.12), 9, 2, accent, 6))
		button.add_theme_stylebox_override("pressed", OsTheme.flat(background.lightened(0.08), 9, 2, accent, 6))
		button.add_theme_color_override("font_color", accent)
		button.add_theme_color_override("font_hover_color", Color.WHITE)
		button.add_theme_color_override("font_pressed_color", Color.WHITE)

func _add_desktop_appearance(parent: VBoxContainer) -> void:
	var choices:= UiKit.column(null, 10)
	choices.custom_minimum_size.x = 278
	_appearance_preview = DesktopAppearancePreview.new()
	choices.add_child(_appearance_preview)
	var grid:= GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	grid.set_meta("desktop_keep_palette", true)
	choices.add_child(grid)
	for id in DesktopAppearanceSettings.THEMES:
		var button:= Button.new()
		button.name = "Theme_" + id
		button.text = _t("settings.theme_%s" % id, id.capitalize())
		button.custom_minimum_size = Vector2(88, 38)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.toggle_mode = true
		button.add_theme_font_size_override("font_size", _i(13))
		button.pressed.connect( func() -> void: _stage("desktop_theme", id))
		_theme_buttons[id] = button
		grid.add_child(button)
	_add_row(parent, _t("settings.desktop_theme", "Desktop theme"), _t("settings.desktop_theme_help", "Personalize windows and bars. Preview your choices before applying them."), choices)
	for spec in [["icons", "Desktop icons", "Icon size and spacing. Your folders stay organized."],
			["dock", "Bottom bar", "Dock size. It adjusts to the available space."],
			["titles", "Window title bars", "Height of window headers and size of their buttons."],
			["top_bar", "Top bar", "Size of the system bar: clock, notifications and controls."]]:
		_add_separator(parent)
		var key: String = spec[0]
		var limits: Vector2i = DesktopAppearanceSettings.LIMITS[key]
		_add_slider_row(parent, _t("settings.desktop_%s" % key, spec[1]), _t("settings.desktop_%s_help" % key, spec[2]), limits.x, limits.y, float(_value("desktop_" + key)), func(value: float) -> void: _stage("desktop_" + key, roundi(value / 5.0) * 5), "%d %%")
		var row:= parent.get_child(parent.get_child_count() - 1)
		for slider in row.find_children("*", "HSlider", true, false):
			slider.step = 5
			slider.name = "DesktopScale_" + key
	var reset:= Button.new()
	reset.text = _t("settings.desktop_defaults", "Restore default appearance")
	reset.custom_minimum_size.y = 36
	OsTheme.style_ghost_button(reset)
	reset.pressed.connect( func() -> void:
		for key in DesktopAppearanceSettings.DEFAULTS: _stage("desktop_" + key, DesktopAppearanceSettings.DEFAULTS[key])
		_rebuild())
	UiKit.pad(parent, 18, 12, 18, 12).add_child(reset)
	_refresh_appearance_preview()

func _add_mode_row(parent: VBoxContainer) -> void:
	var buttons:= HBoxContainer.new()
	buttons.add_theme_constant_override("separation", _i(8))
	var chips: Dictionary = {}
	for entry in [[UiPreferencesScript.DESKTOP, _t("settings.desktop", "Desktop")],
		[UiPreferencesScript.PHONE, _t("settings.phone", "Phone")]]:
		var mode_id:= str(entry[0])
		var chip:= _chip_button(str(entry[1]))
		chip.pressed.connect( func() -> void:
			_stage("mode", mode_id)
			for key in chips: _mark_chip(chips[key], str(key) == str(_value("mode")))
		)
		chips[mode_id] = chip
		buttons.add_child(chip)
	for key in chips: _mark_chip(chips[key], str(key) == str(_value("mode")))
	_add_row(parent, _t("settings.mode", "Display mode"), _t("settings.mode_help", "Switch between desktop and phone at any time."), buttons)

func _add_resolution_row(parent: VBoxContainer) -> void:
	var picker:= OptionButton.new()
	picker.focus_mode = Control.FOCUS_NONE
	picker.custom_minimum_size.x = _s(200)
	picker.add_theme_font_size_override("font_size", _i(15))
	picker.add_theme_color_override("font_color", INK)
	picker.add_theme_stylebox_override("normal", _panel(CARD_HOVER, _s(12), LINE))
	picker.add_theme_stylebox_override("hover", _panel(CARD_HOVER, _s(12), ACCENT))
	picker.add_theme_stylebox_override("pressed", _panel(CARD_HOVER, _s(12), ACCENT))

	var sizes: Array = UiPreferencesScript.RESOLUTIONS
	var current: Vector2i = UiPreferencesScript.closest_resolution(_value("resolution"))
	var selected:= 0
	for index in range(sizes.size()):
		var value: Vector2i = sizes[index]
		picker.add_item("%d x %d" % [value.x, value.y])
		if value == current: selected = index
	picker.selected = selected
	picker.item_selected.connect( func(index: int) -> void: _stage("resolution", sizes[index]))
	_scale_option_popup(picker)

	picker.disabled = bool(_value("fullscreen"))
	_add_row(parent,
		_t("settings.resolution", "Window size"),
		_t("settings.resolution_help", "Up to 1920 x 1080. No effect in fullscreen."),
		picker)

func _add_autosend_row(parent: VBoxContainer) -> void:
	_autosend_toggle = _add_switch_row(parent,
		_t("settings.autosend", "Auto-send"),
		_t("settings.autosend_help", "Your replies go out on their own, without a click. Your choice stays yours: loading a game or rewinding no longer switches it back on."),
		UiPreferences.get_auto_send(),
		func(enabled: bool) -> void: UiPreferences.set_auto_send(enabled))

func _add_achievement_pop_row(parent: VBoxContainer) -> void:
	var toggle:= _add_switch_row(parent,
		_t("settings.achievement_pop", "Achievement animation"),
		_t("settings.achievement_pop_help", "The medal that pops up in the middle of the screen, with its little sound. When off, a simple banner at the top announces the achievement."),
		UiPreferences.achievement_pop_enabled(),
		func(enabled: bool) -> void: UiPreferences.set_achievement_pop_enabled(enabled))
	toggle.name = "AchievementPopToggle"

func _add_message_motion_row(parent: VBoxContainer) -> void:
	var toggle:= _add_switch_row(parent,
		_t("settings.message_motion", "Message animations"),
		_t("settings.message_motion_help", "Bubbles sliding in, photos fading in, the conversation scrolling smoothly. When off, messages simply appear."),
		UiPreferences.message_motion_enabled(),
		func(enabled: bool) -> void: UiPreferences.set_message_motion_enabled(enabled))
	toggle.name = "MessageMotionToggle"

func _add_reduced_effects_row(parent: VBoxContainer) -> void:
	var toggle:= _add_switch_row(parent,
		_t("settings.reduced_effects", "Reduce effects"),
		_t("settings.reduced_effects_help", "In the NovaShop: no parallax, particles or camera moves, and cards simply flip over. Handy on a phone that heats up."),
		UiPreferences.reduced_effects(),
		func(enabled: bool) -> void: UiPreferences.set_reduced_effects(enabled))
	toggle.name = "ReducedEffectsToggle"

func _add_fullscreen_row(parent: VBoxContainer) -> void:
	_add_switch_row(parent,
		_t("settings.fullscreen", "Fullscreen"),
		_t("settings.fullscreen_help", "Fills the whole screen, with no border or title bar."),
		bool(_value("fullscreen")),
		func(enabled: bool) -> void:
			_stage("fullscreen", enabled)

			_rebuild())

func _add_language_row(parent: VBoxContainer) -> void:
	var language:= OptionButton.new()
	language.focus_mode = Control.FOCUS_NONE
	language.custom_minimum_size.x = _s(200)
	language.add_theme_font_size_override("font_size", _i(15))
	language.add_theme_color_override("font_color", INK)
	language.add_theme_stylebox_override("normal", _panel(CARD_HOVER, _s(12), LINE))
	language.add_theme_stylebox_override("hover", _panel(CARD_HOVER, _s(12), ACCENT))
	language.add_theme_stylebox_override("pressed", _panel(CARD_HOVER, _s(12), ACCENT))

	var language_ids:= TextCatalog.get_language_ids()
	for entry in TextCatalog.available_languages():
		language.add_item(str(entry.label))
	language.selected = maxi(language_ids.find(str(_value("language"))), 0)
	language.item_selected.connect( func(index: int) -> void: _stage("language", str(language_ids[index])))
	_scale_option_popup(language)
	_add_row(parent, _t("settings.language", "Interface language"), _t("settings.language_help", "The game saves, then restarts to translate everything. Your progress stays untouched."), language)

	var disclaimer:= Label.new()
	disclaimer.text = _t("settings.language_disclaimer", "The interface is translated into French, Spanish, Portuguese and Indonesian with the help of an AI. An odd sentence? Report it.")
	disclaimer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	disclaimer.add_theme_font_size_override("font_size", _i(13))
	disclaimer.add_theme_color_override("font_color", MUTED)
	parent.add_child(disclaimer)

func _add_wallpaper_row(parent: VBoxContainer) -> void:
	var open:= _chip_button(_t("settings.wallpaper_open", "Open"))
	open.custom_minimum_size = Vector2(_s(150), _s(44))
	var help:= _t("settings.wallpaper_help", "Pick a wallpaper from the collection or your photos, and let them cross-fade.")
	if compact_layout:
		open.disabled = true
		open.tooltip_text = _t("settings.wallpaper_desktop_only", "Only available on the desktop interface.")
		open.modulate.a = 0.55
		help = _t("settings.wallpaper_desktop_only", "Only available on the desktop interface.")
	else:
		open.pressed.connect(wallpaper_requested.emit)
	_add_row(parent, _t("settings.wallpaper_title", "Wallpaper"), help, open)

func _add_saves_row(parent: VBoxContainer) -> void:
	var open:= _chip_button(_t("settings.saves_open", "Open"))
	open.custom_minimum_size = Vector2(_s(150), _s(44))
	open.pressed.connect(saves_requested.emit)
	_add_row(parent,
		_t("settings.saves_title", "Saves"),
		_t("settings.saves_help", "Slots, quick save (F5) and load (F9). Your game carries over across updates."),
		open)

func _add_reset_row(parent: VBoxContainer) -> void:
	var reset:= Button.new()
	reset.text = _t("settings.reset", "Start over")
	reset.focus_mode = Control.FOCUS_NONE
	reset.custom_minimum_size = Vector2(_s(150), _s(44))
	reset.add_theme_font_size_override("font_size", _i(15))
	reset.add_theme_color_override("font_color", Color.WHITE)
	reset.add_theme_color_override("font_hover_color", Color.WHITE)
	reset.add_theme_color_override("font_pressed_color", Color.WHITE)
	reset.add_theme_stylebox_override("normal", _panel(DANGER, _s(12)))
	reset.add_theme_stylebox_override("hover", _panel(DANGER.lightened(0.12), _s(12)))
	reset.add_theme_stylebox_override("pressed", _panel(DANGER.darkened(0.15), _s(12)))
	reset.pressed.connect(reset_requested.emit)
	_add_row(parent, _t("settings.reset_title", "Restart the story"), _t("settings.reset_help", "Starts the story over. Your saves are never deleted: your current game is kept in a free save slot. Your name and settings stay."), reset)

func _route_choice_skip_available() -> bool:
	if not Engine.has_meta("ec_route_choice_skip") or not Engine.has_meta("ec_story_engine"): return false
	return PrologueSkipScript.route_choice_available(Engine.get_meta("ec_story_engine"))

func _add_route_choice_row(parent: VBoxContainer) -> void:

	_route_skip_shown = true
	var button:= _chip_button(_t("settings.route_skip_button", "Go to choice"))
	button.custom_minimum_size = Vector2(_s(150), _s(44))
	button.pressed.connect(_ask_route_choice_skip)
	_add_row(parent, _t("settings.route_skip_title", "Go to the route choice"),
		_t("settings.route_skip_help", "Available at any time: go back to NieR's choice to pick Catfish, NTR or NTS. Your money and saves are kept."), button)
	_add_separator(parent)

func _add_money_row(parent: VBoxContainer) -> void:
	var button:= _chip_button(_t("settings.money_button", "+ €1,000"))
	button.custom_minimum_size = Vector2(_s(150), _s(44))
	button.pressed.connect( func() -> void:
		var balance:= Salary.grant(1000.0)
		button.text = _t("settings.money_done", "Balance: €%s") % String.num(balance, 2).replace(".", ","))
	_add_row(parent, _t("settings.money_title", "Superpower: money"),
		_t("settings.money_help", "If you just want the story without the money system, here’s your superpower: each press adds €1,000 to your account. The hero also gets his salary (€1,700) every two weeks."), button)
	_add_separator(parent)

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

func _add_skip_row(parent: VBoxContainer) -> void:
	if not _skip_available():

		if not _skip_note.is_empty():
			var done:= Label.new()
			done.text = _skip_note
			done.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			done.add_theme_font_size_override("font_size", _i(13))
			done.add_theme_color_override("font_color", DANGER if _skip_failed else ACCENT_BRIGHT)
			parent.add_child(done)
			_add_separator(parent)
		return
	if not _skip_note.is_empty():
		var note:= Label.new()
		note.text = _skip_note
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.add_theme_font_size_override("font_size", _i(13))
		note.add_theme_color_override("font_color", DANGER if _skip_failed else ACCENT_BRIGHT)
		parent.add_child(note)
	var button:= _chip_button(_t("settings.skip_button", "Skip"))
	button.custom_minimum_size = Vector2(_s(150), _s(44))
	button.pressed.connect(_ask_skip)
	_add_row(parent,
		_t("settings.skip_title", "Skip the prologue"),
		_t("settings.skip_help", "Already know the first three days? The game plays them for you: replies are picked automatically, DoubleLine installs itself, and you land straight on the Quests."),
		button)
	_add_separator(parent)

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

func _add_wipe_row(parent: VBoxContainer) -> void:
	var wipe:= Button.new()
	wipe.text = _t("settings.wipe", "Erase everything")
	wipe.focus_mode = Control.FOCUS_NONE
	wipe.custom_minimum_size = Vector2(_s(150), _s(44))
	wipe.add_theme_font_size_override("font_size", _i(15))

	wipe.add_theme_color_override("font_color", Color.WHITE)
	wipe.add_theme_color_override("font_hover_color", Color.WHITE)
	wipe.add_theme_color_override("font_pressed_color", Color.WHITE)
	wipe.add_theme_stylebox_override("normal", _panel(DANGER.darkened(0.52), _s(12), DANGER))
	wipe.add_theme_stylebox_override("hover", _panel(DANGER.darkened(0.34), _s(12), DANGER))
	wipe.add_theme_stylebox_override("pressed", _panel(DANGER.darkened(0.62), _s(12), DANGER))
	wipe.pressed.connect(_ask_wipe)
	_add_row(parent,
		_t("settings.wipe_title", "Reset everything"),
		_t("settings.wipe_help", "Erases the game, the saves, the photos, your first name and every setting. The game closes and opens again as on its first launch."),
		wipe)

func _add_repair_row(parent: VBoxContainer) -> void:
	if not _repair_note.is_empty():
		var note:= Label.new()
		note.text = _repair_note
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.add_theme_font_size_override("font_size", _i(13))
		note.add_theme_color_override("font_color", DANGER if _repair_failed else ACCENT_BRIGHT)
		parent.add_child(note)
	var repair:= _chip_button(_t("settings.repair_button", "Unblock"))
	repair.custom_minimum_size = Vector2(_s(150), _s(44))
	repair.pressed.connect(_ask_repair)
	_add_row(parent,
		_t("settings.repair_title", "Unblock the story"),
		_t("settings.repair_help", "Game stuck with no quest opening? This button plays the prologue up to the quests, opens your second line and turns the Quests app back on. Your photos, saves and settings stay."),
		repair)

func _add_journal_row(parent: VBoxContainer) -> void:
	if not _journal_note.is_empty():
		var note:= Label.new()
		note.text = _journal_note
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.add_theme_font_size_override("font_size", _i(13))
		note.add_theme_color_override("font_color", ACCENT_BRIGHT)
		parent.add_child(note)
	var buttons:= BoxContainer.new()
	buttons.vertical = compact_layout
	buttons.add_theme_constant_override("separation", _i(8))
	var generate:= _chip_button(_t("settings.journal_button", "Generate"))
	generate.custom_minimum_size = Vector2(_s(150), _s(44))
	generate.pressed.connect(_make_journal)
	buttons.add_child(generate)
	var copy:= _chip_button(_t("settings.journal_copy", "Copy"))
	copy.custom_minimum_size = Vector2(_s(150), _s(44))
	copy.pressed.connect(_copy_journal)
	buttons.add_child(copy)
	_add_row(parent,
		_t("settings.journal_title", "Activity log"),
		_t("settings.journal_help", "The game notes what happens: your choices, your quests, the apps you open. If something gets stuck, generate the file: that's what lets us find the cause."),
		buttons)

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

func _build_footer() -> Control:
	var footer:= VBoxContainer.new()
	footer.add_theme_constant_override("separation", _i(8))

	var rule:= ColorRect.new()
	rule.color = LINE
	rule.custom_minimum_size.y = 1
	footer.add_child(rule)

	var row:= BoxContainer.new()
	row.vertical = compact_layout
	row.add_theme_constant_override("separation", _i(10))
	footer.add_child(row)

	_apply_note = Label.new()
	_apply_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_apply_note.add_theme_font_size_override("font_size", _i(13))
	row.add_child(_apply_note)

	_apply_button = Button.new()
	_apply_button.text = _t("settings.apply", "Apply")
	_apply_button.focus_mode = Control.FOCUS_NONE
	_apply_button.custom_minimum_size = Vector2(_s(170), _s(46))
	_apply_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_apply_button.add_theme_font_size_override("font_size", _i(16))
	_apply_button.pressed.connect(apply_pending)
	row.add_child(_apply_button)
	return footer

func _style_apply(button: Button, dirty: bool) -> void:
	button.add_theme_color_override("font_color", Color.WHITE if dirty else MUTED)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", MUTED)
	button.add_theme_stylebox_override("normal", _panel(ACCENT if dirty else CARD_HOVER, _s(14), ACCENT_BRIGHT if dirty else LINE))
	button.add_theme_stylebox_override("disabled", _panel(CARD_HOVER, _s(14), LINE))
	button.add_theme_stylebox_override("hover", _panel(ACCENT_BRIGHT if dirty else CARD_HOVER, _s(14), ACCENT_BRIGHT))
	button.add_theme_stylebox_override("pressed", _panel(ACCENT.darkened(0.15), _s(14), ACCENT_BRIGHT))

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

func _open_overlay() -> VBoxContainer:
	_close_overlay()
	_overlay = Control.new()

	_overlay.top_level = true
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_overlay)
	_place_overlay()
	set_process(true)

	var scrim:= ColorRect.new()
	scrim.color = Color(0.02, 0.015, 0.05, 0.72)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.add_child(scrim)

	var centre:= CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(centre)

	var panel:= PanelContainer.new()
	panel.custom_minimum_size.x = minf(_s(460), maxf(size.x - _s(60), _s(280)))
	var style:= _panel(CARD, _s(18), Color(ACCENT, 0.5))
	panel.add_theme_stylebox_override("panel", style)
	centre.add_child(panel)

	var column:= VBoxContainer.new()
	column.add_theme_constant_override("separation", _i(14))
	panel.add_child(column)
	return column

func _close_overlay() -> void:
	set_process(false)
	if _overlay == null or not is_instance_valid(_overlay): return
	_overlay.queue_free()
	_overlay = null

func _place_overlay() -> void:
	if _overlay == null or not is_instance_valid(_overlay): return
	# The overlay is top_level, so it ignores the phone shell's scale transform.
	# Match the view's global transform so the dialog stays centred on screen.
	var xform:= get_global_transform()
	_overlay.global_position = xform.origin
	_overlay.scale = xform.get_scale()
	_overlay.size = size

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

func _chip_button(text: String) -> Button:
	var button:= Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(_s(120), _s(44))
	button.add_theme_font_size_override("font_size", _i(14))
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_stylebox_override("normal", _panel(CARD_HOVER, _s(22), LINE))
	button.add_theme_stylebox_override("hover", _panel(ACCENT, _s(22), ACCENT_BRIGHT))
	button.add_theme_stylebox_override("pressed", _panel(ACCENT, _s(22), ACCENT_BRIGHT))
	return button

func _panel(color: Color, radius: float, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	if not compact_layout: radius = minf(radius, 12.0)
	var box:= StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(int(radius))
	if border.a > 0.0:
		box.set_border_width_all(1)
		box.border_color = border
	box.content_margin_left = _s(16)
	box.content_margin_top = _s(12)
	box.content_margin_right = _s(16)
	box.content_margin_bottom = _s(12)
	return box

func _scale_option_popup(picker: OptionButton) -> void:
	var popup:= picker.get_popup()
	if popup == null: return
	# The dropdown list is an embedded window and doesn't inherit the phone view's
	# scale, so match its font size to the scaled interface when it opens.
	popup.about_to_popup.connect( func() -> void:
		var sv:= picker.get_global_transform().get_scale().x
		popup.add_theme_font_size_override("font_size", maxi(int(round(_i(15) * sv)), 1)))

func _bar(color: Color) -> StyleBoxFlat:
	var box:= StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(3)
	box.content_margin_top = _s(3)
	box.content_margin_bottom = _s(3)
	return box
