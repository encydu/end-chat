extends RefCounted

# Builder halaman, potret, kartu latar & tab desktop QuestsScreen (dipindah dari quests_screen.gd, perilaku sama).
# Semua fungsi statis menerima host (QuestsScreen) sebagai parameter pertama bila perlu.

const Design = preload("res://src/presentation/design_system.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")
const ChatAvatarScript = preload("res://src/ui/chat/chat_avatar.gd")

static func _char_page(host, char_data: Dictionary, animate:= false) -> Control:
	if not host.phone_layout: return host._desktop_char_page(char_data, animate)
	var tint: Color = char_data["tint"]
	var page:= Control.new()
	page.name = "CharPage"
	page.clip_contents = true
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var watermark:= Label.new()
	watermark.text = str(char_data["name"])
	watermark.add_theme_font_size_override("font_size", host._i(120) if host._stack and not host.phone_layout else host._i(170))
	watermark.add_theme_color_override("font_color", Color(0, 0, 0, 0))
	watermark.add_theme_color_override("font_outline_color", Color(tint, 0.2))
	watermark.add_theme_constant_override("outline_size", maxi(host._i(2), 2))
	watermark.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	watermark.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	watermark.offset_right = - host._s(4.0)
	watermark.offset_top = 0.0
	watermark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(watermark)

	var footlight:= TextureRect.new()
	footlight.texture = host._linear_glow(tint)
	footlight.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	footlight.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	footlight.offset_top = - host._s(3.0)
	footlight.offset_left = host._s(16.0)
	footlight.offset_right = - host._s(16.0)
	footlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(footlight)

	var content: BoxContainer = VBoxContainer.new() if host._piled() else HBoxContainer.new()
	content.add_theme_constant_override("separation", host._i(14) if host._piled() else host._i(34))
	if host._piled():

		var view:= UiKit.scroll(page)
		view.name = "CharScroll"
		view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content.size_flags_vertical = Control.SIZE_EXPAND_FILL
		view.add_child(content)
	else:
		content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		page.add_child(content)
	content.add_child(host._portrait_panel(char_data, animate))
	var info: Control = host._info_panel(char_data)
	if host._piled():
		content.add_child(info)
	else:

		content.add_child(info)
		var spacer:= Control.new()
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spacer.size_flags_stretch_ratio = 0.001
		content.add_child(spacer)

		var balance:= func() -> void:
			var total = content.size.x - 2.0 * host._s(34.0)
			if total <= 0.0: return
			var wanted = maxf(total / host._s(880.0) - 1.9, 0.001)
			if absf(spacer.size_flags_stretch_ratio - wanted) < 0.02: return
			spacer.size_flags_stretch_ratio = wanted
		content.resized.connect(balance)
		balance.call_deferred()
	if animate:
		info.modulate.a = 0.0
		var tween:= info.create_tween()
		tween.tween_property(info, "modulate:a", 1.0, 0.35)\
		.set_delay(0.08).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	return page

static func _portrait_panel(host, char_data: Dictionary, animate:= false) -> Control:
	var tint: Color = char_data["tint"]
	var art:= Control.new()
	art.name = "CharArt"
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if host._piled():
		art.custom_minimum_size = Vector2(0.0, host._s(230.0))
	else:
		art.custom_minimum_size = Vector2(host._s(240.0), 0.0)
		art.size_flags_stretch_ratio = 0.9

	var halo:= TextureRect.new()
	halo.texture = host._radial_glow(Color(tint, 0.16))
	halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	halo.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	halo.offset_top = - host._s(110.0)
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(halo)

	var texture = HalloweenTheme.texture(TextureProvider.load_texture(str(char_data["portrait"])))
	if texture != null:
		var portrait:= TextureRect.new()
		portrait.name = "CharPortrait"
		portrait.texture = texture
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_SCALE
		art.add_child(portrait)
		var fit = host._fit_portrait.bind(weakref(art), weakref(portrait), texture)
		art.resized.connect(fit)
		host.call_deferred("_fit_portrait", weakref(art), weakref(portrait), texture)
		if animate:
			portrait.modulate.a = 0.0

			host.call_deferred("_enter_portrait", weakref(portrait), host.phone_layout, host._s(90.0))
	else:
		var avatar = ChatAvatarScript.new()
		avatar.name = "CharPortrait"
		avatar.surface = Design.SURFACE
		avatar.configure(null, str(char_data["name"]).substr(0, 1), tint)
		avatar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.add_child(avatar)
	return art

static func _fit_portrait(art_ref: WeakRef, portrait_ref: WeakRef, texture: Texture2D) -> void:
	var art: Control = art_ref.get_ref()
	var portrait: Control = portrait_ref.get_ref()
	if not is_instance_valid(art) or not is_instance_valid(portrait): return
	if art.size.y <= 0.0 or art.size.x <= 0.0: return
	var ratio:= float(texture.get_width()) / float(maxi(texture.get_height(), 1))
	var height:= art.size.y
	var width:= height * ratio
	if width > art.size.x:
		width = art.size.x
		height = width / ratio
	portrait.position = Vector2((art.size.x - width) * 0.5, art.size.y - height)
	portrait.size = Vector2(width, height)

static func _enter_portrait(portrait_ref: WeakRef, phone: bool, distance: float) -> void:
	var portrait: Control = portrait_ref.get_ref()
	if not is_instance_valid(portrait): return
	if not phone:
		OsTheme.tween(portrait).tween_property(portrait, "modulate:a", 1.0, 0.3)
		return
	var landing:= portrait.position.x
	portrait.position.x = landing - distance
	var tween:= portrait.create_tween().set_parallel(true)
	tween.tween_property(portrait, "position:x", landing, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(portrait, "modulate:a", 1.0, 0.3)

static func _ambient(host, tint: Color) -> Texture2D:
	var key = tint.to_html() + str(host.phone_layout)
	if host._ambient_cache.has(key): return host._ambient_cache[key]
	var gradient:= Gradient.new()
	var paper = Design.PAPER if host.phone_layout else Color("160c25")
	var deep:= paper.lerp(tint, 0.16)
	gradient.colors = PackedColorArray([deep, paper.lerp(tint, 0.05), paper])
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	var texture:= GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	texture.width = 4
	texture.height = 256
	host._ambient_cache[key] = texture
	return texture

static func _radial_glow(tint: Color) -> Texture2D:
	var gradient:= Gradient.new()
	gradient.colors = PackedColorArray([tint, Color(tint, 0.0)])
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	var texture:= GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.85)
	texture.fill_to = Vector2(0.5, 0.1)
	texture.width = 256
	texture.height = 128
	return texture

static func _linear_glow(tint: Color) -> Texture2D:
	var gradient:= Gradient.new()
	gradient.colors = PackedColorArray([Color(tint, 0.0), Color(tint, 0.8), Color(tint, 0.0)])
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	var texture:= GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.0, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 256
	texture.height = 4
	return texture

static func _desktop_char_page(host, data: Dictionary, animate: bool) -> Control:
	var page:= Control.new()
	page.name = "CharPage"
	page.clip_contents = true
	OsTheme.full_rect(page)
	var layout: BoxContainer = VBoxContainer.new() if host._stack else HBoxContainer.new()
	layout.add_theme_constant_override("separation", host._i(24))
	if host._stack:
		var all:= UiKit.scroll(page)
		all.name = "CharScroll"
		OsTheme.full_rect(all)
		layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		all.add_child(layout)
	else:
		OsTheme.full_rect(layout)
		page.add_child(layout)
	var art_frame:= PanelContainer.new()
	art_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art_frame.size_flags_stretch_ratio = 0.72
	var tint: Color = data.tint
	var frame:= OsTheme.flat(Color(tint, 0.07), 22, 1, Color(tint, 0.18))
	art_frame.add_theme_stylebox_override("panel", frame)
	layout.add_child(art_frame)
	var art = host._portrait_panel(data, animate)
	art_frame.add_child(art)

	var orbit:= Control.new()
	orbit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	OsTheme.full_rect(orbit)
	art.add_child(orbit)
	art.move_child(orbit, 0)
	orbit.draw.connect( func() -> void:
		var center:= Vector2(orbit.size.x * 0.5, orbit.size.y * 0.48)
		var radius:= minf(orbit.size.x * 0.42, orbit.size.y * 0.36)
		orbit.draw_arc(center, radius, 0.0, TAU, 80, Color(tint, 0.2), 1.0, true)
		orbit.draw_arc(center, radius + 12, -2.8, -0.5, 40, Color(tint, 0.4), 1.0, true))
	orbit.resized.connect(orbit.queue_redraw)
	var info: Control = host._info_panel(data)
	if host._stack:
		layout.add_child(info)
	else:
		var details:= ScrollContainer.new()
		details.name = "QuestDetails"
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		details.size_flags_stretch_ratio = 1.0
		OsTheme.style_scroll(details)
		layout.add_child(details)
		var padding:= UiKit.pad(details, 2, 12, 14, 16)
		padding.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		padding.add_child(info)
	if animate:
		info.modulate.a = 0.0
		OsTheme.tween(info).tween_property(info, "modulate:a", 1.0, 0.24)
	return page
