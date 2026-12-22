class_name CasinoBanner
extends Button















const INK: = Color("fdf7ff")
const DIM: = Color("d8c7e6")


class Art extends Control:
	var texture: Texture2D
	var zoom: = 1.0


	var anchor_y: = 0.3

	func _ready() -> void :
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func set_zoom(value: float) -> void :
		zoom = value
		queue_redraw()

	func _draw() -> void :
		if texture == null or size.x < 2.0 or size.y < 2.0:
			return
		var box: = size.x / size.y
		var art: = float(texture.get_width()) / float(texture.get_height())
		var source: = Vector2(texture.get_width(), texture.get_height())
		var at: = Vector2.ZERO
		if art > box:

			source.x = source.y * box
			at.x = (texture.get_width() - source.x) * 0.5
		else:
			source.y = source.x / box
			at.y = (texture.get_height() - source.y) * anchor_y

		var tight: = source / maxf(zoom, 0.01)
		at += (source - tight) * 0.5
		draw_texture_rect_region(texture, Rect2(Vector2.ZERO, size), Rect2(at, tight))




class Scrim extends Control:
	var _shade: GradientTexture2D

	func _ready() -> void :
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
		var ramp: = Gradient.new()
		ramp.set_color(0, Color(0.04, 0.01, 0.06, 0.0))
		ramp.set_color(1, Color(0.03, 0.01, 0.05, 0.94))
		_shade = GradientTexture2D.new()
		_shade.gradient = ramp
		_shade.fill_from = Vector2(0.0, 0.0)
		_shade.fill_to = Vector2(0.0, 1.0)
		_shade.width = 4
		_shade.height = 160

	func _draw() -> void :
		var high: = size.y * 0.55
		draw_texture_rect(_shade, Rect2(0.0, size.y - high, size.x, high), false)




class Edge extends Control:
	var accent: = Color("ff2e88")
	var radius: = 18.0
	var glow: = 0.0

	var page: = Color("0b1a12")

	func _ready() -> void :
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void :
		if size.x < 4.0 or size.y < 4.0:
			return


		for step in range(3):
			if glow <= 0.01:
				break
			var spread: = radius * 0.32 * float(step + 1)
			_stroke(Rect2( - Vector2.ONE * spread, size + Vector2.ONE * spread * 2.0), 
				radius + spread, Color(accent, 0.26 * glow / float(step + 1)), maxf(spread, 2.0))

		var corners: = [
			[Vector2.ZERO, PI, PI * 1.5], 
			[Vector2(size.x, 0.0), PI * 1.5, TAU], 
			[size, 0.0, PI * 0.5], 
			[Vector2(0.0, size.y), PI * 0.5, PI], 
		]
		for entry in corners:
			var corner: Vector2 = entry[0]
			var centre: = corner + Vector2(
				radius if is_zero_approx(corner.x) else - radius, 
				radius if is_zero_approx(corner.y) else - radius)
			var shape: = PackedVector2Array([corner])
			for k in range(11):
				shape.append(centre + Vector2.from_angle(lerpf(entry[1], entry[2], k / 10.0)) * radius)
			draw_colored_polygon(shape, page)
		_stroke(Rect2(Vector2.ZERO, size), radius, Color(accent, lerpf(0.5, 1.0, glow)), maxf(radius * 0.15, 2.5))

	func _stroke(rect: Rect2, corner: float, tint: Color, width: float) -> void :
		var style: = StyleBoxFlat.new()
		style.bg_color = Color(0, 0, 0, 0)
		style.set_corner_radius_all(int(corner))
		style.set_border_width_all(int(maxf(width, 1.0)))
		style.border_color = tint
		style.anti_aliasing = true
		draw_style_box(style, rect)

var banner: Texture2D
var title: = ""
var subtitle: = ""
var accent: = Color("ff2e88")


var page: = Color("0b1a12")
var ui_scale: = 1.0

var _frame: Panel
var _edge: Edge
var _art: Art
var _title: Label
var _subtitle: Label
var _hover: = 0.0
var _tween: Tween

func build() -> void :
	focus_mode = Control.FOCUS_NONE
	clip_contents = false
	text = ""

	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())

	_frame = Panel.new()
	_frame.name = "Frame"
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE




	add_child(_frame)

	_art = Art.new()
	_art.texture = banner
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame.add_child(_art)

	var scrim: = Scrim.new()
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame.add_child(scrim)

	_edge = Edge.new()
	_edge.name = "Edge"
	_edge.accent = accent
	_edge.page = page
	_edge.radius = _s(22.0)
	_edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_edge)

	var legend: = VBoxContainer.new()
	legend.name = "Legend"
	legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	legend.add_theme_constant_override("separation", _i(2))
	legend.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	legend.offset_left = _s(18.0)
	legend.offset_right = - _s(18.0)
	legend.offset_top = - _s(62.0)
	legend.offset_bottom = - _s(14.0)
	legend.alignment = BoxContainer.ALIGNMENT_END
	_frame.add_child(legend)

	_title = UiKit.plain_label(title, _i(22), INK)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	legend.add_child(_title)
	_subtitle = UiKit.plain_label(subtitle, _i(13), DIM)
	_subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	legend.add_child(_subtitle)

	_paint()
	if not resized.is_connected(_recentre):
		resized.connect(_recentre)
	if not mouse_entered.is_connected(_on_hover):
		mouse_entered.connect(_on_hover.bind(true))
		mouse_exited.connect(_on_hover.bind(false))
		button_down.connect(_on_press.bind(true))
		button_up.connect(_on_press.bind(false))
	_recentre()


func _recentre() -> void :
	pivot_offset = size * 0.5



func _on_hover(inside: bool) -> void :
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_set_hover, _hover, 1.0 if inside else 0.0, 0.22)
	_tween.tween_property(self, "scale", Vector2.ONE * (1.022 if inside else 1.0), 0.22)

func _on_press(down: bool) -> void :
	if not down:
		return


	var dip: = create_tween()
	dip.tween_property(self, "scale", Vector2.ONE * 0.985, 0.07).set_trans(Tween.TRANS_SINE)

func _set_hover(value: float) -> void :
	_hover = value
	if _art != null:
		_art.set_zoom(1.0 + 0.055 * value)
	_paint()



func _paint() -> void :
	if _frame == null:
		return
	var style: = StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.02, 0.08)
	style.set_corner_radius_all(_i(22))
	_frame.add_theme_stylebox_override("panel", style)
	if _edge != null:
		_edge.glow = _hover
		_edge.queue_redraw()

func _s(value: float) -> float:
	return value * ui_scale

func _i(value: int) -> int:
	return int(round(float(value) * ui_scale))
