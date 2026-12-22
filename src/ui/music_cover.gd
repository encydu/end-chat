class_name MusicCover
extends Control















var track_id: String = "":
	set(value):
		track_id = value
		queue_redraw()

var radius: float = 12.0:
	set(value):
		radius = value
		queue_redraw()

func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void :
	if size.x <= 0.0 or size.y <= 0.0: return
	var rect: = Rect2(Vector2.ZERO, size)
	var pair: = colors(track_id)



	var steps: = maxi(int(size.y / 2.0), 8)
	for step in range(steps):
		var ratio: = float(step) / float(steps - 1)
		var band: = Rect2(0.0, size.y * ratio, size.x, size.y / float(steps) + 1.0)
		draw_rect(band, pair[0].lerp(pair[1], ratio), true)

	var center: = rect.get_center()
	var disc: = minf(size.x, size.y) * 0.3
	draw_arc(center, disc, 0.0, TAU, 48, Color(1, 1, 1, 0.16), maxf(disc * 0.16, 1.0), true)
	draw_circle(center, maxf(disc * 0.18, 2.0), Color(0, 0, 0, 0.22))



const PALETTE: = [
	[Color("ff3d7f"), Color("57123f")], 
	[Color("8b5cf6"), Color("2b1a5e")], 
	[Color("2dd4bf"), Color("0f3f4a")], 
	[Color("fb7185"), Color("55182f")], 
	[Color("60a5fa"), Color("152a55")], 
	[Color("f59e0b"), Color("4a2a08")], 
	[Color("a78bfa"), Color("311a52")], 
	[Color("34d399"), Color("113f34")], 
]
















static func colors(value: String) -> Array:
	var rank: = MusicLibrary.index_of(value)
	if rank < 0: rank = posmod(hash(value), PALETTE.size())
	return PALETTE[posmod(rank, PALETTE.size())]
