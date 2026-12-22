class_name UiModePrompt
extends Control












signal mode_chosen(mode: String)

const DESIGN_LANDSCAPE: = Vector2(1500.0, 940.0)
const DESIGN_PORTRAIT: = Vector2(940.0, 1500.0)
const CARD_LANDSCAPE: = Vector2(620.0, 620.0)
const CARD_PORTRAIT: = Vector2(760.0, 470.0)
const GLYPH_LANDSCAPE: = 250.0
const GLYPH_PORTRAIT: = 200.0
const FIT_MARGIN: = 0.9

const TITLE_FONT: = 62
const SUBTITLE_FONT: = 30
const CARD_TITLE_FONT: = 46
const CARD_BODY_FONT: = 26
const BADGE_FONT: = 24

var _backdrop: ColorRect
var _glow: Panel
var _canvas: Control
var _column: VBoxContainer
var _title: Label
var _subtitle: Label
var _cards_box: BoxContainer
var _cards: Dictionary = {}
var _badge_label: Label
var _answered: = false

func _ready() -> void :
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 4005
	_build()
	_relayout()
	get_viewport().size_changed.connect(_relayout)


func _build() -> void :
	_backdrop = ColorRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.color = PhoneTheme.BACKDROP_BOTTOM
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_fill(_backdrop)
	add_child(_backdrop)
	add_child(HalloweenBackdrop.new())



	_glow = Panel.new()
	_glow.name = "Glow"
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE


	var glow_style: = PhoneTheme.flat(Color(PhoneTheme.ACCENT, 0.0), 400.0)
	glow_style.shadow_color = Color(PhoneTheme.ACCENT, 0.15)
	glow_style.shadow_size = 220
	_glow.add_theme_stylebox_override("panel", glow_style)
	add_child(_glow)

	_canvas = Control.new()
	_canvas.name = "Canvas"
	_canvas.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_canvas)

	_column = VBoxContainer.new()
	_column.name = "Column"
	_column.alignment = BoxContainer.ALIGNMENT_CENTER
	_column.mouse_filter = Control.MOUSE_FILTER_PASS
	_column.add_theme_constant_override("separation", 22)
	_fill(_column)
	_canvas.add_child(_column)

	_title = PhoneTheme.label("", TITLE_FONT, PhoneTheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_column.add_child(_title)

	_subtitle = PhoneTheme.label("", SUBTITLE_FONT, PhoneTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_subtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_column.add_child(_subtitle)

	var gap: = Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.custom_minimum_size = Vector2(0.0, 46.0)
	_column.add_child(gap)

	_cards_box = BoxContainer.new()
	_cards_box.name = "Cards"
	_cards_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards_box.mouse_filter = Control.MOUSE_FILTER_PASS
	_cards_box.add_theme_constant_override("separation", 48)
	_column.add_child(_cards_box)


	_cards[UiMode.PHONE] = _make_card(UiMode.PHONE, "phone_device", false)
	_cards[UiMode.DESKTOP] = _make_card(UiMode.DESKTOP, "laptop_device", true)
	_cards_box.add_child(_cards[UiMode.PHONE])
	_cards_box.add_child(_cards[UiMode.DESKTOP])

func _make_card(mode: String, glyph_kind: String, recommended: bool) -> Control:
	var card: = Button.new()
	card.name = "Card_%s" % mode
	card.focus_mode = Control.FOCUS_NONE
	card.custom_minimum_size = CARD_LANDSCAPE
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.add_theme_stylebox_override("normal", _card_style(false, recommended))
	card.add_theme_stylebox_override("hover", _card_style(true, recommended))
	card.add_theme_stylebox_override("pressed", _card_style(true, recommended))
	card.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	card.pressed.connect( func() -> void : _choose(mode))
	card.mouse_entered.connect( func() -> void : _hover(card, true))
	card.mouse_exited.connect( func() -> void : _hover(card, false))

	var column: = VBoxContainer.new()
	column.name = "Content"
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 18)
	_fill(column)
	column.offset_left = 40.0
	column.offset_top = 34.0
	column.offset_right = -40.0
	column.offset_bottom = 40.0
	card.add_child(column)



	var badge_row: = HBoxContainer.new()
	badge_row.name = "BadgeRow"
	badge_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_row.alignment = BoxContainer.ALIGNMENT_CENTER
	badge_row.custom_minimum_size = Vector2(0.0, 46.0)
	column.add_child(badge_row)

	if recommended:
		badge_row.add_child(_make_badge())

	var glyph: = PhoneGlyph.new()
	glyph.name = "Glyph"
	glyph.kind = glyph_kind
	glyph.color = PhoneTheme.TEXT
	glyph.thickness = 0.045
	glyph.custom_minimum_size = Vector2(GLYPH_LANDSCAPE, GLYPH_LANDSCAPE)
	glyph.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(glyph)

	var title: = PhoneTheme.label("", CARD_TITLE_FONT, PhoneTheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	title.name = "Title"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(title)

	var body: = PhoneTheme.label("", CARD_BODY_FONT, PhoneTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	body.name = "Body"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	column.add_child(body)

	return card

func _make_badge() -> Control:
	var badge: = PanelContainer.new()
	badge.name = "Badge"
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel", PhoneTheme.flat(PhoneTheme.ACCENT, 23.0))

	var margin: = MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	badge.add_child(margin)

	_badge_label = PhoneTheme.label("", BADGE_FONT, Color(1.0, 1.0, 1.0, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	_badge_label.name = "Label"
	margin.add_child(_badge_label)

	return badge

func _card_style(highlighted: bool, recommended: bool) -> StyleBoxFlat:
	var background: = Color(1.0, 1.0, 1.0, 0.1 if highlighted else 0.055)
	var border: = PhoneTheme.ACCENT if highlighted else (Color(PhoneTheme.ACCENT, 0.55) if recommended else PhoneTheme.STROKE_STRONG)
	var style: = PhoneTheme.flat(background, 40.0, 3.0 if (highlighted or recommended) else 2.0, border)
	style.shadow_color = Color(PhoneTheme.ACCENT, 0.3) if highlighted else PhoneTheme.SHADOW
	style.shadow_size = 26 if highlighted else 14
	style.shadow_offset = Vector2(0.0, 8.0)
	return style

func _fill(control: Control) -> void :
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	control.offset_left = 0.0
	control.offset_top = 0.0
	control.offset_right = 0.0
	control.offset_bottom = 0.0


func refresh_text() -> void :
	_title.text = PhoneTheme.tr_phone("mode.title", "How do you want to play?")
	_subtitle.text = PhoneTheme.tr_phone(
		"mode.subtitle", 
		"Pick the layout that fits your screen. You can change it any time in Settings."
	)

	_set_card_text(
		UiMode.PHONE, 
		PhoneTheme.tr_phone("mode.phone_title", "Phone"), 
		PhoneTheme.tr_phone(
			"mode.phone_body", 
			"One app at a time, filling the screen, with large touch controls. Best on a small screen."
		)
	)
	_set_card_text(
		UiMode.DESKTOP, 
		PhoneTheme.tr_phone("mode.desktop_title", "Desktop"), 
		PhoneTheme.tr_phone(
			"mode.desktop_body", 
			"Movable windows, a dock and a taskbar. The layout the game was built around."
		)
	)

	if _badge_label != null:
		_badge_label.text = PhoneTheme.tr_phone("mode.recommended", "RECOMMENDED")

func _set_card_text(mode: String, title: String, body: String) -> void :
	var card: Control = _cards.get(mode, null)
	if card == null:
		return

	var title_label: Label = card.get_node_or_null("Content/Title")
	if title_label != null:
		title_label.text = title

	var body_label: Label = card.get_node_or_null("Content/Body")
	if body_label != null:
		body_label.text = body


func _relayout() -> void :
	if _canvas == null:
		return

	var viewport: = get_viewport_rect().size
	var portrait: = viewport.y > viewport.x
	var design: = DESIGN_PORTRAIT if portrait else DESIGN_LANDSCAPE

	_cards_box.vertical = portrait
	_cards_box.add_theme_constant_override("separation", 34 if portrait else 48)
	for mode in _cards:
		var card: Control = _cards[mode]
		card.custom_minimum_size = CARD_PORTRAIT if portrait else CARD_LANDSCAPE
		var glyph: Control = card.get_node_or_null("Content/Glyph")
		if glyph != null:
			var glyph_size: = GLYPH_PORTRAIT if portrait else GLYPH_LANDSCAPE
			glyph.custom_minimum_size = Vector2(glyph_size, glyph_size)

	var scale: = minf(
		viewport.x * FIT_MARGIN / design.x, 
		viewport.y * FIT_MARGIN / design.y
	)
	scale = maxf(scale, 0.1)

	_canvas.size = design
	_canvas.scale = Vector2(scale, scale)
	_canvas.position = ((viewport - design * scale) * 0.5).floor()

	var glow_size: = design * scale * 0.72
	_glow.size = glow_size
	_glow.position = ((viewport - glow_size) * 0.5).floor()


func _hover(card: Control, hovered: bool) -> void :
	card.pivot_offset = card.size * 0.5
	var tween: = PhoneTheme.tween(card)
	tween.tween_property(card, "scale", Vector2.ONE * (1.03 if hovered else 1.0), 0.14)

func prompt() -> void :
	_answered = false
	refresh_text()
	_relayout()
	visible = true
	move_to_front()




	_column.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var tween: = PhoneTheme.tween(self)
	tween.tween_property(_column, "modulate:a", 1.0, 0.28)
	for index in range(_cards_box.get_child_count()):
		var card: Control = _cards_box.get_child(index)
		card.pivot_offset = card.size * 0.5
		card.modulate = Color(1.0, 1.0, 1.0, 0.0)
		card.scale = Vector2(0.94, 0.94)
		var card_tween: = PhoneTheme.tween(card)
		card_tween.tween_property(card, "modulate:a", 1.0, 0.3).set_delay(0.12 + index * 0.09)
		card_tween.tween_property(card, "scale", Vector2.ONE, 0.34).set_delay(0.12 + index * 0.09)

func _choose(mode: String) -> void :
	if _answered:
		return

	_answered = true
	var tween: = PhoneTheme.tween(self)
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	await tween.finished
	visible = false
	modulate = Color(1.0, 1.0, 1.0, 1.0)
	mode_chosen.emit(mode)
