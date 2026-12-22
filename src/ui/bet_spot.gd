class_name BetSpot
extends Control








const GOLD: = Color("ffc45a")
const FAINT: = Color("6a8375")
const INK: = Color("0b1a12")

var amount: = 0
var label: = ""

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func show_amount(value: int, caption: String) -> void :
	amount = value
	label = caption
	queue_redraw()

func _draw() -> void :
	var radius: = minf(size.x, size.y) * 0.34
	if radius < 12.0:
		return
	var at: = size * 0.5
	var font: = ThemeDB.fallback_font

	draw_arc(at, radius, 0.0, TAU, 72, Color(GOLD, 0.3), maxf(radius * 0.03, 1.0), true)
	draw_arc(at, radius * 0.9, 0.0, TAU, 72, Color(GOLD, 0.12), maxf(radius * 0.016, 1.0), true)
	if amount <= 0:

		if label.is_empty():
			return
		var size_empty: = maxi(int(radius * 0.26), 9)
		var width_empty: = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size_empty).x
		draw_string(font, at + Vector2( - width_empty * 0.5, size_empty * 0.36), label, 
			HORIZONTAL_ALIGNMENT_LEFT, -1, size_empty, Color(FAINT, 0.9))
		return

	var chip: = radius * 0.78
	draw_circle(at + Vector2(0.0, chip * 0.1), chip, Color(0, 0, 0, 0.35))
	draw_circle(at, chip, GOLD)
	for index in range(8):
		var angle: = index * TAU / 8.0
		draw_arc(at, chip * 0.9, angle - 0.16, angle + 0.16, 8, Color(1, 1, 1, 0.75), chip * 0.16, true)
	draw_circle(at, chip * 0.7, Color(GOLD.darkened(0.12)))
	draw_arc(at, chip * 0.7, 0.0, TAU, 48, Color(INK, 0.35), maxf(chip * 0.04, 1.0), true)
	var text: = str(amount)
	var text_size: = maxi(int(chip * 0.52), 10)
	var width: = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
	draw_string(font, at + Vector2( - width * 0.5, text_size * 0.36), text, 
		HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, INK)
