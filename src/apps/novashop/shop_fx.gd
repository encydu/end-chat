extends Node3D







const Shaders = preload("res://src/apps/novashop/shop_shaders.gd")

var _sparks: Array = []
var _rings: Array = []
var _rays: MeshInstance3D

func build(spark_sets: int, sparks_per_set: int, ring_count: int) -> void :
	var rng: = RandomNumberGenerator.new()
	rng.seed = 4242
	for s in spark_sets:
		var mm: = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		var q: = QuadMesh.new()
		q.size = Vector2(2, 2)
		mm.mesh = q
		mm.instance_count = sparks_per_set

		var buf: = PackedFloat32Array()
		buf.resize(sparks_per_set * 20)
		for i in sparks_per_set:

			var dir: = Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-0.35, 0.6)).normalized()
			var o: = i * 20
			buf[o] = 1.0;buf[o + 5] = 1.0;buf[o + 10] = 1.0
			buf[o + 12] = 1.0;buf[o + 13] = 1.0;buf[o + 14] = 1.0;buf[o + 15] = 1.0
			buf[o + 16] = dir.x;buf[o + 17] = dir.y;buf[o + 18] = dir.z;buf[o + 19] = rng.randf_range(0.8, 3.2)
		mm.buffer = buf
		var mi: = MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Shaders.material("sparks")
		mi.custom_aabb = AABB(Vector3(-50, -50, -50), Vector3(100, 100, 100))
		mi.visible = false
		add_child(mi)
		_sparks.append(mi)
	for r in ring_count:
		var q: = QuadMesh.new()
		q.size = Vector2(1, 1)
		var mi: = MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = Shaders.material("ring")
		mi.visible = false
		add_child(mi)
		_rings.append(mi)
	var rq: = QuadMesh.new()
	rq.size = Vector2(1, 1)
	_rays = MeshInstance3D.new()
	_rays.mesh = rq
	_rays.material_override = Shaders.material("rays")
	_rays.visible = false
	add_child(_rays)



func sparks(index: int, t: float, origin: Vector3, color_a: Color, color_b: Color, opts: Dictionary = {}) -> void :
	var mi: MultiMeshInstance3D = _sparks[index]
	_touched[mi] = true
	var life: float = opts.get("life", 1.6)
	var count: int = opts.get("count", mi.multimesh.instance_count)
	mi.visible = t >= 0.0 and t < life * 1.4
	if not mi.visible:
		return
	mi.multimesh.visible_instance_count = mini(count, mi.multimesh.instance_count)
	var key: = "%s|%s" % [color_a.to_html(), color_b.to_html()]
	if mi.get_meta("colors", "") != key:
		var rng: = RandomNumberGenerator.new()
		rng.seed = index * 31 + 5
		for i in mi.multimesh.instance_count:
			mi.multimesh.set_instance_color(i, color_a.lerp(color_b, rng.randf()))
		mi.set_meta("colors", key)
	var m: ShaderMaterial = mi.material_override
	m.set_shader_parameter("t", t)
	m.set_shader_parameter("origin", origin)
	m.set_shader_parameter("life", life)
	m.set_shader_parameter("drag", opts.get("drag", 2.4))
	m.set_shader_parameter("size", opts.get("size", 0.03))
	m.set_shader_parameter("gravity", opts.get("gravity", Vector3(0, -0.25, 0)))
	m.set_shader_parameter("implode", opts.get("implode", false))
	m.set_shader_parameter("intensity", opts.get("intensity", 1.0))

func ring(index: int, progress: float, at: Vector3, radius: float, color: Color, intensity: float = 1.0, width: float = 0.05) -> void :
	var mi: MeshInstance3D = _rings[index]
	_touched[mi] = true
	mi.visible = progress > 0.0 and progress < 1.0
	if not mi.visible:
		return
	mi.position = at
	mi.scale = Vector3(radius * 2.0, radius * 2.0, 1.0)
	var m: ShaderMaterial = mi.material_override
	m.set_shader_parameter("progress", progress)
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("intensity", intensity)
	m.set_shader_parameter("width", width)

func rays(intensity: float, at: Vector3, radius: float, spin: float, color: Color) -> void :
	_touched[_rays] = true
	_rays.visible = intensity > 0.002
	if not _rays.visible:
		return
	_rays.position = at
	_rays.scale = Vector3(radius * 2.0, radius * 2.0, 1.0)
	var m: ShaderMaterial = _rays.material_override
	m.set_shader_parameter("intensity", intensity)
	m.set_shader_parameter("spin", spin)
	m.set_shader_parameter("color", color)



func warm(at: Vector3) -> void :
	for mi in _sparks:
		_touched[mi] = true
		mi.visible = true
		(mi.material_override as ShaderMaterial).set_shader_parameter("t", -1.0)
		(mi.material_override as ShaderMaterial).set_shader_parameter("origin", at)
	for mi in _rings:
		_touched[mi] = true
		mi.visible = true
		mi.position = at
		(mi.material_override as ShaderMaterial).set_shader_parameter("intensity", 0.0)
		(mi.material_override as ShaderMaterial).set_shader_parameter("progress", 0.5)
	_touched[_rays] = true
	_rays.visible = true
	_rays.position = at
	(_rays.material_override as ShaderMaterial).set_shader_parameter("intensity", 0.0)

var _touched: Dictionary = {}

func begin_frame() -> void :
	_touched.clear()


func end_frame() -> void :
	if _rays == null:
		return
	for mi in _sparks:
		if mi.visible and not _touched.has(mi): mi.visible = false
	for mi in _rings:
		if mi.visible and not _touched.has(mi): mi.visible = false
	if _rays.visible and not _touched.has(_rays): _rays.visible = false

func hide_all() -> void :
	if _rays == null:
		return
	for mi in _sparks: mi.visible = false
	for mi in _rings: mi.visible = false
	_rays.visible = false
