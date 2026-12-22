extends Node










const Shaders = preload("res://src/apps/novashop/shop_shaders.gd")
const CardScript = preload("res://src/apps/novashop/shop_card_3d.gd")
const SpaceScript = preload("res://src/apps/novashop/shop_space.gd")
const FxScript = preload("res://src/apps/novashop/shop_fx.gd")

const CARD_POOL: = 22
const ORB_POOL: = 8

var phone: = true
var vp: SubViewport
var cam: Camera3D
var world: Node3D
var space: Node3D
var fx: Node3D
var cards: Array = []
var orbs: Array = []
var view: TextureRect

var rs: = 1.0
var ctrl_size: = Vector2(1080, 1920)
var _active: = false

func build(host: Control, is_phone: bool) -> void :
	phone = is_phone
	vp = SubViewport.new()
	vp.name = "ShopWorld"
	vp.size = Vector2i(64, 64)
	vp.own_world_3d = true
	vp.transparent_bg = false
	vp.disable_3d = false
	vp.gui_disable_input = true
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var env: = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("05030e")
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we: = WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	world = Node3D.new()
	vp.add_child(world)
	cam = Camera3D.new()
	if phone:
		cam.keep_aspect = Camera3D.KEEP_WIDTH
		cam.fov = 40.0
	else:
		cam.keep_aspect = Camera3D.KEEP_HEIGHT
		cam.fov = 36.0
	cam.near = 0.05
	cam.far = 200.0
	vp.add_child(cam)
	cam.current = true
	space = SpaceScript.new()
	world.add_child(space)
	space.build(650 if phone else 900)
	fx = FxScript.new()
	world.add_child(fx)


	for i in CARD_POOL:
		var c = CardScript.new()
		c.visible = false
		world.add_child(c)
		cards.append(c)
	for i in ORB_POOL:
		var q: = QuadMesh.new()
		q.size = Vector2(1, 1)
		var mi: = MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = Shaders.material("orb")
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(mi)
		orbs.append(mi)
	view = TextureRect.new()
	view.name = "Space3D"
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_SCALE
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	view.texture = vp.get_texture()
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(view)
	host.move_child(view, 0)


func resize(size_points: Vector2, pixels_per_point: float) -> void :
	ctrl_size = Vector2(maxf(size_points.x, 2.0), maxf(size_points.y, 2.0))
	var k: = clampf(pixels_per_point, 0.25, 2.0)


	var cap: = 1600.0 if phone else 1080.0
	k = minf(k, cap / ctrl_size.y)
	rs = k
	var px: = Vector2i(maxi(2, int(round(ctrl_size.x * k))), maxi(2, int(round(ctrl_size.y * k))))
	if vp.size != px:
		vp.size = px


func set_active(on: bool) -> void :
	if _active == on:
		return
	_active = on
	_still = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED

func is_active() -> bool:
	return _active



var _still: = false
func ensure_fx() -> void :
	if not fx_built:
		fx_built = true
		fx.build(6, 220, 3)

var fx_built: = false

func set_still(on: bool) -> void :
	if not _active or _still == on:
		return
	_still = on
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED if on else SubViewport.UPDATE_ALWAYS


func render_once() -> void :
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE




func to_ctrl(world_pos: Vector3) -> Vector2:
	if cam.is_position_behind(world_pos):
		return Vector2(-99999, -99999)
	return cam.unproject_position(world_pos) / rs


func _half_vfov() -> float:
	var half: = deg_to_rad(cam.fov) * 0.5
	if cam.keep_aspect == Camera3D.KEEP_WIDTH:
		return atan(tan(half) * ctrl_size.y / ctrl_size.x)
	return half


func px_per_unit(depth: float) -> float:
	return ctrl_size.y / (2.0 * depth * tan(_half_vfov()))



func at(ctrl_pt: Vector2, depth: float) -> Vector3:
	var unit: = px_per_unit(depth)
	var c: = ctrl_size * 0.5
	return Vector3((ctrl_pt.x - c.x) / unit, - (ctrl_pt.y - c.y) / unit, - depth)


func card_rect(c) -> Rect2:
	var center: = to_ctrl(c.global_position as Vector3)
	var local: Vector3 = cam.global_transform.affine_inverse() * (c.global_position as Vector3)
	var depth: = maxf(0.05, - local.z)
	var unit: float = px_per_unit(depth) * float(c.scale.x)
	var half: Vector2 = Vector2(CardScript.W * 0.5, 0.5) * unit
	return Rect2(center - half, half * 2.0)

var orb_used: Array = []

func begin_frame() -> void :
	for c in cards:
		c.used = false
	orb_used = []
	orb_used.resize(orbs.size())
	orb_used.fill(false)
	fx.begin_frame()

func end_frame() -> void :
	for c in cards:
		if c.visible and not c.used:
			c.visible = false
	for i in orbs.size():
		if (orbs[i] as Node3D).visible and not orb_used[i]:
			(orbs[i] as Node3D).visible = false
	fx.end_frame()

func hide_all() -> void :
	for c in cards:
		c.visible = false
	for o in orbs:
		o.visible = false
	fx.hide_all()
