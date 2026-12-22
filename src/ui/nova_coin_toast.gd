class_name NovaCoinToast
extends Control












const NovaCoinGlyphScript = preload("res://src/ui/nova_coin_glyph.gd")
const NovaCoinServiceScript = preload("res://src/services/nova_coin.gd")

const GAIN: = Color(0.49, 0.89, 0.69)
const LOSS: = Color(1.0, 0.45, 0.56)
const RISE: = 22.0
const HOLD: = 0.85
const FADE: = 0.55

static func create(delta: int, unit: float = 1.0) -> NovaCoinToast:
	var toast: = NovaCoinToast.new()
	toast.delta = delta
	toast.unit = unit
	return toast

var delta: = 0
var unit: = 1.0

func _ready() -> void :
	name = "NovaCoinToast"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tint: = GAIN if delta > 0 else LOSS
	var panel: = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face: = StyleBoxFlat.new()
	face.bg_color = Color(0.04, 0.03, 0.07, 0.88)
	face.set_corner_radius_all(int(round(13.0 * unit)))
	face.set_border_width_all(maxi(int(round(1.0 * unit)), 1))
	face.border_color = Color(tint, 0.75)
	face.content_margin_left = 9.0 * unit
	face.content_margin_right = 10.0 * unit
	face.content_margin_top = 4.0 * unit
	face.content_margin_bottom = 4.0 * unit
	panel.add_theme_stylebox_override("panel", face)
	add_child(panel)

	var row: = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", int(round(5.0 * unit)))
	panel.add_child(row)
	row.add_child(NovaCoinGlyphScript.create(14.0 * unit))

	var label: = Label.new()
	label.name = "Delta"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


	label.text = "%s%s" % ["+" if delta > 0 else "−", NovaCoinServiceScript.format_amount(absi(delta))]
	label.add_theme_font_size_override("font_size", int(round(13.0 * unit)))
	label.add_theme_color_override("font_color", tint)
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.75))
	label.add_theme_constant_override("outline_size", maxi(int(round(2.0 * unit)), 1))
	row.add_child(label)

func text() -> String:
	var label: = find_child("Delta", true, false) as Label
	return label.text if label != null else ""



func play() -> void :
	modulate.a = 0.0
	var start: = position.y



	var rise: = create_tween()
	rise.tween_property(self, "position:y", start - RISE * unit, HOLD + FADE)\
	.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var fade: = create_tween()
	fade.tween_property(self, "modulate:a", 1.0, 0.16)
	fade.tween_interval(maxf(HOLD - 0.16, 0.0))
	fade.tween_property(self, "modulate:a", 0.0, FADE)
	fade.tween_callback(queue_free)
