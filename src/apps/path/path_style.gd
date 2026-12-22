extends RefCounted





const NIGHT: = Color("07060c")
const NIGHT_2: = Color("0e0b18")
const INK: = Color("f7f3ff")
const DIM: = Color("c3b9d8")
const FAINT: = Color("8a7fa3")
const GHOST: = Color("5a5170")
const GLASS: = Color(1, 1, 1, 0.055)
const GLASS_STROKE: = Color(1, 1, 1, 0.09)
const WARM: = Color("ffcf8a")
const CHOICE: = Color("ffe2a8")


const TIER_2: = Color("5b8cff")
const TIER_3: = Color("ff5fa2")





const ROUTE_COLORS: = {
	"trunk": Color("cfc6ff"), 
	"catfish": Color("b98cff"), 
	"catfish_refused": Color("a9a0c8"), 
	"catfish_ntr": Color("ffb45e"), 
	"ntr": Color("ff4f6d"), 
	"nts": Color("31d6c4"), 
	"romance": Color("ff8fc4"), 
	"slow_romance": Color("ff8fc4"), 
	"domination": Color("9a6bff"), 
}
const ROUTE_RESERVE: = [Color("ffb45e"), Color("6fd1ff"), Color("ffd84d"), Color("8cf5a0"), Color("ff9e7a"), Color("c78bff")]



const GIRL_ACCENTS: = [Color("f4c56c"), Color("ff7a52"), Color("3fcf9c"), Color("ff94c8"), Color("7d93ff"), Color("6fd1ff"), Color("ffd84d"), Color("c78bff")]

static var _glow: Texture2D
static var _fonts: = {}
static var _round: Shader
static var _boxes: = {}

static func route_color(kind: String) -> Color:
	if ROUTE_COLORS.has(kind): return ROUTE_COLORS[kind]
	if kind.is_empty(): return ROUTE_COLORS.trunk
	return ROUTE_RESERVE[absi(kind.hash()) % ROUTE_RESERVE.size()]

static func tier_color(tier: int) -> Color:
	return TIER_3 if tier >= 3 else TIER_2

static func girl_accent(index: int) -> Color:
	return GIRL_ACCENTS[posmod(index, GIRL_ACCENTS.size())]




static func glow() -> Texture2D:
	if _glow == null:
		var g: = Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.42))
		g.add_point(0.7, Color(1, 1, 1, 0.08))
		var t: = GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 128
		t.height = 128
		_glow = t
	return _glow

static func draw_glow(ci: CanvasItem, center: Vector2, radius: float, color: Color) -> void :
	if color.a <= 0.003: return
	ci.draw_texture_rect(glow(), Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, color)

static func font(weight: int = 400, spacing: int = 0) -> Font:
	var key: = "%d_%d" % [weight, spacing]
	if not _fonts.has(key):
		var f: = FontVariation.new()
		f.base_font = ThemeDB.fallback_font
		if weight >= 700: f.variation_embolden = 0.85
		elif weight >= 600: f.variation_embolden = 0.5
		if spacing != 0: f.spacing_glyph = spacing
		_fonts[key] = f
	return _fonts[key]

static func label(text: String, size: int, color: Color = INK, weight: int = 400, spacing: int = 0) -> Label:
	var l: = Label.new()
	l.text = text
	l.add_theme_font_override("font", font(weight, spacing))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func wrap(l: Label, lines: int = 0) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if lines > 0:
		l.max_lines_visible = lines
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


static func one_line(l: Label) -> Label:
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l



static func box(bg: Color, radius: int, border: Color = Color.TRANSPARENT, border_w: int = 1) -> StyleBoxFlat:
	var key: = "%s|%d|%s|%d" % [bg.to_html(), radius, border.to_html(), border_w]
	if _boxes.has(key): return _boxes[key]
	var b: = StyleBoxFlat.new()
	b.bg_color = bg
	b.set_corner_radius_all(radius)
	b.corner_detail = 10
	b.anti_aliasing = true
	if border.a > 0.0:
		b.set_border_width_all(border_w)
		b.border_color = border
	if _boxes.size() < 512: _boxes[key] = b
	return b

static func panel(bg: Color, radius: int, pad_h: int, pad_v: int, border: Color = Color.TRANSPARENT) -> PanelContainer:
	var p: = PanelContainer.new()
	var b: StyleBoxFlat = box(bg, radius, border).duplicate()
	b.content_margin_left = pad_h
	b.content_margin_right = pad_h
	b.content_margin_top = pad_v
	b.content_margin_bottom = pad_v
	p.add_theme_stylebox_override("panel", b)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

static func spacer(h: float) -> Control:
	var c: = Control.new()
	c.custom_minimum_size.y = h
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

static func hbox(sep: int) -> HBoxContainer:
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h

static func vbox(sep: int) -> VBoxContainer:
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


static func fade_rect(sz: Vector2, horizontal: bool, strength: float = 0.92) -> TextureRect:
	var g: = Gradient.new()
	g.set_color(0, Color(NIGHT, strength))
	g.set_color(1, Color(NIGHT, 0.0))
	g.add_point(0.55, Color(NIGHT, strength * 0.6))
	var tex: = GradientTexture2D.new()
	tex.gradient = g
	tex.width = 64
	tex.height = 64
	if horizontal:
		tex.fill_from = Vector2(0, 0.5)
		tex.fill_to = Vector2(1, 0.5)
	else:
		tex.fill_from = Vector2(0.5, 1)
		tex.fill_to = Vector2(0.5, 0)
	var r: = TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.size = sz
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r



const ROUND_SHADER: = "\nshader_type canvas_item;\nuniform float radius = 8.0;\nuniform vec2 box_size = vec2(40.0, 52.0);\nuniform vec2 box_origin = vec2(0.0, 0.0);\nvarying vec2 local_pos;\nvoid vertex() { local_pos = VERTEX; }\nvoid fragment() {\n\tvec2 h = box_size * 0.5;\n\tvec2 q = abs(local_pos - box_origin - h) - (h - vec2(radius));\n\tfloat d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;\n\tvec4 c = texture(TEXTURE, UV);\n\tc.a *= clamp(0.5 - d, 0.0, 1.0);\n\tCOLOR = c * COLOR;\n}\n"



















static func rounded(target: CanvasItem, size: Vector2, radius: float, origin: Vector2 = Vector2.ZERO) -> void :
	if _round == null:
		_round = Shader.new()
		_round.code = ROUND_SHADER
	var m: = ShaderMaterial.new()
	m.shader = _round
	m.set_shader_parameter("radius", radius)
	m.set_shader_parameter("box_size", size)
	m.set_shader_parameter("box_origin", origin)
	target.material = m

static func round_texture(tex: Texture2D, d: float) -> TextureRect:
	var r: = TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.custom_minimum_size = Vector2(d, d)
	r.size = Vector2(d, d)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rounded(r, Vector2(d, d), d * 0.5)
	return r



static func ease_out(x: float) -> float:
	return 1.0 - pow(1.0 - clampf(x, 0.0, 1.0), 3.0)

static func ease_in_out(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 4.0 * x * x * x if x < 0.5 else 1.0 - pow(-2.0 * x + 2.0, 3.0) / 2.0

static func ease_back(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	var c1: = 1.4
	var c3: = c1 + 1.0
	return 1.0 + c3 * pow(x - 1.0, 3.0) + c1 * pow(x - 1.0, 2.0)
