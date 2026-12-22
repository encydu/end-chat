class_name NovaCoinBadge
extends Button







const NovaCoinGlyphScript = preload("res://src/ui/nova_coin_glyph.gd")
const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const NovaCoinServiceScript = preload("res://src/services/nova_coin.gd")

const GOLD: = Color(0.98, 0.8, 0.34)
const GOLD_OUTLINE: = Color(0.42, 0.24, 0.02, 0.85)
const DIM: = Color(0.7, 0.68, 0.76)





const SHINE_SHADER: = "\nshader_type canvas_item;\nuniform float period = 260.0;\nuniform float speed = 70.0;\nuniform float width = 0.14;\nuniform float strength = 0.85;\nvoid fragment() {\n\tvec4 c = texture(TEXTURE, UV) * COLOR;\n\tfloat x = mod(FRAGCOORD.x + FRAGCOORD.y * 0.35 - TIME * speed, period) / period;\n\tfloat band = smoothstep(width, 0.0, abs(x - 0.5));\n\tc.rgb += band * strength * c.a;\n\tCOLOR = c;\n}\n"














var service: NovaCoin
var unit: = 1.0

var _glyph: NovaCoinGlyph
var _amount: Label

static func create(nova: NovaCoin, phone: bool) -> NovaCoinBadge:
	var badge: = NovaCoinBadge.new()
	badge.service = nova
	badge.unit = 2.4 if phone else 1.0
	return badge


static func shine_material() -> ShaderMaterial:
	var shader: = Shader.new()
	shader.code = SHINE_SHADER
	var material: = ShaderMaterial.new()
	material.shader = shader
	return material

static func style_gold(label: Label, font_size: int, outline: int) -> void :
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", GOLD)
	label.add_theme_color_override("font_outline_color", GOLD_OUTLINE)
	label.add_theme_constant_override("outline_size", outline)
	label.material = shine_material()

func _ready() -> void :
	name = "NovaCoin"
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tooltip_text = TextCatalogScript.ui_text("novacoin.tooltip", "NovaCoin — your currency")
	var height: = 26.0 * unit
	custom_minimum_size = Vector2(0.0, height)
	var face: = StyleBoxFlat.new()
	face.bg_color = Color(1.0, 1.0, 1.0, 0.0)
	face.set_corner_radius_all(int(round(height * 0.5)))
	face.content_margin_left = 8.0 * unit
	face.content_margin_right = 9.0 * unit
	add_theme_stylebox_override("normal", face)
	var hover: = face.duplicate()
	hover.bg_color = Color(1.0, 1.0, 1.0, 0.08)
	add_theme_stylebox_override("hover", hover)
	var pressed: = face.duplicate()
	pressed.bg_color = Color(1.0, 1.0, 1.0, 0.14)
	add_theme_stylebox_override("pressed", pressed)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	var row: = HBoxContainer.new()
	row.name = "Row"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", int(round(5.0 * unit)))
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = face.content_margin_left
	row.offset_right = - face.content_margin_right
	row.offset_top = 0.0
	row.offset_bottom = 0.0
	add_child(row)

	_glyph = NovaCoinGlyphScript.create(17.0 * unit)
	row.add_child(_glyph)

	_amount = Label.new()
	_amount.name = "Amount"
	_amount.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_amount.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_amount)

	if service != null:
		service.changed.connect(refresh)
	refresh()



func refresh() -> void :
	if _amount == null:
		return
	var font_size: = int(round(12.0 * unit))
	if service != null and service.linked:
		_glyph.brightness = 1.0
		style_gold(_amount, font_size, int(round(1.5 * unit)))
		_amount.text = NovaCoinServiceScript.format_amount(service.balance)
	else:
		_glyph.brightness = 0.35
		_amount.material = null
		_amount.add_theme_font_size_override("font_size", font_size)
		_amount.add_theme_color_override("font_color", DIM)
		_amount.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
		_amount.add_theme_constant_override("outline_size", 0)
		_amount.text = TextCatalogScript.ui_text("novacoin.link_short", "Link")
	_fit()



func _fit() -> void :
	var face: = get_theme_stylebox("normal") as StyleBoxFlat
	var margins: = (face.content_margin_left + face.content_margin_right) if face != null else 17.0 * unit
	var row: = get_node_or_null("Row") as HBoxContainer
	var separation: = float(row.get_theme_constant("separation")) if row != null else 5.0 * unit
	var width: = margins + _glyph.custom_minimum_size.x + separation + _amount.get_minimum_size().x
	custom_minimum_size = Vector2(ceilf(width), 26.0 * unit)

func amount_text() -> String:
	return _amount.text if _amount != null else ""
