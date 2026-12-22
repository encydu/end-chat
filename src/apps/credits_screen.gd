class_name CreditsScreen
extends PanelContainer

const CreditsNameScript = preload("res://src/ui/credits_name.gd")

const BG: = Color("0b0810")
const INK: = Color("f4f0f7")
const MUTED: = Color("a49bb0")
const FAINT: = Color("6b637a")
const RULE: = Color(1, 1, 1, 0.07)

const TEAM: = Color("ff3b30")
const TESTERS: = Color("5cc8ff")
const PATRONS: = Color("ffbf3f")
const HEART: = Color("ff5c8a")

const DEVELOPERS: = ["encydu"]
const MUSIC_AUTHOR: = "LAKEY INSPIRED"

var _scale: = 1.0
var _built: = false

func setup(_engine: StoryEngine = null) -> void :
	if not _built: _build()

func refresh() -> void :
	if not _built: _build()

func set_compact_layout(compact: bool) -> void :
	_scale = 1.5 if compact else 1.0
	if _built: _rebuild()

func _ready() -> void :
	if not _built: _build()

func _rebuild() -> void :
	for child in get_children(): child.queue_free()
	_built = false
	_build()

func _build() -> void :
	_built = true
	add_theme_stylebox_override("panel", _flat(BG))
	clip_contents = true

	var scroll: = ScrollContainer.new()
	DragScroll.attach(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	OsTheme.style_scroll(scroll)
	add_child(scroll)

	var margin: = UiKit.pad(scroll, int(round(28 * _scale)), int(round(34 * _scale)), int(round(28 * _scale)), int(round(40 * _scale)))
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column: = UiKit.column(margin, int(round(26 * _scale)))

	_add_header(column)
	_add_section(column, "Development", DEVELOPERS, TEAM, true)
	_add_music(column)
	_add_footer(column)

func _add_header(column: VBoxContainer) -> void :
	var title: = UiKit.centered_label("END CHAT", int(round(30 * _scale)), INK)
	column.add_child(title)

	var subtitle: = UiKit.centered_label("The people who made this game", int(round(13 * _scale)), MUTED)
	column.add_child(subtitle)

func _add_section(column: VBoxContainer, label: String, names: Array, tint: Color, with_sparks: bool = false, note: String = "") -> void :
	column.add_child(_rule())
	column.add_child(UiKit.centered_label(label.to_upper(), int(round(11 * _scale)), FAINT))

	for entry in names:
		var name_text: = str(entry)
		if tint.a <= 0.0:
			column.add_child(UiKit.centered_label(name_text, int(round(21 * _scale)), INK))
			continue
		var glowing: CreditsName = CreditsNameScript.create(name_text, tint, int(round(23 * _scale)), with_sparks)
		column.add_child(glowing)

	if not note.is_empty():
		var caption: = UiKit.wrapped_label(note, int(round(13 * _scale)), MUTED)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(caption)

func _add_music(column: VBoxContainer) -> void :
	column.add_child(_rule())
	column.add_child(UiKit.centered_label("MUSIC", int(round(11 * _scale)), FAINT))
	column.add_child(UiKit.centered_label(MUSIC_AUTHOR, int(round(21 * _scale)), INK))

	column.add_child(UiKit.centered_label("Music by LAKEY INSPIRED", int(round(13 * _scale)), MUTED))
	column.add_child(UiKit.centered_label("Licensed under CC BY-SA 3.0", int(round(13 * _scale)), MUTED))

func _add_footer(column: VBoxContainer) -> void :
	column.add_child(_rule())
	column.add_child(UiKit.centered_label("Made with Godot Engine", int(round(12 * _scale)), FAINT))
	column.add_child(UiKit.centered_label("Noto Color Emoji — SIL Open Font License 1.1", int(round(12 * _scale)), FAINT))
	column.add_child(UiKit.centered_label("END CHAT", int(round(12 * _scale)), FAINT))

	var version: = str(ProjectSettings.get_setting("application/config/version", ""))
	if not version.is_empty():
		column.add_child(UiKit.centered_label("Version " + version, int(round(12 * _scale)), FAINT))

func _rule() -> Control:
	var holder: = MarginContainer.new()
	holder.add_theme_constant_override("margin_top", int(round(8 * _scale)))
	holder.add_theme_constant_override("margin_bottom", int(round(2 * _scale)))
	var line: = ColorRect.new()
	line.color = RULE
	line.custom_minimum_size = Vector2(0.0, 1.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(line)
	return holder

func _flat(fill: Color) -> StyleBoxFlat:
	var style: = StyleBoxFlat.new()
	style.bg_color = fill
	return style
