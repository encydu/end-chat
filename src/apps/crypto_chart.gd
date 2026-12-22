extends Control

const EndChatTheme = preload("res://src/presentation/endchat_theme.gd")
const CryptoStateScript = preload("res://src/domain/crypto_state.gd")










const UP_COLOR: = EndChatTheme.GREEN
const DOWN_COLOR: = EndChatTheme.RED
const GRID_COLOR: = Color(1.0, 1.0, 1.0, 0.055)
const AXIS_COLOR: = Color(1.0, 1.0, 1.0, 0.12)
const TEXT_COLOR: = EndChatTheme.LABEL_TERTIARY
const CROSSHAIR_COLOR: = Color(1.0, 1.0, 1.0, 0.34)

const PRICE_AXIS_WIDTH: = 132.0
const TIME_AXIS_HEIGHT: = 38.0
const BODY_RATIO: = 0.62
const WICK_WIDTH: = 2.0
const MIN_BODY_HEIGHT: = 2.0
const GRID_LINES: = 5
const LABEL_FONT_SIZE: = 24
const TOOLTIP_FONT_SIZE: = 24

var candles: Array = []
var markers: Array = []
var seconds_per_candle: = 5.0
var symbol: = ""


var now_label: = "now"

var _hover_index: = -1
var _hover_position: = Vector2.ZERO

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_exited.connect(_on_mouse_exited)

func set_candles(new_candles: Array) -> void :
	candles = new_candles
	queue_redraw()



func set_markers(new_markers: Array) -> void :
	markers = new_markers
	queue_redraw()

func set_display_options(options: Dictionary) -> void :
	seconds_per_candle = float(options.get("seconds_per_candle", seconds_per_candle))
	symbol = str(options.get("symbol", symbol))
	now_label = str(options.get("now_label", now_label))
	queue_redraw()

func _gui_input(event: InputEvent) -> void :
	if event is InputEventMouseMotion:
		_hover_position = event.position
		var plot: = _plot_rect()
		if plot.size.x <= 0.0 or candles.is_empty() or not plot.has_point(event.position):
			if _hover_index != -1:
				_hover_index = -1
				queue_redraw()
			return

		var slot: = plot.size.x / float(candles.size())
		var index: = clampi(int((event.position.x - plot.position.x) / maxf(slot, 0.001)), 0, candles.size() - 1)
		if index != _hover_index:
			_hover_index = index
		queue_redraw()

func _on_mouse_exited() -> void :
	if _hover_index == -1:
		return
	_hover_index = -1
	queue_redraw()



func _draw() -> void :
	if candles.size() < 2 or size.x <= 0.0 or size.y <= 0.0:
		return

	var plot: = _plot_rect()
	if plot.size.x <= 1.0 or plot.size.y <= 1.0:
		return

	var bounds: = _price_bounds()
	var lowest: float = bounds["low"]
	var span: float = bounds["span"]

	_draw_grid(plot, lowest, span)
	_draw_candles(plot, lowest, span)
	_draw_markers(plot, lowest, span)
	_draw_last_price(plot, lowest, span)
	_draw_time_axis(plot)
	if _hover_index >= 0 and _hover_index < candles.size():
		_draw_crosshair(plot, lowest, span)

func _plot_rect() -> Rect2:
	return Rect2(
		0.0, 
		0.0, 
		maxf(size.x - PRICE_AXIS_WIDTH, 1.0), 
		maxf(size.y - TIME_AXIS_HEIGHT, 1.0)
	)

func _price_bounds() -> Dictionary:
	var lowest: = INF
	var highest: = - INF
	for candle in candles:
		if typeof(candle) != TYPE_DICTIONARY:
			continue
		lowest = minf(lowest, float(candle.get("l", 0.0)))
		highest = maxf(highest, float(candle.get("h", 0.0)))


	for marker in markers:
		if typeof(marker) != TYPE_DICTIONARY:
			continue
		var price: = float(marker.get("price", 0.0))
		if price > 0.0:
			lowest = minf(lowest, price)
			highest = maxf(highest, price)

	if lowest == INF or highest == - INF:
		return {"low": 0.0, "span": 1.0}

	var span: = maxf(highest - lowest, maxf(highest * 0.0004, 1e-06))
	lowest -= span * 0.12
	highest += span * 0.12
	return {"low": lowest, "span": highest - lowest}

func _draw_grid(plot: Rect2, lowest: float, span: float) -> void :
	var font: = _font()
	for index in range(GRID_LINES + 1):
		var ratio: = float(index) / float(GRID_LINES)
		var y: = plot.position.y + plot.size.y * ratio
		draw_line(Vector2(0.0, y), Vector2(plot.size.x, y), GRID_COLOR, 1.0)

		var label: = CryptoStateScript.format_price(_y_to_price(y, lowest, span))
		if font != null:
			draw_string(
				font, 
				Vector2(plot.size.x + 14.0, y + 7.0), 
				label, 
				HORIZONTAL_ALIGNMENT_LEFT, 
				PRICE_AXIS_WIDTH - 20.0, 
				LABEL_FONT_SIZE, 
				TEXT_COLOR
			)

	draw_line(Vector2(plot.size.x, 0.0), Vector2(plot.size.x, plot.size.y), AXIS_COLOR, 1.0)
	draw_line(Vector2(0.0, plot.size.y), Vector2(plot.size.x, plot.size.y), AXIS_COLOR, 1.0)

func _draw_candles(plot: Rect2, lowest: float, span: float) -> void :
	var slot: = plot.size.x / float(candles.size())
	var body_width: = maxf(slot * BODY_RATIO, 2.0)

	for index in range(candles.size()):
		var candle = candles[index]
		if typeof(candle) != TYPE_DICTIONARY:
			continue

		var open_price: = float(candle.get("o", 0.0))
		var close_price: = float(candle.get("c", open_price))
		var color: = UP_COLOR if close_price >= open_price else DOWN_COLOR
		var center_x: = slot * (float(index) + 0.5)

		var high_y: = _price_to_y(float(candle.get("h", open_price)), lowest, span)
		var low_y: = _price_to_y(float(candle.get("l", open_price)), lowest, span)
		draw_line(Vector2(center_x, high_y), Vector2(center_x, low_y), color, WICK_WIDTH)

		var open_y: = _price_to_y(open_price, lowest, span)
		var close_y: = _price_to_y(close_price, lowest, span)
		var body_height: = maxf(absf(close_y - open_y), MIN_BODY_HEIGHT)
		draw_rect(Rect2(center_x - body_width * 0.5, minf(open_y, close_y), body_width, body_height), color, true)

func _draw_markers(plot: Rect2, lowest: float, span: float) -> void :
	var font: = _font()
	for raw_marker in markers:
		if typeof(raw_marker) != TYPE_DICTIONARY:
			continue

		var marker: Dictionary = raw_marker
		var price: = float(marker.get("price", 0.0))
		if price <= 0.0:
			continue

		var y: = _price_to_y(price, lowest, span)
		var color: Color = marker.get("color", EndChatTheme.LABEL_SECONDARY)
		_draw_dashed_line(Vector2(0.0, y), Vector2(plot.size.x, y), color, 1.4, 12.0)

		var label: = str(marker.get("label", "")).strip_edges()
		if label.is_empty() or font == null:
			continue

		var text_width: = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_FONT_SIZE).x
		var box: = Rect2(6.0, y - 22.0, text_width + 18.0, 30.0)
		draw_rect(box, Color(color.r, color.g, color.b, 0.18), true)
		draw_string(font, Vector2(box.position.x + 9.0, y - 2.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_FONT_SIZE, color)

func _draw_last_price(plot: Rect2, lowest: float, span: float) -> void :
	var last_candle = candles[candles.size() - 1]
	if typeof(last_candle) != TYPE_DICTIONARY:
		return

	var close_price: = float(last_candle.get("c", 0.0))
	var open_price: = float(last_candle.get("o", close_price))
	var color: = UP_COLOR if close_price >= open_price else DOWN_COLOR
	var y: = _price_to_y(close_price, lowest, span)
	_draw_dashed_line(Vector2(0.0, y), Vector2(plot.size.x, y), Color(color.r, color.g, color.b, 0.55), 1.4, 14.0)

	var font: = _font()
	if font == null:
		return

	draw_rect(Rect2(plot.size.x + 2.0, y - 17.0, PRICE_AXIS_WIDTH - 6.0, 34.0), color, true)
	draw_string(
		font, 
		Vector2(plot.size.x + 14.0, y + 7.0), 
		CryptoStateScript.format_price(close_price), 
		HORIZONTAL_ALIGNMENT_LEFT, 
		PRICE_AXIS_WIDTH - 20.0, 
		LABEL_FONT_SIZE, 
		Color(0.06, 0.07, 0.08, 1.0)
	)



func _draw_time_axis(plot: Rect2) -> void :
	var font: = _font()
	if font == null:
		return

	var steps: = 6
	var slot: = plot.size.x / float(candles.size())
	for index in range(steps + 1):
		var ratio: = float(index) / float(steps)
		var x: = plot.size.x * ratio
		var candle_index: = int(ratio * float(candles.size() - 1))
		var seconds_ago: = int((candles.size() - 1 - candle_index) * seconds_per_candle)
		var label: = now_label if seconds_ago <= 0 else "-%d:%02d" % [seconds_ago / 60, seconds_ago % 60]
		var text_width: = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_FONT_SIZE).x
		draw_string(
			font, 
			Vector2(clampf(x - text_width * 0.5, 0.0, plot.size.x - text_width), plot.size.y + 26.0), 
			label, 
			HORIZONTAL_ALIGNMENT_LEFT, 
			-1, 
			LABEL_FONT_SIZE, 
			TEXT_COLOR
		)

func _draw_crosshair(plot: Rect2, lowest: float, span: float) -> void :
	var candle = candles[_hover_index]
	if typeof(candle) != TYPE_DICTIONARY:
		return

	var slot: = plot.size.x / float(candles.size())
	var x: = slot * (float(_hover_index) + 0.5)
	_draw_dashed_line(Vector2(x, 0.0), Vector2(x, plot.size.y), CROSSHAIR_COLOR, 1.0, 10.0)
	_draw_dashed_line(Vector2(0.0, _hover_position.y), Vector2(plot.size.x, _hover_position.y), CROSSHAIR_COLOR, 1.0, 10.0)

	var font: = _font()
	if font == null:
		return


	draw_rect(Rect2(plot.size.x + 2.0, _hover_position.y - 16.0, PRICE_AXIS_WIDTH - 6.0, 32.0), Color(0.16, 0.16, 0.17, 0.96), true)
	draw_string(
		font, 
		Vector2(plot.size.x + 14.0, _hover_position.y + 7.0), 
		CryptoStateScript.format_price(_y_to_price(_hover_position.y, lowest, span)), 
		HORIZONTAL_ALIGNMENT_LEFT, 
		PRICE_AXIS_WIDTH - 20.0, 
		LABEL_FONT_SIZE, 
		EndChatTheme.LABEL
	)

	var open_price: = float(candle.get("o", 0.0))
	var close_price: = float(candle.get("c", open_price))
	var lines: = [
		"O %s   H %s" % [CryptoStateScript.format_price(open_price), CryptoStateScript.format_price(float(candle.get("h", open_price)))], 
		"L %s   C %s" % [CryptoStateScript.format_price(float(candle.get("l", open_price))), CryptoStateScript.format_price(close_price)], 
		"Vol %s" % CryptoStateScript.format_compact(float(candle.get("v", 0.0))), 
	]

	var box_width: = 0.0
	for line in lines:
		box_width = maxf(box_width, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, TOOLTIP_FONT_SIZE).x)
	box_width += 28.0
	var box_height: = float(lines.size()) * 28.0 + 16.0
	var box_position: = Vector2(
		clampf(x + 16.0, 0.0, maxf(plot.size.x - box_width, 0.0)), 
		clampf(_hover_position.y - box_height - 14.0, 4.0, maxf(plot.size.y - box_height - 4.0, 4.0))
	)

	draw_rect(Rect2(box_position, Vector2(box_width, box_height)), Color(0.11, 0.11, 0.12, 0.96), true)
	draw_rect(Rect2(box_position, Vector2(box_width, box_height)), Color(1.0, 1.0, 1.0, 0.14), false, 1.0)
	var text_color: = UP_COLOR if close_price >= open_price else DOWN_COLOR
	for index in range(lines.size()):
		draw_string(
			font, 
			box_position + Vector2(14.0, 30.0 + float(index) * 28.0), 
			str(lines[index]), 
			HORIZONTAL_ALIGNMENT_LEFT, 
			-1, 
			TOOLTIP_FONT_SIZE, 
			text_color if index < 2 else TEXT_COLOR
		)

func _draw_dashed_line(from: Vector2, to: Vector2, color: Color, width: float, dash: float) -> void :
	var direction: = to - from
	var length: = direction.length()
	if length <= 0.0:
		return

	var step: = direction.normalized() * dash
	var drawn: = 0.0
	var cursor: = from
	while drawn < length:
		var segment_end: = cursor + step * 0.55
		if drawn + dash * 0.55 > length:
			segment_end = to
		draw_line(cursor, segment_end, color, width)
		cursor += step
		drawn += dash

func _price_to_y(price: float, lowest: float, span: float) -> float:
	var plot: = _plot_rect()
	return plot.position.y + plot.size.y - ((price - lowest) / maxf(span, 1e-06)) * plot.size.y

func _y_to_price(y: float, lowest: float, span: float) -> float:
	var plot: = _plot_rect()
	return lowest + ((plot.position.y + plot.size.y - y) / maxf(plot.size.y, 0.001)) * span

func _font() -> Font:
	var font: = get_theme_default_font()
	return font if font != null else ThemeDB.fallback_font
