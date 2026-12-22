class_name CardRow
extends Control












const PlayingCardScript = preload("res://src/ui/playing_card.gd")





const SPREAD: = 0.76

const GAP: = 0.07

const FROM: = Vector2(240.0, -190.0)

var card_height: = 150.0
var dark_back: = true

var _shown: Array[String] = []
var _cards: Array[PlayingCard] = []

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_layout)

func card_width() -> float:
	return card_height * PlayingCardScript.RATIO



func set_card_height(value: float) -> void :
	if is_equal_approx(card_height, value):
		return
	card_height = value
	_layout()


func spread_width(count: int) -> float:
	if count <= 0:
		return 0.0
	return card_width() * (1.0 + SPREAD * (count - 1))




func show_hand(codes: Array, hidden: = 0, animate: = true) -> void :
	var wanted: Array[String] = []
	for code in codes:
		wanted.append(str(code))
	for i in range(hidden):
		wanted.append("")



	if wanted.size() < _shown.size() or _diverges(wanted):
		_reset()

	var delay: = 0.0
	for index in wanted.size():
		var code: = wanted[index]
		if index < _cards.size():
			var card: PlayingCard = _cards[index]

			if _shown[index].is_empty() and not code.is_empty():
				if animate:
					card.flip_to(code)
				else:
					card.show_card(code, true)
			_shown[index] = code
			continue
		var fresh: = PlayingCardScript.new()
		fresh.back = PlayingCardScript.BACK_DARK if dark_back else PlayingCardScript.BACK_RED
		fresh.show_card(code, not code.is_empty())
		add_child(fresh)
		_cards.append(fresh)
		_shown.append(code)
		if animate:
			fresh.deal_in(FROM * (card_height / 150.0), delay)
			delay += 0.16
		else:
			fresh.settle()
	_layout()

func clear_hand() -> void :
	_reset()
	_layout()

func count() -> int:
	return _cards.size()



func _diverges(wanted: Array[String]) -> bool:
	for index in _shown.size():
		if _shown[index].is_empty():
			continue
		if index >= wanted.size() or wanted[index] != _shown[index]:
			return true
	return false

func _reset() -> void :
	for card in _cards:
		if is_instance_valid(card):
			card.queue_free()
	_cards.clear()
	_shown.clear()

func _layout() -> void :
	custom_minimum_size.y = card_height
	if _cards.is_empty():
		return
	var width: = card_width()
	var count: = _cards.size()


	var step: = width * (1.0 + GAP)
	if width + step * (count - 1) > size.x:
		step = width * SPREAD
	var total: = width + step * (count - 1)
	if total > size.x and count > 1:
		step = maxf((size.x - width) / float(count - 1), width * 0.18)
		total = width + step * (count - 1)
	var left: = maxf((size.x - total) * 0.5, 0.0)
	for index in _cards.size():
		var card: PlayingCard = _cards[index]
		card.position = Vector2(left + step * index, 0.0)
		card.size = Vector2(width, card_height)
