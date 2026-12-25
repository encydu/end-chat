extends RefCounted
## Card/tile builders, content seals, styleboxes and loading-overlay widgets
## split out of gallery_view.gd. Static functions take the view as `host` and
## reproduce the original bodies one-to-one (same nodes, order, styles, text).
## Event handlers and view state (favorites toggle, refresh, library filter)
## stay on the view. Palette constants below mirror gallery_view.gd's public
## constants with identical values; `_blur_cache` stays on the view and is
## passed in by reference so the cache is shared across cards.

const ChatGlyphScript = preload("res://src/ui/chat/chat_glyph.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")
const ContentAudienceScript = preload("res://src/services/content_audience.gd")

const BG:= Color("0e0a17")
const SURFACE:= Color("1a1330")
const SURFACE_HOVER:= Color("241a42")
const LOCKED:= Color("140f24")
const LINE:= Color("332552")
const ACCENT:= Color("7c4dff")
const ACCENT_BRIGHT:= Color("a882ff")
const INK:= Color("ede9f7")
const MUTED:= Color("9c93b8")
const GOLD:= Color("ffcb6b")

const PLAYTEST_TINT:= Color("7de2b0")

const TIER_TINTS:= {"incoming": Color("6aa9ff"), "supporter": Color("ff5f9e")}

const BLUR_WIDTH:= 10

static func build_loading(host, container: Control) -> void:
	host._loading = PanelContainer.new()
	host._loading.name = "Loading"
	host._loading.visible = false
	host._loading.mouse_filter = Control.MOUSE_FILTER_STOP
	host._loading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host._loading.add_theme_stylebox_override("panel", host._panel(Color(BG, 0.92), 0.0))
	container.add_child(host._loading)
	var center:= CenterContainer.new()
	host._loading.add_child(center)
	var box:= VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", host._i(14))
	center.add_child(box)
	host._loading_spinner = Control.new()
	host._loading_spinner.name = "Spinner"
	host._loading_spinner.custom_minimum_size = Vector2(host._s(44), host._s(44))
	host._loading_spinner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	host._loading_spinner.draw.connect(host._draw_spinner)
	box.add_child(host._loading_spinner)
	var title:= Label.new()
	title.text = host._t("gallery.loading", "Loading the gallery…")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", host._i(16))
	title.add_theme_color_override("font_color", INK)
	box.add_child(title)
	host._loading_label = Label.new()
	host._loading_label.name = "LoadingCount"
	host._loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host._loading_label.add_theme_font_size_override("font_size", host._i(13))
	host._loading_label.add_theme_color_override("font_color", MUTED)
	box.add_child(host._loading_label)
	host._loading_bar = ProgressBar.new()
	host._loading_bar.name = "LoadingBar"
	host._loading_bar.show_percentage = false
	host._loading_bar.custom_minimum_size = Vector2(host._s(220), host._s(6))
	host._loading_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	host._loading_bar.add_theme_stylebox_override("background", host._panel(LINE, host._s(3)))
	host._loading_bar.add_theme_stylebox_override("fill", host._panel(ACCENT_BRIGHT, host._s(3)))
	box.add_child(host._loading_bar)

static func draw_spinner(host) -> void:
	var c: Vector2 = host._loading_spinner.size * 0.5
	var r: float = minf(c.x, c.y) - host._s(3)
	host._loading_spinner.draw_arc(c, r, 0.0, TAU, 48, Color(LINE, 0.9), host._s(4), true)
	host._loading_spinner.draw_arc(c, r, host._loading_angle, host._loading_angle + TAU * 0.28, 24, ACCENT_BRIGHT, host._s(4), true)

static func show_loading(host, done: int, total: int) -> void:
	if host._loading == null or not is_instance_valid(host._loading):
		return
	host._loading.visible = done < total
	host._loading_bar.max_value = maxf(float(total), 1.0)
	host._loading_bar.value = float(done)
	host._loading_label.text = host._t("gallery.loading_count", "%d / %d pictures") % [done, total]

static func add_media_card(host, media_id: String, viewer_items: Array) -> void:
	var unlocked: bool = host.engine.unlocked_media.has(media_id)
	var record: Dictionary = host.engine.repository.get_media(media_id)
	if host.phone_layout:
		host._add_phone_tile(media_id, viewer_items, unlocked, record)
		return
	var card:= PanelContainer.new()
	card.custom_minimum_size = Vector2(host._s(230), host._s(285))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", host._panel(SURFACE if unlocked else LOCKED, host._s(18), LINE))
	host.grid.add_child(card)

	var box:= VBoxContainer.new()
	box.add_theme_constant_override("separation", host._i(10))
	card.add_child(box)

	var frame:= Control.new()
	frame.custom_minimum_size = Vector2(0, host._s(205))
	frame.clip_contents = true
	box.add_child(frame)

	if unlocked:
		var image_button:= TextureButton.new()
		image_button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		image_button.ignore_texture_size = true
		image_button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		var path:= str(record.get("path", ""))
		if ResourceLoader.exists(path):
			image_button.texture_normal = TextureProvider.media_texture(record)
		image_button.pressed.connect(host._open_viewer.bind(media_id, viewer_items))
		frame.add_child(image_button)
		var seal: Control = host._content_seal(record)
		if seal != null:
			frame.add_child(seal)
	else:
		host._build_locked_preview(frame, record)
	var tag: Control = host._tier_tag(media_id)
	if tag != null:
		frame.add_child(tag)

	var footer:= HBoxContainer.new()
	box.add_child(footer)
	var labels:= VBoxContainer.new()
	labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	labels.add_theme_constant_override("separation", host._i(2))
	footer.add_child(labels)
	var title:= Label.new()
	title.text = TextCatalog.content_field(record, "title", media_id) if unlocked else host._t("gallery.locked", "Locked photo")
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.add_theme_font_size_override("font_size", host._i(16))
	title.add_theme_color_override("font_color", INK if unlocked else MUTED)
	labels.add_child(title)
	var caption:= Label.new()
	var fresh: bool = unlocked and not host.engine.viewed_media.has(media_id)
	caption.text = host._library_of(media_id) + (("  ·  " + host._t("gallery.new", "New")) if fresh else "")
	caption.add_theme_font_size_override("font_size", host._i(13))
	caption.add_theme_color_override("font_color", ACCENT_BRIGHT if fresh else MUTED)
	labels.add_child(caption)

	if unlocked:
		var favorite:= Button.new()
		favorite.name = "FavoriteStar"
		favorite.focus_mode = Control.FOCUS_NONE
		favorite.custom_minimum_size = Vector2(host._s(44), host._s(44))
		favorite.add_theme_font_size_override("font_size", host._i(18))
		favorite.add_theme_color_override("font_hover_color", GOLD)
		favorite.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		favorite.add_theme_stylebox_override("hover", host._panel(SURFACE_HOVER, host._s(12)))
		favorite.add_theme_stylebox_override("pressed", host._panel(SURFACE_HOVER, host._s(12)))
		host._paint_star(favorite, host.engine.favorite_media.has(media_id))
		favorite.pressed.connect(host._toggle_favorite.bind(media_id, favorite))
		footer.add_child(favorite)

static func add_phone_tile(host, media_id: String, viewer_items: Array, unlocked: bool, record: Dictionary) -> void:

	var edge:= floorf((1080.0 - 16.0 - 12.0) / 3.0)
	var tile:= Control.new()
	tile.custom_minimum_size = Vector2(0.0, edge)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.clip_contents = true
	host.grid.add_child(tile)

	if not unlocked:
		host._build_locked_preview(tile, record)
		var locked_tag: Control = host._tier_tag(media_id)
		if locked_tag != null:
			tile.add_child(locked_tag)
		return

	var photo:= TextureButton.new()
	photo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	photo.ignore_texture_size = true
	photo.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_COVERED
	var path:= str(record.get("path", ""))
	if ResourceLoader.exists(path):
		photo.texture_normal = TextureProvider.media_texture(record)
	photo.pressed.connect(host._open_viewer.bind(media_id, viewer_items))
	tile.add_child(photo)
	var seal: Control = host._content_seal(record)
	if seal != null:
		tile.add_child(seal)
	var tag: Control = host._tier_tag(media_id, true)
	if tag != null:
		tile.add_child(tag)

	if not host.engine.viewed_media.has(media_id):
		var fresh_dot:= Panel.new()
		fresh_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fresh_dot.set_anchors_preset(Control.PRESET_TOP_LEFT)
		fresh_dot.offset_left = 14.0
		fresh_dot.offset_top = 14.0
		fresh_dot.offset_right = 36.0
		fresh_dot.offset_bottom = 36.0
		fresh_dot.add_theme_stylebox_override("panel", host._panel(ACCENT_BRIGHT, 11.0))
		tile.add_child(fresh_dot)

	var favorite:= Button.new()
	favorite.name = "FavoriteStar"
	favorite.focus_mode = Control.FOCUS_NONE
	favorite.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	favorite.offset_left = -78.0
	favorite.offset_top = -78.0
	favorite.offset_right = -10.0
	favorite.offset_bottom = -10.0
	favorite.add_theme_font_size_override("font_size", 34)
	favorite.add_theme_color_override("font_pressed_color", GOLD)
	var badge_style: StyleBoxFlat = host._panel(Color(0.0, 0.0, 0.0, 0.38), 34.0)
	badge_style.set_content_margin_all(0.0)
	for state in ["normal", "hover", "pressed"]:
		favorite.add_theme_stylebox_override(state, badge_style)
	host._paint_star(favorite, host.engine.favorite_media.has(media_id))
	favorite.pressed.connect(host._toggle_favorite.bind(media_id, favorite))
	tile.add_child(favorite)

static func paint_star(host, button: Button, starred: bool) -> void:
	button.text = "★" if starred else "☆"
	if host.phone_layout:

		var tint:= GOLD if starred else Color(1.0, 1.0, 1.0, 0.85)
		button.add_theme_color_override("font_color", tint)
		button.add_theme_color_override("font_hover_color", tint)
		button.add_theme_color_override("font_hover_pressed_color", GOLD)
		return
	button.tooltip_text = host._t("gallery.unfavorite", "Remove from favourites") if starred else host._t("gallery.favorite", "Add to favourites")
	button.add_theme_color_override("font_color", GOLD if starred else MUTED)

static func content_seal(host, record: Dictionary) -> Control:
	var playtest:= bool(record.get("playtest", false))
	if not playtest and not bool(record.get("premium", false)):
		return null
	var tint:= PLAYTEST_TINT if playtest else GOLD
	var seal:= PanelContainer.new()
	seal.name = "PlaytestSeal" if playtest else "PremiumSeal"
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var seal_style: StyleBoxFlat = host._panel(Color(0.09, 0.07, 0.16, 0.92), host._s(10), Color(tint, 0.55))
	seal_style.set_content_margin_all(host._s(5))
	seal.add_theme_stylebox_override("panel", seal_style)
	seal.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	seal.grow_horizontal = Control.GROW_DIRECTION_END
	seal.grow_vertical = Control.GROW_DIRECTION_BEGIN
	seal.offset_left = host._s(8)
	seal.offset_bottom = - host._s(8)
	if playtest:
		var glyph:= ChatGlyphScript.new()
		glyph.kind = "flask"
		glyph.color = tint
		glyph.custom_minimum_size = Vector2(host._s(20), host._s(20))
		seal.add_child(glyph)
	else:
		var icon:= TextureRect.new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture = load("res://assets/ui/icons/premium_content.png")
		icon.custom_minimum_size = Vector2(host._s(20), host._s(20))
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		seal.add_child(icon)
	return seal

static func tier_tag(host, media_id: String, top: bool = false) -> Control:
	var audience:= ContentAudienceScript.photo_audience(media_id)
	if not TIER_TINTS.has(audience):
		return null
	var tint: Color = TIER_TINTS[audience]
	var tag:= PanelContainer.new()
	tag.name = "TierTag"
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = host._panel(Color(0.09, 0.07, 0.16, 0.92), host._s(10), Color(tint, 0.7))
	style.content_margin_left = host._s(8)
	style.content_margin_right = host._s(8)
	style.content_margin_top = host._s(3)
	style.content_margin_bottom = host._s(3)
	tag.add_theme_stylebox_override("panel", style)
	tag.set_anchors_preset(Control.PRESET_TOP_RIGHT if top else Control.PRESET_BOTTOM_RIGHT)
	tag.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tag.grow_vertical = Control.GROW_DIRECTION_END if top else Control.GROW_DIRECTION_BEGIN
	tag.offset_right = - host._s(8)
	if top:
		tag.offset_top = host._s(8)
	else:
		tag.offset_bottom = - host._s(8)
	var label:= Label.new()
	label.text = ContentAudienceScript.label(audience)
	label.add_theme_font_size_override("font_size", host._i(13))
	label.add_theme_color_override("font_color", tint)
	tag.add_child(label)
	return tag

static func build_locked_preview(host, frame: Control, record: Dictionary) -> void:
	var path:= str(record.get("path", ""))
	var blurred:= TextureRect.new()
	blurred.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blurred.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	blurred.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	blurred.texture = host._blurred_texture(path)
	blurred.modulate = Color(0.62, 0.58, 0.78)
	frame.add_child(blurred)

	var veil:= ColorRect.new()
	veil.color = Color(0.055, 0.04, 0.1, 0.55)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_child(veil)

	var center:= CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_child(center)
	var medallion:= PanelContainer.new()
	medallion.custom_minimum_size = Vector2(host._s(58), host._s(58))
	medallion.add_theme_stylebox_override("panel", host._panel(Color(0.09, 0.07, 0.16, 0.92), host._s(29), Color(ACCENT_BRIGHT, 0.55)))
	center.add_child(medallion)
	var padlock:= ChatGlyphScript.new()
	padlock.kind = "lock"
	padlock.color = ACCENT_BRIGHT
	padlock.custom_minimum_size = Vector2(host._s(24), host._s(24))
	medallion.add_child(padlock)

	var seal: Control = host._content_seal(record)
	if seal != null:
		frame.add_child(seal)

static func blurred_texture(host, cache: Dictionary, path: String) -> Texture2D:
	if cache.has(path):
		return cache[path]
	var texture: Texture2D = load(path) if ResourceLoader.exists(path) else null
	if texture == null:
		cache[path] = null
		return null
	var image:= texture.get_image()
	if image == null:
		cache[path] = null
		return null

	if image.is_compressed():
		image.decompress()
	var height:= maxi(int(round(float(BLUR_WIDTH) * float(image.get_height()) / maxf(float(image.get_width()), 1.0))), 1)
	image.resize(BLUR_WIDTH, height, Image.INTERPOLATE_LANCZOS)
	var blurred:= ImageTexture.create_from_image(image)
	cache[path] = blurred
	return blurred

static func panel(host, color: Color, radius: float, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var box:= StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(int(radius))
	if border.a > 0.0:
		box.set_border_width_all(1)
		box.border_color = border
	box.content_margin_left = host._s(14)
	box.content_margin_top = host._s(12)
	box.content_margin_right = host._s(14)
	box.content_margin_bottom = host._s(12)
	return box

static func bar(color: Color) -> StyleBoxFlat:
	var box:= StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(3)
	return box

static func style_chip(host, button: Button, active: bool) -> void:
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = host._s(44)
	button.add_theme_font_size_override("font_size", host._i(14))
	button.add_theme_color_override("font_color", Color.WHITE if active else MUTED)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_stylebox_override("normal", host._panel(ACCENT if active else SURFACE, host._s(22), ACCENT_BRIGHT if active else LINE))
	button.add_theme_stylebox_override("hover", host._panel(ACCENT_BRIGHT if active else SURFACE_HOVER, host._s(22), ACCENT_BRIGHT))
	button.add_theme_stylebox_override("pressed", host._panel(ACCENT, host._s(22), ACCENT_BRIGHT))

static func update_progress(host) -> void:
	var total: int = host._catalog().size()
	var unlocked: int = host.engine.unlocked_media.size()
	host.progress_label.text = host._t("gallery.progress", "%d of %d unlocked  ·  %d favourites") % [unlocked, total, host.engine.favorite_media.size()]
	host.progress_bar.max_value = maxf(float(total), 1.0)
	host.progress_bar.value = float(unlocked)

static func column_count(host) -> int:
	if host.compact_layout_forced:
		return 3
	if not host.phone_layout and host.size.x > 0:
		return clampi(int((host.size.x - 56 + 14) / 244), 1, 5)
	var width: float = host.get_viewport_rect().size.x
	if width < 980.0:
		return 2
	return 3
