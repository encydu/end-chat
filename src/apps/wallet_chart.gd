extends Control

const EndChatTheme = preload("res://src/presentation/endchat_theme.gd")
const WalletStateScript = preload("res://src/domain/wallet_state.gd")





const GRID_COLOR: = Color(1.0, 1.0, 1.0, 0.05)
const LABEL_FONT_SIZE: = 23
const GRID_LINES: = 4
const AXIS_WIDTH: = 150.0

var values: Array = []
var line_color: = EndChatTheme.INDIGO
var currency: = "€"

func set_values(new_values: Array, color: Color = EndChatTheme.INDIGO, new_currency: String = "€") -> void :
	values = new_values
	line_color = color
	currency = new_currency
	queue_redraw()

func _draw() -> void :
	if values.size() < 2 or size.x <= 1.0 or size.y <= 1.0:
		return

	var lowest: = INF
	var highest: = - INF
	for value in values:
		lowest = minf(lowest, float(value))
		highest = maxf(highest, float(value))
	if lowest == INF:
		return

	var span: = maxf(highest - lowest, maxf(absf(highest) * 0.02, 0.01))
	lowest -= span * 0.12
	highest += span * 0.12
	span = highest - lowest

	var plot_width: = maxf(size.x - AXIS_WIDTH, 1.0)
	var font: = get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font

	for index in range(GRID_LINES + 1):
		var ratio: = float(index) / float(GRID_LINES)
		var y: = size.y * ratio
		draw_line(Vector2(0.0, y), Vector2(plot_width, y), GRID_COLOR, 1.0)
		if font != null:
			draw_string(
				font, 
				Vector2(plot_width + 14.0, y + 7.0), 
				WalletStateScript.format_amount(lowest + span * (1.0 - ratio), currency), 
				HORIZONTAL_ALIGNMENT_LEFT, 
				AXIS_WIDTH - 18.0, 
				LABEL_FONT_SIZE, 
				EndChatTheme.LABEL_TERTIARY
			)

	var points: = PackedVector2Array()
	for index in range(values.size()):
		points.append(Vector2(
			plot_width * float(index) / float(values.size() - 1), 
			size.y - ((float(values[index]) - lowest) / span) * size.y
		))

	var polygon: = PackedVector2Array(points)
	polygon.append(Vector2(points[points.size() - 1].x, size.y))
	polygon.append(Vector2(points[0].x, size.y))
	draw_colored_polygon(polygon, Color(line_color.r, line_color.g, line_color.b, 0.18))
	draw_polyline(points, line_color, 2.6, true)
	draw_circle(points[points.size() - 1], 6.0, line_color)
