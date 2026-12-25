extends RefCounted
## Sibling UI builders for CallOverlay.
## No class_name; main script preloads this and keeps 1-line delegators.
## Every builder takes the overlay as `host` and mirrors the original code.

const TextCatalog = preload("res://src/services/text_catalog.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")

const BACKGROUND:= Color("07050c")
const PINK:= Color("ff4f9a")
const BLUE:= Color("3b82f6")
const RED:= Color("ff3b30")
const INK:= Color("ffffff")
const MUTED:= Color(1.0, 1.0, 1.0, 0.72)
const GLASS:= Color(1.0, 1.0, 1.0, 0.16)
const CONNECT_TIME:= 1.6
const IMAGE_FADE:= 0.45

static func build_stage(host) -> void:
	host._stage = Control.new()
	host._stage.name = "Stage"
	host._stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._stage.clip_contents = true
	host._stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(host._stage)

	host._back = host._picture(Control.PRESET_FULL_RECT, TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	host._back.modulate = Color(0.32, 0.3, 0.38, 1.0)
	host._front = host._picture(Control.PRESET_FULL_RECT, TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	host._front.name = "Camera"

static func picture(host, preset: int, stretch: int) -> TextureRect:
	var picture:= TextureRect.new()
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = stretch
	picture.set_anchors_and_offsets_preset(preset)
	host._stage.add_child(picture)
	return picture

static func build_placeholder(host) -> void:
	var column:= VBoxContainer.new()
	column.name = "PlaceholderNumber"
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	column.offset_bottom = - host._s(260)
	column.visible = false
	host.add_child(column)
	host._placeholder = host._label("", host._i(140), Color(1, 1, 1, 0.85))
	host._placeholder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(host._placeholder)
	host._placeholder_caption = host._label("", host._i(16), MUTED)
	host._placeholder_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(host._placeholder_caption)

static func build_top_bar(host) -> void:
	var shade = host._gradient(true)
	shade.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	shade.custom_minimum_size.y = host._s(150)
	shade.offset_bottom = host._s(150)
	host.add_child(shade)
	var bar:= HBoxContainer.new()
	bar.name = "TopBar"
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override("separation", host._i(14))
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	bar.position = Vector2(host._s(24), host._s(20))
	host.add_child(bar)
	var avatar_box:= Control.new()
	avatar_box.custom_minimum_size = Vector2(host._s(54), host._s(54))
	avatar_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(avatar_box)

	host._ring = Panel.new()
	host._ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host._ring.offset_left = - host._s(4);host._ring.offset_top = - host._s(4);host._ring.offset_right = host._s(4);host._ring.offset_bottom = host._s(4)
	var ring_style:= StyleBoxFlat.new()
	ring_style.bg_color = Color.TRANSPARENT
	ring_style.set_corner_radius_all(host._i(40))
	ring_style.set_border_width_all(maxi(host._i(3), 2))
	ring_style.border_color = PINK
	host._ring.add_theme_stylebox_override("panel", ring_style)
	host._ring.modulate.a = 0.0
	avatar_box.add_child(host._ring)
	var avatar:= TextureRect.new()
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	avatar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	avatar.material = host._round_material()
	var profile = host._callee()
	var avatar_path:= str(profile.get("avatar", ""))
	if not avatar_path.is_empty(): avatar.texture = TextureProvider.load_texture(avatar_path)
	avatar_box.add_child(avatar)
	var names:= VBoxContainer.new()
	names.add_theme_constant_override("separation", host._i(2))
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(names)
	names.add_child(host._label(TextCatalog.content_field(profile, "name", "?"), host._i(24), INK))
	host._timer = host._label(host._t("call.connecting", "Connecting…"), host._i(15), MUTED)
	host._timer.name = "CallTimer"
	names.add_child(host._timer)
	var badge = host._label(host._t("call.encrypted", "Video call · end-to-end encrypted"), host._i(13), MUTED)
	badge.name = "Encrypted"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	badge.anchor_left = 1.0;badge.anchor_right = 1.0;badge.anchor_top = 0.0;badge.anchor_bottom = 0.0
	badge.offset_left = - host._s(420);badge.offset_right = - host._s(24)
	badge.offset_top = host._s(26);badge.offset_bottom = host._s(46)
	host.add_child(badge)

static func callee(host) -> Dictionary:
	if host.repository == null: return {}
	return host.repository.get_profile(str(host.call_step.get("with", "")))

static func round_material(host) -> ShaderMaterial:
	var shader:= Shader.new()
	shader.code = "shader_type canvas_item;\nvoid fragment(){ vec4 c = texture(TEXTURE, UV); float d = distance(UV, vec2(0.5)); c.a *= 1.0 - smoothstep(0.47, 0.5, d); COLOR = c; }"
	var material:= ShaderMaterial.new()
	material.shader = shader
	return material

static func gradient(host, top: bool) -> TextureRect:
	var gradient:= Gradient.new()
	gradient.set_color(0, Color(0, 0, 0, 0.78) if top else Color(0, 0, 0, 0.0))
	gradient.set_color(1, Color(0, 0, 0, 0.0) if top else Color(0, 0, 0, 0.82))
	var texture:= GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	var rect:= TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect

static func build_self_view(host) -> void:
	host._self_view = PanelContainer.new()
	host._self_view.name = "SelfView"
	host._self_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._self_view.custom_minimum_size = Vector2(host._s(120), host._s(160))
	host._self_view.anchor_left = 1.0;host._self_view.anchor_right = 1.0;host._self_view.anchor_top = 0.0;host._self_view.anchor_bottom = 0.0
	host._self_view.offset_left = - host._s(24) - host._s(120);host._self_view.offset_right = - host._s(24)
	host._self_view.offset_top = host._s(64);host._self_view.offset_bottom = host._s(64) + host._s(160)
	host._self_view.add_theme_stylebox_override("panel", host._self_style(false))
	host.add_child(host._self_view)
	var inside:= VBoxContainer.new()
	inside.alignment = BoxContainer.ALIGNMENT_END
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._self_view.add_child(inside)
	var glyph = host.CallGlyph.new()
	glyph.kind = "person"
	glyph.color = Color(1, 1, 1, 0.22)
	glyph.custom_minimum_size = Vector2(host._s(70), host._s(80))
	glyph.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	glyph.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inside.add_child(glyph)
	host._self_label = host._label(host._t("call.you", "You"), host._i(13), MUTED)
	inside.add_child(host._self_label)

static func self_style(host, speaking: bool) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = Color("1a1430")
	style.set_corner_radius_all(host._i(16))
	style.set_border_width_all(maxi(host._i(3), 2) if speaking else maxi(host._i(1), 1))
	style.border_color = BLUE if speaking else Color(1, 1, 1, 0.18)
	style.content_margin_left = host._s(10);style.content_margin_right = host._s(10)
	style.content_margin_top = host._s(10);style.content_margin_bottom = host._s(8)
	return style

static func build_subtitles(host) -> void:
	var shade = host._gradient(false)
	shade.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	shade.offset_top = - host._s(320)
	host.add_child(shade)

	host._subs_holder = Control.new()
	host._subs_holder.name = "Subtitles"
	host._subs_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._subs_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host._subs_holder.offset_bottom = - host._s(130)
	host.add_child(host._subs_holder)
	host._subs = VBoxContainer.new()
	host._subs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._subs.add_theme_constant_override("separation", host._i(10))
	host._subs_holder.add_child(host._subs)
	host._hint = host._label(host._t("call.tap", "Tap the screen to continue"), host._i(13), Color(1, 1, 1, 0.5))
	host._hint.name = "Hint"
	host._hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host._hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	host._hint.offset_top = - host._s(126)
	host._hint.offset_bottom = - host._s(104)
	host._hint.modulate.a = 0.0
	host.add_child(host._hint)

static func bubble(host, text: String, who: String) -> PanelContainer:
	var other:= who != "mc"
	var bubble:= PanelContainer.new()
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var style:= StyleBoxFlat.new()
	style.bg_color = Color(PINK if other else BLUE, 0.9)
	style.set_corner_radius_all(host._i(22))
	style.content_margin_left = host._s(20);style.content_margin_right = host._s(20)
	style.content_margin_top = host._s(11);style.content_margin_bottom = host._s(12)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = host._i(10)
	bubble.add_theme_stylebox_override("panel", style)
	var column:= VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", host._i(2))
	bubble.add_child(column)
	var who_label = host._label(TextCatalog.content_field(host._callee(), "name", "?") if other else host._t("call.you", "You"), host._i(12), Color(1, 1, 1, 0.78))
	column.add_child(who_label)
	var line = host._label(text, host._i(20), INK)
	var font = line.get_theme_default_font()
	var widest = host._subs_width() - host._s(40)
	if font != null and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, host._i(20)).x > widest:
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = widest
	column.add_child(line)
	return bubble

static func subs_width(host) -> float:
	var width = host.size.x if host.size.x > 0.0 else host.get_viewport_rect().size.x
	return clampf(width * 0.72, host._s(260), host._s(760))

static func build_controls(host) -> void:
	var row:= HBoxContainer.new()
	row.name = "Controls"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", host._i(22))
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_top = - host._s(100)
	row.offset_bottom = - host._s(28)
	host.add_child(row)
	for kind in ["mic", "cam", "share"]:
		row.add_child(host._round_button(kind, GLASS, host._s(58)))
	host._hangup = host._round_button("hangup", RED, host._s(66))
	host._hangup.name = "HangUp"
	host._hangup.modulate.a = 0.45
	row.add_child(host._hangup)

static func round_button(host, kind: String, fill: Color, edge: float) -> Button:
	var button:= Button.new()
	button.name = kind.capitalize()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(edge, edge)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style:= StyleBoxFlat.new()
		style.bg_color = fill.lightened(0.12) if state == "hover" else fill
		style.set_corner_radius_all(int(edge))
		button.add_theme_stylebox_override(state, style)
	var glyph = host.CallGlyph.new()
	glyph.kind = kind
	glyph.color = INK
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var inset:= edge * 0.27
	glyph.offset_left = inset;glyph.offset_top = inset;glyph.offset_right = - inset;glyph.offset_bottom = - inset
	button.add_child(glyph)
	if kind == "hangup":
		button.pressed.connect(host._on_hangup)
	else:

		host._toggles[kind] = false
		button.pressed.connect( func() -> void:
			host._toggles[kind] = not bool(host._toggles[kind])
			glyph.off = bool(host._toggles[kind])
			glyph.queue_redraw()
			for state in ["normal", "hover", "pressed"]:
				var style:= StyleBoxFlat.new()
				style.bg_color = Color(1, 1, 1, 0.9) if glyph.off else fill
				style.set_corner_radius_all(int(edge))
				button.add_theme_stylebox_override(state, style)
			glyph.color = Color("1a1430") if glyph.off else INK
			if kind == "cam": host._self_label.text = host._t("call.camera_off", "Camera off") if glyph.off else host._t("call.you", "You"))
	return button

static func build_connecting(host) -> void:
	host._connecting = Control.new()
	host._connecting.name = "Connecting"
	host._connecting.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._connecting.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(host._connecting)
	var veil:= ColorRect.new()
	veil.color = Color(BACKGROUND, 0.92)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host._connecting.add_child(veil)
	var column:= VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", host._i(22))
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host._connecting.add_child(column)

	var portrait_box:= Control.new()
	portrait_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_box.custom_minimum_size = Vector2(host._s(132), host._s(132))
	portrait_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(portrait_box)
	var wave:= Panel.new()
	wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wave.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var wave_style:= StyleBoxFlat.new()
	wave_style.bg_color = Color.TRANSPARENT
	wave_style.set_corner_radius_all(host._i(80))
	wave_style.set_border_width_all(maxi(host._i(3), 2))
	wave_style.border_color = PINK
	wave.add_theme_stylebox_override("panel", wave_style)
	portrait_box.add_child(wave)
	wave.pivot_offset = Vector2(host._s(66), host._s(66))
	var ripple:= wave.create_tween().set_loops()
	ripple.tween_property(wave, "scale", Vector2.ONE * 1.35, 1.1).from(Vector2.ONE)
	ripple.parallel().tween_property(wave, "modulate:a", 0.0, 1.1).from(1.0)
	var portrait:= TextureRect.new()
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	portrait.material = host._round_material()
	var avatar_path = str(host._callee().get("avatar", ""))
	if not avatar_path.is_empty(): portrait.texture = TextureProvider.load_texture(avatar_path)
	portrait_box.add_child(portrait)
	var label = host._label(host._t("call.ringing", "Calling %s…") % TextCatalog.content_field(host._callee(), "name", "?"), host._i(22), INK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(label)
	var pulse = label.create_tween().set_loops()
	pulse.tween_property(label, "modulate:a", 0.45, 0.6)
	pulse.tween_property(label, "modulate:a", 1.0, 0.6)

static func label(host, text: String, font_size: int, color: Color) -> Label:
	var label:= Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	label.add_theme_constant_override("shadow_offset_y", 1)
	return label
