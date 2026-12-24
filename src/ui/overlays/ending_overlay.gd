class_name EndingOverlay
extends Control

signal closed

const Design = preload("res://src/presentation/design_system.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")

const NOVA:= preload("res://assets/ui/ending/nova_thanks.png")

const VEIL_TOP:= Color("3d1e86")
const VEIL_MID:= Color("1c0f42")
const VEIL_BOTTOM:= Color("08050f")
const GLOW:= Color("8e7dff")
const BUBBLE_WARM:= Color("c88dff")

const FALL_TIME:= 0.9
const FALL_TRAVEL:= 0.22
const REVEAL_DELAY:= 0.4
const REVEAL_TIME:= 0.6

const BODY_FALLBACK:= "Thank you for making it this far. What comes next is being written"

const BUBBLE_COUNT:= 34

const NARROW_RATIO:= 1.2

var _fall:= 0.0
var _reveal:= 0.0
var _time:= 0.0

var _bubbles: Array = []
var _veil: GradientTexture2D
var _halo: GradientTexture2D
var _shade_right: GradientTexture2D
var _shade_top: GradientTexture2D

var _media_found:= 0
var _media_total:= 0

var _nova_rect:= Rect2()
var _panel_rect:= Rect2()
var _close_anchor:= Vector2.ZERO
var _wide:= true

var _panel: Control
var _column: VBoxContainer
var _eyebrow: Label
var _title: Label
var _rule: ColorRect
var _body: Label
var _gallery: Label
var _signature: Label
var _links: HBoxContainer
var _close: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	mouse_filter = Control.MOUSE_FILTER_STOP

	z_index = 1000
	_build_textures()
	_seed_bubbles()
	_build()
	resized.connect(_layout)
	_layout()
	_play()

func _build_textures() -> void:
	var veil:= Gradient.new()
	veil.set_color(0, VEIL_TOP)
	veil.set_color(1, VEIL_BOTTOM)
	veil.add_point(0.42, VEIL_MID)
	_veil = GradientTexture2D.new()
	_veil.gradient = veil
	_veil.width = 8
	_veil.height = 256
	_veil.fill_from = Vector2(0.0, 0.0)
	_veil.fill_to = Vector2(0.0, 1.0)

	var glow:= Gradient.new()
	glow.set_color(0, Color(GLOW.r, GLOW.g, GLOW.b, 0.38))
	glow.set_color(1, Color(GLOW.r, GLOW.g, GLOW.b, 0.0))
	_halo = GradientTexture2D.new()
	_halo.gradient = glow
	_halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(0.5, 0.5)
	_halo.fill_to = Vector2(1.0, 0.5)
	_halo.width = 256
	_halo.height = 256

	var shade:= Gradient.new()
	shade.set_color(0, Color(0.02, 0.01, 0.05, 0.0))
	shade.set_color(1, Color(0.02, 0.01, 0.05, 0.78))
	_shade_right = GradientTexture2D.new()
	_shade_right.gradient = shade
	_shade_right.width = 256
	_shade_right.height = 8
	_shade_right.fill_from = Vector2(0.0, 0.5)
	_shade_right.fill_to = Vector2(1.0, 0.5)
	_shade_top = GradientTexture2D.new()
	_shade_top.gradient = shade
	_shade_top.width = 8
	_shade_top.height = 256
	_shade_top.fill_from = Vector2(0.5, 1.0)
	_shade_top.fill_to = Vector2(0.5, 0.0)

func _seed_bubbles() -> void:
	var rng:= RandomNumberGenerator.new()
	rng.randomize()
	for index in BUBBLE_COUNT:
		_bubbles.append({
			"x": rng.randf(),
			"y": rng.randf_range(-0.1, 1.1),
			"radius": rng.randf_range(0.006, 0.042),
			"speed": rng.randf_range(0.01, 0.052),
			"sway": rng.randf_range(0.003, 0.022),
			"rate": rng.randf_range(0.35, 0.9),
			"phase": rng.randf_range(0.0, TAU),
			"alpha": rng.randf_range(0.08, 0.28),
			"tint": GLOW.lerp(BUBBLE_WARM, rng.randf()),

			"front": rng.randf() < 0.32,
		})

func _build() -> void:
	_panel = Control.new()
	_panel.name = "EndingPanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)

	_column = VBoxContainer.new()
	_column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_column.alignment = BoxContainer.ALIGNMENT_CENTER
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_column)

	_eyebrow = _label(TextCatalog.ui_text("ending.eyebrow", "End of version %s") % _version(), GLOW)
	_column.add_child(_eyebrow)

	_title = _label(TextCatalog.ui_text("ending.title", "Thank you for playing"), Color.WHITE)
	_column.add_child(_title)

	_rule = ColorRect.new()
	_rule.color = GLOW
	_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_column.add_child(_rule)

	_body = _label(TextCatalog.ui_text("ending.body", BODY_FALLBACK), Color("e6e2ff"))
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_column.add_child(_body)

	_gallery = _label("", Color("c9bcff"))
	_gallery.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_column.add_child(_gallery)
	_refresh_gallery_line()

	_signature = _label(TextCatalog.ui_text("ending.signature", "— Nova"), GLOW)
	_column.add_child(_signature)

	_links = HBoxContainer.new()
	_links.alignment = BoxContainer.ALIGNMENT_END
	_links.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(_links)

	_close = Button.new()
	_close.text = TextCatalog.ui_text("ending.close", "Back to the game")
	_close.focus_mode = Control.FOCUS_NONE
	_close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_close.add_theme_color_override("font_color", Color("d5cff0"))
	_close.add_theme_color_override("font_hover_color", Color.WHITE)
	_close.add_theme_color_override("font_pressed_color", Color.WHITE)
	_close.add_theme_stylebox_override("normal",
		Design.panel(Color(0.05, 0.03, 0.11, 0.55), 14.0, Color(GLOW.r, GLOW.g, GLOW.b, 0.32)))
	_close.add_theme_stylebox_override("hover",
		Design.panel(Color(GLOW.r, GLOW.g, GLOW.b, 0.26), 14.0, GLOW))
	_close.add_theme_stylebox_override("pressed",
		Design.panel(Color(GLOW.r, GLOW.g, GLOW.b, 0.38), 14.0, GLOW))
	_close.pressed.connect(dismiss)
	add_child(_close)

func configure(found: int, total: int) -> void:
	_media_found = found
	_media_total = total
	_refresh_gallery_line()

func _refresh_gallery_line() -> void:
	if _gallery == null: return
	if _media_total <= 0:
		_gallery.text = ""
		_gallery.visible = false
		return
	_gallery.visible = true
	if _media_found >= _media_total:
		_gallery.text = TextCatalog.ui_text("ending.gallery_done", "And you found all %d photos. Every single one. I am impressed 💜") % _media_total
	else:
		_gallery.text = TextCatalog.ui_text("ending.gallery", "By the way: you have %d photos out of %d. The others are sleeping on the paths you did not take — refuse what you accepted, answer differently, and they open up.") % [_media_found, _media_total]

func _label(text: String, color: Color) -> Label:
	var label:= Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	return label

func _link_button(text: String, mark: Texture2D, tint: Color, filled: bool, url: String) -> Button:
	var button:= Button.new()
	button.text = text
	button.icon = mark
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	if filled:
		button.add_theme_stylebox_override("normal", Design.panel(tint, 16.0))
		button.add_theme_stylebox_override("hover", Design.panel(tint.lightened(0.14), 16.0))
		button.add_theme_stylebox_override("pressed", Design.panel(tint.darkened(0.12), 16.0))
	else:
		var quiet:= Color(1.0, 1.0, 1.0, 0.06)
		button.add_theme_stylebox_override("normal", Design.panel(quiet, 16.0, tint))
		button.add_theme_stylebox_override("hover", Design.panel(Color(tint.r, tint.g, tint.b, 0.24), 16.0, tint))
		button.add_theme_stylebox_override("pressed", Design.panel(Color(tint.r, tint.g, tint.b, 0.34), 16.0, tint))
	button.pressed.connect( func() -> void: OS.shell_open(url))
	return button

func _version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))

func measure(available: Vector2) -> void:
	var margin:= maxf(available.x * 0.04, 18.0)
	_wide = available.x >= available.y * NARROW_RATIO

	var source:= Vector2(NOVA.get_size())
	var aspect:= source.x / maxf(source.y, 1.0)

	if _wide:

		var nova_height:= available.y * 0.96
		var nova_width:= nova_height * aspect
		var widest:= available.x * 0.52
		if nova_width > widest:
			nova_width = widest
			nova_height = nova_width / maxf(aspect, 0.01)
		_nova_rect = Rect2(available.x * 0.012, available.y - nova_height, nova_width, nova_height)

		var panel_x:= maxf(_nova_rect.end.x + available.x * 0.012, available.x * 0.47)
		_panel_rect = Rect2(panel_x, margin, available.x - panel_x - margin, available.y - margin * 2.0)
	else:

		var nova_height:= available.y * 0.33
		var nova_width:= nova_height * aspect
		if nova_width > available.x * 0.98:
			nova_width = available.x * 0.98
			nova_height = nova_width / maxf(aspect, 0.01)
		_nova_rect = Rect2((available.x - nova_width) * 0.5, available.y - nova_height, nova_width, nova_height)

		_panel_rect = Rect2(margin, margin + available.y * 0.05,
			available.x - margin * 2.0, available.y * 0.61 - margin)

func _layout() -> void:
	if _panel == null: return
	measure(size)

	var phone_shell:= bool(Engine.get_meta("ec_phone_mode", false))
	var unit: float
	if _wide:
		# Proportional to the window on purpose: the wide ending must fit its
		# whole copy on one screen even on short windows (1024x640 / 1366x768),
		# where a floored design unit would overflow vertically. With the root
		# stretch off this gives the same physical sizes as the old stretched
		# canvas (e.g. 0.825 at 1320x960, 0.768 at 1366x768).
		unit = clampf(minf(size.x / 1600.0, size.y / 1000.0), 0.45, 2.0)
	else:
		unit = clampf(size.x / (560.0 if phone_shell else 800.0), 0.55, 2.2)

	_column.alignment = BoxContainer.ALIGNMENT_CENTER if _wide else BoxContainer.ALIGNMENT_BEGIN
	# The wide title is the widest single-line text; wrap it inside the panel
	# instead of letting its minimum width push the whole column past the
	# panel/window edge on narrower desktop windows (now that the root stretch
	# is off, the panel is a smaller share of the pixels than the title).
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if _wide else TextServer.AUTOWRAP_OFF
	var margin:= maxf(size.x * 0.04, 18.0)

	_panel.size = _panel_rect.size
	_panel.position = _panel_rect.position

	var title_size:= int(round(64.0 * unit))
	var body_size:= int(round(23.0 * unit))
	_column.add_theme_constant_override("separation", int(round(16.0 * unit)))
	# Caption-level sizes: on desktop the root stretch is off (1 px = 1 px), so the
	# 18 px eyebrow / 19 px close would sit at ~11.5 px physical on small windows.
	# Phone keeps its own design sizes.
	var rail_boost:= 2.0 if (_wide and not phone_shell) else 0.0
	_eyebrow.add_theme_font_size_override("font_size", int(round((18.0 + rail_boost) * unit)))
	_eyebrow.text = TextCatalog.ui_text("ending.eyebrow", "End of version %s") % _version()
	_title.add_theme_font_size_override("font_size", title_size)
	_body.add_theme_font_size_override("font_size", body_size)
	_body.add_theme_constant_override("line_spacing", int(round(8.0 * unit)))
	_body.custom_minimum_size = Vector2(_panel_rect.size.x, 0.0)
	_gallery.add_theme_font_size_override("font_size", int(round(21.0 * unit)))
	_gallery.add_theme_constant_override("line_spacing", int(round(7.0 * unit)))
	_gallery.custom_minimum_size = Vector2(_panel_rect.size.x, 0.0)
	_signature.add_theme_font_size_override("font_size", int(round(26.0 * unit)))

	_rule.custom_minimum_size = Vector2(minf(_panel_rect.size.x * 0.34, 260.0 * unit), maxf(3.0 * unit, 2.0))
	_rule.pivot_offset = Vector2.ZERO

	var link_height:= roundf(64.0 * unit)
	var link_font:= int(round(21.0 * unit))
	for button: Button in []:
		button.add_theme_font_size_override("font_size", link_font)
		button.add_theme_constant_override("icon_max_width", int(round(30.0 * unit)))
		button.add_theme_constant_override("h_separation", int(round(14.0 * unit)))
		button.custom_minimum_size = Vector2(0.0, link_height)
		for state: String in ["normal", "hover", "pressed"]:
			var box: StyleBoxFlat = button.get_theme_stylebox(state)
			box.content_margin_left = 22.0 * unit
			box.content_margin_right = 24.0 * unit
			box.content_margin_top = 0.0
			box.content_margin_bottom = 0.0

			if box.border_color.a > 0.0: box.set_border_width_all(int(round(2.0 * unit)))

		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL if not _wide else Control.SIZE_SHRINK_END
	_links.alignment = BoxContainer.ALIGNMENT_END if _wide else BoxContainer.ALIGNMENT_CENTER
	_links.add_theme_constant_override("separation", int(round(14.0 * unit)))

	_close.add_theme_font_size_override("font_size", int(round((19.0 + rail_boost) * unit)))
	_close.reset_size()
	_close_anchor = Vector2(margin, maxf(margin * 0.6, 16.0))
	_close.position = _close_anchor

func _play() -> void:
	var tween:= create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "_fall", 1.0, FALL_TIME)\
	.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "_reveal", 1.0, REVEAL_TIME).set_delay(REVEAL_DELAY)\
	.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if _rule != null:
		_rule.scale.x = 0.0
		tween.tween_property(_rule, "scale:x", 1.0, 0.5).set_delay(REVEAL_DELAY + 0.15)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _drop() -> float:
	return (_fall - 1.0) * size.y * FALL_TRAVEL

func _process(delta: float) -> void:
	_time += delta
	for bubble: Dictionary in _bubbles:
		bubble["y"] = float(bubble["y"]) - float(bubble["speed"]) * delta
		if float(bubble["y"]) < -0.12:
			bubble["y"] = 1.12
			bubble["x"] = randf()
	if _panel != null:
		_panel.position = _panel_rect.position + Vector2(0.0, _drop())
		_panel.modulate.a = _reveal
	if _close != null:
		_close.position = _close_anchor + Vector2(0.0, _drop())
		_close.modulate.a = _reveal * 0.9
	queue_redraw()

func _draw() -> void:
	var covered:= clampf(_fall, 0.0, 1.0)
	if covered <= 0.001: return

	draw_texture_rect_region(_veil,
		Rect2(0.0, 0.0, size.x, size.y * covered),
		Rect2(0.0, 0.0, float(_veil.width), float(_veil.height) * covered))

	if _reveal > 0.0:
		_draw_halo(covered)
	_draw_bubbles(false, covered)
	_draw_nova()
	_draw_shade(covered)
	_draw_bubbles(true, covered)

func _draw_halo(covered: float) -> void:

	var breath:= 1.0 + sin(_time * 0.8) * 0.04
	var radius:= maxf(_nova_rect.size.x, _nova_rect.size.y) * 0.78 * breath
	var center:= _nova_rect.get_center() + Vector2(0.0, _drop() * 0.5)
	draw_texture_rect(_halo,
		Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0),
		false, Color(1.0, 1.0, 1.0, _reveal * covered))

func _draw_nova() -> void:
	if _reveal <= 0.0 or _nova_rect.size.x <= 0.0: return

	var slide:= (1.0 - _reveal) * _nova_rect.size.x * 0.07
	var rect:= Rect2(_nova_rect.position + Vector2( - slide, _drop() * 0.5), _nova_rect.size)
	draw_texture_rect(NOVA, rect, false, Color(1.0, 1.0, 1.0, _reveal))

func _draw_shade(covered: float) -> void:
	var tint:= Color(1.0, 1.0, 1.0, covered)
	if _wide:
		var left:= size.x * 0.42
		draw_texture_rect(_shade_right, Rect2(left, 0.0, size.x - left, size.y), false, tint)
	else:
		draw_texture_rect(_shade_top, Rect2(0.0, 0.0, size.x, size.y * 0.72), false, tint)

func _draw_bubbles(front: bool, covered: float) -> void:
	for bubble: Dictionary in _bubbles:
		if bool(bubble["front"]) != front: continue
		var radius: float = float(bubble["radius"]) * minf(size.x, size.y)
		var drift: float = sin(_time * float(bubble["rate"]) + float(bubble["phase"])) * float(bubble["sway"])
		var center:= Vector2(
			(float(bubble["x"]) + drift) * size.x,
			float(bubble["y"]) * size.y + _drop() * 0.35)
		var tint: Color = bubble["tint"]
		var alpha: float = float(bubble["alpha"]) * covered
		draw_circle(center, radius, Color(tint.r, tint.g, tint.b, alpha * 0.45))
		draw_arc(center, radius, 0.0, TAU, 28,
			Color(tint.r, tint.g, tint.b, alpha), maxf(radius * 0.05, 1.0), true)

		draw_circle(center - Vector2(radius, radius) * 0.36, radius * 0.16,
			Color(1.0, 1.0, 1.0, alpha * 1.4))

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.is_pressed(): return
	var key:= event as InputEventKey
	if key.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		get_viewport().set_input_as_handled()
		dismiss()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		accept_event()

var _closing:= false

func dismiss() -> void:
	if _closing: return
	_closing = true
	set_process(false)
	var tween:= create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.35)
	tween.tween_callback( func() -> void:
		closed.emit()
		queue_free()
	)
