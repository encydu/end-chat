class_name SceneOverlay
extends CinematicOverlay



























signal revealed

const SCENES: = {
	"scene1": preload("res://assets/cinematique/scene1.png"), 
	"scene2": preload("res://assets/cinematique/scene2.png"), 
	"scene3": preload("res://assets/cinematique/scene3.png"), 
}



const BLACKOUT: = Color(0.0, 0.0, 0.0, 1.0)



const BACKDROP_Z: = 870

const IMAGE_FADE: = 0.8

var _image: Texture2D
var _image_alpha: = 0.0
var _ending: = false





func configure_texture(texture: Texture2D) -> void :
	_image = texture

static func has_scene(scene_id: String) -> bool:
	return SCENES.has(scene_id)

func configure(scene_id: String) -> void :
	_image = SCENES.get(scene_id)

func _ready() -> void :
	super ()
	z_index = BACKDROP_Z

func _draw() -> void :


	draw_rect(Rect2(Vector2.ZERO, size), BLACKOUT)
	if _image == null or _image_alpha <= 0.0:
		return
	var target: = image_rect(size)
	if target.size.x > 0.0 and target.size.y > 0.0:
		draw_texture_rect(_image, target, false, Color(1.0, 1.0, 1.0, _image_alpha))



func image_rect(available: Vector2) -> Rect2:
	if _image == null:
		return Rect2()
	var source: = Vector2(_image.get_size())
	if source.x <= 0.0 or source.y <= 0.0 or available.x <= 0.0 or available.y <= 0.0:
		return Rect2()
	var ratio: = minf(available.x / source.x, available.y / source.y)
	var target: = source * ratio


	return Rect2(((available - target) * 0.5).round(), target)

func _play() -> void :
	if _image == null:

		dismiss()
		return
	var tween: = create_tween()
	tween.tween_method(_set_image_alpha, 0.0, 1.0, IMAGE_FADE).set_delay(FADE_IN)
	tween.tween_callback(revealed.emit)

func is_ending() -> bool:
	return _ending


func close_scene() -> void :
	if _ending:
		return
	_ending = true
	if _image == null:
		dismiss()
		return
	var tween: = create_tween()
	tween.tween_method(_set_image_alpha, _image_alpha, 0.0, IMAGE_FADE)
	tween.tween_callback(dismiss)

func _set_image_alpha(value: float) -> void :
	_image_alpha = value
	queue_redraw()
