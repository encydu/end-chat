extends Control







const POCKETS: = [0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 
	10, 5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26]
const REDS: = [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]
const GOLD: = Color("e6bc72")
var angle: = 0.0
var ball_angle: = - PI * 0.5
var ball_radius: = 0.9
var shown_number: = -1
var rolling: = false
var landing: = false
var elapsed: = 0.0
var _tween: Tween

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	set_process(false)

func start() -> void :
	if _tween != null: _tween.kill()
	shown_number = -1
	rolling = true
	landing = false
	elapsed = 0.0
	ball_radius = 0.9
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void :
	if not landing:
		elapsed += delta
		angle += delta * 8.8
		ball_angle -= delta * 17.5
	queue_redraw()

func land(number: int) -> void :
	if not POCKETS.has(number):
		cancel()
		return
	if not rolling: start()
	landing = true
	var step: = TAU / float(POCKETS.size())


	var target: = angle + TAU * 2.0 + fposmod( - float(POCKETS.find(number)) * step - angle, TAU)
	var ball_target: = ball_angle - TAU * 4.0 - fposmod(ball_angle + PI * 0.5, TAU)
	_tween = create_tween().set_parallel(true)
	var wheel_start: = angle
	var ball_start: = ball_angle


	_tween.tween_method( func(t: float) -> void :
		var distance: = t * t * (3.0 - 2.0 * t)
		var velocity: = t * (1.0 - t) * (1.0 - t)
		angle = wheel_start + (target - wheel_start) * distance + 8.8 * 4.2 * velocity
		ball_angle = ball_start + (ball_target - ball_start) * distance - 17.5 * 4.2 * velocity, 
		0.0, 1.0, 4.2)
	_tween.tween_property(self, "ball_radius", 0.72, 1.5).set_delay(2.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.chain().tween_callback( func() -> void :
		angle = fposmod(angle, TAU)
		ball_angle = - PI * 0.5
		shown_number = number
		rolling = false
		landing = false
		set_process(false)
		queue_redraw())

func cancel() -> void :
	if _tween != null: _tween.kill()
	rolling = false
	landing = false
	shown_number = -1
	set_process(false)
	queue_redraw()

func _ring_segment(at: Vector2, inner: float, outer: float, start: float, end: float, tint: Color) -> void :
	var points: = PackedVector2Array()
	for k in range(5):
		points.append(at + Vector2.from_angle(lerpf(start, end, k / 4.0)) * outer)
	for k in range(4, -1, -1):
		points.append(at + Vector2.from_angle(lerpf(start, end, k / 4.0)) * inner)
	draw_colored_polygon(points, tint)

func _draw() -> void :
	var r: = minf(size.x, size.y) * 0.46
	if r < 10.0: return
	var at: = size * 0.5
	var font: = ThemeDB.fallback_font

	draw_circle(at + Vector2(0, r * 0.045), r * 1.045, Color(0, 0, 0, 0.28))
	draw_circle(at, r, Color("392b20"))
	draw_arc(at, r * 0.99, 0, TAU, 180, GOLD, r * 0.018, true)
	draw_arc(at, r * 0.955, 0, TAU, 180, Color("735335"), r * 0.025, true)
	draw_circle(at, r * 0.935, Color("101c18"))
	draw_arc(at, r * 0.87, 0, TAU, 180, Color("b19054"), r * 0.009, true)
	var step: = TAU / POCKETS.size()
	for i in POCKETS.size():
		var n: int = POCKETS[i]
		var a: = angle + i * step - PI * 0.5
		var tint: = Color("278460") if n == 0 else (Color("ac314b") if REDS.has(n) else Color("182127"))
		_ring_segment(at, r * 0.62, r * 0.852, a - step * 0.5, a + step * 0.5, tint)
		draw_line(at + Vector2.from_angle(a - step * 0.5) * r * 0.62, 
			at + Vector2.from_angle(a - step * 0.5) * r * 0.85, Color(GOLD, 0.5), maxf(1.0, r * 0.002), true)
		var text_size: = maxi(int(r * 0.07), 10)
		var text: = str(n)
		var pos: = at + Vector2.from_angle(a) * r * 0.79
		var width: = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
		draw_string(font, pos + Vector2( - width * 0.5, text_size * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, Color("fff6e5"))
		if shown_number == n:
			_ring_segment(at, r * 0.63, r * 0.85, a - step * 0.48, a + step * 0.48, Color(GOLD, 0.22))
	draw_circle(at, r * 0.61, Color("173f32"))
	draw_arc(at, r * 0.6, 0, TAU, 120, Color("9c7c49"), r * 0.012, true)
	for i in range(8):
		var a: = angle + i * TAU / 8.0
		draw_line(at + Vector2.from_angle(a) * r * 0.24, at + Vector2.from_angle(a) * r * 0.56, Color(GOLD, 0.13), r * 0.012, true)
	draw_circle(at, r * 0.3, Color("0a2019"))
	draw_arc(at, r * 0.3, 0, TAU, 100, GOLD, r * 0.012, true)
	var center_text: = str(shown_number) if shown_number >= 0 else "N"
	var center_size: = int(r * (0.29 if shown_number >= 0 else 0.23))
	var center_width: = font.get_string_size(center_text, HORIZONTAL_ALIGNMENT_LEFT, -1, center_size).x
	draw_string(font, at + Vector2( - center_width * 0.5, center_size * 0.35), center_text, HORIZONTAL_ALIGNMENT_LEFT, -1, center_size, GOLD)


	var tip: = at + Vector2(0, - r * 0.865)
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2( - r * 0.038, - r * 0.1), tip + Vector2(r * 0.038, - r * 0.1)]), GOLD)
	var ball: = at + Vector2.from_angle(ball_angle) * r * ball_radius
	if rolling:
		for i in range(1, 7):
			var trail: = at + Vector2.from_angle(ball_angle + i * 0.032) * r * ball_radius
			draw_circle(trail, r * 0.016, Color(1, 0.94, 0.8, (7 - i) * 0.025))
	draw_circle(ball + Vector2(r * 0.008, r * 0.01), r * 0.025, Color(0, 0, 0, 0.5))
	draw_circle(ball, r * 0.021, Color("e3d8c3"))
	draw_circle(ball - Vector2(r * 0.006, r * 0.006), r * 0.011, Color("fffdf6"))
