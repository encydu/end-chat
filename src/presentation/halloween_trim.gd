class_name HalloweenTrim
extends Control



var reserved_right: = 0.0
var layout_slot: = false
var background_only: = false
var _art: Texture2D
var _glow: GradientTexture2D
var _wash: GradientTexture2D

func _ready() -> void :
	name = "HalloweenHeaderWash" if background_only else "HalloweenTrim"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	if layout_slot:
		size_flags_vertical = Control.SIZE_FILL
		get_parent().resized.connect(_fit_slot)
	else:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)
	DesktopAppearanceSettings.events.changed.connect(_refresh)
	_refresh()

func _fit_slot() -> void :
	if not layout_slot: return
	custom_minimum_size.x = clampf(get_parent().size.x * 0.23, 100.0, 244.0) if visible else 0.0

func _refresh() -> void :
	visible = HalloweenTheme.enabled()
	if visible and _wash == null:
		var wash_gradient: = Gradient.new()
		wash_gradient.colors = PackedColorArray([Color("20122f"), Color("291735"), Color("43203b"), Color("25152f")])
		wash_gradient.offsets = PackedFloat32Array([0.0, 0.46, 0.82, 1.0])
		_wash = GradientTexture2D.new()
		_wash.gradient = wash_gradient
		_wash.fill_from = Vector2(0, 0.5)
		_wash.fill_to = Vector2(1, 0.5)
		_wash.width = 512
		_wash.height = 8
	if visible and _art == null:
		_art = load(HalloweenTheme.ROOT + "window-ornament.png") as Texture2D
		var gradient: = Gradient.new()
		gradient.colors = PackedColorArray([Color(1.0, 0.39, 0.11, 0.18), Color(0.55, 0.2, 0.35, 0.06), Color(0.1, 0.05, 0.15, 0.0)])
		gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		_glow = GradientTexture2D.new()
		_glow.gradient = gradient
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 192
		_glow.height = 64
	_fit_slot()
	queue_redraw()


func art_rects() -> Array[Rect2]:
	var boxes: Array[Rect2] = []
	if not visible or _art == null or size.y < 8.0: return boxes
	var left: = 6.0
	var right: = size.x - reserved_right - 10.0
	if not layout_slot and size.x > 500.0:
		left = size.x * 0.5 + 138.0
	var space: = right - left

	if space < 80.0: return boxes
	var aspect: = _art.get_width() / float(_art.get_height())
	var height: = minf(size.y - 6.0, space / aspect)
	var width: = height * aspect
	boxes.append(Rect2(right - width, (size.y - height) * 0.5, width, height))
	return boxes

func _draw() -> void :
	if not visible: return
	if background_only or ( not layout_slot and size.x > 500):
		if _wash != null: draw_texture_rect(_wash, Rect2(Vector2.ZERO, size), false)
		draw_line(Vector2(0, 0.5), Vector2(size.x, 0.5), Color(1.0, 0.77, 0.52, 0.13), 1.0)
		draw_line(Vector2(0, size.y - 1), Vector2(size.x, size.y - 1), Color(1.0, 0.51, 0.26, 0.4), 1.0)
	if background_only: return
	var boxes: = art_rects()
	if boxes.is_empty(): return
	var rect: = boxes[0]
	draw_texture_rect(_glow, rect.grow_individual(8, 0, 8, 0), false)
	draw_texture_rect(_art, rect, false)
