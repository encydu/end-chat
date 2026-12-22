class_name OnboardingFlow
extends Control

signal completed(mode: String, run_nova: bool)

const UiPreferences = preload("res://src/services/ui_preferences.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")




const BG: = Color("0e0a17")
const CARD: = Color("1a1330")
const CARD_HOVER: = Color("241a42")
const LINE: = Color("332552")
const ACCENT: = Color("7c4dff")
const ACCENT_BRIGHT: = Color("a882ff")
const INK: = Color("ede9f7")
const MUTED: = Color("9c93b8")
const DANGER: = Color("e0486a")
const DANGER_SOFT: = Color("ff7d97")



const FADE_TIME: = 0.3
const SPLASH_ZOOM_TIME: = 1.7
const SPLASH_HOLD: = 0.35

var state: OnboardingState
var engine: StoryEngine
var _card: VBoxContainer
var _card_root: Control
var _backdrop: Control
var _backdrop_time: = 0.0
var _glow_accent: = make_glow(Color(0.486, 0.302, 1.0, 0.06))
var _glow_pink: = make_glow(Color(1.0, 0.18, 0.53, 0.035))
var _mode_prompt: UiModePrompt
var _display_prompt: DisplaySetupPrompt
var _fade: ColorRect
var _splash_logo: TextureRect


var preferences: DisplayPreferences
var _desktop_appearance: OsAppAppearance





var _translation_note_seen: = false



func _t(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)

func configure(value: OnboardingState, story_engine: StoryEngine) -> void :
	state = value
	engine = story_engine

func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 4000




	_backdrop = Control.new()
	_backdrop.name = "Backdrop"
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.draw.connect(_draw_backdrop)
	add_child(_backdrop)
	add_child(HalloweenBackdrop.new())
	_mode_prompt = UiModePrompt.new()
	_mode_prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mode_prompt.mode_chosen.connect(_finish)
	add_child(_mode_prompt)

	_display_prompt = DisplaySetupPrompt.new()
	_display_prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_display_prompt.confirmed.connect(_on_display_chosen)
	add_child(_display_prompt)




	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fade)

	if preferences != null and not preferences.is_phone():
		_desktop_appearance = OsAppAppearance.new()
		add_child(_desktop_appearance)
		_desktop_appearance.attach(self)
	_show_splash()

func _process(delta: float) -> void :
	_backdrop_time += delta
	_fit_desktop_card()
	if _backdrop != null and is_instance_valid(_backdrop):
		_backdrop.queue_redraw()

func _fit_desktop_card() -> void :
	if preferences == null or preferences.is_phone() or not is_instance_valid(_card_root): return
	if not _card_root is CenterContainer: return


	var viewport_size: = get_viewport_rect().size
	var minimum: = _card_root.get_combined_minimum_size().max(Vector2.ONE)
	var factor: = minf(1.0, minf((viewport_size.x - 48) / minimum.x, (viewport_size.y - 48) / minimum.y))
	factor = maxf(factor, 0.2)
	if _card_root.scale.is_equal_approx(Vector2.ONE * factor) and _card_root.size.is_equal_approx(viewport_size / factor): return
	_card_root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_card_root.position = Vector2.ZERO
	_card_root.size = viewport_size / factor
	_card_root.scale = Vector2.ONE * factor



func _draw_backdrop() -> void :
	var area: = _backdrop.size
	var top: = Color(0.125, 0.075, 0.245)
	var mid: = Color(0.063, 0.038, 0.135)
	var bottom: = Color(0.012, 0.008, 0.035)
	_backdrop.draw_polygon(
		[Vector2.ZERO, Vector2(area.x, 0.0), Vector2(area.x, area.y * 0.52), Vector2(0.0, area.y * 0.52)], 
		[top, top, mid, mid])
	_backdrop.draw_polygon(
		[Vector2(0.0, area.y * 0.52), Vector2(area.x, area.y * 0.52), area, Vector2(0.0, area.y)], 
		[mid, mid, bottom, bottom])
	var reach: = maxf(area.x, area.y)
	_draw_glow(_glow_accent, Vector2(area.x * (0.24 + 0.05 * sin(_backdrop_time * 0.17)), 
		area.y * (0.2 + 0.04 * sin(_backdrop_time * 0.13))), reach * 0.42)
	_draw_glow(_glow_pink, Vector2(area.x * (0.78 + 0.04 * sin(_backdrop_time * 0.15 + 2.0)), 
		area.y * (0.78 + 0.03 * cos(_backdrop_time * 0.11))), reach * 0.36)



func _draw_glow(glow: Texture2D, center: Vector2, radius: float) -> void :
	_backdrop.draw_texture_rect(glow, 
		Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false)

static func make_glow(tint: Color) -> Texture2D:
	var gradient: = Gradient.new()
	gradient.set_color(0, tint)
	gradient.set_color(1, Color(tint, 0.0))
	var texture: = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = 512
	texture.height = 512
	return texture



func _show_splash() -> void :
	_clear_card()
	var root_control: = Control.new()
	root_control.name = "StartupCard"
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card_root = root_control
	add_child(root_control)

	var black: = ColorRect.new()
	black.color = Color.BLACK
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.add_child(black)
	root_control.add_child(HalloweenBackdrop.new())

	var center: = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.add_child(center)

	var logo: = TextureRect.new()
	logo.texture = load("res://assets/ui/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.scale = Vector2(0.84, 0.84)
	logo.modulate.a = 0.0
	center.add_child(logo)
	_splash_logo = logo
	_resize_splash_logo()




	if not get_viewport().size_changed.is_connected(_resize_splash_logo):
		get_viewport().size_changed.connect(_resize_splash_logo)

	var tween: = create_tween()
	tween.set_parallel(true)
	tween.tween_property(logo, "scale", Vector2.ONE, SPLASH_ZOOM_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(logo, "modulate:a", 1.0, FADE_TIME * 2.0)

	await get_tree().create_timer(SPLASH_ZOOM_TIME + SPLASH_HOLD).timeout
	_next_gate()







func _resize_splash_logo() -> void :
	if _splash_logo == null or not is_instance_valid(_splash_logo): return
	var texture: = _splash_logo.texture
	var ratio: = 1.5 if texture == null else texture.get_size().x / maxf(texture.get_size().y, 1.0)
	var width: = clampf(get_viewport_rect().size.x * 0.55, 560.0, 1600.0)
	_splash_logo.custom_minimum_size = Vector2(width, width / maxf(ratio, 0.1))


	_splash_logo.pivot_offset = _splash_logo.custom_minimum_size * 0.5



func _next_gate() -> void :
	await _fade_to_black()
	_advance_gate()
	await _fade_from_black()

func _advance_gate() -> void :






	if not state.language_selected: _show_language();return





	if state.language != UiPreferences.get_language_id():
		state.language = UiPreferences.get_language_id()
		state.save_state()


	if _display_setup_pending():
		_clear_card()
		_display_prompt.prompt(preferences.resolution, preferences.fullscreen)
		return
	if not (state.age_confirmed and state.disclaimer_confirmed): _show_age();return
	if not state.has_identity(): _show_identity();return



	if not _translation_note_seen: _show_translation_note();return
	engine.player_first_name = state.first_name
	engine.player_last_name = state.last_name
	_clear_card()
	_mode_prompt.prompt()

func _display_setup_pending() -> bool:
	return preferences != null and not preferences.display_setup_done and not UiMode.is_handheld()



func _on_display_chosen(resolution: Vector2i, fullscreen: bool) -> void :
	if preferences != null:
		preferences.set_display(resolution, fullscreen)
	UiMode.apply_display()
	_next_gate()

func _fade_to_black() -> void :
	move_child(_fade, get_child_count() - 1)


	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween: = create_tween()
	tween.tween_property(_fade, "color:a", 1.0, FADE_TIME)
	await tween.finished

func _fade_from_black() -> void :
	var tween: = create_tween()
	tween.tween_property(_fade, "color:a", 0.0, FADE_TIME)
	await tween.finished
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE




func _base_card(title: String, body: String, accent: Color = ACCENT, body_alignment: = HORIZONTAL_ALIGNMENT_CENTER, width: float = 760.0) -> VBoxContainer:
	_clear_card()
	var center: = CenterContainer.new()
	center.name = "StartupCard"
	_card_root = center
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel: = PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 0)
	panel.add_theme_stylebox_override("panel", _card_style(accent))
	center.add_child(panel)
	var margin: = MarginContainer.new()
	for side in ["left", "right"]: margin.add_theme_constant_override("margin_" + side, 44)
	for side in ["top", "bottom"]: margin.add_theme_constant_override("margin_" + side, 40)
	panel.add_child(margin)
	_card = VBoxContainer.new()
	_card.add_theme_constant_override("separation", 20)
	margin.add_child(_card)
	var heading: = PhoneTheme.label(title, 38, INK, HORIZONTAL_ALIGNMENT_CENTER)
	_card.add_child(heading)


	var rule_row: = CenterContainer.new()
	var rule: = ColorRect.new();rule.color = accent;rule.custom_minimum_size = Vector2(96, 3)
	rule_row.add_child(rule);_card.add_child(rule_row)
	var copy: = PhoneTheme.label(body, 20, MUTED, body_alignment)
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;_card.add_child(copy)
	return _card

func _card_style(accent: Color) -> StyleBoxFlat:
	var style: = PhoneTheme.flat(CARD, 28, 1, Color(accent, 0.55))
	style.shadow_color = Color(0, 0, 0, 0.55)
	style.shadow_size = 34
	return style

func _button(text: String, action: Callable, accent: = ACCENT) -> Button:
	var button: = Button.new();button.text = text;button.custom_minimum_size = Vector2(0, 58)
	PhoneTheme.style_touch_button(button, 18, Color.WHITE, accent)
	button.pressed.connect(action);return button



func _show_language() -> void :
	var card: = _base_card(_t("onboarding.language_title", "Choose your language"), _t("onboarding.language_body", "You can change it at any time in the settings."))
	var grid: = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	card.add_child(grid)
	for language in TextCatalog.available_languages():
		grid.add_child(_language_tile(str(language.label), str(language.id)))



	var disclaimer: = PhoneTheme.label(_t("onboarding.language_disclaimer", "The French, Spanish, Portuguese and Indonesian versions were translated with the help of an AI. If you spot a mistake, report it."), 
		15, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	disclaimer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	disclaimer.custom_minimum_size.x = 620
	card.add_child(disclaimer)

func _language_tile(label: String, language_id: String) -> Button:
	var button: = Button.new()
	button.text = label
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(300, 72)
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_stylebox_override("normal", PhoneTheme.flat(CARD_HOVER, 18, 1, LINE))
	button.add_theme_stylebox_override("hover", PhoneTheme.flat(ACCENT, 18, 1, ACCENT_BRIGHT))
	button.add_theme_stylebox_override("pressed", PhoneTheme.flat(ACCENT, 18, 1, ACCENT_BRIGHT))
	button.pressed.connect(_choose_language.bind(language_id))
	return button

func _choose_language(language: String) -> void :
	state.language = language;state.language_selected = true;state.save_state();UiPreferences.set_language_id(language);_next_gate()





func _show_translation_note() -> void :
	var card: = _base_card(
		_t("onboarding.ai_note_title", "A note on language"), 
		_t("onboarding.ai_note_body", "END CHAT is written in English. The French, Spanish, Portuguese and Indonesian versions were translated with the help of an AI.\n\nIf a line reads oddly, tell us."))
	var actions: = CenterContainer.new()
	card.add_child(actions)
	var go: = _button(_t("onboarding.ai_note_continue", "Continue"), func() -> void :
		_translation_note_seen = true
		_next_gate())
	go.custom_minimum_size = Vector2(260, 58)
	actions.add_child(go)




func _show_age() -> void :
	_clear_card()
	var center: = CenterContainer.new()
	center.name = "StartupCard"
	_card_root = center
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: = PanelContainer.new()
	panel.custom_minimum_size = Vector2(800, 0)


	var style: = _card_style(DANGER)
	style.shadow_color = Color(0.35, 0.03, 0.12, 0.5)
	style.shadow_size = 42
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var margin: = MarginContainer.new()
	for side in ["left", "right"]: margin.add_theme_constant_override("margin_" + side, 44)
	for side in ["top", "bottom"]: margin.add_theme_constant_override("margin_" + side, 38)
	panel.add_child(margin)
	_card = VBoxContainer.new()
	_card.add_theme_constant_override("separation", 18)
	margin.add_child(_card)

	var badge_row: = CenterContainer.new()
	_card.add_child(badge_row)
	var badge: = PanelContainer.new()
	badge.add_theme_stylebox_override("panel", PhoneTheme.flat(DANGER, 20, 0, DANGER))
	var badge_margin: = MarginContainer.new()
	for side in ["left", "right"]: badge_margin.add_theme_constant_override("margin_" + side, 22)
	for side in ["top", "bottom"]: badge_margin.add_theme_constant_override("margin_" + side, 4)
	badge.add_child(badge_margin)
	badge_margin.add_child(PhoneTheme.label("18+", 40, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	badge_row.add_child(badge)

	_card.add_child(PhoneTheme.label(_t("onboarding.age_title", "ADULTS ONLY"), 34, INK, HORIZONTAL_ALIGNMENT_CENTER))
	var rule_row: = CenterContainer.new()
	var rule: = ColorRect.new();rule.color = DANGER;rule.custom_minimum_size = Vector2(96, 3)
	rule_row.add_child(rule);_card.add_child(rule_row)

	var intro: = PhoneTheme.label(_t("onboarding.age_intro", "END CHAT is a work of fiction intended for an adult audience."), 20, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card.add_child(intro)

	var points: = VBoxContainer.new()
	points.add_theme_constant_override("separation", 14)
	_card.add_child(points)
	points.add_child(_disclaimer_point(DANGER_SOFT, _t("onboarding.point_explicit_title", "Explicit content"), _t("onboarding.point_explicit_body", "Romantic and sexual themes, for adults only.")))
	points.add_child(_disclaimer_point(ACCENT_BRIGHT, _t("onboarding.point_fiction_title", "Pure fiction"), _t("onboarding.point_fiction_body", "Characters, events and conversations are imaginary. Any resemblance to real people is coincidental.")))
	points.add_child(_disclaimer_point(Color("5fd6b0"), _t("onboarding.point_adults_title", "All adults, 21 and over"), _t("onboarding.point_adults_body", "Every character depicted is a fictional adult aged 21 or over, including in sexual scenes.")))

	var pledge: = PanelContainer.new()
	pledge.add_theme_stylebox_override("panel", PhoneTheme.flat(CARD_HOVER, 16, 1, LINE))
	var pledge_margin: = MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]: pledge_margin.add_theme_constant_override("margin_" + side, 16)
	pledge.add_child(pledge_margin)
	var pledge_label: = PhoneTheme.label(_t("onboarding.age_pledge", "By continuing, you confirm that you are at least 18 — or the legal age of majority in your country if it is higher."), 18, INK, HORIZONTAL_ALIGNMENT_CENTER)
	pledge_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pledge_margin.add_child(pledge_label)
	_card.add_child(pledge)

	_card.add_child(_button(_t("onboarding.age_accept", "I am 18 or older, I have read and I accept"), _accept_disclaimer, DANGER))
	_card.add_child(_button(_t("onboarding.age_decline", "I am under 18 — quit"), func(): get_tree().quit(), CARD_HOVER))

func _disclaimer_point(tint: Color, title: String, body: String) -> Control:
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)

	var dot_slot: = VBoxContainer.new()
	dot_slot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	dot_slot.add_theme_constant_override("separation", 0)
	var spacer: = Control.new();spacer.custom_minimum_size = Vector2(0, 9);dot_slot.add_child(spacer)
	var dot: = PanelContainer.new()
	dot.custom_minimum_size = Vector2(12, 12)
	dot.add_theme_stylebox_override("panel", PhoneTheme.flat(tint, 6, 0, tint))
	dot_slot.add_child(dot)
	row.add_child(dot_slot)
	var column: = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 3)
	column.add_child(PhoneTheme.label(title, 20, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT))
	var body_label: = PhoneTheme.label(body, 17, Color("aeb0c2"), HORIZONTAL_ALIGNMENT_LEFT)
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(body_label)
	row.add_child(column)
	return row

func _accept_disclaimer() -> void :
	state.age_confirmed = true
	state.disclaimer_confirmed = true
	engine.age_confirmed = true
	state.save_state()
	_next_gate()





const DEFAULT_FIRST_NAME: = "Jhon"
const DEFAULT_LAST_NAME: = "Karson"

func _show_identity() -> void :
	var card: = _base_card(_t("onboarding.identity_title", "Who are you?"), _t("onboarding.identity_body", "Your first name is used in the conversations, and your surname shows up in your personal apps."))
	var first: = _identity_field(_t("onboarding.first_name", "First name"));card.add_child(first)
	var last: = _identity_field(_t("onboarding.last_name", "Surname"));card.add_child(last)
	first.text = DEFAULT_FIRST_NAME
	last.text = DEFAULT_LAST_NAME
	var hint: = PhoneTheme.label(_t("onboarding.identity_hint", "Leave it as is if nothing comes to mind — you'll be Jhon Karson."), 15, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(hint)
	card.add_child(_button(_t("onboarding.continue", "Continue"), func():
		var chosen_first: = first.text.strip_edges()
		var chosen_last: = last.text.strip_edges()
		state.first_name = chosen_first if not chosen_first.is_empty() else DEFAULT_FIRST_NAME
		state.last_name = chosen_last if not chosen_last.is_empty() else DEFAULT_LAST_NAME
		state.save_state();_next_gate()
	))

func _identity_field(placeholder: String) -> LineEdit:
	var field: = LineEdit.new()
	field.placeholder_text = placeholder
	field.custom_minimum_size.y = 58
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.add_theme_font_size_override("font_size", 20)
	field.add_theme_color_override("font_color", INK)
	field.add_theme_color_override("font_placeholder_color", MUTED)
	field.add_theme_color_override("caret_color", ACCENT_BRIGHT)
	field.add_theme_stylebox_override("normal", PhoneTheme.flat(CARD_HOVER, 16, 1, LINE))
	field.add_theme_stylebox_override("focus", PhoneTheme.flat(CARD_HOVER, 16, 1, ACCENT))
	return field

func _finish(mode: String) -> void :
	if mode == "phone" and _desktop_appearance != null: _desktop_appearance.detach()
	UiMode.set_mode(mode)
	engine.player_first_name = state.first_name;engine.player_last_name = state.last_name
	completed.emit(mode, not state.nova_seen)
	queue_free()

func _clear_card() -> void :
	if _card_root != null and is_instance_valid(_card_root): _card_root.queue_free()
	_card_root = null
	_card = null
