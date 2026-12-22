class_name HomeView
extends VBoxContainer

const Design = preload("res://src/presentation/design_system.gd")

signal page_requested(page_id: String)

var engine: StoryEngine
var compact_layout: = false

func set_compact_layout(enabled: bool) -> void :
	compact_layout = enabled

func setup(value: StoryEngine) -> void :
	engine = value
	_build()

func _build() -> void :
	add_theme_constant_override("separation", 12 if compact_layout else 22)
	var eyebrow: = Label.new()
	eyebrow.text = "HISTOIRE INTERACTIVE"
	eyebrow.add_theme_color_override("font_color", Design.VIOLET)
	eyebrow.add_theme_font_size_override("font_size", 13)
	add_child(eyebrow)
	var title: = Label.new()
	title.text = "Encore un message,\net tout peut changer."
	title.add_theme_font_size_override("font_size", 30 if compact_layout else 42)
	title.add_theme_color_override("font_color", Design.INK)
	add_child(title)
	var subtitle: = Label.new()
	subtitle.text = "A fresh interface, an independent narrative engine, and your story at the centre."
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_size_override("font_size", 17)
	subtitle.add_theme_color_override("font_color", Design.MUTED)
	add_child(subtitle)

	var cards: BoxContainer = VBoxContainer.new() if compact_layout else HBoxContainer.new()
	cards.add_theme_constant_override("separation", 16)
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(cards)
	_add_card(cards, "✦", "Continuer", "%d conversations ouvertes" % engine.unlocked_threads.size(), "messages", Design.VIOLET)
	_add_card(cards, "▧", "Media", "%d memories unlocked" % engine.unlocked_media.size(), "gallery", Design.CORAL)
	_add_card(cards, "↗", "Relationships", "In a future update", "stats", Design.MINT.darkened(0.2))
	_add_card(cards, "⌘", "Applications", "Tes outils et services", "apps", Design.VIOLET.lightened(0.1))

func _add_card(parent: BoxContainer, glyph: String, title: String, subtitle: String, page: String, accent: Color) -> void :
	var button: = Button.new()
	button.text = "%s\n\n%s\n%s" % [glyph, title, subtitle]
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(220, 104 if compact_layout else 250)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", Design.INK)
	button.add_theme_stylebox_override("normal", Design.panel(Design.SURFACE, 22.0, Design.LINE))
	button.add_theme_stylebox_override("hover", Design.panel(accent.lightened(0.78), 22.0, accent))
	button.add_theme_stylebox_override("pressed", Design.panel(accent.lightened(0.68), 22.0, accent))
	button.pressed.connect(page_requested.emit.bind(page))
	parent.add_child(button)
