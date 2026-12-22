extends Node3D







const Shaders = preload("res://src/apps/novashop/shop_shaders.gd")

var _stars: MultiMeshInstance3D
var _star_mat: ShaderMaterial
var _nebulae: Array = []
var _const_stars: MultiMeshInstance3D
var _const_mat: ShaderMaterial
var _lines: MeshInstance3D
var _lines_mesh: ImmediateMesh
var _palette: = [Color("4b23a8"), Color("ff2e88")]

static var _noise_textures: Array = []

func build(star_count: int, seed_value: int = 7) -> void :
	var rng: = RandomNumberGenerator.new()
	rng.seed = seed_value
	_build_noise()

	var specs: = [
		{"pos": Vector3(-6, 4, -70), "size": 95.0, "tex": 0, "i": 0.55, "rot": 0.4}, 
		{"pos": Vector3(10, -8, -58), "size": 75.0, "tex": 1, "i": 0.45, "rot": -0.9}, 
		{"pos": Vector3(-12, -14, -46), "size": 55.0, "tex": 0, "i": 0.32, "rot": 2.1}, 
		{"pos": Vector3(8, 12, -40), "size": 45.0, "tex": 1, "i": 0.28, "rot": 1.2}, 
	]
	for spec in specs:
		var quad: = QuadMesh.new()
		quad.size = Vector2(spec.size, spec.size)
		var mi: = MeshInstance3D.new()
		mi.mesh = quad
		var m: = Shaders.material("nebula")
		mi.material_override = m
		mi.set_meta("tex", spec.tex)
		mi.position = spec.pos
		mi.rotation.z = spec.rot
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("base_i", spec.i)
		add_child(mi)
		_nebulae.append(mi)

	var mm: = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _unit_quad()
	mm.instance_count = star_count
	var palette: = [Color("ffffff"), Color("e6dcff"), Color("ffd6ec"), Color("cfe0ff"), Color("fff1d6")]
	var colors: Array = []
	var customs: Array = []
	for i in star_count:
		var z: = - lerpf(6.0, 75.0, pow(rng.randf(), 0.7))
		var spread: = - z * 0.9 + 3.0
		var p: = Vector3(rng.randf_range( - spread, spread), rng.randf_range( - spread * 1.3, spread * 1.3), z)
		var size: = lerpf(0.018, 0.05, rng.randf()) * ( - z) * 0.11 + 0.01
		var bright: = pow(rng.randf(), 2.2)
		var c: Color = palette[rng.randi() % palette.size()]
		colors.append(Color(c.r, c.g, c.b, 0.25 + bright * 0.9))
		customs.append(Color(p.x, p.y, p.z, floor(size * 1000.0) + rng.randf() * 0.999))
	_fill(mm, colors, customs)
	_stars = MultiMeshInstance3D.new()
	_stars.multimesh = mm
	_star_mat = Shaders.material("stars")
	_stars.material_override = _star_mat
	_stars.custom_aabb = AABB(Vector3(-200, -200, -200), Vector3(400, 400, 400))
	_stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_stars)

	_const_stars = MultiMeshInstance3D.new()
	_const_mat = Shaders.material("stars")
	_const_mat.set_shader_parameter("twinkle", 0.2)
	_const_stars.material_override = _const_mat
	_const_stars.custom_aabb = AABB(Vector3(-200, -200, -200), Vector3(400, 400, 400))
	add_child(_const_stars)
	_lines_mesh = ImmediateMesh.new()
	_lines = MeshInstance3D.new()
	_lines.mesh = _lines_mesh
	_lines.material_override = Shaders.material("lines")
	_lines.custom_aabb = AABB(Vector3(-200, -200, -200), Vector3(400, 400, 400))
	add_child(_lines)
	set_palette(_palette[0], _palette[1], 1.0)
	set_constellation_alpha(0.0)

static func _unit_quad() -> QuadMesh:
	var q: = QuadMesh.new()
	q.size = Vector2(2, 2)
	return q






static var _noise_task: = -1
static var _noise_images: Array = []

static func _make_noise(out: Array) -> void :
	for k in 2:
		var dens: = FastNoiseLite.new()
		dens.seed = 11 + k * 31
		dens.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		dens.frequency = 0.011
		dens.fractal_type = FastNoiseLite.FRACTAL_FBM
		dens.fractal_octaves = 5
		var hue: = FastNoiseLite.new()
		hue.seed = 97 + k * 13
		hue.frequency = 0.006
		out.append([dens.get_image(256, 256, false, false, false), hue.get_image(256, 256, false, false, false)])

func _build_noise() -> void :
	if not _noise_textures.is_empty() or _noise_task >= 0:
		return
	_noise_images = []
	_noise_task = WorkerThreadPool.add_task(_make_noise.bind(_noise_images), false, "novashop nebulas")


func poll() -> bool:
	if _noise_textures.is_empty():
		if _noise_task < 0 or not WorkerThreadPool.is_task_completed(_noise_task):
			return false
		WorkerThreadPool.wait_for_task_completion(_noise_task)
		_noise_task = -1
		for pair in _noise_images:
			_noise_textures.append([ImageTexture.create_from_image(pair[0]), ImageTexture.create_from_image(pair[1])])
		_noise_images = []
	if _nebulae_ready or _noise_textures.size() < 2:
		return false
	_nebulae_ready = true
	for mi in _nebulae:
		var m: ShaderMaterial = mi.material_override
		var k: int = mi.get_meta("tex")
		m.set_shader_parameter("density_tex", _noise_textures[k][0])
		m.set_shader_parameter("hue_tex", _noise_textures[k][1])
	return true

var _nebulae_ready: = false



static func _fill(mm: MultiMesh, colors: Array, customs: Array) -> void :
	var buf: = PackedFloat32Array()
	buf.resize(mm.instance_count * 20)
	var o: = 0
	for i in mm.instance_count:
		var c: Color = colors[i]
		var d: Color = customs[i]
		buf[o] = 1.0;buf[o + 5] = 1.0;buf[o + 10] = 1.0
		buf[o + 12] = c.r;buf[o + 13] = c.g;buf[o + 14] = c.b;buf[o + 15] = c.a
		buf[o + 16] = d.r;buf[o + 17] = d.g;buf[o + 18] = d.b;buf[o + 19] = d.a
		o += 20
	mm.buffer = buf

var _last_palette: = []
func set_palette(c1: Color, c2: Color, intensity: float) -> void :
	var key: = [c1, c2, intensity]
	if key == _last_palette:
		return
	_last_palette = key
	for mi in _nebulae:
		var m: ShaderMaterial = mi.material_override
		m.set_shader_parameter("c1", c1)
		m.set_shader_parameter("c2", c2)
		m.set_shader_parameter("intensity", float(mi.get_meta("base_i")) * intensity)



var _last_light: = -1.0
var _last_speed: = -1.0
func set_time(speed: float, star_brightness: float = 1.0) -> void :
	if star_brightness != _last_light:
		_last_light = star_brightness
		_star_mat.set_shader_parameter("brightness", star_brightness)
	if speed != _last_speed:
		_last_speed = speed
		_star_mat.set_shader_parameter("speed", speed)
		_const_mat.set_shader_parameter("speed", speed)





func set_constellation(points: Array, lit: Array, color: Color, joined: Array = []) -> void :
	_lines_mesh.clear_surfaces()
	if points.is_empty():
		_const_stars.visible = false
		_lines.visible = false
		return
	var mm: = _const_stars.multimesh
	if mm == null or mm.instance_count != points.size():
		mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = _unit_quad()
		mm.instance_count = points.size()
		_const_stars.multimesh = mm
	var colors: Array = []
	var customs: Array = []
	for i in points.size():
		var p: Vector3 = points[i]
		var on: bool = lit[i]
		var c: = color.lerp(Color.WHITE, 0.35) if on else Color(0.62, 0.56, 0.8)
		var size: = 0.34 if on else 0.11
		colors.append(Color(c.r, c.g, c.b, 1.0 if on else 0.55))
		customs.append(Color(p.x, p.y, p.z, floor(size * 1000.0) + float(i % 7) / 7.0))
	_fill(mm, colors, customs)
	_lines_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	var any: = false
	for i in points.size() - 1:
		if not joined.is_empty() and not joined[i + 1]:
			continue
		var both: bool = lit[i] and lit[i + 1]
		var a: = 0.75 if both else 0.2
		var c: = color.lerp(Color.WHITE, 0.3)
		_lines_mesh.surface_set_color(Color(c.r, c.g, c.b, a))
		_lines_mesh.surface_add_vertex(points[i])
		_lines_mesh.surface_set_color(Color(c.r, c.g, c.b, a))
		_lines_mesh.surface_add_vertex(points[i + 1])
		any = true
	if not any:
		_lines_mesh.surface_add_vertex(points[0])
		_lines_mesh.surface_add_vertex(points[0])
	_lines_mesh.surface_end()
	set_constellation_alpha(0.0)

func set_constellation_alpha(alpha: float) -> void :
	_const_stars.visible = alpha > 0.003 and _const_stars.multimesh != null
	_lines.visible = _const_stars.visible
	_const_mat.set_shader_parameter("brightness", alpha)
	(_lines.material_override as ShaderMaterial).set_shader_parameter("alpha", alpha)




static func constellation_points(girl: String, count: int, center: Vector3, extent: Vector2) -> Dictionary:
	var rng: = RandomNumberGenerator.new()
	rng.seed = hash(girl)
	var points: Array = []
	var joined: Array = []


	var branches: = clampi(int(ceil(float(count) / 16.0)), 5, 18)
	var per: = int(ceil(float(count) / float(branches)))
	for b in branches:
		var angle: = TAU * float(b) / float(branches) + rng.randf_range(-0.3, 0.3)
		var p: = Vector2.ZERO
		var heading: = angle
		for k in per:
			if points.size() >= count:
				break
			heading += rng.randf_range(-0.45, 0.45)
			p += Vector2(cos(heading), sin(heading)) * rng.randf_range(0.05, 0.1)
			points.append(center + Vector3(p.x * extent.x, p.y * extent.y, rng.randf_range(-1.0, 1.0)))
			joined.append(k > 0)
	return {"points": points, "joined": joined}
