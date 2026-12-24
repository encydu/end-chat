class_name AchievementCelebration
extends Control

signal finished

const SOUND_PATH:= "res://assets/audio/achievement.wav"
const UiPreferences = preload("res://src/services/ui_preferences.gd")

const GOLD:= Color("ffc94d")
const GOLD_LIGHT:= Color("ffe9a3")
const GOLD_DEEP:= Color("e0901f")
const INK:= Color("f5efff")
const DIM:= Color("bcb0d1")
const FACE:= Color(0.075, 0.05, 0.13, 0.96)

const DURATION:= 2.25
const POP:= 0.3
const CARD_IN:= 0.16
const OUT:= 0.3

var frame:= Rect2()
var unit:= 1.0
var title:= ""
var body:= ""
var tally:= ""

var _t:= 0.0
var _playing:= false
var _card: PanelContainer
var _sparks: Array = []

func _ready() -> void:
	name = "AchievementCelebration"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_card()
	var rng:= RandomNumberGenerator.new()
	rng.seed = hash(body)
	for i in 16:
		var angle:= TAU * i / 16.0 + rng.randf_range(-0.18, 0.18)
		_sparks.append({"angle": angle, "reach": rng.randf_range(1.6, 2.6), "size": rng.randf_range(0.06, 0.12),
			"delay": rng.randf_range(0.0, 0.12), "spin": rng.randf_range(-3.0, 3.0)})
	modulate.a = 0.0

func play() -> void:
	_t = 0.0
	_playing = true
	_play_sound()
	_apply()

func seek(t: float) -> void:
	_t = clampf(t, 0.0, DURATION)
	_playing = false
	_apply()

func _process(delta: float) -> void:
	if not _playing: return
	_t += delta
	if _t >= DURATION:
		_playing = false
		finished.emit()
		queue_free()
		return
	_apply()

func _center() -> Vector2:
	var area:= frame if frame.size.x > 1.0 else Rect2(Vector2.ZERO, size)

	return area.get_center() - Vector2(0.0, 40.0 * unit)

func _radius() -> float:
	return 54.0 * unit

static func _back_out(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	var c:= 2.2
	return 1.0 + (c + 1.0) * pow(x - 1.0, 3.0) + c * pow(x - 1.0, 2.0)

static func _cubic_out(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)

func _medal_scale() -> float:
	var s:= _back_out(_t / POP)
	var leaving:= (_t - (DURATION - OUT)) / OUT
	if leaving > 0.0: s *= lerpf(1.0, 0.7, _cubic_out(leaving))
	return maxf(s, 0.0)

func _fade() -> float:
	var arrive:= clampf(_t / 0.12, 0.0, 1.0)
	var leaving:= clampf((_t - (DURATION - OUT)) / OUT, 0.0, 1.0)
	return arrive * (1.0 - leaving)

func _apply() -> void:
	modulate.a = _fade()
	if _card != null:
		var k:= _cubic_out((_t - CARD_IN) / 0.26)
		_card.modulate.a = clampf(k, 0.0, 1.0)
		_card.reset_size()
		var size_now:= _card.get_combined_minimum_size()
		_card.size = size_now
		_card.pivot_offset = size_now * 0.5
		var c:= _center()
		_card.position = Vector2(c.x - size_now.x * 0.5, c.y + _radius() * 1.45 + (1.0 - k) * 14.0 * unit)
		var leaving:= clampf((_t - (DURATION - OUT)) / OUT, 0.0, 1.0)
		_card.scale = Vector2.ONE * lerpf(1.0, 0.9, _cubic_out(leaving))
	queue_redraw()

func _draw() -> void:
	var c:= _center()
	var r:= _radius()
	var s:= _medal_scale()

	var halo:= clampf(_t / 0.22, 0.0, 1.0)
	for i in 9:
		var k:= float(i) / 9.0
		draw_circle(c, r * lerpf(2.5, 1.0, k) * maxf(s, 0.7), Color(0.05, 0.025, 0.1, 0.085 * halo))
	draw_circle(c, r * 1.5 * maxf(s, 0.7), Color(GOLD, 0.05 * halo))

	var rays:= clampf((_t - 0.06) / 0.3, 0.0, 1.0)
	if rays > 0.0:
		var turn:= _t * 0.5
		for i in 16:
			var a:= turn + TAU * i / 16.0
			var spread:= 0.075 if i % 2 == 0 else 0.05
			var inner:= r * 0.95 * s
			var outer:= r * (2.45 if i % 2 == 0 else 1.9) * s
			var pts:= PackedVector2Array([
				c + Vector2(cos(a - spread), sin(a - spread)) * inner,
				c + Vector2(cos(a), sin(a)) * outer,
				c + Vector2(cos(a + spread), sin(a + spread)) * inner])
			var core:= Color(GOLD_LIGHT, 0.42 * rays)
			draw_polygon(pts, PackedColorArray([core, Color(GOLD, 0.0), core]))

	var wave:= (_t - 0.05) / 0.55
	if wave > 0.0 and wave < 1.0:
		var e:= _cubic_out(wave)
		draw_arc(c, r * (1.0 + e * 1.9), 0.0, TAU, 64, Color(GOLD_LIGHT, 0.75 * (1.0 - wave)), maxf(5.0 * unit * (1.0 - wave), 1.0), true)

	for spark in _sparks:
		var p:= (_t - 0.06 - float(spark.delay)) / 0.85
		if p <= 0.0 or p >= 1.0: continue
		var e:= _cubic_out(p)
		var at: Vector2 = c + Vector2(cos(spark.angle), sin(spark.angle)) * r * (0.9 + e * float(spark.reach))
		_draw_twinkle(at, r * float(spark.size) * (1.0 - p * 0.6), float(spark.spin) * _t, Color(GOLD_LIGHT, 1.0 - p))

	if s <= 0.01: return
	var mr:= r * s
	draw_circle(c + Vector2(0, mr * 0.08), mr, Color(0, 0, 0, 0.35))
	draw_circle(c, mr, GOLD_DEEP)
	draw_circle(c - Vector2(0, mr * 0.06), mr * 0.94, GOLD)
	draw_circle(c - Vector2(mr * 0.22, mr * 0.3), mr * 0.5, Color(GOLD_LIGHT, 0.45))
	draw_arc(c, mr * 0.78, 0.0, TAU, 56, Color(GOLD_DEEP, 0.55), maxf(mr * 0.045, 1.0), true)
	var star:= PackedVector2Array()
	for i in 10:
		var radius:= mr * (0.5 if i % 2 == 0 else 0.215)
		var angle:= - PI / 2.0 + i * PI / 5.0
		star.append(c + Vector2(cos(angle), sin(angle)) * radius + Vector2(0, mr * 0.02))
	draw_colored_polygon(star, Color("fffaf0"))

	var shine:= (_t - 0.3) / 0.45
	if shine > 0.0 and shine < 1.0:

		var x:= lerpf( - mr * 0.6, mr * 0.6, shine)
		var half:= mr * 0.14
		var tilt:= mr * 0.25
		var height:= sqrt(maxf(mr * mr - x * x, 0.0)) * 0.85
		var band:= PackedVector2Array([c + Vector2(x - half + tilt, - height), c + Vector2(x + half + tilt, - height),
			c + Vector2(x + half - tilt, height), c + Vector2(x - half - tilt, height)])
		draw_colored_polygon(band, Color(1, 1, 1, 0.26 * sin(PI * shine)))

func _draw_twinkle(at: Vector2, length: float, spin: float, tint: Color) -> void:
	if length <= 0.3: return
	var pts:= PackedVector2Array()
	for i in 8:
		var a:= spin + i * PI / 4.0
		var radius:= length if i % 2 == 0 else length * 0.28
		pts.append(at + Vector2(cos(a), sin(a)) * radius)
	draw_colored_polygon(pts, tint)

func _build_card() -> void:
	_card = PanelContainer.new()
	_card.name = "Card"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style:= StyleBoxFlat.new()
	style.bg_color = FACE
	style.set_corner_radius_all(int(round(18.0 * unit)))
	style.set_border_width_all(maxi(int(round(1.5 * unit)), 1))
	style.border_color = Color(GOLD, 0.7)
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = int(round(22.0 * unit))
	style.shadow_offset = Vector2(0, 6.0 * unit)
	style.content_margin_left = 24.0 * unit
	style.content_margin_right = 24.0 * unit
	style.content_margin_top = 12.0 * unit
	style.content_margin_bottom = 14.0 * unit
	style.anti_aliasing = true
	_card.add_theme_stylebox_override("panel", style)
	add_child(_card)

	var column:= VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", int(round(3.0 * unit)))
	_card.add_child(column)

	# Desktop root stretch is off (1 px = 1 px): the 11 px header would fall to
	# ~8.5 px physical. Phone keeps its own design size.
	var head_size:= 11.0 if bool(Engine.get_meta("ec_phone_mode", false)) else 12.0
	var head:= _label(title.to_upper() + ("  ·  " + tally if not tally.is_empty() else ""), head_size, GOLD)
	head.name = "Head"
	column.add_child(head)
	var name_label:= _label(body, 19.0, INK)
	name_label.name = "Name"
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.max_lines_visible = 2

	var area:= frame if frame.size.x > 1.0 else get_viewport_rect()
	var widest:= minf(440.0 * unit, area.size.x - 48.0 * unit)
	var font:= name_label.get_theme_font("font")
	var natural:= font.get_string_size(body, HORIZONTAL_ALIGNMENT_LEFT, -1, int(round(19.0 * unit))).x if font != null else widest
	name_label.custom_minimum_size.x = clampf(natural + 2.0, 160.0 * unit, widest)
	column.add_child(name_label)

func _label(text: String, font_size: float, tint: Color) -> Label:
	var label:= Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", int(round(font_size * unit)))
	label.add_theme_color_override("font_color", tint)
	return label

func _play_sound() -> void:
	var volume:= UiPreferences.get_sfx_volume()
	if volume <= 0.0 or not ResourceLoader.exists(SOUND_PATH): return
	var player:= AudioStreamPlayer.new()
	player.name = "Sound"
	player.stream = load(SOUND_PATH)
	player.volume_db = linear_to_db(volume)
	add_child(player)
	player.play()
