class_name PlayingCard
extends Control
















const ATLAS: = preload("res://assets/ui/casino/cards.png")

const CARD_W: = 200.0
const CARD_H: = 280.0
const RATIO: = CARD_W / CARD_H
const RANKS: = "A23456789TJQK"
const SUITS: = "shdc"

const BACK_ROW: = 4
const BACK_DARK: = 0
const BACK_RED: = 1

const SHADOW: = Color(0, 0, 0, 0.42)


var code: = ""


var face_up: = true
var back: = BACK_DARK


var _fold: = 1.0

var _slide: = Vector2.ZERO
var _tween: Tween

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)



func show_card(value: String, up: = true) -> void :
	code = value
	face_up = up
	queue_redraw()



func deal_in(from: Vector2, delay: = 0.0) -> void :
	_kill()
	_slide = from
	modulate.a = 0.0
	_tween = create_tween().set_parallel(true)
	_tween.tween_method(_set_slide, from, Vector2.ZERO, 0.34).set_delay(delay)\
	.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate:a", 1.0, 0.12).set_delay(delay)



func flip_to(value: String, delay: = 0.0) -> void :
	if face_up and code == value:
		return
	_kill()
	modulate.a = 1.0
	_tween = create_tween()
	_tween.tween_method(_set_fold, 1.0, 0.0, 0.16).set_delay(delay).set_ease(Tween.EASE_IN)
	_tween.tween_callback( func() -> void :
		code = value
		face_up = true
		queue_redraw())
	_tween.tween_method(_set_fold, 0.0, 1.0, 0.2).set_ease(Tween.EASE_OUT)

func settle() -> void :
	_kill()
	_fold = 1.0
	_slide = Vector2.ZERO
	modulate.a = 1.0
	queue_redraw()

func _kill() -> void :
	if _tween != null and _tween.is_valid():
		_tween.kill()

func _set_fold(value: float) -> void :
	_fold = value
	queue_redraw()

func _set_slide(value: Vector2) -> void :
	_slide = value
	queue_redraw()





static func region_of(value: String, dos: = BACK_DARK) -> Rect2:
	if value.length() >= 2:
		var column: = RANKS.find(value[0].to_upper())
		var row: = SUITS.find(value[1].to_lower())
		if column >= 0 and row >= 0:
			return Rect2(column * CARD_W, row * CARD_H, CARD_W, CARD_H)
	return Rect2(dos * CARD_W, BACK_ROW * CARD_H, CARD_W, CARD_H)



func _draw() -> void :
	if size.x <= 1.0 or size.y <= 1.0:
		return

	var height: = minf(size.y, size.x / RATIO)
	var width: = height * RATIO
	var at: = (size - Vector2(width, height)) * 0.5 + _slide
	var region: = region_of(code, back) if face_up and not code.is_empty()\
	else Rect2(back * CARD_W, BACK_ROW * CARD_H, CARD_W, CARD_H)

	var folded: = maxf(width * absf(_fold), 1.0)
	var rect: = Rect2(at + Vector2((width - folded) * 0.5, 0.0), Vector2(folded, height))


	var drop: = height * 0.022
	draw_texture_rect_region(ATLAS, Rect2(rect.position + Vector2(drop * 0.4, drop), rect.size), 
		region, SHADOW)
	draw_texture_rect_region(ATLAS, rect, region, Color.WHITE)
