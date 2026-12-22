class_name DesktopImageThumbnail
extends TextureRect

var image_id: = ""
static var _frame: = -1
static var _loaded_this_frame: = 0

func _ready() -> void :
	texture = load("res://assets/ui/desktop/images.svg")

func _process(_delta: float) -> void :
	if not is_visible_in_tree(): return
	var ancestor: = get_parent()
	while ancestor != null and not ancestor is ScrollContainer: ancestor = ancestor.get_parent()
	if ancestor is ScrollContainer and not get_global_rect().intersects(ancestor.get_global_rect()): return
	var frame: = Engine.get_process_frames()
	if frame != _frame: _frame = frame;_loaded_this_frame = 0
	if _loaded_this_frame >= 2: return
	_loaded_this_frame += 1
	var photo: = DesktopImageLibrary.thumbnail(image_id)
	if photo != null: texture = photo
	set_process(false)
