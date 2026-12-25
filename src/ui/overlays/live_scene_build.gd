extends RefCounted
## Sibling UI builders for LiveSceneOverlay.
## No class_name; main script preloads this and keeps 1-line delegators.
## Every builder takes the overlay as `host` and mirrors the original code.

const GhostlinkFeedScript = preload("res://src/apps/ghostlink_feed.gd")

const BG:= GhostlinkFeedScript.BG
const LINE:= GhostlinkFeedScript.LINE
const PHOSPHOR:= GhostlinkFeedScript.PHOSPHOR
const PHOSPHOR_DIM:= GhostlinkFeedScript.PHOSPHOR_DIM
const ALERT:= GhostlinkFeedScript.ALERT

const INK:= Color("f2eefc")
const ACCENT:= Color("b79bff")
const OUTLINE:= Color(0.05, 0.03, 0.09, 0.92)

const SPEAKER:= Color("9ff7c0")

const CAMERA_SECONDS:= 16.0
const DEFAULT_CAM:= [0.5, 0.45, 1.02, 1.08]

static func build(host) -> void:
	host._built = true
	host._u = host._scale_for(host.size)
	var base: Font = host.get_theme_default_font()
	if base == null: base = ThemeDB.fallback_font
	host._italic = FontVariation.new()
	host._italic.base_font = base

	host._italic.variation_transform = Transform2D(Vector2(1.0, 0.2), Vector2(0.0, 1.0), Vector2.ZERO)
	host._bold = FontVariation.new()
	host._bold.base_font = base
	host._bold.variation_embolden = 0.75
	host._painter = GhostlinkFeedScript.new()
	host._mono = host._painter.mono()
	var emoji: Font = UiKit.emoji_font()
	if emoji != null:
		var chain: Array[Font] = [emoji]
		host._italic.fallbacks = chain
		host._bold.fallbacks = chain
		host._mono.fallbacks = chain
	host._painter.ui_scale = host._u * (0.95 if host.phone_layout else 0.85)
	host._painter.name_of = func(entry: Dictionary) -> String: return host._gl_name(str(entry.get("sender", "")))
	host._painter.localize = func(entry: Dictionary, field: String) -> String: return host._text(entry, field)

	var backdrop:= ColorRect.new()
	backdrop.color = Color.BLACK
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(backdrop)

	host._image_pane = Control.new()
	host._image_pane.name = "ImagePane"
	host._image_pane.clip_contents = true
	host._image_pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(host._image_pane)
	host._ghost = PanelContainer.new()
	host._ghost.name = "GhostLink"
	host._ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(host._ghost)
	if host.phone_layout:
		host._image_pane.anchor_right = 1.0
		host._image_pane.anchor_bottom = 0.55
		host._ghost.anchor_top = 0.55
		host._ghost.anchor_right = 1.0
		host._ghost.anchor_bottom = 1.0

		host._ghost.offset_top = - host._p(18.0)
	else:
		host._image_pane.anchor_right = 0.62
		host._image_pane.anchor_bottom = 1.0
		host._ghost.anchor_left = 0.62
		host._ghost.anchor_right = 1.0
		host._ghost.anchor_bottom = 1.0

	host._slide_view = Control.new()
	host._slide_view.name = "Slide"
	host._slide_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host._slide_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._slide_view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	host._slide_view.draw.connect(host._draw_slide)
	host._image_pane.add_child(host._slide_view)
	build_scrims(host)
	build_top(host)
	build_subtitles(host)
	build_ghost(host)

	host._flash = ColorRect.new()
	host._flash.name = "Flash"
	host._flash.color = Color(1, 1, 1, 0)
	host._flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host._flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(host._flash)
	host._black = ColorRect.new()
	host._black.name = "Black"

	host._black.color = Color.BLACK
	host._black.modulate.a = 0.0
	host._black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host._black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(host._black)

static func build_scrims(host) -> void:
	for top in [true, false]:
		var gradient:= Gradient.new()
		gradient.set_color(0, Color(0, 0, 0, 0.0))
		gradient.set_color(1, Color(0, 0, 0, 0.55 if top else 0.84))
		var texture:= GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill_from = Vector2(0, 1) if top else Vector2(0, 0)
		texture.fill_to = Vector2(0, 0) if top else Vector2(0, 1)
		texture.width = 4
		texture.height = 64
		var rect:= TextureRect.new()
		rect.texture = texture
		rect.stretch_mode = TextureRect.STRETCH_SCALE
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.anchor_right = 1.0
		if top:
			rect.offset_bottom = host._p(76.0 if not host.phone_layout else 120.0) + host._safe_top()
		else:
			rect.anchor_top = 1.0
			rect.anchor_bottom = 1.0
			rect.offset_top = - host._p(270.0 if not host.phone_layout else 330.0)
		host._image_pane.add_child(rect)

static func build_top(host) -> void:
	var top:= MarginContainer.new()
	top.name = "Top"
	top.anchor_right = 1.0
	top.add_theme_constant_override("margin_left", host._f(18))
	top.add_theme_constant_override("margin_right", host._f(18))
	top.add_theme_constant_override("margin_top", host._f(14 if not host.phone_layout else 30) + int(host._safe_top()))
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._image_pane.add_child(top)
	var column:= VBoxContainer.new()
	column.add_theme_constant_override("separation", host._f(8))
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(column)

	host._ticks = HBoxContainer.new()
	host._ticks.name = "Ticks"
	host._ticks.add_theme_constant_override("separation", host._f(4))
	host._ticks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(host._ticks)
	host._place = Label.new()
	host._place.name = "Place"
	host._place.add_theme_font_override("font", host._bold)
	host._place.add_theme_font_size_override("font_size", host._f(11))
	host._place.add_theme_color_override("font_color", Color(INK, 0.78))
	host._place.add_theme_constant_override("outline_size", host._f(4))
	host._place.add_theme_color_override("font_outline_color", OUTLINE)
	host._place.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	host._place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(host._place)

static func build_subtitles(host) -> void:
	var bottom:= MarginContainer.new()
	bottom.name = "Subtitles"
	bottom.anchor_top = 1.0
	bottom.anchor_right = 1.0
	bottom.anchor_bottom = 1.0
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN

	var width = (host.size.x if host.size.x > 0.0 else host.get_viewport_rect().size.x) * (1.0 if host.phone_layout else 0.62)
	var side = maxf(host._p(40.0 if not host.phone_layout else 22.0), (width - host._p(620.0)) * 0.5)
	bottom.add_theme_constant_override("margin_left", int(side))
	bottom.add_theme_constant_override("margin_right", int(side))
	bottom.add_theme_constant_override("margin_bottom", host._f(34 if not host.phone_layout else 46))
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._image_pane.add_child(bottom)
	var stack:= VBoxContainer.new()
	stack.add_theme_constant_override("separation", host._f(12))
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(stack)
	host._subs = VBoxContainer.new()
	host._subs.name = "Lines"
	host._subs.alignment = BoxContainer.ALIGNMENT_END
	host._subs.add_theme_constant_override("separation", host._f(10))
	host._subs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(host._subs)
	host._choice_box = VBoxContainer.new()
	host._choice_box.name = "Choices"
	host._choice_box.add_theme_constant_override("separation", host._f(8))
	host._choice_box.visible = false
	host._choice_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(host._choice_box)

	host._hint = Label.new()
	host._hint.name = "Hint"
	host._hint.text = host._t("live_scene.hint_phone", "Tap ▸") if host.phone_layout else host._t("live_scene.hint_desktop", "Space ▸")
	host._hint.anchor_left = 1.0
	host._hint.anchor_top = 1.0
	host._hint.anchor_right = 1.0
	host._hint.anchor_bottom = 1.0
	host._hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	host._hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	host._hint.offset_right = - host._p(14.0)
	host._hint.offset_bottom = - host._p(9.0 if not host.phone_layout else 26.0)
	host._hint.add_theme_font_size_override("font_size", host._f(10))
	host._hint.add_theme_color_override("font_color", Color(INK, 0.45))
	host._hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._image_pane.add_child(host._hint)

static func build_ghost(host) -> void:
	var face:= StyleBoxFlat.new()
	face.bg_color = host._column_bg()
	if host.phone_layout:
		face.corner_radius_top_left = host._f(18)
		face.corner_radius_top_right = host._f(18)
		face.border_width_top = host._px(1)
		face.border_color = LINE
	else:
		face.border_width_left = host._px(1)
		face.border_color = LINE
	face.content_margin_left = host._p(16.0 if not host.phone_layout else 14.0)
	face.content_margin_right = host._p(16.0 if not host.phone_layout else 14.0)
	face.content_margin_top = host._p(14.0 if not host.phone_layout else 10.0)
	face.content_margin_bottom = host._p(14.0 if not host.phone_layout else 22.0) + host._safe_bottom()
	host._ghost.add_theme_stylebox_override("panel", face)
	var column:= VBoxContainer.new()
	column.add_theme_constant_override("separation", host._f(8))
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._ghost.add_child(column)
	if host.phone_layout:

		var handle:= ColorRect.new()
		handle.color = Color(host._column_dim(), 0.6)
		handle.custom_minimum_size = Vector2(host._p(44.0), maxf(host._p(4.0), 2.0))
		handle.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		handle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(handle)

	var head:= HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(head)
	head.add_child(mono_label(host, host._t("live_scene.messages", "MESSAGES") if host._messages else "GHOSTLINK", 17, host._column_ink()))
	var spacer:= Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(spacer)
	var live = mono_label(host, "● " + host._t("live_scene.live", "LIVE"), 11, ALERT)
	live.name = "Live"
	live.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(live)
	host._target_label = mono_label(host, "", 11, host._column_dim())
	host._target_label.name = "Target"
	host._target_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	host._target_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(host._target_label)
	var rule:= ColorRect.new()
	rule.color = LINE
	rule.custom_minimum_size = Vector2(0, maxf(host._p(1.0), 1.0))
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(rule)

	host._call_bar = PanelContainer.new()
	host._call_bar.name = "CallBar"
	host._call_bar.visible = false
	host._call_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(host._call_bar)
	var bar_row:= HBoxContainer.new()
	bar_row.add_theme_constant_override("separation", host._f(10))
	bar_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._call_bar.add_child(bar_row)
	var bar_text:= VBoxContainer.new()
	bar_text.add_theme_constant_override("separation", host._f(1))
	bar_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_row.add_child(bar_text)
	host._call_title = mono_label(host, "", 12, host._column_ink())
	host._call_title.name = "CallTitle"
	host._call_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	host._call_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_text.add_child(host._call_title)
	host._call_sub = mono_label(host, "", 11, host._column_dim())
	host._call_sub.name = "CallSub"
	host._call_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	host._call_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_text.add_child(host._call_sub)
	host._call_wave = Control.new()
	host._call_wave.name = "Wave"
	host._call_wave.custom_minimum_size = Vector2(host._p(34.0), host._p(22.0))
	host._call_wave.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host._call_wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._call_wave.draw.connect(host._draw_wave)
	bar_row.add_child(host._call_wave)
	host._clock = mono_label(host, "00:00", 22, host._column_ink())
	host._clock.name = "Clock"
	host._clock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar_row.add_child(host._clock)

	var feed_box:= Control.new()
	feed_box.name = "FeedBox"
	feed_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	feed_box.clip_contents = true
	feed_box.mouse_filter = Control.MOUSE_FILTER_PASS
	column.add_child(feed_box)
	host._feed_scroll = ScrollContainer.new()
	host._feed_scroll.name = "FeedScroll"
	host._feed_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host._feed_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	host._feed_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	host._feed_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	feed_box.add_child(host._feed_scroll)
	var veil_gradient:= Gradient.new()
	veil_gradient.set_color(0, host._column_bg())
	veil_gradient.set_color(1, Color(host._column_bg(), 0.0))
	var veil_texture:= GradientTexture2D.new()
	veil_texture.gradient = veil_gradient
	veil_texture.fill_from = Vector2(0, 0)
	veil_texture.fill_to = Vector2(0, 1)
	veil_texture.width = 4
	veil_texture.height = 32
	var veil:= TextureRect.new()
	veil.name = "Veil"
	veil.texture = veil_texture
	veil.stretch_mode = TextureRect.STRETCH_SCALE
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.anchor_right = 1.0
	veil.offset_bottom = host._p(44.0)
	feed_box.add_child(veil)
	host._feed = VBoxContainer.new()
	host._feed.name = "Feed"
	host._feed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._feed.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host._feed.add_theme_constant_override("separation", host._f(6))
	host._feed.mouse_filter = Control.MOUSE_FILTER_PASS
	host._feed_scroll.add_child(host._feed)

	var headroom:= Control.new()
	headroom.name = "Headroom"
	headroom.custom_minimum_size = Vector2(0, host._p(30.0))
	headroom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._feed.add_child(headroom)
	host._typing = mono_label(host, "", 11, PHOSPHOR_DIM)
	host._typing.name = "Typing"
	host._typing.modulate.a = 0.0
	host._typing.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	host._typing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(host._typing)

static func mono_label(host, text: String, size_px: int, color: Color) -> Label:
	var label:= Label.new()
	label.text = text
	label.add_theme_font_override("font", host._mono)
	label.add_theme_font_size_override("font_size", host._f(size_px))
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

static func bubble(host, entry: Dictionary) -> Control:
	var text = host._text(entry, "body")
	if text.is_empty(): return null
	var mine = host._is_hero(str(entry.get("sender", "")))
	var row:= HBoxContainer.new()
	row.name = "Bubble_mine" if mine else "Bubble_other"
	row.alignment = BoxContainer.ALIGNMENT_END if mine else BoxContainer.ALIGNMENT_BEGIN
	var card:= PanelContainer.new()
	var face:= StyleBoxFlat.new()
	face.bg_color = Color("6d4fd6") if mine else Color("2b2144")
	face.set_corner_radius_all(host._f(14))
	face.content_margin_left = host._p(12.0)
	face.content_margin_right = host._p(12.0)
	face.content_margin_top = host._p(7.0)
	face.content_margin_bottom = host._p(8.0)
	card.add_theme_stylebox_override("panel", face)
	var label:= Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", host._f(15))
	label.add_theme_color_override("font_color", Color.WHITE)
	if text.length() > 30:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(host._p(270.0), 0)
	card.add_child(label)
	row.add_child(card)
	host._feed.add_child(row)
	return row

static func voice_line(host, line: Dictionary) -> Control:
	var kind:= str(line.get("kind", ""))
	var text = host._text(line, "body")
	if kind == "thought":

		var thought = subtitle_label(host, text, host._italic, 19, Color(INK, 0.94))
		thought.name = "Voice_thought"
		return thought
	var voice:= str(line.get("voice", "aloud"))
	var sender:= str(line.get("sender", ""))
	match voice:
		"speaker", "speaker_low":

			var low:= voice == "speaker_low"
			var wrap:= CenterContainer.new()
			wrap.name = "Voice_speaker_low" if low else "Voice_speaker"
			wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var card:= PanelContainer.new()
			card.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var face:= StyleBoxFlat.new()
			face.bg_color = Color(BG, 0.86 if not low else 0.74)
			face.border_color = Color(PHOSPHOR, 0.55 if not low else 0.32)
			face.border_width_left = maxi(host._f(3), 2)
			face.set_corner_radius_all(host._f(6))
			face.content_margin_left = host._p(12.0)
			face.content_margin_right = host._p(14.0)
			face.content_margin_top = host._p(6.0)
			face.content_margin_bottom = host._p(8.0)
			card.add_theme_stylebox_override("panel", face)
			wrap.add_child(card)
			var column:= VBoxContainer.new()
			column.add_theme_constant_override("separation", host._f(3))
			column.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(column)
			var how = host._t("live_scene.speaker_low", "VERY QUIETLY") if low else host._t("live_scene.speaker", "SPEAKERPHONE")
			column.add_child(mono_label(host, "🔊 %s · %s" % [host._gl_name(sender).to_upper(), how], 10, Color(SPEAKER, 0.6 if not low else 0.45)))

			var said:= mono_label(host, unquote(text), 14 if low else 16, Color(SPEAKER, 0.7) if low else SPEAKER)

			if said.text.length() > 28:
				said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				said.custom_minimum_size = Vector2(host._p(400.0 if not host.phone_layout else 420.0), 0)
			column.add_child(said)
			return wrap
		"whisper":
			var box:= VBoxContainer.new()
			box.add_theme_constant_override("separation", host._f(2))
			box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if host._is_hero(sender):

				box.name = "Voice_whisper"
				var tag = subtitle_label(host, host._t("live_scene.whisper", "in her ear"), host._italic, 12, Color(ACCENT, 0.95))
				tag.add_theme_constant_override("outline_size", host._f(3))
				box.add_child(tag)
				box.add_child(subtitle_label(host, text, host._italic, 19, Color(INK, 0.94)))
			else:

				box.name = "Voice_whisper_other"
				box.add_child(subtitle_label(host, ("%s · %s" % [host._name(sender), host._t("live_scene.low", "quietly")]).to_upper(),
					host._bold, 10, Color(host._tint(sender), 0.8)))
				box.add_child(subtitle_label(host, text, host._bold, 18, Color(1, 1, 1, 0.8)))
			return box

	var aloud:= VBoxContainer.new()
	aloud.name = "Voice_aloud"
	aloud.add_theme_constant_override("separation", host._f(2))
	aloud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aloud.add_child(subtitle_label(host, host._name(sender).to_upper(), host._bold, 10, host._tint(sender)))
	aloud.add_child(subtitle_label(host, text, host._bold, 21, Color.WHITE))
	return aloud

static func subtitle_label(host, text: String, font: Font, size_px: int, color: Color) -> Label:
	var label:= Label.new()
	label.text = text
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", host._f(size_px))
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", host._f(6))
	label.add_theme_color_override("font_outline_color", OUTLINE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

static func unquote(text: String) -> String:
	var clean:= text.strip_edges()
	for pair in [["«", "»"], ["“", "”"], ["\"", "\""]]:
		if clean.length() > 2 and clean.begins_with(pair[0]) and clean.ends_with(pair[1]):
			return clean.substr(pair[0].length(), clean.length() - pair[0].length() - pair[1].length()).strip_edges()
	return clean

static func draw_choice(host) -> void:
	host._last_sub = {}
	for child in host._subs.get_children(): host._drop(child)
	for child in host._choice_box.get_children(): host._drop(child)
	var prompt = host._text(host.choice, "prompt")
	if not prompt.is_empty():
		var thought = subtitle_label(host, prompt, host._italic, 19, Color(INK, 0.94))
		thought.name = "Prompt"
		host._subs.add_child(thought)
	var ask:= Label.new()
	ask.name = "Ask"

	ask.text = host._t("live_scene.whisper_choice", "YOU WHISPER IN HER EAR") if bool(host.choice.get("whisper", false))\
	else host._t("live_scene.choice", "YOUR CHOICE")
	ask.add_theme_font_override("font", host._bold)
	ask.add_theme_font_size_override("font_size", host._f(10))
	ask.add_theme_color_override("font_color", Color(ACCENT, 0.9))
	ask.add_theme_constant_override("outline_size", host._f(3))
	ask.add_theme_color_override("font_outline_color", OUTLINE)
	ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._choice_box.add_child(ask)
	var options: Array = host.choice.get("options", [])
	for i in options.size():
		var option: Dictionary = options[i] if options[i] is Dictionary else {"label": str(options[i])}
		var button:= Button.new()
		button.name = "Option_%d" % i
		button.text = "%d   %s" % [i + 1, host._text(option, "label")]
		button.focus_mode = Control.FOCUS_NONE
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.add_theme_font_override("font", host._italic)
		button.add_theme_font_size_override("font_size", host._f(17))
		button.add_theme_color_override("font_color", INK)
		button.add_theme_color_override("font_hover_color", Color.WHITE)
		button.add_theme_color_override("font_pressed_color", Color.WHITE)
		button.custom_minimum_size = Vector2(0, host._p(42.0 if not host.phone_layout else 52.0))
		var face:= StyleBoxFlat.new()
		face.bg_color = Color("1a1230", 0.84)
		face.border_color = Color(ACCENT, 0.7)
		face.set_border_width_all(host._px(1))
		face.set_corner_radius_all(host._f(10))
		face.content_margin_left = host._p(16.0)
		face.content_margin_right = host._p(16.0)
		face.content_margin_top = host._p(8.0)
		face.content_margin_bottom = host._p(8.0)
		button.add_theme_stylebox_override("normal", face)
		var hover:= face.duplicate() as StyleBoxFlat
		hover.bg_color = Color("2a1d4d", 0.94)
		hover.border_color = ACCENT
		button.add_theme_stylebox_override("hover", hover)
		button.add_theme_stylebox_override("pressed", hover)
		button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		button.pressed.connect(host._choose.bind(i))
		host._choice_box.add_child(button)
	host._choice_box.visible = true
	host._hint.visible = false
	host._ghost_focus(false, false)

static func feed_entry(line: Dictionary) -> Dictionary:
	if line.get("entry") is Dictionary: return line["entry"]
	var entry:= {"sender": str(line.get("sender", "")), "time": str(line.get("time", ""))}
	match str(line.get("gl", "")):
		"msg":
			entry.merge(line)
			entry["kind"] = "message"
		"missed": entry["kind"] = "call_missed"
		"ended":
			entry["kind"] = "call_log"
			entry["duration"] = str(line.get("clock", ""))
			entry["ended"] = true
		"contact":
			entry.merge(line)
			entry["kind"] = "contact"
		_: return {}
	return entry

static func camera(host, view: Dictionary) -> Array:
	var data: Dictionary = view.get("data", {})
	var cam: Array = data["cam"] if data.get("cam") is Array else DEFAULT_CAM
	if cam.size() < 4: cam = DEFAULT_CAM
	var k = 0.0 if host.reduced_motion else ease(clampf(float(view.get("age", 0.0)) / CAMERA_SECONDS, 0.0, 1.0), -1.6)
	return [Vector2(float(cam[0]), float(cam[1])), lerpf(float(cam[2]), float(cam[3]), k)]

static func draw_slide(host) -> void:
	var area = host._slide_view.size
	host._slide_view.draw_rect(Rect2(Vector2.ZERO, area), Color.BLACK)
	if not host._previous.is_empty() and host._fade < 1.0: draw_view(host, host._previous, 1.0)
	if not host._current.is_empty(): draw_view(host, host._current, smoothstep(0.0, 1.0, host._fade))

static func draw_view(host, view: Dictionary, alpha: float) -> void:
	var area = host._slide_view.size
	var texture: Texture2D = view.get("texture")
	if texture == null:

		host._slide_view.draw_rect(Rect2(Vector2.ZERO, area), Color(0.09, 0.07, 0.12, alpha))
		var caption = host._t("live_scene.image", "Image %d / %d") % [int(view.get("n", 0)), int(view.get("count", 0))]
		var font_size = host._f(13)
		var width = host._bold.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		host._slide_view.draw_string(host._bold, Vector2((area.x - width) * 0.5, area.y * 0.42), caption,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(INK, 0.4 * alpha))
		return
	var rect:= image_rect(host, view)
	if rect.size.x < area.x - 1.0:

		var source:= Vector2(texture.get_size())
		var cover:= source * maxf(area.x / source.x, area.y / source.y)
		host._slide_view.draw_rect(Rect2(Vector2.ZERO, area), Color(0, 0, 0, alpha))
		host._slide_view.draw_texture_rect(texture, Rect2((area - cover) * 0.5, cover), false, Color(0.2, 0.18, 0.24, alpha))
	host._slide_view.draw_texture_rect(texture, rect, false, Color(1, 1, 1, alpha))

static func image_rect(host, view: Dictionary) -> Rect2:
	var texture: Texture2D = view.get("texture")
	if texture == null: return Rect2()
	var area = host._slide_view.size
	var cam:= camera(host, view)
	var focus: Vector2 = cam[0]
	var source:= Vector2(texture.get_size())
	if source.y > source.x * 1.2:

		var whole:= source * minf(area.x / source.x, area.y / source.y)
		return Rect2((area - whole) * 0.5, whole)
	var scale_k:= maxf(area.x / source.x, area.y / source.y) * float(cam[1])
	var drawn:= source * scale_k
	var origin = area * 0.5 - drawn * focus
	origin.x = clampf(origin.x, area.x - drawn.x, 0.0)
	origin.y = clampf(origin.y, area.y - drawn.y, 0.0)
	return Rect2(origin, drawn)

static func draw_wave(host) -> void:
	if host.player == null or str(host.player.call_state().get("state", "")) != "active": return
	var bars:= 5
	var gap = host._call_wave.size.x / float(bars * 2 - 1)
	for i in bars:
		var swing = 0.55 if host.reduced_motion else absf(sin(host._pulse * (3.0 + i * 1.3) + i))
		var h = host._call_wave.size.y * (0.3 + 0.7 * swing)
		host._call_wave.draw_rect(Rect2(Vector2(i * gap * 2.0, (host._call_wave.size.y - h) * 0.5), Vector2(gap, h)), Color(host._column_ink(), 0.85))
