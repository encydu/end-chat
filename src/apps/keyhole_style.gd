class_name KeyholeStyle
extends RefCounted

const UI_FONT = preload("res://assets/ui/keyhole/fonts/Inter.ttf")
const MONO_REGULAR = preload("res://assets/ui/keyhole/fonts/JetBrainsMono-Regular.ttf")
const MONO_MEDIUM = preload("res://assets/ui/keyhole/fonts/JetBrainsMono-Medium.ttf")
const MONO_BOLD = preload("res://assets/ui/keyhole/fonts/JetBrainsMono-Bold.ttf")

const ICON_DIR:= "res://assets/ui/keyhole/icons/"
const ART_DIR:= "res://assets/ui/keyhole/art/"
const PACKET_ICONS:= {
	"messages": "message-square",
	"notes": "notebook-pen",
	"gallery": "image"
}

# Bahasa visual sama dengan chat utama (messages_view) dan phone shell:
# ungu gelap, bukan navy/amber generik.
const BG:= Color("090610")
const SIDEBAR:= Color("1a1230")
const HEADER:= Color("241842")
const INCOMING:= Color("3a2a63")
const OUTGOING:= Color("7c4dff")
const SURFACE:= Color("2e2152")
const SEPARATOR:= Color("513d8a")
const ACCENT:= Color("8b5cff")
const ACCENT_BRIGHT:= Color("c4a8ff")
const INK:= Color("f5f1ff")
const MUTED:= Color("b3a8d4")
const WARN:= Color("ffb86c")
const DANGER:= Color("ff6b73")
const OK:= Color("3ddc84")

const APP_COLORS:= {
	"messages": Color("7c4dff"),
	"notes": Color("db794f"),
	"gallery": Color("268e91")
}

static func app_color(app: String) -> Color:
	return APP_COLORS.get(app, ACCENT)

static func glow_texture() -> GradientTexture2D:
	var ramp:= Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	ramp.colors = PackedColorArray([
		Color(ACCENT, 0.10), Color(ACCENT, 0.02), Color(ACCENT, 0.0)])
	var tex:= GradientTexture2D.new()
	tex.gradient = ramp
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, -0.1)
	tex.fill_to = Vector2(1.2, 0.9)
	tex.width = 256
	tex.height = 256
	return tex

static var _theme: Theme
static var _icons: Dictionary = {}

static func build_theme() -> Theme:
	if _theme == null:
		_theme = Theme.new()
		_theme.default_font = UI_FONT
		_theme.default_font_size = 14
	return _theme

static func mono(weight: String = "regular") -> Font:
	match weight:
		"bold": return MONO_BOLD
		"medium": return MONO_MEDIUM
		_: return MONO_REGULAR

static func icon_tex(name: String) -> Texture2D:
	if _icons.has(name):
		return _icons[name]
	var path:= ICON_DIR + name + ".svg"
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_icons[name] = tex
	return tex

static func icon_rect(name: String, px: float, color: Color) -> TextureRect:
	var rect:= TextureRect.new()
	rect.texture = icon_tex(name)
	rect.custom_minimum_size = Vector2(px, px)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rect.modulate = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect

static var _art: Dictionary = {}

static func art_tex(name: String) -> Texture2D:
	if _art.has(name):
		return _art[name]
	var path:= ART_DIR + name + ".png"
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_art[name] = tex
	return tex

static func art_rect(name: String, height: float) -> TextureRect:
	var rect:= TextureRect.new()
	rect.texture = art_tex(name)
	rect.custom_minimum_size = Vector2(0, height)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect

static func banner_for(app: String) -> String:
	match app:
		"messages": return "banner_messages"
		"notes": return "banner_notes"
		"gallery": return "banner_gallery"
		_: return "keyhole_bg"

const PHOTO_KEYS:= [
	"photo_rumah_lama",
	"photo_dapur_ibu",
	"photo_lucia_kardus",
	"photo_lucia_salah_kirim",
	"photo_lucia_piyama",
	"photo_lucia_tombak",
	"photo_lucia_greatsword"
]

static func photo_for(photo: String) -> String:
	var key:= photo.strip_edges()
	if PHOTO_KEYS.has(key):
		return key
	return "banner_gallery"

static func apply_icon(button: Button, name: String, px: int, color: Color) -> void:
	var tex:= icon_tex(name)
	if tex == null or button == null:
		return
	button.icon = tex
	# expand_icon=true collapses the icon to zero width on content-sized buttons
	# (Hint): Godot lets the icon expand instead of honouring icon_max_width.
	# icon_max_width hanya mengecilkan ikon; kalau px lebih besar dari ukuran
	# asli SVG, Button memakai ukuran asli (bukan px). Samakan batasnya agar
	# lebar minimum tombol = px + teks tanpa selisih.
	button.expand_icon = false
	button.add_theme_constant_override("icon_max_width", mini(px, tex.get_width()))
	for state in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_disabled_color"]:
		button.add_theme_color_override(state, color)
