class_name DiscordScreen
extends PanelContainer








const TextCatalogScript = preload("res://src/services/text_catalog.gd")

const INVITE_URL: = "https://discord.gg/endchat"

const BG: = Color("12141c")
const INK: = Color("f4f0f7")
const MUTED: = Color("a9adc4")
const BLURPLE: = Color("5865f2")

var _scale: = 1.0
var _built: = false

func setup(_engine: StoryEngine = null) -> void :
	if not _built:
		_build()

func refresh() -> void :
	if not _built:
		_build()

func set_compact_layout(compact: bool) -> void :
	_scale = 1.5 if compact else 1.0
	if _built:
		_render()

func _ready() -> void :
	if not _built:
		_build()

func _build() -> void :
	_built = true
	add_theme_stylebox_override("panel", UiKit.card_style(BG, 0))
	clip_contents = true
	_render()

func _render() -> void :
	UiKit.clear(self)
	var scroll: = UiKit.scroll(self)
	var margin: = UiKit.pad(scroll, _px(30), _px(40), _px(30), _px(40))
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column: = UiKit.column(margin, _px(18))

	var icon: = TextureRect.new()
	icon.texture = load("res://assets/ui/icons/discord.png")
	icon.custom_minimum_size = Vector2(_px(96), _px(96))
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(icon)

	column.add_child(UiKit.centered_label(_text("discord.title", "Join the community"), _px(24), INK))
	_add_body(column, _text("discord.pitch", "Game news, discussions, and the team answering live: it all happens on the END CHAT Discord server."))
	_add_body(column, _text("discord.report", "It's also where you report a bug or a translation mistake — French, Spanish, Portuguese and Indonesian are translated with the help of an AI."))

	var button: = UiKit.sized_button(_text("discord.join", "Join the Discord"), Vector2(_px(280), _px(48)), _px(16), Control.SIZE_SHRINK_CENTER)
	button.add_theme_stylebox_override("normal", UiKit.card_style(BLURPLE, _px(12)))
	button.pressed.connect( func() -> void : OS.shell_open(INVITE_URL))
	column.add_child(button)

	var address: = UiKit.centered_label(INVITE_URL.trim_prefix("https://"), _px(13), MUTED)
	column.add_child(address)

func _add_body(column: VBoxContainer, text: String) -> void :
	var label: = UiKit.wrapped_label(text, _px(15), MUTED)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(label)

func _text(key: String, fallback: String) -> String:
	return TextCatalogScript.ui_text(key, fallback)

func _px(value: int) -> int:
	return int(round(value * _scale))
