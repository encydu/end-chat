class_name KeyholeFeed
extends RefCounted

# Sama dengan bubble chat utama; "me" di mirror ini adalah Lucia.
const BG:= Color("090610")
const PANEL:= Color("2a1e4d")
const ELEVATED:= Color("1d1436")
const BORDER:= Color("513d8a")
const AMBER:= Color("ffb86c")
const AMBER_DIM:= Color("8b5cff")
const TEXT:= Color("f5f1ff")
const MUTED:= Color("c9bde6")
const THEM_BUBBLE:= Color("3a2a63")
const ME_BUBBLE:= Color("7c4dff")

static func render(parent: VBoxContainer, entry: Dictionary, s: Callable, i: Callable, bubble_max: float = 560.0) -> Control:
	var kind:= str(entry.get("type", "message"))
	match kind:
		"divider": return _divider(parent, entry, s, i)
		"note": return _note(parent, entry, s, i)
		"photo": return _photo(parent, entry, s, i)
		_: return _message(parent, entry, s, i, bubble_max)

static func _font_size(value: int, i: Callable) -> int:
	return maxi(int(i.call(float(value))), 10)

static func _wrapped(text: String, size: int, color: Color, i: Callable) -> Label:
	var label:= Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label

static func _box(color: Color, radius: float, pad_x: float, pad_y: float, border: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var box:= StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(int(radius))
	box.content_margin_left = pad_x
	box.content_margin_right = pad_x
	box.content_margin_top = pad_y
	box.content_margin_bottom = pad_y
	if border.a > 0.0:
		box.set_border_width_all(1)
		box.border_color = border
	return box

static func _divider(parent: VBoxContainer, entry: Dictionary, s: Callable, i: Callable) -> Control:
	var wrap:= MarginContainer.new()
	wrap.add_theme_constant_override("margin_top", int(s.call(8)))
	wrap.add_theme_constant_override("margin_bottom", int(s.call(2)))
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var center:= CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var chip:= PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_theme_stylebox_override("panel", _box(Color("120b24"), s.call(12), s.call(14), s.call(5), BORDER))
	var label:= Label.new()
	label.text = str(entry.get("label", ""))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", _font_size(12, i))
	label.add_theme_color_override("font_color", Color("d8cff2"))
	chip.add_child(label)
	center.add_child(chip)
	wrap.add_child(center)
	parent.add_child(wrap)
	return wrap

static func _message(parent: VBoxContainer, entry: Dictionary, s: Callable, i: Callable, bubble_max: float = 560.0) -> Control:
	var side:= str(entry.get("side", "them"))
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", int(s.call(8)))
	var bubble:= PanelContainer.new()
	bubble.size_flags_horizontal = Control.SIZE_SHRINK_END if side == "me" else Control.SIZE_SHRINK_BEGIN
	var color:= ME_BUBBLE if side == "me" else THEM_BUBBLE
	var bubble_box:= _box(color, s.call(18), s.call(15), s.call(11), Color("5a4390") if side != "me" else Color("a882ff"))
	if side == "me":
		bubble_box.corner_radius_bottom_right = int(s.call(4))
	else:
		bubble_box.corner_radius_bottom_left = int(s.call(4))
	bubble_box.shadow_color = Color(0, 0, 0, 0.28)
	bubble_box.shadow_size = int(s.call(5))
	bubble_box.shadow_offset = Vector2(0, 2)
	bubble.add_theme_stylebox_override("panel", bubble_box)
	var col:= VBoxContainer.new()
	col.add_theme_constant_override("separation", int(s.call(2)))
	bubble.add_child(col)
	var name_text:= str(entry.get("name", ""))
	if not name_text.is_empty():
		var name_label:= Label.new()
		name_label.text = name_text
		name_label.add_theme_font_size_override("font_size", _font_size(12, i))
		name_label.add_theme_color_override("font_color", AMBER if side != "me" else Color("e6dcff"))
		col.add_child(name_label)
	var body_text:= str(entry.get("body", ""))
	var body:= _wrapped(body_text, _font_size(16, i), TEXT, i)
	# Lebar mengikuti isi; bubble sama lebar semua terasa template.
	var longest:= 0
	for line in body_text.split("\n"):
		longest = maxi(longest, line.length())
	var max_w:= maxf(bubble_max, 80.0)
	body.custom_minimum_size.x = s.call(clampf(float(longest) * 9.4, 80.0, max_w))
	col.add_child(body)
	var avatar:= _avatar(name_text, side, s, i)
	if side == "me":
		var spring_left:= Control.new()
		spring_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spring_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(spring_left)
		row.add_child(bubble)
		row.add_child(avatar)
	else:
		row.add_child(avatar)
		row.add_child(bubble)
		var spring_right:= Control.new()
		spring_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spring_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(spring_right)
	parent.add_child(row)
	return row

static func _avatar(name_text: String, side: String, s: Callable, i: Callable) -> Control:
	var holder:= PanelContainer.new()
	var px: float = s.call(36.0)
	holder.custom_minimum_size = Vector2(px, px)
	holder.size_flags_vertical = Control.SIZE_SHRINK_END
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg:= Color("8b5cff") if side == "me" else Color("db794f")
	if name_text.begins_with("Agen"): bg = Color("268e91")
	holder.add_theme_stylebox_override("panel", _box(bg, px * 0.5, 0, 0, Color(1, 1, 1, 0.35)))
	var initial:= Label.new()
	initial.text = "L" if side == "me" else (name_text.substr(0, 1).to_upper() if not name_text.is_empty() else "?")
	initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	initial.add_theme_font_size_override("font_size", _font_size(15, i))
	initial.add_theme_color_override("font_color", Color.WHITE)
	initial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(initial)
	return holder

static func _note(parent: VBoxContainer, entry: Dictionary, s: Callable, i: Callable) -> Control:
	var margin:= MarginContainer.new()
	margin.add_theme_constant_override("margin_top", int(s.call(6)))
	margin.add_theme_constant_override("margin_bottom", int(s.call(6)))
	var card:= PanelContainer.new()
	card.add_theme_stylebox_override("panel", _box(PANEL, s.call(18), s.call(16), s.call(14), BORDER))
	margin.add_child(card)
	var col:= VBoxContainer.new()
	col.add_theme_constant_override("separation", int(s.call(6)))
	card.add_child(col)
	var title:= Label.new()
	title.text = str(entry.get("title", ""))
	title.add_theme_font_size_override("font_size", _font_size(16, i))
	title.add_theme_color_override("font_color", AMBER)
	col.add_child(title)
	col.add_child(_wrapped(str(entry.get("body", "")), _font_size(15, i), TEXT, i))
	parent.add_child(margin)
	return margin

static func _photo(parent: VBoxContainer, entry: Dictionary, s: Callable, i: Callable) -> Control:
	var margin:= MarginContainer.new()
	margin.add_theme_constant_override("margin_top", int(s.call(6)))
	margin.add_theme_constant_override("margin_bottom", int(s.call(6)))
	var card:= PanelContainer.new()
	card.add_theme_stylebox_override("panel", _box(PANEL, s.call(18), s.call(14), s.call(12), BORDER))
	margin.add_child(card)
	var col:= VBoxContainer.new()
	col.add_theme_constant_override("separation", int(s.call(6)))
	card.add_child(col)
	var frame:= PanelContainer.new()
	frame.clip_contents = true
	frame.custom_minimum_size.y = s.call(340)
	frame.add_theme_stylebox_override("panel", _box(ELEVATED, s.call(14), 0, 0, BORDER))
	var photo:= KeyholeStyle.art_rect(KeyholeStyle.photo_for(str(entry.get("photo", ""))), s.call(340))
	frame.add_child(photo)
	col.add_child(frame)
	var caption:= _wrapped(str(entry.get("caption", "")), _font_size(13, i), MUTED, i)
	col.add_child(caption)
	parent.add_child(margin)
	return margin
