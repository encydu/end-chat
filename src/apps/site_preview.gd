extends Control

const SitePreviewLogo = preload("res://src/apps/site_preview_parts/site_preview_logo.gd")
const SitePreviewContent = preload("res://src/apps/site_preview_parts/site_preview_content.gd")
const FreelanceDataScript = preload("res://src/domain/freelance_data.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")

const PAPER:= Color(0.973, 0.976, 0.984, 1.0)
const INK:= Color(0.157, 0.169, 0.204, 1.0)
const MUTED:= Color(0.702, 0.718, 0.753, 1.0)
const SHADE:= Color(0.898, 0.906, 0.925, 1.0)

const HEADER_SHARE:= 0.21
const FOOTER_SHARE:= 0.2

var category_id:= "restaurant": set = _set_category
var header_id:= "": set = _set_header
var section_id:= "": set = _set_section
var footer_id:= "": set = _set_footer
var logo_id:= "": set = _set_logo
var color_1:= Color(0.3, 0.4, 0.9, 1.0): set = _set_color_1
var color_2:= Color(0.9, 0.4, 0.3, 1.0): set = _set_color_2
var company:= "": set = _set_company

var focus:= "": set = _set_focus

var _box: StyleBoxFlat = StyleBoxFlat.new()

func _set_category(value: String) -> void:
	if category_id == value:
		return
	category_id = value
	queue_redraw()

func _set_header(value: String) -> void:
	if header_id == value:
		return
	header_id = value
	queue_redraw()

func _set_section(value: String) -> void:
	if section_id == value:
		return
	section_id = value
	queue_redraw()

func _set_footer(value: String) -> void:
	if footer_id == value:
		return
	footer_id = value
	queue_redraw()

func _set_logo(value: String) -> void:
	if logo_id == value:
		return
	logo_id = value
	queue_redraw()

func _set_color_1(value: Color) -> void:
	if color_1 == value:
		return
	color_1 = value
	queue_redraw()

func _set_color_2(value: Color) -> void:
	if color_2 == value:
		return
	color_2 = value
	queue_redraw()

func _set_company(value: String) -> void:
	if company == value:
		return
	company = value
	queue_redraw()

func _set_focus(value: String) -> void:
	if focus == value:
		return
	focus = value
	queue_redraw()

func configure(build: Dictionary, category: String) -> void:
	category_id = category
	header_id = str(build.get("header", ""))
	section_id = str(build.get("section", ""))
	footer_id = str(build.get("footer", ""))
	logo_id = str(build.get("logo", ""))
	var first:= str(build.get("color_1", ""))
	var second:= str(build.get("color_2", ""))
	color_1 = FreelanceDataScript.color_of(first) if not first.is_empty() else MUTED
	color_2 = FreelanceDataScript.color_of(second) if not second.is_empty() else SHADE

func _draw() -> void:
	var page:= Rect2(Vector2.ZERO, size)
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

	var header_height:= page.size.y * HEADER_SHARE
	var footer_height:= page.size.y * FOOTER_SHARE
	_draw_header(Rect2(page.position, Vector2(page.size.x, header_height)))
	_draw_section(Rect2(
		page.position + Vector2(0.0, header_height),
		Vector2(page.size.x, page.size.y - header_height - footer_height)
	))
	_draw_footer(Rect2(
		page.position + Vector2(0.0, page.size.y - footer_height),
		Vector2(page.size.x, footer_height)
	))

func _fill_round(rect: Rect2, color: Color, radius: float) -> void:
	_box.bg_color = color
	_box.set_corner_radius_all(int(maxf(0.0, radius)))
	_box.border_width_left = 0
	_box.border_width_right = 0
	_box.border_width_top = 0
	_box.border_width_bottom = 0
	draw_style_box(_box, rect)

func _bar(rect: Rect2, color: Color) -> void:
	draw_rect(rect, color, true)

func _gradient(rect: Rect2, top: Color, bottom: Color, steps: int = 14) -> void:
	var band:= rect.size.y / float(maxi(steps, 1))
	for index in range(steps):
		var t:= float(index) / float(maxi(steps - 1, 1))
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
	var luma:= color.r * 0.299 + color.g * 0.587 + color.b * 0.114
	if luma > 0.62:
		return Color(0.09, 0.1, 0.13, alpha)
	return Color(1.0, 1.0, 1.0, alpha)

func _kind_of(slot: String, component_id: String, fallback: String) -> String:
	if component_id.is_empty():
		return ""
	var entry:= FreelanceDataScript.component(category_id, slot, component_id)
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

func _placeholder(rect: Rect2, label: String) -> void:
	_fill_round(rect.grow(-2.0), Color(0.906, 0.914, 0.933, 1.0), 6.0)
	var font:= get_theme_default_font()
	if font == null or rect.size.y < 26.0:
		return
	var font_size:= int(clampf(rect.size.y * 0.18, 10.0, 15.0))
	var text_size:= font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
	draw_string(
		font,
		rect.position + Vector2((rect.size.x - text_size.x) * 0.5, (rect.size.y + text_size.y * 0.6) * 0.5),
		label,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		font_size,
		Color(0.541, 0.557, 0.596, 1.0)
	)

func _draw_header(rect: Rect2) -> void:
	var kind:= _kind_of("header", header_id, "split")
	if kind.is_empty():
		_placeholder(rect, _slot_placeholder("header"))
		return

	var pad:= rect.size.y * 0.24
	var mark:= rect.size.y * 0.34
	var ink:= _on_color(color_1)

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
			var title:= Rect2(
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
			var strip:= Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.3))
			_bar(strip, color_2)
			_fill_round(Rect2(
				strip.position + Vector2(rect.size.x * 0.35, strip.size.y * 0.35),
				Vector2(rect.size.x * 0.3, strip.size.y * 0.3)
			), _on_color(color_2, 0.75), 2.0)
			var main:= Rect2(rect.position + Vector2(0.0, strip.size.y), Vector2(rect.size.x, rect.size.y - strip.size.y))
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

func _nav_bars(rect: Rect2, color: Color, centered: bool) -> void:
	var count:= 4 if centered else 3
	var width:= rect.size.x * (0.075 if centered else 0.085)
	var height:= maxf(rect.size.y * 0.09, 2.0)
	var gap:= width * 0.4
	var total:= count * width + (count - 1) * gap
	var y:= rect.position.y + (rect.size.y * 0.72 if centered else (rect.size.y - height) * 0.5)
	var x:= rect.position.x + ((rect.size.x - total) * 0.5 if centered else rect.size.x - total - rect.size.x * 0.05)
	for index in range(count):
		_fill_round(Rect2(Vector2(x + index * (width + gap), y), Vector2(width, height)), color, 2.0)

func _draw_section(rect: Rect2) -> void:
	SitePreviewContent._draw_section(self, rect)

func _draw_card_grid(rect: Rect2, cols: int, rows: int) -> void:
	SitePreviewContent._draw_card_grid(self, rect, cols, rows)

func _draw_hero(rect: Rect2) -> void:
	SitePreviewContent._draw_hero(self, rect)

func _draw_rows(rect: Rect2, count: int) -> void:
	SitePreviewContent._draw_rows(self, rect, count)

func _draw_mosaic(rect: Rect2) -> void:
	SitePreviewContent._draw_mosaic(self, rect)

func _draw_columns(rect: Rect2) -> void:
	SitePreviewContent._draw_columns(self, rect)

func _draw_carousel(rect: Rect2) -> void:
	SitePreviewContent._draw_carousel(self, rect)

func _draw_table(rect: Rect2) -> void:
	SitePreviewContent._draw_table(self, rect)

func _draw_footer(rect: Rect2) -> void:
	SitePreviewContent._draw_footer(self, rect)

const LOGO_FILL:= 0.86

func _draw_logo_tile(rect: Rect2) -> void:
	SitePreviewLogo._draw_logo_tile(self, rect)

func _draw_mini_logo(rect: Rect2, tint: Color) -> void:
	SitePreviewLogo._draw_mini_logo(self, rect, tint)

func _draw_logo(rect: Rect2) -> void:
	SitePreviewLogo._draw_logo(self, rect)

func _contrast(a: Color, b: Color) -> float:
	return SitePreviewLogo._contrast(self, a, b)

func _draw_shape(rect: Rect2, shape: String, tint: Color, rich: bool = false) -> void:
	SitePreviewLogo._draw_shape(self, rect, shape, tint, rich)

func _draw_disc_gradient(centre: Vector2, radius: float, top: Color, bottom: Color) -> void:
	SitePreviewLogo._draw_disc_gradient(self, centre, radius, top, bottom)

func _gradient_round(rect: Rect2, top: Color, bottom: Color, radius: float) -> void:
	SitePreviewLogo._gradient_round(self, rect, top, bottom, radius)

func _draw_polygon_shape(points: PackedVector2Array, tint: Color, rich: bool, top: Color, bottom: Color) -> void:
	SitePreviewLogo._draw_polygon_shape(self, points, tint, rich, top, bottom)

func _regular_points(centre: Vector2, radius: float, sides: int, offset: float) -> PackedVector2Array:
	return SitePreviewLogo._regular_points(self, centre, radius, sides, offset)

func _diamond_points(centre: Vector2, radius: float) -> PackedVector2Array:
	return SitePreviewLogo._diamond_points(self, centre, radius)

func _shield_points(centre: Vector2, radius: float) -> PackedVector2Array:
	return SitePreviewLogo._shield_points(self, centre, radius)

func _ribbon_points(centre: Vector2, radius: float) -> PackedVector2Array:
	return SitePreviewLogo._ribbon_points(self, centre, radius)

func _draw_mark(rect: Rect2, mark: String, tint: Color) -> void:
	SitePreviewLogo._draw_mark(self, rect, mark, tint)
