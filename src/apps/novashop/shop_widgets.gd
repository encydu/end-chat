extends RefCounted
## NovaShop button / label / box widgets, extracted verbatim from nova_shop_screen.gd.
## Every builder is static and receives the screen instance as `host`.
## Behaviour, theme overrides and call order are unchanged.

const NovaCoinGlyphScript = preload("res://src/ui/nova_coin_glyph.gd")
const HudScript = preload("res://src/apps/novashop/shop_hud.gd")

const INK:= Color("f4f0f7")
const PINK:= Color("ff2e88")
const GOOD:= Color("7de2b0")

static func button_shell(content: Control, faces: Array, pad: Vector2) -> Button:
	var b:= Button.new()
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var states:= ["normal", "hover", "pressed", "focus", "disabled"]
	for k in states.size():
		b.add_theme_stylebox_override(states[k], faces[mini(k, faces.size() - 1)])
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(content)
	b.custom_minimum_size = content.get_combined_minimum_size() + pad * 2.0
	b.set_meta("content", content)
	b.set_meta("pad", pad)
	if pad != Vector2.ZERO:
		content.minimum_size_changed.connect( func() -> void:
			if is_instance_valid(b) and is_instance_valid(content):
				b.custom_minimum_size = content.get_combined_minimum_size() + pad * 2.0)
	return b

static func face(host: NovaShopScreen, bg: Color, radius: float, border:= Color(0, 0, 0, 0), border_w:= 0, shadow:= Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var f:= StyleBoxFlat.new()
	f.bg_color = bg
	f.set_corner_radius_all(host._hud.i(radius))
	f.set_border_width_all(border_w)
	f.border_color = border
	f.anti_aliasing = true
	if shadow.a > 0.0:
		f.shadow_color = shadow
		f.shadow_size = host._hud.i(14)
		f.shadow_offset = Vector2(0, host._hud.s(4))
	return f

static func row_box(host: NovaShopScreen, sep: float) -> HBoxContainer:
	var row:= HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", host._hud.i(sep))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return row

static func button_primary(host: NovaShopScreen, text: String, price: String, font:= 17.0) -> Button:
	var row:= row_box(host, 10)
	var label: Label = host._hud.label(text, font, Color.WHITE, true)
	label.name = "Text"
	label.add_theme_constant_override("shadow_outline_size", 0)
	row.add_child(label)
	var dot: Label = host._hud.label("·", font, Color(1, 1, 1, 0.6))
	dot.name = "Dot"
	row.add_child(dot)
	var amount:= row_box(host, 5)
	amount.name = "Price"
	amount.add_child(NovaCoinGlyphScript.create(host._hud.s(font * 1.1)))
	var pl: Label = host._hud.label(price, font, Color.WHITE, true)
	pl.name = "Amount"
	pl.add_theme_constant_override("shadow_outline_size", 0)
	amount.add_child(pl)
	row.add_child(amount)
	dot.visible = not price.is_empty()
	amount.visible = not price.is_empty()
	var faces:= [
		face(host, PINK, 18, Color(0, 0, 0, 0), 0, Color(PINK, 0.35)),
		face(host, PINK.lightened(0.08), 18, Color(0, 0, 0, 0), 0, Color(PINK, 0.45)),
		face(host, Color("c41a66"), 18),
		face(host, PINK.lightened(0.08), 18, Color(1, 1, 1, 0.7), maxi(1, host._hud.i(1)), Color(PINK, 0.45)),
		face(host, Color(PINK, 0.35), 18),
	]
	var b:= button_shell(row, faces, Vector2(host._hud.s(20), host._hud.s(11.5)))
	b.set_meta("kind", "primary")
	return b

static func set_primary(b: Button, text: String, price: String, color:= PINK) -> void:
	var row: Control = b.get_meta("content")
	(row.find_child("Text", false, false) as Label).text = text
	var amount: Control = row.find_child("Price", false, false)
	(amount.find_child("Amount", false, false) as Label).text = price
	amount.visible = not price.is_empty()
	(row.find_child("Dot", false, false) as Label).visible = not price.is_empty()
	var ink:= Color("10241a") if color == GOOD else Color.WHITE
	(row.find_child("Text", false, false) as Label).add_theme_color_override("font_color", ink)
	(amount.find_child("Amount", false, false) as Label).add_theme_color_override("font_color", ink)
	(b.get_theme_stylebox("normal") as StyleBoxFlat).bg_color = color
	(b.get_theme_stylebox("normal") as StyleBoxFlat).shadow_color = Color(color, 0.35)
	(b.get_theme_stylebox("hover") as StyleBoxFlat).bg_color = color.lightened(0.08)
	(b.get_theme_stylebox("focus") as StyleBoxFlat).bg_color = color.lightened(0.08)
	(b.get_theme_stylebox("pressed") as StyleBoxFlat).bg_color = color.darkened(0.2)
	(b.get_theme_stylebox("disabled") as StyleBoxFlat).bg_color = Color(color, 0.35)
	b.custom_minimum_size = row.get_combined_minimum_size() + (b.get_meta("pad") as Vector2) * 2.0

static func button_text(b: Button) -> String:
	if b == null:
		return ""
	if not b.has_meta("content"):
		return b.text
	var content: Control = b.get_meta("content")
	if content is Label:
		return (content as Label).text
	var label: Label = content.find_child("Text", false, false)
	var out:= label.text if label != null else ""
	var price: Control = content.find_child("Price", false, false)
	if price != null and price.visible:
		out += " · %s NC" % (price.find_child("Amount", false, false) as Label).text
	return out

static func button_secondary(host: NovaShopScreen, text: String, font:= 15.0, border:= Color(1, 1, 1, 0.18)) -> Button:
	var label: Label = host._hud.label(text, font, INK, true)
	label.name = "Text"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_constant_override("shadow_outline_size", 0)
	var w:= maxi(1, host._hud.i(1))
	var faces:= [
		face(host, Color(HudScript.GLASS, 0.55), 18, border, w),
		face(host, Color(0.14, 0.1, 0.24, 0.7), 18, Color(border, minf(1.0, border.a + 0.25)), w),
		face(host, Color(0.05, 0.03, 0.1, 0.8), 18, border, w),
		face(host, Color(0.14, 0.1, 0.24, 0.7), 18, Color(1, 1, 1, 0.6), w),
		face(host, Color(HudScript.GLASS, 0.3), 18, Color(border, border.a * 0.5), w),
	]
	var b:= button_shell(label, faces, Vector2(host._hud.s(18), host._hud.s(10.5)))
	b.set_meta("kind", "secondary")
	return b

static func set_secondary_text(b: Button, text: String) -> void:
	var label: Label = b.get_meta("content")
	label.text = text
	b.custom_minimum_size = label.get_combined_minimum_size() + (b.get_meta("pad") as Vector2) * 2.0

static func button_round(host: NovaShopScreen, glyph: String, side: float, font:= 28.0) -> Button:
	var label: Label = host._hud.label(glyph, font, INK, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var w:= maxi(1, host._hud.i(1))
	var faces:= [
		face(host, Color(HudScript.GLASS, 0.55), 40, Color(1, 1, 1, 0.14), w),
		face(host, Color(0.16, 0.12, 0.28, 0.75), 40, Color(1, 1, 1, 0.3), w),
		face(host, Color(0.05, 0.03, 0.1, 0.8), 40, Color(1, 1, 1, 0.14), w),
		face(host, Color(0.16, 0.12, 0.28, 0.75), 40, Color(1, 1, 1, 0.5), w),
		face(host, Color(HudScript.GLASS, 0.25), 40, Color(1, 1, 1, 0.06), w),
	]
	var b:= button_shell(label, faces, Vector2.ZERO)
	b.custom_minimum_size = Vector2(host._hud.s(side), host._hud.s(side))
	return b

static func hit_button(host: NovaShopScreen, name_text: String) -> Button:
	var b:= Button.new()
	b.name = name_text
	b.flat = true
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var focus:= StyleBoxFlat.new()
	focus.bg_color = Color(0, 0, 0, 0)
	focus.set_border_width_all(2)
	focus.border_color = Color(1, 1, 1, 0.35)
	focus.set_corner_radius_all(host._hud.i(20))
	b.add_theme_stylebox_override("focus", focus)
	return b

static func centered(host: NovaShopScreen, text: String, font: float, color: Color, bold:= false) -> Label:
	var l: Label = host._hud.label(text, font, color, bold)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

static func vbox(host: NovaShopScreen, sep: float, center:= true) -> VBoxContainer:
	var v:= VBoxContainer.new()
	v.add_theme_constant_override("separation", host._hud.i(sep))
	if center:
		v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v

static func place(ctrl: Control, at: Vector2, anchor:= Vector2.ZERO) -> void:
	ctrl.reset_size()
	ctrl.position = (at - ctrl.size * anchor).round()

static func alpha(ctrl: Control, a: float) -> void:
	if ctrl == null or not is_instance_valid(ctrl):
		return
	ctrl.modulate.a = a
	ctrl.visible = a > 0.01

static func rarity_pill(host: NovaShopScreen, rarity: String, font:= 12.0) -> PanelContainer:
	var pill: PanelContainer = host._hud.pill(host._rarity_label(rarity), host._rarity_color(rarity), font)
	pill.name = "Rarity"
	return pill

static func copies_pill(host: NovaShopScreen, copies: int, font:= 12.0) -> PanelContainer:
	var pill: PanelContainer = host._hud.pill(host._t_("novashop.copies", "x%d") % copies, GOOD, font, false, false)
	pill.name = "Copies"
	return pill
