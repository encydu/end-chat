class_name NovaCollectibleCard
extends PanelContainer


var tint: = Color("b58bf5")
var foil: = 0.35
var ui_scale: = 1.0
var _hover: = 0.0
var _sheen: ColorRect
var _surface: ShaderMaterial
var _face: StyleBoxFlat
var _last_pointer: = Vector2(-10, -10)
static var _finish_shader: Shader

const FINISH: = "\nshader_type canvas_item;\nrender_mode unshaded;\nuniform vec2 pointer = vec2(0.5);\nuniform float hover = 0.0;\nuniform float foil = 0.35;\nuniform vec4 accent : source_color = vec4(0.7, 0.5, 1.0, 1.0);\nvoid fragment() {\n\tvec2 uv = UV;\n\tfloat glow = exp(-length((uv - pointer) * vec2(1.0, 1.5)) * 5.5);\n\tfloat sweep = max(0.0, 1.0 - abs(uv.x * 0.68 + uv.y * 0.32 - pointer.x * 0.7 - pointer.y * 0.3) * 8.0);\n\tvec3 prism = 0.5 + 0.5 * cos(vec3(0.0, 2.1, 4.2) + (uv.x * 7.0 + uv.y * 4.0 + pointer.x * 3.0));\n\tvec3 color = mix(vec3(1.0), mix(accent.rgb, prism, 0.55), foil * 0.7);\n\tfloat edges = smoothstep(0.0, 0.02, uv.x) * (1.0 - smoothstep(0.98, 1.0, uv.x))\n\t\t* smoothstep(0.0, 0.02, uv.y) * (1.0 - smoothstep(0.98, 1.0, uv.y));\n\tCOLOR = vec4(color, hover * (glow * 0.17 + sweep * 0.17 * foil) * edges);\n}\n"


















func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_PASS
	_face = get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	if _face != null: add_theme_stylebox_override("panel", _face)
	_sheen = ColorRect.new()
	_sheen.name = "FoilFinish"
	_sheen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _finish_shader == null:
		_finish_shader = Shader.new()
		_finish_shader.code = FINISH
	_surface = ShaderMaterial.new()
	_surface.shader = _finish_shader
	_surface.set_shader_parameter("accent", tint)
	_surface.set_shader_parameter("foil", foil)
	_sheen.material = _surface
	_sheen.visible = false
	add_child(_sheen)
	resized.connect( func() -> void : pivot_offset = size * 0.5)
	pivot_offset = size * 0.5

func _process(delta: float) -> void :
	if not is_visible_in_tree():
		if _hover > 0: _reset_finish()
		return
	var control: = get_viewport().gui_get_hovered_control()
	var over: = control != null and (control == self or is_ancestor_of(control))
	var target: = 1.0 if over else 0.0
	if target == 0.0 and _hover < 0.001: return
	_hover = lerpf(_hover, target, minf(1.0, delta * 13.0))
	var pointer: = get_local_mouse_position() / size.max(Vector2.ONE)
	pointer = pointer.clamp(Vector2.ZERO, Vector2.ONE)
	rotation = lerp_angle(rotation, (pointer.x - 0.5) * 0.045 * _hover, minf(delta * 12, 1))
	scale = Vector2.ONE * (1.0 + 0.025 * _hover)
	z_index = 2 if _hover > 0.05 else 0
	_sheen.visible = _hover > 0.01
	_surface.set_shader_parameter("hover", _hover)
	_surface.set_shader_parameter("pointer", pointer)
	if _face != null:
		_face.shadow_color = Color(tint, 0.1 + _hover * 0.2)
		_face.shadow_size = int((7 + _hover * 12) * ui_scale)
		_face.border_color = Color(tint, 0.58 + _hover * 0.35)
	if target == 0.0 and _hover < 0.001: _reset_finish()

func _reset_finish() -> void :
	_hover = 0
	rotation = 0
	scale = Vector2.ONE
	z_index = 0
	if is_instance_valid(_sheen): _sheen.hide()
