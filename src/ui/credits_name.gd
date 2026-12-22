class_name CreditsName
extends Control





















const GLOW_WIDE_RATIO: = 0.52
const GLOW_TIGHT_RATIO: = 0.17
const ALPHA_WIDE: = 0.26
const ALPHA_TIGHT: = 0.42
const PULSE_SPEED: = 1.7
const PULSE_DEPTH: = 0.22

var text: = ""
var color: = Color.WHITE
var font_size: = 20


var sparks: = false

var _phase: = 0.0
var _particles: CPUParticles2D

static func create(name_text: String, name_color: Color, size_px: int, with_sparks: bool = false) -> CreditsName:
	var label: = CreditsName.new()
	label.text = name_text
	label.color = name_color
	label.font_size = size_px
	label.sparks = with_sparks
	return label

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0.0, _line_height())
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


	clip_contents = false
	_phase = randf() * TAU
	if sparks: _build_particles()

func _process(delta: float) -> void :
	_phase += delta * PULSE_SPEED
	queue_redraw()

func _draw() -> void :
	var font: = _font()
	if font == null or text.is_empty(): return
	var measured: = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var origin: = Vector2((size.x - measured.x) * 0.5, (size.y + font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5)
	var pulse: = 1.0 - PULSE_DEPTH + PULSE_DEPTH * (0.5 + 0.5 * sin(_phase))

	draw_string_outline(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 
		maxi(int(round(font_size * GLOW_WIDE_RATIO)), 3), Color(color, ALPHA_WIDE * pulse))
	draw_string_outline(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 
		maxi(int(round(font_size * GLOW_TIGHT_RATIO)), 2), Color(color, ALPHA_TIGHT * pulse))



	draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color.lerp(Color.WHITE, 0.22))

func _notification(what: int) -> void :
	if what == NOTIFICATION_RESIZED and _particles != null:
		_place_particles()




func _build_particles() -> void :
	_particles = CPUParticles2D.new()






	_particles.local_coords = true
	_particles.amount = 18
	_particles.lifetime = 2.6
	_particles.preprocess = 1.4
	_particles.explosiveness = 0.0
	_particles.randomness = 0.85
	_particles.texture = _spark_texture()
	_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_particles.direction = Vector2(0.0, -1.0)
	_particles.spread = 26.0
	_particles.gravity = Vector2(0.0, -14.0)
	_particles.initial_velocity_min = 9.0
	_particles.initial_velocity_max = 26.0
	_particles.scale_amount_min = 0.35
	_particles.scale_amount_max = 0.9
	_particles.color = color
	var fade: = Gradient.new()
	fade.set_color(0, Color(color, 0.0))
	fade.set_color(1, Color(color, 0.0))
	fade.add_point(0.22, Color(color, 0.85))
	fade.add_point(0.55, Color(color, 0.5))
	_particles.color_ramp = fade
	add_child(_particles)
	_place_particles()

func _place_particles() -> void :
	if _particles == null: return
	var font: = _font()
	var width: = 120.0
	if font != null and not text.is_empty():
		width = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_particles.position = Vector2(size.x * 0.5, size.y * 0.62)
	_particles.emission_rect_extents = Vector2(maxf(width, 20.0) * 0.5, size.y * 0.28)



func _spark_texture() -> Texture2D:
	var gradient: = Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	var texture: = GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 16
	texture.height = 16
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture

func _line_height() -> float:
	var font: = _font()
	return float(font_size) * 1.6 if font == null else font.get_height(font_size) * 1.35

func _font() -> Font:
	return get_theme_default_font()
