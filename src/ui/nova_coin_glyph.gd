class_name NovaCoinGlyph
extends Control







const PINK_CENTER: = Color(1.0, 0.68, 0.82)
const PINK_EDGE: = Color(0.98, 0.32, 0.58)
const PINK_RIM: = Color(0.74, 0.11, 0.37)
const PINK_RING: = Color(1.0, 0.86, 0.92, 0.55)
const SHINE: = Color(1.0, 1.0, 1.0, 0.62)
const LETTER: = Color(1.0, 0.97, 0.98)
const LETTER_SHADOW: = Color(0.62, 0.07, 0.3, 0.85)


@export var brightness: = 1.0:
	set(value):
		brightness = value
		queue_redraw()

static func create(box: float, bright: float = 1.0) -> NovaCoinGlyph:
	var glyph: = NovaCoinGlyph.new()
	glyph.custom_minimum_size = Vector2(box, box)
	glyph.brightness = bright
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	glyph.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return glyph

func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void :
	var side: = minf(size.x, size.y)
	if side < 4.0:
		return
	var center: = size * 0.5
	var radius: = side * 0.5 - 0.5
	var rim: = maxf(radius * 0.16, 1.2)



	var segments: = 40
	var points: = PackedVector2Array()
	var colors: = PackedColorArray()
	points.append(center)
	colors.append(_tint(PINK_CENTER))
	for i in range(segments + 1):
		var angle: = TAU * float(i) / float(segments)
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
		colors.append(_tint(PINK_EDGE))
	draw_polygon(points, colors)


	draw_arc(center, radius - rim * 0.5, 0.0, TAU, 56, _tint(PINK_RIM), rim, true)
	draw_arc(center, radius * 0.7, 0.0, TAU, 48, _tint(PINK_RING), maxf(radius * 0.07, 0.8), true)


	draw_arc(center, radius * 0.6, deg_to_rad(200.0), deg_to_rad(290.0), 20, 
		_tint(SHINE), maxf(radius * 0.13, 1.0), true)


	var font: = ThemeDB.fallback_font
	var font_size: = int(round(radius * 1.25))
	if font_size < 6:
		return
	var text_height: = font.get_height(font_size)
	var ascent: = font.get_ascent(font_size)
	var baseline: = Vector2(0.0, center.y - text_height * 0.5 + ascent)
	draw_string(font, baseline + Vector2(0.0, maxf(radius * 0.08, 0.7)), "N", 
		HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, _tint(LETTER_SHADOW))
	draw_string(font, baseline, "N", HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, _tint(LETTER))



func _tint(color: Color) -> Color:
	if brightness >= 1.0:
		return color
	var grey: = color.get_luminance()
	var faded: = Color(grey, grey, grey, color.a).lerp(color, brightness)
	faded.a = color.a * lerpf(0.55, 1.0, brightness)
	return faded
