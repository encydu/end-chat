class_name NovaCoinPanel
extends PanelContainer

const NovaCoinGlyphScript = preload("res://src/ui/nova_coin_glyph.gd")
const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const NovaCoinBadgeScript = preload("res://src/ui/nova_coin_badge.gd")
const NovaCoinServiceScript = preload("res://src/services/nova_coin.gd")

const WIDTH: = 330.0

const INK: = Color(0.949, 0.953, 0.965)
const DIM: = Color(0.647, 0.663, 0.702)
const FAINT: = Color(0.463, 0.478, 0.518)
const OK: = Color(0.49, 0.89, 0.69)
const BAD: = Color(1.0, 0.45, 0.55)
const FACE: = Color(0.075, 0.058, 0.125, 0.98)

var service: NovaCoin
var scale_unit: = 1.0

var _glyph: NovaCoinGlyph
var _amount: Label
var _status: Label

static func create(nova: NovaCoin, unit: float) -> NovaCoinPanel:
	var panel: = NovaCoinPanel.new()
	panel.service = nova
	panel.scale_unit = unit
	return panel

func _ready() -> void :
	name = "NovaCoinPanel"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(WIDTH * scale_unit, 0.0)
	var face: = StyleBoxFlat.new()
	face.bg_color = FACE
	face.set_corner_radius_all(int(round(14.0 * scale_unit)))
	face.set_border_width_all(1)
	face.border_color = Color(1.0, 1.0, 1.0, 0.12)
	face.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	face.shadow_size = int(round(24.0 * scale_unit))
	face.shadow_offset = Vector2(0.0, 8.0 * scale_unit)
	face.anti_aliasing = true
	add_theme_stylebox_override("panel", face)
	_build()
	if service != null:
		service.changed.connect(refresh)
	refresh()

func _px(value: float) -> int:
	return int(round(value * scale_unit))

func _build() -> void :
	var margin: = UiKit.pad(self, _px(18), _px(16), _px(18), _px(16))
	var column: = UiKit.column(margin, _px(10), false)

	var header: = UiKit.row(column, _px(10))
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	_glyph = NovaCoinGlyphScript.create(36.0 * scale_unit)
	header.add_child(_glyph)
	var titles: = UiKit.column(header, 0, true)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_amount = Label.new()
	_amount.name = "Amount"
	NovaCoinBadgeScript.style_gold(_amount, _px(24), _px(2))
	titles.add_child(_amount)
	var caption: = UiKit.plain_label(TextCatalogScript.ui_text("novacoin.balance_caption", "NovaCoins"), _px(11), FAINT)
	caption.name = "Caption"
	titles.add_child(caption)

	var hint: = UiKit.wrapped_label(TextCatalogScript.ui_text("novacoin.manual_hint", "Balance is set by hand here."), _px(12), DIM)
	column.add_child(hint)

	var actions: = UiKit.row(column, _px(8))
	var add_button: = UiKit.sized_button(TextCatalogScript.ui_text("novacoin.add_button", "+ 1 000"), Vector2(0.0, 30.0 * scale_unit), _px(12), Control.SIZE_EXPAND_FILL)
	add_button.name = "Add"
	add_button.pressed.connect( func() -> void :
		if service != null: service.add(NovaCoinServiceScript.STEP))
	actions.add_child(add_button)
	var sub_button: = UiKit.sized_button(TextCatalogScript.ui_text("novacoin.sub_button", "− 1 000"), Vector2(0.0, 30.0 * scale_unit), _px(12), Control.SIZE_EXPAND_FILL)
	sub_button.name = "Sub"
	sub_button.pressed.connect( func() -> void :
		if service != null: service.add(-NovaCoinServiceScript.STEP))
	actions.add_child(sub_button)
	var reset_button: = UiKit.sized_button(TextCatalogScript.ui_text("novacoin.reset_button", "Reset to zero"), Vector2(0.0, 30.0 * scale_unit), _px(12), Control.SIZE_EXPAND_FILL)
	reset_button.name = "Reset"
	reset_button.pressed.connect( func() -> void :
		if service != null: service.unlink())
	actions.add_child(reset_button)

	_status = UiKit.wrapped_label("", _px(11), FAINT)
	_status.name = "Status"
	_status.visible = false
	column.add_child(_status)

	var inner: = (WIDTH - 36.0) * scale_unit
	for label in [hint, _status]:
		(label as Control).size = Vector2(inner, 0.0)

func _set_status(text: String, color: Color) -> void :
	if _status == null:
		return
	_status.text = text
	_status.visible = not text.is_empty()
	_status.add_theme_color_override("font_color", color)

func refresh() -> void :
	if _amount == null or service == null:
		return
	_glyph.brightness = 1.0
	_amount.text = NovaCoinServiceScript.format_amount(service.balance)
