extends RefCounted
# Builder section/baris SettingsView (dipindah dari settings_view.gd tanpa
# perubahan perilaku). Semua fungsi statis menerima `host` (instance
# SettingsView); pemanggilan lewat method delegator host menjaga urutan dan
# callback tetap identik.

const UiPreferencesScript = preload("res://src/infrastructure/display_preferences.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")

const ACCENT:= Color("7c4dff")
const ACCENT_BRIGHT:= Color("a882ff")
const CARD:= Color("1a1330")
const CARD_HOVER:= Color("241a42")
const LINE:= Color("332552")
const INK:= Color("ede9f7")
const MUTED:= Color("9c93b8")
const DANGER:= Color("e0486a")

static func build_content(host, content: VBoxContainer) -> void:
	var display: VBoxContainer = host._add_card(content, host._t("settings.section_display", "DISPLAY"))
	host._add_mode_row(display)
	host._add_separator(display)
	var halloween_toggle: Button = host._add_switch_row(display,
		host._t("settings.halloween", "Halloween theme"),
		host._t("settings.halloween_help", "Haunted scenery, icons and costumes on desktop and phone. Turn it off to restore your usual theme and wallpaper."),
		bool(host._value("desktop_halloween")), func(on: bool) -> void: host._stage("desktop_halloween", on))
	halloween_toggle.name = "HalloweenToggle"
	host._add_separator(display)
	host._add_achievement_pop_row(display)
	host._add_separator(display)
	host._add_message_motion_row(display)
	host._add_separator(display)
	host._add_reduced_effects_row(display)
	host._add_separator(display)
	host._add_wallpaper_row(display)
	host._add_separator(display)
	if not host.compact_layout:
		host._add_desktop_appearance(display)
		host._add_separator(display)

	if UiKit.is_mobile():
		var trailing:= display.get_child(display.get_child_count() - 1)
		display.remove_child(trailing)
		trailing.queue_free()
	else:
		host._add_resolution_row(display)
		host._add_separator(display)
		host._add_fullscreen_row(display)

	var chat: VBoxContainer = host._add_card(content, host._t("settings.section_chat", "CONVERSATIONS"))
	host._add_slider_row(chat, host._t("settings.volume", "Effects volume"), host._t("settings.volume_help", "Sound for incoming messages and notifications."),
		0.0, 100.0, float(host._value("volume")) * 100.0,
		func(value: float) -> void: host._stage("volume", value / 100.0), "%d %%")
	host._add_separator(chat)
	host._add_autosend_row(chat)
	host._add_separator(chat)
	host._add_soon_row(chat,
		host._t("settings.influence", "Show the weight of choices"),
		host._t("settings.influence_help", "Flags the replies that shape what comes next."))

	var language: VBoxContainer = host._add_card(content, host._t("settings.section_language", "LANGUAGE"))
	host._add_language_row(language)

	var progression: VBoxContainer = host._add_card(content, host._t("settings.section_progress", "PROGRESS"))
	host._add_saves_row(progression)
	host._add_separator(progression)
	host._add_route_choice_row(progression)
	host._add_money_row(progression)
	host._add_skip_row(progression)
	host._add_reset_row(progression)
	host._add_wipe_row(progression)

	var repair: VBoxContainer = host._add_card(content, host._t("settings.section_repair", "TROUBLESHOOTING"))
	host._add_repair_row(repair)
	host._add_journal_row(repair)

static func appearance_values(host) -> Dictionary:
	var values:= DesktopAppearanceSettings.state()
	for key in values: values[key] = host._value("desktop_" + key)
	return values

static func refresh_appearance_preview(host) -> void:
	if not is_instance_valid(host._appearance_preview): return
	var values: Dictionary = host._appearance_values()
	host._appearance_preview.configure(values)
	for id in host._theme_buttons:
		var button: Button = host._theme_buttons[id]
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

static func add_desktop_appearance(host, parent: VBoxContainer) -> void:
	var choices:= UiKit.column(null, 10)
	choices.custom_minimum_size.x = 278
	host._appearance_preview = DesktopAppearancePreview.new()
	choices.add_child(host._appearance_preview)
	var grid:= GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	grid.set_meta("desktop_keep_palette", true)
	choices.add_child(grid)
	for id in DesktopAppearanceSettings.THEMES:
		var button:= Button.new()
		button.name = "Theme_" + id
		button.text = host._t("settings.theme_%s" % id, id.capitalize())
		button.custom_minimum_size = Vector2(88, 38)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.toggle_mode = true
		button.add_theme_font_size_override("font_size", host._i(13))
		button.pressed.connect( func() -> void: host._stage("desktop_theme", id))
		host._theme_buttons[id] = button
		grid.add_child(button)
	host._add_row(parent, host._t("settings.desktop_theme", "Desktop theme"), host._t("settings.desktop_theme_help", "Personalize windows and bars. Preview your choices before applying them."), choices)
	for spec in [["icons", "Desktop icons", "Icon size and spacing. Your folders stay organized."],
			["dock", "Bottom bar", "Dock size. It adjusts to the available space."],
			["titles", "Window title bars", "Height of window headers and size of their buttons."],
			["top_bar", "Top bar", "Size of the system bar: clock, notifications and controls."]]:
		host._add_separator(parent)
		var key: String = spec[0]
		var limits: Vector2i = DesktopAppearanceSettings.LIMITS[key]
		host._add_slider_row(parent, host._t("settings.desktop_%s" % key, spec[1]), host._t("settings.desktop_%s_help" % key, spec[2]), limits.x, limits.y, float(host._value("desktop_" + key)), func(value: float) -> void: host._stage("desktop_" + key, roundi(value / 5.0) * 5), "%d %%")
		var row:= parent.get_child(parent.get_child_count() - 1)
		for slider in row.find_children("*", "HSlider", true, false):
			slider.step = 5
			slider.name = "DesktopScale_" + key
	var reset:= Button.new()
	reset.text = host._t("settings.desktop_defaults", "Restore default appearance")
	reset.custom_minimum_size.y = 36
	OsTheme.style_ghost_button(reset)
	reset.pressed.connect( func() -> void:
		for key in DesktopAppearanceSettings.DEFAULTS: host._stage("desktop_" + key, DesktopAppearanceSettings.DEFAULTS[key])
		host._rebuild())
	UiKit.pad(parent, 18, 12, 18, 12).add_child(reset)
	host._refresh_appearance_preview()

static func add_mode_row(host, parent: VBoxContainer) -> void:
	var buttons:= HBoxContainer.new()
	buttons.add_theme_constant_override("separation", host._i(8))
	var chips: Dictionary = {}
	for entry in [[UiPreferencesScript.DESKTOP, host._t("settings.desktop", "Desktop")],
		[UiPreferencesScript.PHONE, host._t("settings.phone", "Phone")]]:
		var mode_id:= str(entry[0])
		var chip: Button = host._chip_button(str(entry[1]))
		chip.pressed.connect( func() -> void:
			host._stage("mode", mode_id)
			for key in chips: host._mark_chip(chips[key], str(key) == str(host._value("mode")))
		)
		chips[mode_id] = chip
		buttons.add_child(chip)
	for key in chips: host._mark_chip(chips[key], str(key) == str(host._value("mode")))
	host._add_row(parent, host._t("settings.mode", "Display mode"), host._t("settings.mode_help", "Switch between desktop and phone at any time."), buttons)

static func add_resolution_row(host, parent: VBoxContainer) -> void:
	var picker:= OptionButton.new()
	picker.focus_mode = Control.FOCUS_NONE
	picker.custom_minimum_size.x = host._s(200)
	picker.add_theme_font_size_override("font_size", host._i(15))
	picker.add_theme_color_override("font_color", INK)
	picker.add_theme_stylebox_override("normal", host._panel(CARD_HOVER, host._s(12), LINE))
	picker.add_theme_stylebox_override("hover", host._panel(CARD_HOVER, host._s(12), ACCENT))
	picker.add_theme_stylebox_override("pressed", host._panel(CARD_HOVER, host._s(12), ACCENT))

	var sizes: Array = UiPreferencesScript.RESOLUTIONS
	var current: Vector2i = UiPreferencesScript.closest_resolution(host._value("resolution"))
	var selected:= 0
	for index in range(sizes.size()):
		var value: Vector2i = sizes[index]
		picker.add_item("%d x %d" % [value.x, value.y])
		if value == current: selected = index
	picker.selected = selected
	picker.item_selected.connect( func(index: int) -> void: host._stage("resolution", sizes[index]))
	host._scale_option_popup(picker)

	picker.disabled = bool(host._value("fullscreen"))
	host._add_row(parent,
		host._t("settings.resolution", "Window size"),
		host._t("settings.resolution_help", "Up to 1920 x 1080. No effect in fullscreen."),
		picker)

static func add_autosend_row(host, parent: VBoxContainer) -> void:
	host._autosend_toggle = host._add_switch_row(parent,
		host._t("settings.autosend", "Auto-send"),
		host._t("settings.autosend_help", "Your replies go out on their own, without a click. Your choice stays yours: loading a game or rewinding no longer switches it back on."),
		UiPreferences.get_auto_send(),
		func(enabled: bool) -> void: UiPreferences.set_auto_send(enabled))

static func add_achievement_pop_row(host, parent: VBoxContainer) -> void:
	var toggle: Button = host._add_switch_row(parent,
		host._t("settings.achievement_pop", "Achievement animation"),
		host._t("settings.achievement_pop_help", "The medal that pops up in the middle of the screen, with its little sound. When off, a simple banner at the top announces the achievement."),
		UiPreferences.achievement_pop_enabled(),
		func(enabled: bool) -> void: UiPreferences.set_achievement_pop_enabled(enabled))
	toggle.name = "AchievementPopToggle"

static func add_message_motion_row(host, parent: VBoxContainer) -> void:
	var toggle: Button = host._add_switch_row(parent,
		host._t("settings.message_motion", "Message animations"),
		host._t("settings.message_motion_help", "Bubbles sliding in, photos fading in, the conversation scrolling smoothly. When off, messages simply appear."),
		UiPreferences.message_motion_enabled(),
		func(enabled: bool) -> void: UiPreferences.set_message_motion_enabled(enabled))
	toggle.name = "MessageMotionToggle"

static func add_reduced_effects_row(host, parent: VBoxContainer) -> void:
	var toggle: Button = host._add_switch_row(parent,
		host._t("settings.reduced_effects", "Reduce effects"),
		host._t("settings.reduced_effects_help", "In the NovaShop: no parallax, particles or camera moves, and cards simply flip over. Handy on a phone that heats up."),
		UiPreferences.reduced_effects(),
		func(enabled: bool) -> void: UiPreferences.set_reduced_effects(enabled))
	toggle.name = "ReducedEffectsToggle"

static func add_fullscreen_row(host, parent: VBoxContainer) -> void:
	host._add_switch_row(parent,
		host._t("settings.fullscreen", "Fullscreen"),
		host._t("settings.fullscreen_help", "Fills the whole screen, with no border or title bar."),
		bool(host._value("fullscreen")),
		func(enabled: bool) -> void:
			host._stage("fullscreen", enabled)

			host._rebuild())

static func add_language_row(host, parent: VBoxContainer) -> void:
	var language:= OptionButton.new()
	language.focus_mode = Control.FOCUS_NONE
	language.custom_minimum_size.x = host._s(200)
	language.add_theme_font_size_override("font_size", host._i(15))
	language.add_theme_color_override("font_color", INK)
	language.add_theme_stylebox_override("normal", host._panel(CARD_HOVER, host._s(12), LINE))
	language.add_theme_stylebox_override("hover", host._panel(CARD_HOVER, host._s(12), ACCENT))
	language.add_theme_stylebox_override("pressed", host._panel(CARD_HOVER, host._s(12), ACCENT))

	var language_ids:= TextCatalog.get_language_ids()
	for entry in TextCatalog.available_languages():
		language.add_item(str(entry.label))
	language.selected = maxi(language_ids.find(str(host._value("language"))), 0)
	language.item_selected.connect( func(index: int) -> void: host._stage("language", str(language_ids[index])))
	host._scale_option_popup(language)
	host._add_row(parent, host._t("settings.language", "Interface language"), host._t("settings.language_help", "The game saves, then restarts to translate everything. Your progress stays untouched."), language)

	var disclaimer:= Label.new()
	disclaimer.text = host._t("settings.language_disclaimer", "The interface is translated into French, Spanish, Portuguese and Indonesian with the help of an AI. An odd sentence? Report it.")
	disclaimer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	disclaimer.add_theme_font_size_override("font_size", host._i(13))
	disclaimer.add_theme_color_override("font_color", MUTED)
	parent.add_child(disclaimer)

static func add_wallpaper_row(host, parent: VBoxContainer) -> void:
	var open: Button = host._chip_button(host._t("settings.wallpaper_open", "Open"))
	open.custom_minimum_size = Vector2(host._s(150), host._s(44))
	var help: String = host._t("settings.wallpaper_help", "Pick a wallpaper from the collection or your photos, and let them cross-fade.")
	if host.compact_layout:
		open.disabled = true
		open.tooltip_text = host._t("settings.wallpaper_desktop_only", "Only available on the desktop interface.")
		open.modulate.a = 0.55
		help = host._t("settings.wallpaper_desktop_only", "Only available on the desktop interface.")
	else:
		open.pressed.connect(host.wallpaper_requested.emit)
	host._add_row(parent, host._t("settings.wallpaper_title", "Wallpaper"), help, open)

static func add_saves_row(host, parent: VBoxContainer) -> void:
	var open: Button = host._chip_button(host._t("settings.saves_open", "Open"))
	open.custom_minimum_size = Vector2(host._s(150), host._s(44))
	open.pressed.connect(host.saves_requested.emit)
	host._add_row(parent,
		host._t("settings.saves_title", "Saves"),
		host._t("settings.saves_help", "Slots, quick save (F5) and load (F9). Your game carries over across updates."),
		open)

static func add_reset_row(host, parent: VBoxContainer) -> void:
	var reset:= Button.new()
	reset.text = host._t("settings.reset", "Start over")
	reset.focus_mode = Control.FOCUS_NONE
	reset.custom_minimum_size = Vector2(host._s(150), host._s(44))
	reset.add_theme_font_size_override("font_size", host._i(15))
	reset.add_theme_color_override("font_color", Color.WHITE)
	reset.add_theme_color_override("font_hover_color", Color.WHITE)
	reset.add_theme_color_override("font_pressed_color", Color.WHITE)
	reset.add_theme_stylebox_override("normal", host._panel(DANGER, host._s(12)))
	reset.add_theme_stylebox_override("hover", host._panel(DANGER.lightened(0.12), host._s(12)))
	reset.add_theme_stylebox_override("pressed", host._panel(DANGER.darkened(0.15), host._s(12)))
	reset.pressed.connect(host.reset_requested.emit)
	host._add_row(parent, host._t("settings.reset_title", "Restart the story"), host._t("settings.reset_help", "Starts the story over. Your saves are never deleted: your current game is kept in a free save slot. Your name and settings stay."), reset)

static func add_route_choice_row(host, parent: VBoxContainer) -> void:

	host._route_skip_shown = true
	var button: Button = host._chip_button(host._t("settings.route_skip_button", "Go to choice"))
	button.custom_minimum_size = Vector2(host._s(150), host._s(44))
	button.pressed.connect(host._ask_route_choice_skip)
	host._add_row(parent, host._t("settings.route_skip_title", "Go to the route choice"),
		host._t("settings.route_skip_help", "Available at any time: go back to NieR's choice to pick Catfish, NTR or NTS. Your money and saves are kept."), button)
	host._add_separator(parent)

static func add_money_row(host, parent: VBoxContainer) -> void:
	var button: Button = host._chip_button(host._t("settings.money_button", "+ €1,000"))
	button.custom_minimum_size = Vector2(host._s(150), host._s(44))
	button.pressed.connect( func() -> void:
		var balance:= Salary.grant(1000.0)
		button.text = host._t("settings.money_done", "Balance: €%s") % String.num(balance, 2).replace(".", ","))
	host._add_row(parent, host._t("settings.money_title", "Superpower: money"),
		host._t("settings.money_help", "If you just want the story without the money system, here’s your superpower: each press adds €1,000 to your account. The hero also gets his salary (€1,700) every two weeks."), button)
	host._add_separator(parent)

static func add_skip_row(host, parent: VBoxContainer) -> void:
	if not host._skip_available():

		if not host._skip_note.is_empty():
			var done:= Label.new()
			done.text = host._skip_note
			done.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			done.add_theme_font_size_override("font_size", host._i(13))
			done.add_theme_color_override("font_color", DANGER if host._skip_failed else ACCENT_BRIGHT)
			parent.add_child(done)
			host._add_separator(parent)
		return
	if not host._skip_note.is_empty():
		var note:= Label.new()
		note.text = host._skip_note
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.add_theme_font_size_override("font_size", host._i(13))
		note.add_theme_color_override("font_color", DANGER if host._skip_failed else ACCENT_BRIGHT)
		parent.add_child(note)
	var button: Button = host._chip_button(host._t("settings.skip_button", "Skip"))
	button.custom_minimum_size = Vector2(host._s(150), host._s(44))
	button.pressed.connect(host._ask_skip)
	host._add_row(parent,
		host._t("settings.skip_title", "Skip the prologue"),
		host._t("settings.skip_help", "Already know the first three days? The game plays them for you: replies are picked automatically, DoubleLine installs itself, and you land straight on the Quests."),
		button)
	host._add_separator(parent)

static func add_wipe_row(host, parent: VBoxContainer) -> void:
	var wipe:= Button.new()
	wipe.text = host._t("settings.wipe", "Erase everything")
	wipe.focus_mode = Control.FOCUS_NONE
	wipe.custom_minimum_size = Vector2(host._s(150), host._s(44))
	wipe.add_theme_font_size_override("font_size", host._i(15))

	wipe.add_theme_color_override("font_color", Color.WHITE)
	wipe.add_theme_color_override("font_hover_color", Color.WHITE)
	wipe.add_theme_color_override("font_pressed_color", Color.WHITE)
	wipe.add_theme_stylebox_override("normal", host._panel(DANGER.darkened(0.52), host._s(12), DANGER))
	wipe.add_theme_stylebox_override("hover", host._panel(DANGER.darkened(0.34), host._s(12), DANGER))
	wipe.add_theme_stylebox_override("pressed", host._panel(DANGER.darkened(0.62), host._s(12), DANGER))
	wipe.pressed.connect(host._ask_wipe)
	host._add_row(parent,
		host._t("settings.wipe_title", "Reset everything"),
		host._t("settings.wipe_help", "Erases the game, the saves, the photos, your first name and every setting. The game closes and opens again as on its first launch."),
		wipe)

static func add_repair_row(host, parent: VBoxContainer) -> void:
	if not host._repair_note.is_empty():
		var note:= Label.new()
		note.text = host._repair_note
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.add_theme_font_size_override("font_size", host._i(13))
		note.add_theme_color_override("font_color", DANGER if host._repair_failed else ACCENT_BRIGHT)
		parent.add_child(note)
	var repair: Button = host._chip_button(host._t("settings.repair_button", "Unblock"))
	repair.custom_minimum_size = Vector2(host._s(150), host._s(44))
	repair.pressed.connect(host._ask_repair)
	host._add_row(parent,
		host._t("settings.repair_title", "Unblock the story"),
		host._t("settings.repair_help", "Game stuck with no quest opening? This button plays the prologue up to the quests, opens your second line and turns the Quests app back on. Your photos, saves and settings stay."),
		repair)

static func add_journal_row(host, parent: VBoxContainer) -> void:
	if not host._journal_note.is_empty():
		var note:= Label.new()
		note.text = host._journal_note
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.add_theme_font_size_override("font_size", host._i(13))
		note.add_theme_color_override("font_color", ACCENT_BRIGHT)
		parent.add_child(note)
	var buttons:= BoxContainer.new()
	buttons.vertical = host.compact_layout
	buttons.add_theme_constant_override("separation", host._i(8))
	var generate: Button = host._chip_button(host._t("settings.journal_button", "Generate"))
	generate.custom_minimum_size = Vector2(host._s(150), host._s(44))
	generate.pressed.connect(host._make_journal)
	buttons.add_child(generate)
	var copy: Button = host._chip_button(host._t("settings.journal_copy", "Copy"))
	copy.custom_minimum_size = Vector2(host._s(150), host._s(44))
	copy.pressed.connect(host._copy_journal)
	buttons.add_child(copy)
	host._add_row(parent,
		host._t("settings.journal_title", "Activity log"),
		host._t("settings.journal_help", "The game notes what happens: your choices, your quests, the apps you open. If something gets stuck, generate the file: that's what lets us find the cause."),
		buttons)
