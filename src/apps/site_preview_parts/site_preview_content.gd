extends RefCounted
# SitePreview parts: section/footer drawing. Extracted from site_preview.gd (R5).

static func _draw_section(host, rect: Rect2) -> void:
	var kind: String = host._kind_of("section", host.section_id, "grid")
	if kind.is_empty():
		host._placeholder(rect, host._slot_placeholder("section"))
		return

	host._bar(rect, host.PAPER)
	var inner:= rect.grow( - rect.size.y * 0.09)

	match kind:
		"grid":
			host._draw_card_grid(inner, 3, 2)
		"hero":
			host._draw_hero(inner)
		"list":
			host._draw_rows(inner, 3)
		"gallery":
			host._draw_mosaic(inner)
		"columns":
			host._draw_columns(inner)
		"carousel":
			host._draw_carousel(inner)
		"table":
			host._draw_table(inner)
		_:
			host._draw_card_grid(inner, 3, 2)

static func _draw_card_grid(host, rect: Rect2, cols: int, rows: int) -> void:
	var gap:= rect.size.x * 0.025
	var card_w:= (rect.size.x - gap * (cols - 1)) / float(cols)
	var card_h:= (rect.size.y - gap * (rows - 1)) / float(rows)
	for row in range(rows):
		for col in range(cols):
			var card:= Rect2(
				rect.position + Vector2(col * (card_w + gap), row * (card_h + gap)),
				Vector2(card_w, card_h)
			)
			host._fill_round(card, Color(1, 1, 1, 1), 5.0)
			var band:= Rect2(card.position, Vector2(card.size.x, card.size.y * 0.52))
			host._fill_round(band, host._lift(host.color_1, 0.12 + 0.06 * ((row + col) % 3)), 5.0)
			host._fill_round(Rect2(card.position + Vector2(card.size.x * 0.5, card.size.y * 0.52), Vector2(card.size.x * 0.42, card.size.y * 0.12)), host.SHADE, 2.0)
			host._fill_round(Rect2(card.position + Vector2(card.size.x * 0.08, card.size.y * 0.66), Vector2(card.size.x * 0.56, card.size.y * 0.11)), host.INK, 2.0)
			host._fill_round(Rect2(card.position + Vector2(card.size.x * 0.08, card.size.y * 0.82), Vector2(card.size.x * 0.34, card.size.y * 0.09)), host.MUTED, 2.0)

static func _draw_hero(host, rect: Rect2) -> void:
	var left:= Rect2(rect.position, Vector2(rect.size.x * 0.46, rect.size.y))
	var right:= Rect2(rect.position + Vector2(rect.size.x * 0.52, 0.0), Vector2(rect.size.x * 0.48, rect.size.y))
	host._gradient(right, host._lift(host.color_1, 0.06), host._shade(host.color_1, 0.28))
	host._fill_round(Rect2(left.position + Vector2(0.0, rect.size.y * 0.12), Vector2(left.size.x * 0.86, rect.size.y * 0.16)), host.INK, 3.0)
	host._fill_round(Rect2(left.position + Vector2(0.0, rect.size.y * 0.34), Vector2(left.size.x * 0.96, rect.size.y * 0.08)), host.MUTED, 2.0)
	host._fill_round(Rect2(left.position + Vector2(0.0, rect.size.y * 0.47), Vector2(left.size.x * 0.78, rect.size.y * 0.08)), host.MUTED, 2.0)
	host._fill_round(Rect2(left.position + Vector2(0.0, rect.size.y * 0.68), Vector2(left.size.x * 0.42, rect.size.y * 0.17)), host.color_2, 5.0)

static func _draw_rows(host, rect: Rect2, count: int) -> void:
	var gap:= rect.size.y * 0.06
	var row_h:= (rect.size.y - gap * (count - 1)) / float(count)
	for index in range(count):
		var row:= Rect2(rect.position + Vector2(0.0, index * (row_h + gap)), Vector2(rect.size.x, row_h))
		host._fill_round(row, Color(1, 1, 1, 1), 4.0)
		host._fill_round(Rect2(row.position + Vector2(row_h * 0.14, row_h * 0.14), Vector2(row_h * 0.72, row_h * 0.72)), host._lift(host.color_1, 0.1), 4.0)
		host._fill_round(Rect2(row.position + Vector2(row_h * 1.05, row_h * 0.24), Vector2(rect.size.x * 0.4, row_h * 0.18)), host.INK, 2.0)
		host._fill_round(Rect2(row.position + Vector2(row_h * 1.05, row_h * 0.56), Vector2(rect.size.x * 0.26, row_h * 0.14)), host.MUTED, 2.0)
		host._fill_round(Rect2(row.position + Vector2(rect.size.x - row_h * 1.5, row_h * 0.34), Vector2(row_h * 1.2, row_h * 0.32)), host.color_2, 3.0)

static func _draw_mosaic(host, rect: Rect2) -> void:
	var gap:= rect.size.x * 0.02
	var big:= Rect2(rect.position, Vector2(rect.size.x * 0.52, rect.size.y))
	host._gradient(big, host._lift(host.color_1, 0.05), host._shade(host.color_1, 0.3))
	var cell_w:= (rect.size.x * 0.48 - gap * 2.0) * 0.5
	var cell_h:= (rect.size.y - gap) * 0.5
	for index in range(4):
		var col:= index % 2
		var row:= index / 2
		var cell:= Rect2(
			rect.position + Vector2(rect.size.x * 0.52 + gap + col * (cell_w + gap), row * (cell_h + gap)),
			Vector2(cell_w, cell_h)
		)
		host._fill_round(cell, host._lift(host.color_2 if index % 2 == 0 else host.color_1, 0.1 + 0.1 * row), 4.0)

static func _draw_columns(host, rect: Rect2) -> void:
	var gap:= rect.size.x * 0.04
	var col_w:= (rect.size.x - gap * 2.0) / 3.0
	for index in range(3):
		var col:= Rect2(rect.position + Vector2(index * (col_w + gap), 0.0), Vector2(col_w, rect.size.y))
		var radius:= minf(col_w, rect.size.y) * 0.17
		host.draw_circle(col.position + Vector2(col_w * 0.5, rect.size.y * 0.22), radius, host.color_2)
		host._fill_round(Rect2(col.position + Vector2(col_w * 0.16, rect.size.y * 0.48), Vector2(col_w * 0.68, rect.size.y * 0.1)), host.INK, 2.0)
		host._fill_round(Rect2(col.position + Vector2(col_w * 0.08, rect.size.y * 0.65), Vector2(col_w * 0.84, rect.size.y * 0.08)), host.MUTED, 2.0)
		host._fill_round(Rect2(col.position + Vector2(col_w * 0.2, rect.size.y * 0.79), Vector2(col_w * 0.6, rect.size.y * 0.08)), host.MUTED, 2.0)

static func _draw_carousel(host, rect: Rect2) -> void:
	var stage:= Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.78))
	host._gradient(stage, host._lift(host.color_1, 0.08), host._shade(host.color_1, 0.3))
	host._fill_round(Rect2(stage.position + Vector2(stage.size.x * 0.1, stage.size.y * 0.36), Vector2(stage.size.x * 0.34, stage.size.y * 0.16)), host._on_color(host.color_1, 0.9), 3.0)
	host._fill_round(Rect2(stage.position + Vector2(stage.size.x * 0.1, stage.size.y * 0.6), Vector2(stage.size.x * 0.2, stage.size.y * 0.12)), host.color_2, 3.0)
	var dots:= 4
	var radius:= minf(rect.size.y * 0.06, 5.0)
	var span:= radius * 6.0
	for index in range(dots):
		var centre:= rect.position + Vector2(
			(rect.size.x - span * (dots - 1)) * 0.5 + index * span,
			rect.size.y * 0.9
		)
		host.draw_circle(centre, radius, host.color_2 if index == 1 else host.SHADE)

static func _draw_table(host, rect: Rect2) -> void:
	var head:= Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.2))
	host._fill_round(head, host.color_1, 4.0)
	var ink: Color = host._on_color(host.color_1, 0.85)
	for index in range(4):
		host._fill_round(Rect2(
			head.position + Vector2(rect.size.x * (0.06 + index * 0.24), head.size.y * 0.36),
			Vector2(rect.size.x * 0.14, head.size.y * 0.28)
		), ink, 2.0)
	var rows:= 3
	var row_h:= (rect.size.y - head.size.y) / float(rows)
	for row in range(rows):
		var line:= Rect2(rect.position + Vector2(0.0, head.size.y + row * row_h), Vector2(rect.size.x, row_h))
		if row % 2 == 0:
			host._bar(line, Color(1, 1, 1, 1))
		for index in range(4):
			var cell_color: Color = host.color_2 if index == 3 else host.MUTED
			host._fill_round(Rect2(
				line.position + Vector2(rect.size.x * (0.06 + index * 0.24), row_h * 0.4),
				Vector2(rect.size.x * (0.1 if index == 3 else 0.15), row_h * 0.2)
			), cell_color, 2.0)

static func _draw_footer(host, rect: Rect2) -> void:
	var kind: String = host._kind_of("footer", host.footer_id, "columns")
	if kind.is_empty():
		host._placeholder(rect, host._slot_placeholder("footer"))
		return

	match kind:
		"columns":
			var base: Color = host._shade(host.color_1, 0.55)
			host._bar(rect, base)
			var ink: Color = host._on_color(base, 0.6)
			for index in range(4):
				var x:= rect.position.x + rect.size.x * (0.07 + index * 0.23)
				host._fill_round(Rect2(Vector2(x, rect.position.y + rect.size.y * 0.2), Vector2(rect.size.x * 0.11, rect.size.y * 0.11)), host._on_color(base, 0.9), 2.0)
				for line in range(2):
					host._fill_round(Rect2(Vector2(x, rect.position.y + rect.size.y * (0.45 + line * 0.2)), Vector2(rect.size.x * 0.15, rect.size.y * 0.09)), ink, 2.0)
		"minimal":
			host._bar(rect, host.PAPER)
			host._bar(Rect2(rect.position, Vector2(rect.size.x, 1.0)), host.SHADE)
			host._fill_round(Rect2(
				rect.position + Vector2(rect.size.x * 0.35, rect.size.y * 0.45),
				Vector2(rect.size.x * 0.3, rect.size.y * 0.12)
			), host.MUTED, 2.0)
		"newsletter":
			host._bar(rect, host.color_1)
			host._fill_round(Rect2(
				rect.position + Vector2(rect.size.x * 0.12, rect.size.y * 0.34),
				Vector2(rect.size.x * 0.45, rect.size.y * 0.3)
			), Color(1, 1, 1, 0.94), 5.0)
			host._fill_round(Rect2(
				rect.position + Vector2(rect.size.x * 0.6, rect.size.y * 0.34),
				Vector2(rect.size.x * 0.22, rect.size.y * 0.3)
			), host.color_2, 5.0)
		"social":
			var dark: Color = host._shade(host.color_1, 0.62)
			host._bar(rect, dark)
			host._draw_mini_logo(Rect2(
				rect.position + Vector2((rect.size.x - rect.size.y * 0.34) * 0.5, rect.size.y * 0.16),
				Vector2(rect.size.y * 0.34, rect.size.y * 0.34)
			), host._on_color(dark, 0.95))
			var radius:= rect.size.y * 0.09
			var span:= radius * 3.4
			for index in range(4):
				host.draw_circle(
					rect.position + Vector2((rect.size.x - span * 3.0) * 0.5 + index * span, rect.size.y * 0.74),
					radius,
					host.color_2
				)
		"map":
			var block:= Rect2(rect.position, Vector2(rect.size.x * 0.46, rect.size.y))
			host._bar(block, host._lift(host.color_1, 0.68))
			for index in range(3):
				host._bar(Rect2(block.position + Vector2(0.0, block.size.y * (0.25 + index * 0.25)), Vector2(block.size.x, 1.0)), host._shade(host.color_1, 0.1))
			var pin:= block.position + block.size * Vector2(0.55, 0.45)
			host.draw_circle(pin, minf(block.size.y * 0.14, 9.0), host.color_2)
			host._bar(rect.grow(0.0), Color(0, 0, 0, 0.0))
			for index in range(3):
				host._fill_round(Rect2(
					rect.position + Vector2(rect.size.x * 0.54, rect.size.y * (0.24 + index * 0.22)),
					Vector2(rect.size.x * (0.36 - index * 0.08), rect.size.y * 0.1)
				), host.MUTED if index > 0 else host.INK, 2.0)
		"big":
			var deep: Color = host._shade(host.color_1, 0.68)
			host._bar(rect, deep)
			host._fill_round(Rect2(
				rect.position + Vector2(rect.size.x * 0.06, rect.size.y * 0.2),
				Vector2(rect.size.x * 0.5, rect.size.y * 0.42)
			), host._on_color(deep, 0.22), 6.0)
			for index in range(3):
				host._fill_round(Rect2(
					rect.position + Vector2(rect.size.x * (0.64 + index * 0.11), rect.size.y * 0.3),
					Vector2(rect.size.x * 0.08, rect.size.y * 0.1)
				), host._on_color(deep, 0.55), 2.0)
		_:
			host._bar(rect, host._shade(host.color_1, 0.55))
