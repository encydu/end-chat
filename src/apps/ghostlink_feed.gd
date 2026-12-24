class_name GhostlinkFeed
extends RefCounted

const TextCatalog = preload("res://src/services/text_catalog.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")

const BG:= Color("060d09")
const PANEL:= Color("0b1510")
const LINE:= Color("1c3326")
const PHOSPHOR:= Color("53f292")
const PHOSPHOR_DIM:= Color("2e7a4e")
const ALERT:= Color("ff6b6b")
const THEM:= Color("0f1d16")
const HER:= Color("14301f")

var ui_scale:= 1.0
var native_design:= false

var target_profile:= ""

var name_of: Callable = Callable()

var repository: StoryRepository
var open_media: Callable = Callable()
var unlock_media: Callable = Callable()

var localize: Callable = Callable()

func render(parent: Node, entry: Dictionary) -> Control:
	match str(entry.get("kind", "")):
		"ghost_day": return day(parent, entry)
		"ghost_gap": return gap(parent, entry)
		"ghost_seen": return seen(parent)
		"ghost_live": return live(parent)
		"ghost_thought": return thought(parent, entry)
		"message": return bubble(parent, entry)
		"image": return photo(parent, entry)
		"call_ring": return call_ring(parent, entry)
		"call_missed": return call_missed(parent, entry)
		"call_active": return call_active(parent, entry)
		"call_log": return call_log(parent, entry)
		"typing": return typing(parent, entry)
		"contact": return contact(parent, entry)
	return null

func _s(value: float) -> float:
	return value * ui_scale

func _i(value: int) -> int:
	return int(round(float(value) * ui_scale))

# Desktop native: caption 12/13 -> 14, body 15 -> 16. Phone memakai px aslinya.
const NATIVE_FONT:= {12: 14, 13: 14, 15: 16}

func _font(value: int) -> int:
	return _i(int(NATIVE_FONT.get(value, value)) if native_design else value)

func mono() -> SystemFont:
	var font:= SystemFont.new()
	font.font_names = PackedStringArray(["Menlo", "Consolas", "DejaVu Sans Mono", "monospace"])
	return font

func line(parent: Node, text: String, size: int, color: Color) -> Label:
	var label:= Label.new()
	label.text = text
	label.add_theme_font_override("font", mono())
	label.add_theme_font_size_override("font_size", _font(size))
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func body(entry: Dictionary, field:= "body") -> String:
	if localize.is_valid(): return str(localize.call(entry, field))
	return TextCatalog.content_field(entry, field, "")

func from_target(entry: Dictionary) -> bool:
	return str(entry.get("sender", "")) == target_profile

func sender_name(entry: Dictionary) -> String:
	if name_of.is_valid(): return str(name_of.call(entry))
	return str(entry.get("sender", "?"))

func _t(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)

func _at(entry: Dictionary) -> String:
	var time:= str(entry.get("time", ""))
	return "" if time.is_empty() else " · " + time

func day(parent: Node, entry: Dictionary) -> Control:
	var space:= Control.new()
	space.custom_minimum_size = Vector2(0.0, _s(10.0))
	parent.add_child(space)
	var label:= line(parent, "── %s ──" % body(entry), 16, PHOSPHOR)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label

func gap(parent: Node, entry: Dictionary) -> Control:
	var label:= line(parent, "⋯ %s %s ⋯" % [_t("ghostlink.gap", "silence"), body(entry)], 15, PHOSPHOR_DIM)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label

func seen(parent: Node) -> Control:
	var label:= line(parent, _t("ghostlink.seen", "seen — no answer"), 15, ALERT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return label

func live(parent: Node) -> Control:
	var space:= Control.new()
	space.custom_minimum_size = Vector2(0.0, _s(14.0))
	parent.add_child(space)
	var label:= line(parent, "── %s ──" % _t("ghostlink.live_thread", "NEW MESSAGES — tonight · live"), 15, ALERT)
	label.name = "Live"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label

func thought(parent: Node, entry: Dictionary) -> Control:
	var label:= Label.new()
	label.name = "Thought"
	label.text = body(entry)
	var italic:= FontVariation.new()
	italic.base_font = ThemeDB.fallback_font
	italic.variation_transform = Transform2D(Vector2(1.0, 0.2), Vector2(0.0, 1.0), Vector2.ZERO)
	var emoji: Font = UiKit.emoji_font()
	if emoji != null:
		var chain: Array[Font] = [emoji]
		italic.fallbacks = chain
	label.add_theme_font_override("font", italic)
	label.add_theme_font_size_override("font_size", _font(15))
	label.add_theme_color_override("font_color", Color(PHOSPHOR_DIM, 0.95).lightened(0.25))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var space:= Control.new()
	space.custom_minimum_size = Vector2(0.0, _s(4.0))
	parent.add_child(space)
	parent.add_child(label)
	return label

func photo(parent: Node, entry: Dictionary) -> Control:
	var media_id:= str(entry.get("media_id", ""))
	var mine:= from_target(entry)
	var row:= HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(row)
	if mine:
		var spacer:= Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)
	var bubble_panel:= PanelContainer.new()
	bubble_panel.size_flags_horizontal = Control.SIZE_SHRINK_END if mine else Control.SIZE_SHRINK_BEGIN
	var style:= StyleBoxFlat.new()
	style.bg_color = HER if mine else THEM
	style.set_corner_radius_all(int(_s(10.0)))
	style.set_border_width_all(maxi(int(_s(1.0)), 1))
	style.border_color = Color(PHOSPHOR, 0.35) if mine else LINE
	style.set_content_margin_all(_s(8.0))
	bubble_panel.add_theme_stylebox_override("panel", style)
	row.add_child(bubble_panel)
	var column:= UiKit.column(bubble_panel, _i(4), true)
	var who:= Label.new()
	who.text = sender_name(entry).to_upper()
	who.add_theme_font_override("font", mono())
	who.add_theme_font_size_override("font_size", _font(12))
	who.add_theme_color_override("font_color", PHOSPHOR if mine else PHOSPHOR_DIM)
	column.add_child(who)
	var picture:= TextureRect.new()
	picture.name = "Photo_" + media_id
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(_s(220.0), _s(300.0))
	var media: Dictionary = repository.get_media(media_id) if repository != null else {}
	var texture: Texture2D = TextureProvider.load_texture(str(media.get("path", "")))
	if texture != null:
		picture.texture = texture

		picture.mouse_filter = Control.MOUSE_FILTER_STOP
		picture.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		picture.tooltip_text = TextCatalog.content_field(media, "title", media_id)
		var opener:= open_media
		picture.gui_input.connect( func(event: InputEvent) -> void:
			var click:= event as InputEventMouseButton

			if click == null or click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
				return
			picture.accept_event()
			if opener.is_valid(): opener.call(media_id)
		)
	column.add_child(picture)
	var caption:= line(column, _t("ghostlink.photo", "photo sent"), 12, PHOSPHOR_DIM)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if mine else HORIZONTAL_ALIGNMENT_LEFT
	if not mine:
		var spacer:= Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)
	if unlock_media.is_valid():
		unlock_media.call(media_id)
	return row

func bubble(parent: Node, entry: Dictionary) -> Control:
	var mine:= from_target(entry)
	var row:= HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(row)
	if mine:
		var spacer:= Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)
	var bubble_panel:= PanelContainer.new()
	bubble_panel.size_flags_horizontal = Control.SIZE_SHRINK_END if mine else Control.SIZE_SHRINK_BEGIN
	var style:= StyleBoxFlat.new()
	style.bg_color = HER if mine else THEM
	style.set_corner_radius_all(int(_s(10.0)))
	style.set_border_width_all(maxi(int(_s(1.0)), 1))
	style.border_color = Color(PHOSPHOR, 0.35) if mine else LINE
	style.content_margin_left = _s(11.0)
	style.content_margin_right = _s(11.0)
	style.content_margin_top = _s(6.0)
	style.content_margin_bottom = _s(6.0)
	bubble_panel.add_theme_stylebox_override("panel", style)
	row.add_child(bubble_panel)
	var column:= UiKit.column(bubble_panel, _i(1), true)
	var who:= Label.new()
	who.text = sender_name(entry).to_upper()
	who.add_theme_font_override("font", mono())
	who.add_theme_font_size_override("font_size", _font(12))
	who.add_theme_color_override("font_color", PHOSPHOR if mine else PHOSPHOR_DIM)
	column.add_child(who)
	var text:= Label.new()
	text.text = body(entry)

	if text.text.length() > 38:
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size = Vector2(_s(340.0), 0.0)
	text.add_theme_font_size_override("font_size", _font(17))
	text.add_theme_color_override("font_color", Color("d8f5e4"))
	column.add_child(text)
	if not mine:
		var spacer:= Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)
	return row

func call_ring(parent: Node, entry: Dictionary) -> Control:
	var label:= line(parent, "📳 %s — %s%s" % [_t("ghostlink.call_incoming", "INCOMING CALL"),
		sender_name(entry).to_upper(), _at(entry)], 15, ALERT)
	label.name = "CallRing"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label

func call_missed(parent: Node, entry: Dictionary) -> Control:
	var label:= line(parent, "✕ %s — %s%s" % [_t("ghostlink.call_missed", "Missed call"),
		sender_name(entry), _at(entry)], 15, ALERT)
	label.name = "CallMissed"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label

func call_active(parent: Node, entry: Dictionary) -> Control:
	var row:= HBoxContainer.new()
	row.name = "CallActive"
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", _i(10))
	parent.add_child(row)
	var live_call:= entry.has("clock_text")
	var title:= _t("ghostlink.call_active", "Voice call in progress") if live_call else _t("ghostlink.call_voice", "Voice call")
	line(row, "📞 %s — %s%s" % [title, sender_name(entry), "" if live_call else _at(entry)], 15, PHOSPHOR)
	if live_call:
		var clock:= line(row, str(entry.get("clock_text", "00:00")), 15, PHOSPHOR)
		clock.name = "Clock"
	return row

func call_log(parent: Node, entry: Dictionary) -> Control:
	var title:= _t("ghostlink.call_ended", "Call ended")
	if not bool(entry.get("ended", true)):
		match str(entry.get("direction", "")):
			"out": title = _t("ghostlink.call_outgoing", "Outgoing call")
			"in": title = _t("ghostlink.call_incoming_log", "Incoming call")
			_: title = _t("ghostlink.call", "Call")
	var duration:= str(entry.get("duration", ""))
	var label:= line(parent, "📞 %s — %s%s" % [title, sender_name(entry), "" if duration.is_empty() else " · " + duration],
		15, PHOSPHOR_DIM)
	label.name = "CallLog"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label

func typing(parent: Node, entry: Dictionary) -> Control:
	var label:= line(parent, "%s %s" % [sender_name(entry).to_upper(), _t("ghostlink.typing", "is typing…")], 14, PHOSPHOR_DIM)
	label.name = "Typing"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if from_target(entry) else HORIZONTAL_ALIGNMENT_LEFT
	return label

func contact(parent: Node, entry: Dictionary) -> Control:
	var mine:= from_target(entry)
	var row:= HBoxContainer.new()
	row.name = "Contact"
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(row)
	if mine:
		var spacer:= Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)
	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_SHRINK_END if mine else Control.SIZE_SHRINK_BEGIN
	var style:= StyleBoxFlat.new()
	style.bg_color = HER if mine else THEM
	style.set_corner_radius_all(int(_s(10.0)))
	style.set_border_width_all(maxi(int(_s(1.0)), 1))
	style.border_color = Color(PHOSPHOR, 0.35) if mine else LINE
	style.content_margin_left = _s(11.0)
	style.content_margin_right = _s(11.0)
	style.content_margin_top = _s(6.0)
	style.content_margin_bottom = _s(8.0)
	card.add_theme_stylebox_override("panel", style)
	row.add_child(card)
	var column:= UiKit.column(card, _i(2), true)
	var who:= Label.new()
	who.text = sender_name(entry).to_upper()
	who.add_theme_font_override("font", mono())
	who.add_theme_font_size_override("font_size", _font(12))
	who.add_theme_color_override("font_color", PHOSPHOR if mine else PHOSPHOR_DIM)
	column.add_child(who)
	line(column, "📇 " + _t("ghostlink.contact_card", "contact card"), 12, PHOSPHOR_DIM)
	var name_label:= Label.new()
	name_label.name = "ContactName"
	name_label.text = body(entry)
	name_label.add_theme_font_size_override("font_size", _font(17))
	name_label.add_theme_color_override("font_color", Color("d8f5e4"))
	column.add_child(name_label)
	line(column, "+33 6 •• •• •• ••", 13, PHOSPHOR_DIM)
	if not mine:
		var spacer:= Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)
	return row
