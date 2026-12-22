class_name NextUpdateView
extends Control












const Design = preload("res://src/presentation/design_system.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const IMAGE = preload("res://assets/ui/nextUpdate/nextUpdate.png")


const PADDING: = 28.0

var compact_layout: = false

func set_compact_layout(value: bool) -> void :
	compact_layout = value



func setup(_engine: StoryEngine = null) -> void :
	_build()

func refresh() -> void :
	queue_redraw()

func _ready() -> void :
	_build()

func _build() -> void :
	if not resized.is_connected(queue_redraw):
		resized.connect(queue_redraw)
	queue_redraw()

func _draw() -> void :
	draw_rect(Rect2(Vector2.ZERO, size), Design.PAPER)
	var target: = image_rect(size)
	if target.size.x > 0.0 and target.size.y > 0.0:
		draw_texture_rect(IMAGE, target, false)








func image_rect(available: Vector2) -> Rect2:
	var source: = Vector2(IMAGE.get_size())
	if source.x <= 0.0 or source.y <= 0.0:
		return Rect2()
	var room: = available - Vector2(PADDING, PADDING) * 2.0
	if room.x <= 0.0 or room.y <= 0.0:
		return Rect2()
	var ratio: = minf(1.0, minf(room.x / source.x, room.y / source.y))
	var target: = source * ratio
	return Rect2(((available - target) * 0.5).floor(), target)
