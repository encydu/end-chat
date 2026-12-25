extends RefCounted
## NovaShop desktop rail (space list), extracted verbatim from nova_shop_screen.gd.
## Static builders receive the screen instance as `host`.

const HudScript = preload("res://src/apps/novashop/shop_hud.gd")

const RAIL_W:= 256.0
const INK:= Color("f4f0f7")
const DIM:= Color("a49bb0")
const FAINT:= Color("6b637a")

class RailRow extends Button:
	var portrait: Texture2D
	var tint:= Color.WHITE
	var progress:= -1.0
	var selected:= false
	func _draw() -> void:
		if selected or is_hovered():
			var f:= StyleBoxFlat.new()
			f.bg_color = Color(1, 1, 1, 0.09 if selected else 0.05)
			f.set_corner_radius_all(12)
			f.anti_aliasing = true
			draw_style_box(f, Rect2(Vector2.ZERO, size))
		var c:= Vector2(29, size.y * 0.5)
		if portrait != null:
			var r:= 17.0
			var aspect:= float(portrait.get_width()) / float(portrait.get_height())
			var pts:= PackedVector2Array()
			var uvs:= PackedVector2Array()
			for k in 40:
				var a:= TAU * k / 40.0
				var d:= Vector2(cos(a), sin(a))
				pts.append(c + d * r)
				uvs.append(Vector2(0.5, 0.24) + Vector2(d.x * 0.35, d.y * 0.35 * aspect))
			draw_colored_polygon(pts, Color.WHITE, uvs, portrait)
			draw_arc(c, r - 0.75, 0, TAU, 48, Color(tint, 0.9), 1.5, true)
		else:
			var s:= 9.0
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, - s), c + Vector2(s * 0.25, - s * 0.25), c + Vector2(s, 0), c + Vector2(s * 0.25, s * 0.25), c + Vector2(0, s), c + Vector2( - s * 0.25, s * 0.25), c + Vector2( - s, 0), c + Vector2( - s * 0.25, - s * 0.25)]), tint)
		if progress >= 0.0:
			var x0:= 58.0
			var w:= size.x - x0 - 12.0
			draw_rect(Rect2(x0, size.y - 9, w, 3), Color(1, 1, 1, 0.08))
			draw_rect(Rect2(x0, size.y - 9, maxf(3.0, w * progress), 3), tint)

static func build_rail(host: NovaShopScreen, offers: Array) -> void:
	var layer: Control = host._layers["rail"]
	for child in layer.get_children():
		layer.remove_child(child)
		child.queue_free()
	if host.phone_layout:
		return
	var panel:= PanelContainer.new()
	panel.name = "Rail"
	var face:= StyleBoxFlat.new()
	face.bg_color = Color(HudScript.GLASS, 0.93)
	face.border_width_right = 1
	face.border_color = Color(1, 1, 1, 0.08)
	face.content_margin_left = 12
	face.content_margin_right = 12
	face.content_margin_top = 20
	face.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", face)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	panel.offset_right = RAIL_W
	layer.add_child(panel)
	var column:= host._vbox(6, false)
	panel.add_child(column)
	var title: Label = host._hud.label(host._t_("novashop.title", "NovaShop"), 22, INK, true)
	title.name = "RailTitle"
	var pad:= MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 12)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var head:= host._vbox(8, false)
	head.add_child(title)
	var chip_row:= host._row_box(0)
	chip_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	chip_row.add_child(host._balance_chip())
	head.add_child(chip_row)
	head.add_child(host._count_line())
	pad.add_child(head)
	column.add_child(pad)
	var gap:= Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	column.add_child(gap)
	var section: Label = host._hud.label(host._t_("novashop.spaces", "Spaces").to_upper(), 11, FAINT, true)
	var sec_pad:= MarginContainer.new()
	sec_pad.add_theme_constant_override("margin_left", 14)
	sec_pad.add_child(section)
	column.add_child(sec_pad)
	var scroll:= ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var list:= host._vbox(4, false)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var rows: Array = []
	rows.append(rail_row(host, "", host._t_("novashop.space_title", "Space"), null, Color("d9c6ff"), -1.0, list))
	for raw in offers:
		var offer: Dictionary = raw
		var n:= host._offer_count(offer)
		rows.append(rail_row(host, str(offer.get("id", "")), host._offer_name(offer), host._offer_portrait(offer) if host._is_orb(offer) else null, host._offer_tint(offer),
			float(n.x) / float(maxi(1, n.y)), list, "%d / %d" % [n.x, n.y]))
	host._n["rail_rows"] = rows

static func rail_row(host: NovaShopScreen, id: String, text: String, portrait: Texture2D, tint: Color, progress: float, parent: Control, count:= "") -> Button:
	var row:= RailRow.new()
	row.name = "Rail_" + (id if not id.is_empty() else "home")
	row.portrait = portrait
	row.tint = tint
	row.progress = progress
	row.flat = true
	row.focus_mode = Control.FOCUS_ALL
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		row.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	row.custom_minimum_size = Vector2(0, 50 if count.is_empty() else 56)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_label: Label = host._hud.label(text, 14, Color("d8d0e4"), true)
	name_label.name = "Name"
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

	name_label.anchor_right = 1.0
	name_label.offset_left = 58
	name_label.offset_right = -8
	name_label.offset_top = 6 if progress >= 0.0 else 15
	name_label.offset_bottom = name_label.offset_top + 20
	row.add_child(name_label)
	if not count.is_empty():
		var cnt: Label = host._hud.label(count, 11, DIM)
		cnt.name = "RailCount"
		cnt.anchor_right = 1.0
		cnt.offset_left = 58
		cnt.offset_right = -12
		cnt.offset_top = 26
		cnt.offset_bottom = 42
		row.add_child(cnt)
	row.set_meta("offer", id)
	if id.is_empty():
		row.pressed.connect(host._go_home)
	else:
		row.pressed.connect(host._enter_space.bind(id))
	row.mouse_entered.connect(row.queue_redraw)
	row.mouse_exited.connect(row.queue_redraw)
	parent.add_child(row)
	return row

static func refresh_rail(host: NovaShopScreen) -> void:
	for raw in host._n.get("rail_rows", []):
		if not is_instance_valid(raw):
			continue
		var row: RailRow = raw
		var id:= str(row.get_meta("offer", ""))
		var on:= (id.is_empty() and host._mode == "home") or ( not id.is_empty() and id == host._offer_id and host._mode != "home")
		if row.selected != on:
			row.selected = on
			row.queue_redraw()
			(row.find_child("Name", false, false) as Label).add_theme_color_override("font_color", INK if on else Color("d8d0e4"))
