extends RefCounted

const NovaCoinGlyphScript = preload("res://src/ui/nova_coin_glyph.gd")

const INK:= Color("f4f0f7")
const DIM:= Color("a49bb0")
const FAINT:= Color("6b637a")
const PINK:= Color("ff2e88")
const GLASS:= Color(0.075, 0.05, 0.14, 0.74)

var k:= 1.0

func _init(scale: float) -> void:
	k = scale

func s(v: float) -> float:
	return v * k

func i(v: float) -> int:
	return int(round(v * k))

func step(size: float) -> float:
	# Phone (k > 1): keep the original snapping so the phone layout is unchanged.
	# Desktop (k == 1): captions pass 13 and land on 13 instead of snapping to 14.
	if k > 1.0:
		if size <= 12.5: return 12.0
		if size <= 15.5: return 14.0
		if size <= 19.5: return 17.0
		if size <= 26.0: return 22.0
		return 30.0
	if size <= 12.5: return 12.0
	if size <= 13.5: return 13.0
	if size <= 15.5: return 14.0
	if size <= 19.5: return 17.0
	if size <= 26.0: return 22.0
	return 30.0

func label(text: String, size: float, color: Color = INK, bold:= false) -> Label:
	var l:= Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", i(step(size)))
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("shadow_offset_y", maxi(1, i(1)))
	l.add_theme_constant_override("shadow_outline_size", i(4))
	if bold:
		l.add_theme_font_override("font", bold_font(700))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static var _fonts: Dictionary = {}

static func bold_font(weight: int = 700) -> Font:
	if not _fonts.has(weight):
		var f:= FontVariation.new()
		f.base_font = ThemeDB.fallback_font
		f.variation_embolden = 0.85 if weight >= 700 else (0.5 if weight >= 600 else 0.25)
		_fonts[weight] = f
	return _fonts[weight]

func glass(radius: float, alpha:= 0.74, border:= 0.1) -> PanelContainer:
	var p:= PanelContainer.new()
	var face:= StyleBoxFlat.new()
	face.bg_color = Color(GLASS, alpha)
	face.set_corner_radius_all(i(radius))
	face.set_border_width_all(maxi(1, i(1)))
	face.border_color = Color(1, 1, 1, border)
	face.set_content_margin_all(s(14))
	face.anti_aliasing = true
	p.add_theme_stylebox_override("panel", face)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func pill(text: String, color: Color, size:= 13.0, filled:= false, dot:= true) -> PanelContainer:
	var p:= PanelContainer.new()
	var face:= StyleBoxFlat.new()
	face.bg_color = Color(color, 0.95) if filled else Color(color, 0.16)
	face.set_corner_radius_all(i(40))
	face.set_border_width_all(maxi(1, i(1)))
	face.border_color = Color(color, 0.0 if filled else 0.55)
	face.content_margin_left = s(10)
	face.content_margin_right = s(11)
	face.content_margin_top = s(3)
	face.content_margin_bottom = s(4)
	p.add_theme_stylebox_override("panel", face)
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", i(6))
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(row)
	if dot:
		row.add_child(gem(color.lightened(0.15) if not filled else Color("1a0f05"), s(size * 0.62)))
	var l:= label(text, size, Color("1a0f05") if filled else color.lightened(0.35))
	l.add_theme_constant_override("shadow_outline_size", 0)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	l.add_theme_font_override("font", bold_font(650))
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func gem(color: Color, side: float) -> Control:
	var c:= Gem.new()
	c.color = color
	c.custom_minimum_size = Vector2(side, side)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c

class Gem extends Control:
	var color:= Color.WHITE
	func _draw() -> void:
		var h:= size * 0.5
		var pts:= PackedVector2Array([Vector2(h.x, 0), Vector2(size.x, h.y), Vector2(h.x, size.y), Vector2(0, h.y)])
		draw_colored_polygon(pts, color)
		draw_colored_polygon(PackedVector2Array([Vector2(h.x, 0), Vector2(size.x, h.y), Vector2(h.x, h.y)]), Color(1, 1, 1, 0.35))

func coin_amount(amount: String, size:= 16.0) -> HBoxContainer:
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", i(6))
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(NovaCoinGlyphScript.create(s(size * 1.35)))
	var l:= label(amount, size, Color("ffe7f1"))
	l.add_theme_font_override("font", bold_font(700))
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return row

func balance_chip(amount: String) -> PanelContainer:
	var p:= glass(40, 0.6, 0.12)
	var face: StyleBoxFlat = p.get_theme_stylebox("panel")
	face.content_margin_left = s(10)
	face.content_margin_right = s(14)
	face.content_margin_top = s(5)
	face.content_margin_bottom = s(5)
	p.add_child(coin_amount(amount, 16))
	return p

func primary(text: String, price: String, size:= 17.0, pressed:= 0.0) -> PanelContainer:
	var p:= PanelContainer.new()
	var face:= StyleBoxFlat.new()
	face.bg_color = PINK.lerp(Color("c41a66"), pressed)
	face.set_corner_radius_all(i(18))
	face.content_margin_left = s(20)
	face.content_margin_right = s(20)
	face.content_margin_top = s(11)
	face.content_margin_bottom = s(12)
	face.shadow_color = Color(PINK, 0.35 * (1.0 - pressed))
	face.shadow_size = i(14)
	face.shadow_offset = Vector2(0, s(4))
	p.add_theme_stylebox_override("panel", face)
	var row:= HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", i(10))
	p.add_child(row)
	var l:= label(text, size, Color.WHITE)
	l.add_theme_font_override("font", bold_font(700))
	row.add_child(l)
	if price != "":
		var sep:= label("·", size, Color(1, 1, 1, 0.6))
		row.add_child(sep)
		var amount:= HBoxContainer.new()
		amount.add_theme_constant_override("separation", i(5))
		amount.add_child(NovaCoinGlyphScript.create(s(size * 1.1)))
		var pl:= label(price, size, Color.WHITE)
		pl.add_theme_font_override("font", bold_font(700))
		amount.add_child(pl)
		row.add_child(amount)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if pressed > 0.0:
		p.pivot_offset = p.size * 0.5
	return p

func secondary(text: String, size:= 15.0) -> PanelContainer:
	var p:= glass(18, 0.55, 0.18)
	var face: StyleBoxFlat = p.get_theme_stylebox("panel")
	face.content_margin_left = s(18)
	face.content_margin_right = s(18)
	face.content_margin_top = s(10)
	face.content_margin_bottom = s(11)
	var l:= label(text, size, INK)
	l.add_theme_font_override("font", bold_font(600))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p

func segmented(options: Array, selected: int, size:= 15.0) -> HBoxContainer:
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", i(8))
	for n in options.size():
		var o: Dictionary = options[n]
		var on:= n == selected
		var p:= PanelContainer.new()
		var face:= StyleBoxFlat.new()
		face.bg_color = Color(1, 1, 1, 0.13) if on else Color(1, 1, 1, 0.035)
		face.set_corner_radius_all(i(14))
		face.set_border_width_all(maxi(1, i(1)) * (2 if on else 1))
		face.border_color = Color("ffd0e4") if on else Color(1, 1, 1, 0.12)
		face.content_margin_top = s(8)
		face.content_margin_bottom = s(9)
		p.add_theme_stylebox_override("panel", face)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var col:= VBoxContainer.new()
		col.add_theme_constant_override("separation", i(1))
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		p.add_child(col)
		var top:= label(o.label, size * 1.15, INK if on else DIM)
		top.add_theme_font_override("font", bold_font(750))
		top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(top)
		var price:= coin_amount(o.price, size * 0.8)
		price.modulate.a = 1.0 if on else 0.7
		col.add_child(price)
		row.add_child(p)
	return row

class PortraitDisc extends Control:
	var texture: Texture2D
	var ring:= Color.WHITE
	var zoom:= 0.7
	var center:= Vector2(0.5, 0.24)
	func _draw() -> void:
		if texture == null:
			return
		var r:= minf(size.x, size.y) * 0.5
		var c:= size * 0.5
		var aspect:= float(texture.get_width()) / float(texture.get_height())
		var pts:= PackedVector2Array()
		var uvs:= PackedVector2Array()
		for k in 48:
			var a:= TAU * k / 48.0
			var d:= Vector2(cos(a), sin(a))
			pts.append(c + d * r)
			uvs.append(center + Vector2(d.x * zoom * 0.5, d.y * zoom * 0.5 * aspect))
		draw_colored_polygon(pts, Color.WHITE, uvs, texture)
		draw_arc(c, r - 0.75, 0, TAU, 64, Color(ring, 0.9), 1.5, true)
