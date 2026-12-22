extends Node3D








const Shaders = preload("res://src/apps/novashop/shop_shaders.gd")
const W: = 0.714

var art: Texture2D
var art_aspect: = 0.684
var locked: = false
var rarity_color: = Color("aab4c3")
var tint: = Color("b89bff")
var foil: = 0.0
var light: = Vector2(0.3, 0.25)
var sheen: = 0.6
var edge_glow: = 0.0
var flash: = 0.0
var fade: = 0.0
var opacity: = 1.0
var halo: = 0.0
var halo_color: = Color.WHITE
var halo_spread: = 11.0
var shadow: = 0.45
var flip: = 0.0


var hide_face: = false


var used: = false

var _flip_node: Node3D
var _front: MeshInstance3D
var _back: MeshInstance3D
var _edge: MeshInstance3D
var _halo: MeshInstance3D
var _shadow: MeshInstance3D
var _mf: ShaderMaterial
var _mb: ShaderMaterial
var _mh: ShaderMaterial
var _ms: ShaderMaterial
var _medge: StandardMaterial3D

static var _quad: QuadMesh
static var _big_quad: QuadMesh
static var _edge_mesh: BoxMesh

func _init() -> void :
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(W, 1.0)
		_big_quad = QuadMesh.new()
		_big_quad.size = Vector2(W + 2.2, 3.2)
		_edge_mesh = BoxMesh.new()
		_edge_mesh.size = Vector3(W - 0.05, 0.95, 0.007)
	_shadow = MeshInstance3D.new()
	_shadow.mesh = _big_quad
	_ms = Shaders.material("shadow")
	_ms.set_shader_parameter("card_size", Vector2(W * 0.5 / (W * 0.5 + 1.1), 0.5 / 1.6))
	_shadow.material_override = _ms
	_shadow.position = Vector3(0.05, -0.09, -0.12)
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadow)
	_halo = MeshInstance3D.new()
	_halo.mesh = _big_quad
	_mh = Shaders.material("glow")
	_mh.set_shader_parameter("card_size", Vector2(W * 0.5 / (W * 0.5 + 1.1), 0.5 / 1.6))
	_halo.material_override = _mh
	_halo.position = Vector3(0, 0, -0.03)
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_halo)
	_flip_node = Node3D.new()
	add_child(_flip_node)
	_front = MeshInstance3D.new()
	_front.mesh = _quad
	_mf = Shaders.material("card")
	_front.material_override = _mf
	_front.position.z = 0.0042
	_front.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flip_node.add_child(_front)
	_back = MeshInstance3D.new()
	_back.mesh = _quad
	_mb = Shaders.material("card")
	_mb.set_shader_parameter("back", true)
	_back.material_override = _mb
	_back.position.z = -0.0042
	_back.rotation.y = PI
	_back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flip_node.add_child(_back)
	_edge = MeshInstance3D.new()
	_edge.mesh = _edge_mesh
	_medge = StandardMaterial3D.new()
	_medge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_medge.albedo_color = Color("8c7fb0")
	_edge.material_override = _medge
	_edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flip_node.add_child(_edge)

func apply() -> void :
	_flip_node.rotation.y = flip
	var facing_front: = cos(flip) >= 0.0
	_front.visible = opacity > 0.003
	_back.visible = opacity > 0.003
	for m in [_mf, _mb]:
		_p(m, "rarity_color", rarity_color)
		_p(m, "base_tint", tint)
		_p(m, "sheen", sheen)
		_p(m, "fade", fade)
		_p(m, "opacity", opacity)
	_p(_mf, "back", hide_face)
	_p(_mf, "art", art)
	_p(_mf, "art_aspect", art_aspect)
	_p(_mf, "locked", locked or art == null)
	_p(_mf, "foil", foil)
	_p(_mf, "flash", flash)
	_p(_mf, "light", light)

	_p(_mb, "light", Vector2(1.0 - light.x, light.y))
	_p(_mb, "edge_glow", edge_glow)
	_p(_mb, "flash", flash * 0.6)
	_p(_mf, "edge_glow", edge_glow * 0.5)
	var edge_col: = Color("8c7fb0").lerp(rarity_color, 0.5 if facing_front else 0.0).lerp(Color("070512"), fade)
	_medge.albedo_color = edge_col


	_edge.visible = opacity > 0.97
	_p(_mh, "color", halo_color)
	_p(_mh, "intensity", halo * opacity)
	_p(_mh, "spread", halo_spread)
	_halo.visible = halo > 0.003 and opacity > 0.003
	_p(_ms, "strength", shadow * opacity)
	_shadow.visible = shadow > 0.003 and opacity > 0.003



static func _p(m: ShaderMaterial, key: String, value: Variant) -> void :
	var memo: Dictionary = m.get_meta("memo") if m.has_meta("memo") else {}
	if memo.has(key) and memo[key] == value:
		return
	memo[key] = value
	if not m.has_meta("memo"):
		m.set_meta("memo", memo)
	m.set_shader_parameter(key, value)


func set_draw_bias(value: float) -> void :
	for node in [_front, _back, _edge]:
		(node as MeshInstance3D).sorting_offset = value
