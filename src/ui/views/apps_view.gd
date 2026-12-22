class_name AppsView
extends VBoxContainer

const Design = preload("res://src/presentation/design_system.gd")
signal page_requested(page_id: String)

var compact_layout: = false

const APPS: = [
	["wallet", "Portefeuille", "Solde, carte et budgets", "€", "6657d9"], 
	["crypto", "Crypto", "Markets and wallet", "⌁", "3b9f7d"], 
	["browser", "Navigateur", "Recherche et services", "◎", "4b78d1"], 
	["mail", "Mail", "Courriers et missions", "✉", "d95d82"], 
	["wixel", "Wixel", "Web creation studio", "W", "8856c5"], 
	["story_tree", "Story tree", "In a future update", "⌘", "268e91"], 
	["settings", "Settings", "Display and accessibility", "⚙", "746f7d"], 
]

func set_compact_layout(value: bool) -> void : compact_layout = value
func setup(_engine: StoryEngine) -> void : _build()

func _build() -> void :
	add_theme_constant_override("separation", 16)
	var title: = Label.new();title.text = "Applications";title.add_theme_font_size_override("font_size", 32);title.add_theme_color_override("font_color", Design.INK);add_child(title)
	var hint: = Label.new();hint.text = "Your tools, wired to the new engine.";hint.add_theme_color_override("font_color", Design.MUTED);add_child(hint)
	var scroll: = ScrollContainer.new();scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL;add_child(scroll)

	DragScroll.attach(scroll)
	var grid: = GridContainer.new();grid.columns = 2 if compact_layout else 4;grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL;grid.add_theme_constant_override("h_separation", 12);grid.add_theme_constant_override("v_separation", 12);scroll.add_child(grid)
	for entry in APPS:
		var button: = Button.new()
		button.text = "%s\n%s\n%s" % [entry[3], entry[1], entry[2]]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(174 if compact_layout else 190, 126)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 16)
		button.add_theme_color_override("font_color", Design.INK)
		var accent: = Color(str(entry[4]))
		button.add_theme_stylebox_override("normal", Design.panel(Design.SURFACE, 20.0, Design.LINE))
		button.add_theme_stylebox_override("hover", Design.panel(accent.lightened(0.78), 20.0, accent))
		button.pressed.connect(page_requested.emit.bind(str(entry[0])))
		grid.add_child(button)
