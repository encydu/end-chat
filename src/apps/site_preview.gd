extends Control











const FreelanceDataScript = preload("res://src/domain/freelance_data.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")

const PAPER: = Color(0.973, 0.976, 0.984, 1.0)
const INK: = Color(0.157, 0.169, 0.204, 1.0)
const MUTED: = Color(0.702, 0.718, 0.753, 1.0)
const SHADE: = Color(0.898, 0.906, 0.925, 1.0)

const HEADER_SHARE: = 0.21
const FOOTER_SHARE: = 0.2

var category_id: = "restaurant": set = _set_category
var header_id: = "": set = _set_header
var section_id: = "": set = _set_section
var footer_id: = "": set = _set_footer
var logo_id: = "": set = _set_logo
var color_1: = Color(0.3, 0.4, 0.9, 1.0): set = _set_color_1
var color_2: = Color(0.9, 0.4, 0.3, 1.0): set = _set_color_2
var company: = "": set = _set_company

var focus: = "": set = _set_focus

var _box: StyleBoxFlat = StyleBoxFlat.new()

func _set_category(value: String) -> void :
	if category_id == value:
		return
	category_id = value
	queue_redraw()

func _set_header(value: String) -> void :
	if header_id == value:
		return
	header_id = value
	queue_redraw()

func _set_section(value: String) -> void :
	if section_id == value:
		return
	section_id = value
	queue_redraw()

func _set_footer(value: String) -> void :
	if footer_id == value:
		return
	footer_id = value
	queue_redraw()

func _set_logo(value: String) -> void :
	if logo_id == value:
		return
	logo_id = value
	queue_redraw()

func _set_color_1(value: Color) -> void :
	if color_1 == value:
		return
	color_1 = value
	queue_redraw()

func _set_color_2(value: Color) -> void :
	if color_2 == value:
		return
	color_2 = value
	queue_redraw()

func _set_company(value: String) -> void :
	if company == value:
		return
	company = value
	queue_redraw()

func _set_focus(value: String) -> void :
	if focus == value:
		return
	focus = value
	queue_redraw()

func configure(build: Dictionary, category: String) -> void :
	category_id = category
	header_id = str(build.get("header", ""))
	section_id = str(build.get("section", ""))
	footer_id = str(build.get("footer", ""))
	logo_id = str(build.get("logo", ""))
	var first: = str(build.get("color_1", ""))
	var second: = str(build.get("color_2", ""))
	color_1 = FreelanceDataScript.color_of(first) if not first.is_empty() else MUTED
	color_2 = FreelanceDataScript.color_of(second) if not second.is_empty() else SHADE



func _draw() -> void :
	var page: = Rect2(Vector2.ZERO, size)
	if page.size.x < 8.0 or page.size.y < 8.0:
		return

	_fill_round(page, PAPER, 8.0)

	match focus:
		"header":
			_draw_header(page)
			return
		"section":
			_draw_section(page)
			return
		"footer":
			_draw_footer(page)
			return
		"logo":
			_draw_logo_tile(page)
			return

	var header_height: = page.size.y * HEADER_SHARE
	var footer_height: = page.size.y * FOOTER_SHARE
	_draw_header(Rect2(page.position, Vector2(page.size.x, header_height)))
	_draw_section(Rect2(
		page.position + Vector2(0.0, header_height), 
		Vector2(page.size.x, page.size.y - header_height - footer_height)
	))
	_draw_footer(Rect2(
		page.position + Vector2(0.0, page.size.y - footer_height), 
		Vector2(page.size.x, footer_height)
	))



func _fill_round(rect: Rect2, color: Color, radius: float) -> void :
	_box.bg_color = color
	_box.set_corner_radius_all(int(maxf(0.0, radius)))
	_box.border_width_left = 0
	_box.border_width_right = 0
	_box.border_width_top = 0
	_box.border_width_bottom = 0
	draw_style_box(_box, rect)

func _bar(rect: Rect2, color: Color) -> void :
	draw_rect(rect, color, true)



func _gradient(rect: Rect2, top: Color, bottom: Color, steps: int = 14) -> void :
	var band: = rect.size.y / float(maxi(steps, 1))
	for index in range(steps):
		var t: = float(index) / float(maxi(steps - 1, 1))
		draw_rect(
			Rect2(rect.position + Vector2(0.0, band * index), Vector2(rect.size.x, band + 1.0)), 
			top.lerp(bottom, t), 
			true
		)

func _shade(color: Color, amount: float) -> Color:
	return color.lerp(Color(0.04, 0.05, 0.07, 1.0), amount)

func _lift(color: Color, amount: float) -> Color:
	return color.lerp(Color(1.0, 1.0, 1.0, 1.0), amount)



func _on_color(color: Color, alpha: float = 0.9) -> Color:
	var luma: = color.r * 0.299 + color.g * 0.587 + color.b * 0.114
	if luma > 0.62:
		return Color(0.09, 0.1, 0.13, alpha)
	return Color(1.0, 1.0, 1.0, alpha)

func _kind_of(slot: String, component_id: String, fallback: String) -> String:
	if component_id.is_empty():
		return ""
	var entry: = FreelanceDataScript.component(category_id, slot, component_id)
	if entry.is_empty():
		return fallback
	return str(entry.get("kind", fallback))

func _text(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)



func _slot_placeholder(slot: String) -> String:
	match slot:
		"header":
			return _text("studio.slot_header", "Header")
		"section":
			return _text("studio.slot_section", "Main section")
		"footer":
			return _text("studio.slot_footer", "Footer")
		"logo":
			return _text("studio.slot_logo", "Logo")
	return slot

func _placeholder(rect: Rect2, label: String) -> void :
	_fill_round(rect.grow(-2.0), Color(0.906, 0.914, 0.933, 1.0), 6.0)
	var font: = get_theme_default_font()
	if font == null or rect.size.y < 26.0:
		return
	var font_size: = int(clampf(rect.size.y * 0.18, 10.0, 15.0))
	var text_size: = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
	draw_string(
		font, 
		rect.position + Vector2((rect.size.x - text_size.x) * 0.5, (rect.size.y + text_size.y * 0.6) * 0.5), 
		label, 
		HORIZONTAL_ALIGNMENT_LEFT, 
		-1.0, 
		font_size, 
		Color(0.541, 0.557, 0.596, 1.0)
	)



func _draw_header(rect: Rect2) -> void :
	var kind: = _kind_of("header", header_id, "split")
	if kind.is_empty():
		_placeholder(rect, _slot_placeholder("header"))
		return

	var pad: = rect.size.y * 0.24
	var mark: = rect.size.y * 0.34
	var ink: = _on_color(color_1)

	match kind:
		"split":
			_bar(rect, color_1)
			_draw_mini_logo(Rect2(rect.position + Vector2(pad, (rect.size.y - mark) * 0.5), Vector2(mark, mark)), ink)
			_nav_bars(rect, ink, false)
		"centered":
			_bar(rect, color_1)
			_draw_mini_logo(Rect2(
				rect.position + Vector2((rect.size.x - mark) * 0.5, rect.size.y * 0.16), 
				Vector2(mark, mark)
			), ink)
			_nav_bars(rect, ink, true)
		"banner":
			_gradient(rect, color_1, _shade(color_1, 0.35))
			var title: = Rect2(
				rect.position + Vector2(rect.size.x * 0.18, rect.size.y * 0.3), 
				Vector2(rect.size.x * 0.42, rect.size.y * 0.16)
			)
			_fill_round(title, _on_color(color_1, 0.92), 3.0)
			_fill_round(Rect2(
				rect.position + Vector2(rect.size.x * 0.18, rect.size.y * 0.56), 
				Vector2(rect.size.x * 0.26, rect.size.y * 0.1)
			), _on_color(color_1, 0.45), 3.0)
			_fill_round(Rect2(
				rect.position + Vector2(rect.size.x * 0.66, rect.size.y * 0.36), 
				Vector2(rect.size.x * 0.18, rect.size.y * 0.26)
			), color_2, 5.0)
		"stacked":
			var strip: = Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.3))
			_bar(strip, color_2)
			_fill_round(Rect2(
				strip.position + Vector2(rect.size.x * 0.35, strip.size.y * 0.35), 
				Vector2(rect.size.x * 0.3, strip.size.y * 0.3)
			), _on_color(color_2, 0.75), 2.0)
			var main: = Rect2(rect.position + Vector2(0.0, strip.size.y), Vector2(rect.size.x, rect.size.y - strip.size.y))
			_bar(main, color_1)
			_draw_mini_logo(Rect2(
				main.position + Vector2(pad, (main.size.y - mark * 0.8) * 0.5), 
				Vector2(mark * 0.8, mark * 0.8)
			), ink)
			_nav_bars(main, ink, false)
		"minimal":
			_bar(rect, PAPER)
			_draw_mini_logo(Rect2(rect.position + Vector2(pad, (rect.size.y - mark) * 0.5), Vector2(mark, mark)), INK)
			_nav_bars(rect, MUTED, false)
			_bar(Rect2(rect.position + Vector2(0.0, rect.size.y - 2.0), Vector2(rect.size.x, 2.0)), color_1)
		"overlay":
			_gradient(rect, color_1, color_2)
			_bar(rect, Color(0.0, 0.0, 0.0, 0.18))
			_draw_mini_logo(Rect2(rect.position + Vector2(pad, rect.size.y * 0.16), Vector2(mark, mark)), Color(1, 1, 1, 0.95))
			_nav_bars(rect, Color(1, 1, 1, 0.85), false)
		_:
			_bar(rect, color_1)
			_nav_bars(rect, ink, false)

func _nav_bars(rect: Rect2, color: Color, centered: bool) -> void :
	var count: = 4 if centered else 3
	var width: = rect.size.x * (0.075 if centered else 0.085)
	var height: = maxf(rect.size.y * 0.09, 2.0)
	var gap: = width * 0.4
	var total: = count * width + (count - 1) * gap
	var y: = rect.position.y + (rect.size.y * 0.72 if centered else (rect.size.y - height) * 0.5)
	var x: = rect.position.x + ((rect.size.x - total) * 0.5 if centered else rect.size.x - total - rect.size.x * 0.05)
	for index in range(count):
		_fill_round(Rect2(Vector2(x + index * (width + gap), y), Vector2(width, height)), color, 2.0)



func _draw_section(rect: Rect2) -> void :
	var kind: = _kind_of("section", section_id, "grid")
	if kind.is_empty():
		_placeholder(rect, _slot_placeholder("section"))
		return

	_bar(rect, PAPER)
	var inner: = rect.grow( - rect.size.y * 0.09)

	match kind:
		"grid":
			_draw_card_grid(inner, 3, 2)
		"hero":
			_draw_hero(inner)
		"list":
			_draw_rows(inner, 3)
		"gallery":
			_draw_mosaic(inner)
		"columns":
			_draw_columns(inner)
		"carousel":
			_draw_carousel(inner)
		"table":
			_draw_table(inner)
		_:
			_draw_card_grid(inner, 3, 2)

func _draw_card_grid(rect: Rect2, cols: int, rows: int) -> void :
	var gap: = rect.size.x * 0.025
	var card_w: = (rect.size.x - gap * (cols - 1)) / float(cols)
	var card_h: = (rect.size.y - gap * (rows - 1)) / float(rows)
	for row in range(rows):
		for col in range(cols):
			var card: = Rect2(
				rect.position + Vector2(col * (card_w + gap), row * (card_h + gap)), 
				Vector2(card_w, card_h)
			)
			_fill_round(card, Color(1, 1, 1, 1), 5.0)
			var band: = Rect2(card.position, Vector2(card.size.x, card.size.y * 0.52))
			_fill_round(band, _lift(color_1, 0.12 + 0.06 * ((row + col) % 3)), 5.0)
			_fill_round(Rect2(card.position + Vector2(card.size.x * 0.5, card.size.y * 0.52), Vector2(card.size.x * 0.42, card.size.y * 0.12)), SHADE, 2.0)
			_fill_round(Rect2(card.position + Vector2(card.size.x * 0.08, card.size.y * 0.66), Vector2(card.size.x * 0.56, card.size.y * 0.11)), INK, 2.0)
			_fill_round(Rect2(card.position + Vector2(card.size.x * 0.08, card.size.y * 0.82), Vector2(card.size.x * 0.34, card.size.y * 0.09)), MUTED, 2.0)

func _draw_hero(rect: Rect2) -> void :
	var left: = Rect2(rect.position, Vector2(rect.size.x * 0.46, rect.size.y))
	var right: = Rect2(rect.position + Vector2(rect.size.x * 0.52, 0.0), Vector2(rect.size.x * 0.48, rect.size.y))
	_gradient(right, _lift(color_1, 0.06), _shade(color_1, 0.28))
	_fill_round(Rect2(left.position + Vector2(0.0, rect.size.y * 0.12), Vector2(left.size.x * 0.86, rect.size.y * 0.16)), INK, 3.0)
	_fill_round(Rect2(left.position + Vector2(0.0, rect.size.y * 0.34), Vector2(left.size.x * 0.96, rect.size.y * 0.08)), MUTED, 2.0)
	_fill_round(Rect2(left.position + Vector2(0.0, rect.size.y * 0.47), Vector2(left.size.x * 0.78, rect.size.y * 0.08)), MUTED, 2.0)
	_fill_round(Rect2(left.position + Vector2(0.0, rect.size.y * 0.68), Vector2(left.size.x * 0.42, rect.size.y * 0.17)), color_2, 5.0)

func _draw_rows(rect: Rect2, count: int) -> void :
	var gap: = rect.size.y * 0.06
	var row_h: = (rect.size.y - gap * (count - 1)) / float(count)
	for index in range(count):
		var row: = Rect2(rect.position + Vector2(0.0, index * (row_h + gap)), Vector2(rect.size.x, row_h))
		_fill_round(row, Color(1, 1, 1, 1), 4.0)
		_fill_round(Rect2(row.position + Vector2(row_h * 0.14, row_h * 0.14), Vector2(row_h * 0.72, row_h * 0.72)), _lift(color_1, 0.1), 4.0)
		_fill_round(Rect2(row.position + Vector2(row_h * 1.05, row_h * 0.24), Vector2(rect.size.x * 0.4, row_h * 0.18)), INK, 2.0)
		_fill_round(Rect2(row.position + Vector2(row_h * 1.05, row_h * 0.56), Vector2(rect.size.x * 0.26, row_h * 0.14)), MUTED, 2.0)
		_fill_round(Rect2(row.position + Vector2(rect.size.x - row_h * 1.5, row_h * 0.34), Vector2(row_h * 1.2, row_h * 0.32)), color_2, 3.0)

func _draw_mosaic(rect: Rect2) -> void :
	var gap: = rect.size.x * 0.02
	var big: = Rect2(rect.position, Vector2(rect.size.x * 0.52, rect.size.y))
	_gradient(big, _lift(color_1, 0.05), _shade(color_1, 0.3))
	var cell_w: = (rect.size.x * 0.48 - gap * 2.0) * 0.5
	var cell_h: = (rect.size.y - gap) * 0.5
	for index in range(4):
		var col: = index % 2
		var row: = index / 2
		var cell: = Rect2(
			rect.position + Vector2(rect.size.x * 0.52 + gap + col * (cell_w + gap), row * (cell_h + gap)), 
			Vector2(cell_w, cell_h)
		)
		_fill_round(cell, _lift(color_2 if index % 2 == 0 else color_1, 0.1 + 0.1 * row), 4.0)

func _draw_columns(rect: Rect2) -> void :
	var gap: = rect.size.x * 0.04
	var col_w: = (rect.size.x - gap * 2.0) / 3.0
	for index in range(3):
		var col: = Rect2(rect.position + Vector2(index * (col_w + gap), 0.0), Vector2(col_w, rect.size.y))
		var radius: = minf(col_w, rect.size.y) * 0.17
		draw_circle(col.position + Vector2(col_w * 0.5, rect.size.y * 0.22), radius, color_2)
		_fill_round(Rect2(col.position + Vector2(col_w * 0.16, rect.size.y * 0.48), Vector2(col_w * 0.68, rect.size.y * 0.1)), INK, 2.0)
		_fill_round(Rect2(col.position + Vector2(col_w * 0.08, rect.size.y * 0.65), Vector2(col_w * 0.84, rect.size.y * 0.08)), MUTED, 2.0)
		_fill_round(Rect2(col.position + Vector2(col_w * 0.2, rect.size.y * 0.79), Vector2(col_w * 0.6, rect.size.y * 0.08)), MUTED, 2.0)

func _draw_carousel(rect: Rect2) -> void :
	var stage: = Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.78))
	_gradient(stage, _lift(color_1, 0.08), _shade(color_1, 0.3))
	_fill_round(Rect2(stage.position + Vector2(stage.size.x * 0.1, stage.size.y * 0.36), Vector2(stage.size.x * 0.34, stage.size.y * 0.16)), _on_color(color_1, 0.9), 3.0)
	_fill_round(Rect2(stage.position + Vector2(stage.size.x * 0.1, stage.size.y * 0.6), Vector2(stage.size.x * 0.2, stage.size.y * 0.12)), color_2, 3.0)
	var dots: = 4
	var radius: = minf(rect.size.y * 0.06, 5.0)
	var span: = radius * 6.0
	for index in range(dots):
		var centre: = rect.position + Vector2(
			(rect.size.x - span * (dots - 1)) * 0.5 + index * span, 
			rect.size.y * 0.9
		)
		draw_circle(centre, radius, color_2 if index == 1 else SHADE)

func _draw_table(rect: Rect2) -> void :
	var head: = Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.2))
	_fill_round(head, color_1, 4.0)
	var ink: = _on_color(color_1, 0.85)
	for index in range(4):
		_fill_round(Rect2(
			head.position + Vector2(rect.size.x * (0.06 + index * 0.24), head.size.y * 0.36), 
			Vector2(rect.size.x * 0.14, head.size.y * 0.28)
		), ink, 2.0)
	var rows: = 3
	var row_h: = (rect.size.y - head.size.y) / float(rows)
	for row in range(rows):
		var line: = Rect2(rect.position + Vector2(0.0, head.size.y + row * row_h), Vector2(rect.size.x, row_h))
		if row % 2 == 0:
			_bar(line, Color(1, 1, 1, 1))
		for index in range(4):
			var cell_color: = color_2 if index == 3 else MUTED
			_fill_round(Rect2(
				line.position + Vector2(rect.size.x * (0.06 + index * 0.24), row_h * 0.4), 
				Vector2(rect.size.x * (0.1 if index == 3 else 0.15), row_h * 0.2)
			), cell_color, 2.0)



func _draw_footer(rect: Rect2) -> void :
	var kind: = _kind_of("footer", footer_id, "columns")
	if kind.is_empty():
		_placeholder(rect, _slot_placeholder("footer"))
		return

	match kind:
		"columns":
			var base: = _shade(color_1, 0.55)
			_bar(rect, base)
			var ink: = _on_color(base, 0.6)
			for index in range(4):
				var x: = rect.position.x + rect.size.x * (0.07 + index * 0.23)
				_fill_round(Rect2(Vector2(x, rect.position.y + rect.size.y * 0.2), Vector2(rect.size.x * 0.11, rect.size.y * 0.11)), _on_color(base, 0.9), 2.0)
				for line in range(2):
					_fill_round(Rect2(Vector2(x, rect.position.y + rect.size.y * (0.45 + line * 0.2)), Vector2(rect.size.x * 0.15, rect.size.y * 0.09)), ink, 2.0)
		"minimal":
			_bar(rect, PAPER)
			_bar(Rect2(rect.position, Vector2(rect.size.x, 1.0)), SHADE)
			_fill_round(Rect2(
				rect.position + Vector2(rect.size.x * 0.35, rect.size.y * 0.45), 
				Vector2(rect.size.x * 0.3, rect.size.y * 0.12)
			), MUTED, 2.0)
		"newsletter":
			_bar(rect, color_1)
			_fill_round(Rect2(
				rect.position + Vector2(rect.size.x * 0.12, rect.size.y * 0.34), 
				Vector2(rect.size.x * 0.45, rect.size.y * 0.3)
			), Color(1, 1, 1, 0.94), 5.0)
			_fill_round(Rect2(
				rect.position + Vector2(rect.size.x * 0.6, rect.size.y * 0.34), 
				Vector2(rect.size.x * 0.22, rect.size.y * 0.3)
			), color_2, 5.0)
		"social":
			var dark: = _shade(color_1, 0.62)
			_bar(rect, dark)
			_draw_mini_logo(Rect2(
				rect.position + Vector2((rect.size.x - rect.size.y * 0.34) * 0.5, rect.size.y * 0.16), 
				Vector2(rect.size.y * 0.34, rect.size.y * 0.34)
			), _on_color(dark, 0.95))
			var radius: = rect.size.y * 0.09
			var span: = radius * 3.4
			for index in range(4):
				draw_circle(
					rect.position + Vector2((rect.size.x - span * 3.0) * 0.5 + index * span, rect.size.y * 0.74), 
					radius, 
					color_2
				)
		"map":
			var block: = Rect2(rect.position, Vector2(rect.size.x * 0.46, rect.size.y))
			_bar(block, _lift(color_1, 0.68))
			for index in range(3):
				_bar(Rect2(block.position + Vector2(0.0, block.size.y * (0.25 + index * 0.25)), Vector2(block.size.x, 1.0)), _shade(color_1, 0.1))
			var pin: = block.position + block.size * Vector2(0.55, 0.45)
			draw_circle(pin, minf(block.size.y * 0.14, 9.0), color_2)
			_bar(rect.grow(0.0), Color(0, 0, 0, 0.0))
			for index in range(3):
				_fill_round(Rect2(
					rect.position + Vector2(rect.size.x * 0.54, rect.size.y * (0.24 + index * 0.22)), 
					Vector2(rect.size.x * (0.36 - index * 0.08), rect.size.y * 0.1)
				), MUTED if index > 0 else INK, 2.0)
		"big":
			var deep: = _shade(color_1, 0.68)
			_bar(rect, deep)
			_fill_round(Rect2(
				rect.position + Vector2(rect.size.x * 0.06, rect.size.y * 0.2), 
				Vector2(rect.size.x * 0.5, rect.size.y * 0.42)
			), _on_color(deep, 0.22), 6.0)
			for index in range(3):
				_fill_round(Rect2(
					rect.position + Vector2(rect.size.x * (0.64 + index * 0.11), rect.size.y * 0.3), 
					Vector2(rect.size.x * 0.08, rect.size.y * 0.1)
				), _on_color(deep, 0.55), 2.0)
		_:
			_bar(rect, _shade(color_1, 0.55))













const LOGO_FILL: = 0.86

func _draw_logo_tile(rect: Rect2) -> void :
	if logo_id.is_empty():
		_placeholder(rect, _slot_placeholder("logo"))
		return


	_bar(rect, PAPER)
	_fill_round(rect.grow( - rect.size.y * 0.06), _lift(color_1, 0.93), rect.size.y * 0.06)
	var side: = minf(rect.size.x, rect.size.y) * 0.58
	_draw_logo(Rect2(rect.position + (rect.size - Vector2(side, side)) * 0.5, Vector2(side, side)))




func _draw_mini_logo(rect: Rect2, tint: Color) -> void :
	var entry: = FreelanceDataScript.component(category_id, "logo", logo_id)
	var shape: = str(entry.get("shape", "circle")) if not entry.is_empty() else "circle"
	_draw_shape(rect, shape, tint, false)

func _draw_logo(rect: Rect2) -> void :
	var entry: = FreelanceDataScript.component(category_id, "logo", logo_id)
	var shape: = str(entry.get("shape", "circle")) if not entry.is_empty() else "circle"
	var mark: = str(entry.get("mark", "dot")) if not entry.is_empty() else "dot"




	var centre: = rect.position + rect.size * 0.5
	var radius: = minf(rect.size.x, rect.size.y) * 0.5
	_draw_shape(
		Rect2(rect.position + Vector2(0.0, radius * 0.08), rect.size), 
		shape, 
		Color(0.05, 0.06, 0.09, 0.16), 
		false
	)

	_draw_shape(rect, shape, color_1, true)




	var ink: = color_2 if _contrast(color_1, color_2) > 0.22 else _on_color(color_1, 1.0)
	var inner: = rect
	if shape == "ring":
		inner = Rect2(centre - rect.size * 0.29, rect.size * 0.58)
	elif shape == "wave":


		inner = Rect2(centre - rect.size * Vector2(0.26, 0.2), rect.size * Vector2(0.52, 0.4))
	_draw_mark(inner, mark, ink)



func _contrast(a: Color, b: Color) -> float:
	var luma_a: = a.r * 0.299 + a.g * 0.587 + a.b * 0.114
	var luma_b: = b.r * 0.299 + b.g * 0.587 + b.b * 0.114
	return absf(luma_a - luma_b)



func _draw_shape(rect: Rect2, shape: String, tint: Color, rich: bool = false) -> void :
	var centre: = rect.position + rect.size * 0.5
	var radius: = minf(rect.size.x, rect.size.y) * 0.5
	var top: = _lift(tint, 0.16) if rich else tint
	var bottom: = _shade(tint, 0.18) if rich else tint

	match shape:
		"circle":
			if rich:
				_draw_disc_gradient(centre, radius, top, bottom)
			else:
				draw_circle(centre, radius, tint)
		"ring":
			var thickness: = radius * 0.3
			draw_arc(centre, radius - thickness * 0.5, 0.0, TAU, 72, tint, thickness, true)
			if rich:
				draw_arc(centre, radius - thickness * 0.5, PI * 1.15, PI * 1.85, 32, _lift(tint, 0.3), thickness * 0.34, true)
		"square":
			if rich:
				_gradient_round(rect, top, bottom, radius * 0.3)
			else:
				_fill_round(rect, tint, radius * 0.3)
		"diamond":
			_draw_polygon_shape(_diamond_points(centre, radius), tint, rich, top, bottom)
		"hex":
			_draw_polygon_shape(_regular_points(centre, radius, 6, - PI * 0.5), tint, rich, top, bottom)
		"shield":
			_draw_polygon_shape(_shield_points(centre, radius), tint, rich, top, bottom)
		"wave":
			_draw_polygon_shape(_ribbon_points(centre, radius), tint, rich, top, bottom)
		_:
			draw_circle(centre, radius, tint)




func _draw_disc_gradient(centre: Vector2, radius: float, top: Color, bottom: Color) -> void :
	draw_circle(centre, radius, bottom)
	var steps: = 26
	for index in range(steps):
		var t: = float(index) / float(steps - 1)
		draw_circle(
			centre - Vector2(0.0, radius * 0.12 * t), 
			radius * (1.0 - t * 0.34), 
			bottom.lerp(top, t)
		)

func _gradient_round(rect: Rect2, top: Color, bottom: Color, radius: float) -> void :
	_fill_round(rect, bottom, radius)
	_fill_round(
		Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.55)), 
		top, 
		radius
	)
	_fill_round(
		Rect2(rect.position + Vector2(0.0, rect.size.y * 0.42), Vector2(rect.size.x, rect.size.y * 0.3)), 
		top.lerp(bottom, 0.6), 
		0.0
	)

func _draw_polygon_shape(points: PackedVector2Array, tint: Color, rich: bool, top: Color, bottom: Color) -> void :
	if rich:
		draw_colored_polygon(points, bottom)


		var lit: = PackedVector2Array()
		var centre_y: = 0.0
		for point in points: centre_y += point.y
		centre_y /= float(points.size())
		for point in points:
			lit.append(Vector2(point.x, minf(point.y, centre_y)))
		draw_colored_polygon(lit, top)
	else:
		draw_colored_polygon(points, tint)

func _regular_points(centre: Vector2, radius: float, sides: int, offset: float) -> PackedVector2Array:
	var points: = PackedVector2Array()
	for index in range(sides):
		var angle: = TAU * index / float(sides) + offset
		points.append(centre + Vector2(cos(angle), sin(angle)) * radius)
	return points

func _diamond_points(centre: Vector2, radius: float) -> PackedVector2Array:
	return PackedVector2Array([
		centre + Vector2(0.0, - radius), 
		centre + Vector2(radius * 0.82, 0.0), 
		centre + Vector2(0.0, radius), 
		centre + Vector2( - radius * 0.82, 0.0), 
	])



func _shield_points(centre: Vector2, radius: float) -> PackedVector2Array:
	var points: = PackedVector2Array([
		centre + Vector2( - radius * 0.82, - radius * 0.92), 
		centre + Vector2(radius * 0.82, - radius * 0.92), 
		centre + Vector2(radius * 0.82, radius * 0.1), 
	])
	var steps: = 14
	for index in range(steps + 1):
		var t: = float(index) / float(steps)
		var angle: = lerpf(0.0, PI, t)
		points.append(centre + Vector2(
			cos(angle) * radius * 0.82, 
			radius * 0.1 + sin(angle) * radius * 0.9
		))
	points.append(centre + Vector2( - radius * 0.82, radius * 0.1))
	return points



func _ribbon_points(centre: Vector2, radius: float) -> PackedVector2Array:
	var points: = PackedVector2Array()
	var steps: = 40
	var amplitude: = radius * 0.34
	var thickness: = radius * 0.44
	for index in range(steps + 1):
		var t: = float(index) / float(steps)
		points.append(centre + Vector2(
			lerpf( - radius, radius, t), 
			sin(t * TAU - PI * 0.5) * amplitude - thickness * 0.5
		))
	for index in range(steps, -1, -1):
		var t2: = float(index) / float(steps)
		points.append(centre + Vector2(
			lerpf( - radius, radius, t2), 
			sin(t2 * TAU - PI * 0.5) * amplitude + thickness * 0.5
		))
	return points





func _draw_mark(rect: Rect2, mark: String, tint: Color) -> void :
	var centre: = rect.position + rect.size * 0.5
	var radius: = minf(rect.size.x, rect.size.y) * 0.5
	var thick: = maxf(radius * 0.15, 1.5)

	match mark:
		"dot":
			draw_circle(centre, radius * 0.27, tint)
			draw_arc(centre, radius * 0.44, 0.0, TAU, 40, tint, thick * 0.5, true)
		"cross":
			draw_line(centre - Vector2(radius * 0.44, 0.0), centre + Vector2(radius * 0.44, 0.0), tint, thick, true)
			draw_line(centre - Vector2(0.0, radius * 0.44), centre + Vector2(0.0, radius * 0.44), tint, thick, true)
			draw_circle(centre, thick * 0.9, tint)
		"grid":

			var cell: = radius * 0.28
			for row in range(2):
				for col in range(2):
					_fill_round(Rect2(
						centre + Vector2( - cell * 1.1 + col * cell * 1.25, - cell * 1.1 + row * cell * 1.25), 
						Vector2(cell, cell)
					), tint, cell * 0.28)


			for side in range(4):
				var angle: = TAU * side / 4.0 + PI * 0.25
				var direction: = Vector2(cos(angle), sin(angle))
				draw_line(
					centre + direction * radius * 0.5, 
					centre + direction * radius * 0.68, 
					Color(tint, 0.6), 
					thick * 0.45, 
					true
				)
		"bar":
			for index in range(3):
				var width: = radius * (0.86 - index * 0.22)
				_fill_round(Rect2(
					centre + Vector2( - width * 0.5, radius * (-0.4 + index * 0.28)), 
					Vector2(width, thick * 1.1)
				), Color(tint, 1.0 - index * 0.22), thick * 0.5)
		"wave":
			for band in range(2):
				var points: = PackedVector2Array()
				for index in range(25):
					var t: = float(index) / 24.0
					points.append(centre + Vector2(
						lerpf( - radius * 0.52, radius * 0.52, t), 
						sin(t * TAU) * radius * 0.2 + radius * (band * 0.26 - 0.13)
					))
				draw_polyline(points, Color(tint, 1.0 - band * 0.35), thick * 0.8, true)
		"leaf":

			var leaf: = PackedVector2Array()
			var steps: = 16
			for index in range(steps + 1):
				var t: = float(index) / float(steps)
				leaf.append(centre + Vector2(sin(t * PI) * radius * 0.34, lerpf( - radius * 0.5, radius * 0.5, t)))
			for index in range(steps, -1, -1):
				var t2: = float(index) / float(steps)
				leaf.append(centre + Vector2( - sin(t2 * PI) * radius * 0.34, lerpf( - radius * 0.5, radius * 0.5, t2)))
			draw_colored_polygon(leaf, tint)
			draw_line(centre + Vector2(0.0, - radius * 0.42), centre + Vector2(0.0, radius * 0.46), Color(0, 0, 0, 0.18), thick * 0.5, true)
		"note":
			var head: = centre + Vector2( - radius * 0.18, radius * 0.3)
			draw_circle(head, radius * 0.21, tint)
			draw_line(head + Vector2(radius * 0.19, 0.0), head + Vector2(radius * 0.19, - radius * 0.72), tint, thick * 0.85, true)
			draw_colored_polygon(PackedVector2Array([
				head + Vector2(radius * 0.19, - radius * 0.72), 
				head + Vector2(radius * 0.56, - radius * 0.6), 
				head + Vector2(radius * 0.56, - radius * 0.42), 
				head + Vector2(radius * 0.19, - radius * 0.54), 
			]), tint)
		"heart":
			var heart: = PackedVector2Array()
			var steps2: = 40
			for index in range(steps2 + 1):
				var t: = float(index) / float(steps2) * TAU

				var x: = 16.0 * pow(sin(t), 3.0)
				var y: = 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
				heart.append(centre + Vector2(x, - y) * (radius * 0.033))
			draw_colored_polygon(heart, tint)
		"key":
			draw_arc(centre + Vector2(0.0, - radius * 0.3), radius * 0.22, 0.0, TAU, 32, tint, thick * 0.9, true)
			draw_line(centre + Vector2(0.0, - radius * 0.1), centre + Vector2(0.0, radius * 0.52), tint, thick * 0.9, true)
			draw_line(centre + Vector2(0.0, radius * 0.22), centre + Vector2(radius * 0.26, radius * 0.22), tint, thick * 0.7, true)
			draw_line(centre + Vector2(0.0, radius * 0.42), centre + Vector2(radius * 0.19, radius * 0.42), tint, thick * 0.7, true)
		"roof":
			draw_colored_polygon(PackedVector2Array([
				centre + Vector2(0.0, - radius * 0.52), 
				centre + Vector2(radius * 0.58, radius * 0.02), 
				centre + Vector2(radius * 0.4, radius * 0.02), 
				centre + Vector2(0.0, - radius * 0.3), 
				centre + Vector2( - radius * 0.4, radius * 0.02), 
				centre + Vector2( - radius * 0.58, radius * 0.02), 
			]), tint)
			_fill_round(Rect2(centre + Vector2( - radius * 0.3, radius * 0.02), Vector2(radius * 0.6, radius * 0.4)), tint, radius * 0.06)

			_fill_round(Rect2(centre + Vector2( - radius * 0.1, radius * 0.16), Vector2(radius * 0.2, radius * 0.26)), Color(0, 0, 0, 0.25), radius * 0.04)
		"star":
			var star: = PackedVector2Array()
			for index in range(10):
				var angle: = TAU * index / 10.0 - PI * 0.5
				var reach: = radius * (0.54 if index % 2 == 0 else 0.23)
				star.append(centre + Vector2(cos(angle), sin(angle)) * reach)
			draw_colored_polygon(star, tint)
		"split":

			draw_colored_polygon(PackedVector2Array([
				centre + Vector2(0.0, - radius * 0.56), 
				centre + Vector2(radius * 0.5, radius * 0.28), 
				centre + Vector2(0.0, radius * 0.56), 
			]), tint)
			draw_colored_polygon(PackedVector2Array([
				centre + Vector2(0.0, - radius * 0.56), 
				centre + Vector2( - radius * 0.5, radius * 0.28), 
				centre + Vector2(0.0, radius * 0.56), 
			]), Color(tint, 0.55))
		"mask":
			var mask_points: = PackedVector2Array()
			var mask_steps: = 18
			for index in range(mask_steps + 1):
				var t: = float(index) / float(mask_steps)
				mask_points.append(centre + Vector2(
					lerpf( - radius * 0.56, radius * 0.56, t), 
					- radius * 0.26 - sin(t * PI) * radius * 0.12
				))
			for index in range(mask_steps, -1, -1):
				var t2: = float(index) / float(mask_steps)
				mask_points.append(centre + Vector2(
					lerpf( - radius * 0.56, radius * 0.56, t2), 
					radius * 0.1 + sin(t2 * PI) * radius * 0.26
				))
			draw_colored_polygon(mask_points, tint)
			draw_circle(centre + Vector2( - radius * 0.22, - radius * 0.06), radius * 0.09, Color(0, 0, 0, 0.35))
			draw_circle(centre + Vector2(radius * 0.22, - radius * 0.06), radius * 0.09, Color(0, 0, 0, 0.35))
		"thread":
			draw_arc(centre + Vector2(0.0, - radius * 0.06), radius * 0.32, PI * 0.3, PI * 1.7, 32, tint, thick * 0.9, true)
			draw_line(
				centre + Vector2(radius * 0.19, radius * 0.19), 
				centre + Vector2(radius * 0.54, radius * 0.5), 
				tint, 
				thick * 0.7, 
				true
			)
			draw_circle(centre + Vector2(radius * 0.54, radius * 0.5), thick * 0.55, tint)
		"fork":

			for index in range(3):
				var x: = centre.x + (index - 1) * radius * 0.22
				draw_line(Vector2(x, centre.y - radius * 0.5), Vector2(x, centre.y - radius * 0.12), tint, thick * 0.55, true)
			_fill_round(Rect2(centre + Vector2( - radius * 0.26, - radius * 0.16), Vector2(radius * 0.52, radius * 0.12)), tint, radius * 0.05)
			draw_line(centre + Vector2(0.0, - radius * 0.06), centre + Vector2(0.0, radius * 0.52), tint, thick * 0.9, true)
		"monogram":
			var font: = get_theme_default_font()
			if font == null:
				draw_circle(centre, radius * 0.28, tint)
				return
			var text: = FreelanceDataScript.company_initials(company)
			var font_size: = int(maxf(radius * 0.86, 10.0))
			var text_size: = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
			draw_string(
				font, 
				centre + Vector2( - text_size.x * 0.5, text_size.y * 0.34), 
				text, 
				HORIZONTAL_ALIGNMENT_LEFT, 
				-1.0, 
				font_size, 
				tint
			)
			draw_line(
				centre + Vector2( - text_size.x * 0.55, text_size.y * 0.52), 
				centre + Vector2(text_size.x * 0.55, text_size.y * 0.52), 
				Color(tint, 0.6), 
				thick * 0.45, 
				true
			)
		_:
			draw_circle(centre, radius * 0.28, tint)
