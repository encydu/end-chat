class_name ChatAvatar
extends Control




const SEGMENTS: = 40

@export var texture: Texture2D = null: set = set_texture
@export var initials: = "": set = set_initials
@export var accent: = Color("2a9d8f"): set = set_accent
@export var presence: = "": set = set_presence
@export var surface: = Color("111b21"): set = set_surface

func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_texture(value: Texture2D) -> void :
	texture = value
	queue_redraw()

func set_initials(value: String) -> void :
	initials = value
	queue_redraw()

func set_accent(value: Color) -> void :
	accent = value
	queue_redraw()

func set_presence(value: String) -> void :
	presence = value
	queue_redraw()

func set_surface(value: Color) -> void :
	surface = value
	queue_redraw()

func configure(portrait: Texture2D, letters: String, tint: Color, state: = "") -> void :
	texture = portrait
	initials = letters
	accent = tint
	presence = state
	queue_redraw()

func _draw() -> void :
	var side: = minf(size.x, size.y)
	if side <= 4.0:
		return
	var radius: = side * 0.5
	var center: = size * 0.5
	if texture != null:
		draw_colored_polygon(_disc(center, radius), Color.WHITE, _portrait_uvs(center, radius), texture)
	else:
		draw_colored_polygon(_disc(center, radius), accent.darkened(0.35))
		draw_colored_polygon(_disc(center - Vector2(0.0, radius * 0.18), radius * 0.86), accent)
		_draw_initials(center, radius)
	if presence.is_empty() or presence == "offline":
		return
	var dot: = center + Vector2(radius, radius) * 0.68
	var dot_radius: = maxf(radius * 0.26, 3.0)
	draw_circle(dot, dot_radius + maxf(radius * 0.09, 1.5), surface)
	draw_circle(dot, dot_radius, Color("ff9f0a") if presence == "typing" else Color("25d366"))

func _draw_initials(center: Vector2, radius: float) -> void :
	if initials.is_empty():
		return
	var font: = get_theme_default_font()
	if font == null:
		return
	var font_size: = maxi(int(radius * 0.82), 8)
	var measured: = font.get_string_size(initials, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var baseline: = center + Vector2( - measured.x * 0.5, font.get_ascent(font_size) * 0.5 - font.get_descent(font_size) * 0.2)
	draw_string(font, baseline, initials, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1, 1, 1, 0.94))

func _disc(center: Vector2, radius: float) -> PackedVector2Array:
	var points: = PackedVector2Array()
	for index in range(SEGMENTS):
		var angle: = TAU * float(index) / float(SEGMENTS)
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points

func _portrait_uvs(center: Vector2, radius: float) -> PackedVector2Array:

	var source: = texture.get_size()
	var crop: = minf(source.x, source.y)
	var offset: = (source - Vector2(crop, crop)) * 0.5
	var uvs: = PackedVector2Array()
	for point in _disc(center, radius):
		var normalized: = (point - center) / (radius * 2.0) + Vector2(0.5, 0.5)
		uvs.append((offset + normalized * crop) / source)
	return uvs
