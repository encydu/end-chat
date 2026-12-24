class_name VnSceneOverlay
extends Control

signal progressed(cursor: int)
signal finished
signal closed

const TextCatalog = preload("res://src/services/text_catalog.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")

const BG_FALLBACK:= Color("0b0714")
const PANEL_BG:= Color(0.055, 0.032, 0.094, 0.93)
const PANEL_LINE:= Color(0.72, 0.61, 1.0, 0.42)
const NAME_COLOR:= Color("b79bff")
const BODY_COLOR:= Color("f2eefc")
const HINT_COLOR:= Color(0.72, 0.68, 0.82, 0.85)
const CONTROL_COLOR:= Color(0.78, 0.75, 0.90, 0.9)
const CONTROL_ACTIVE:= Color("7de2b0")
const LOG_BG:= Color(0.035, 0.02, 0.07, 0.96)

const TYPE_CHARS_PER_SECOND:= 42.0
const SPEED_LABELS:= ["1×", "2×", "4×", "INST"]
const SPEED_FACTORS:= [1.0, 2.0, 4.0, 0.0]
static var _speed_index: int = 0
const AUTO_BASE:= 1.15
const AUTO_PER_CHAR:= 0.028
const AUTO_MAX:= 5.5
const SKIP_INTERVAL:= 0.07
const LOG_MAX:= 80

const DESKTOP_UNIT_FLOOR:= 1.0

const SPRITE_FADE:= 0.18
const BACKDROP_Z:= 880

var step: Dictionary = {}
var lines: Array = []
var cast: Dictionary = {}
var cursor: int = 0

var reduced_motion: bool = false
var phone_layout: bool = false

var _text_of: Callable = Callable()
var _name_of: Callable = Callable()
var _repository: StoryRepository

var _built: bool = false
var _configured: bool = false
var _ending: bool = false
var _finished_sent: bool = false
var _typing: bool = false
var _type_accum: float = 0.0
var _type_total: int = 0
var _u: float = 1.0
var _auto: bool = false
var _skip: bool = false
var _auto_timer: float = 0.0
var _skip_timer: float = 0.0
var _log_open: bool = false
var _history: Array[Dictionary] = []

var _fallback: ColorRect
var _bg: TextureRect
var _sprites_root: Control
var _caption_label: Label
var _dialog: PanelContainer
var _dialog_box: VBoxContainer
var _name_label: Label
var _progress_label: Label
var _body_label: Label
var _hint_label: Label
var _controls: HBoxContainer
var _auto_button: Button
var _skip_button: Button
var _log_button: Button
var _speed_button: Button
var _control_buttons: Array[Button] = []
var _log_panel: PanelContainer
var _log_box: VBoxContainer

var _sprite_nodes: Dictionary = {}
var _cast_sprites: Dictionary = {}
var _cast_side: Dictionary = {}
var _cast_expr: Dictionary = {}

func configure(value: Dictionary, progress: Dictionary, text_of: Callable, story: StoryRepository, name_of: Callable = Callable()) -> void:
	step = value if value is Dictionary else {}
	_text_of = text_of
	_name_of = name_of
	_repository = story
	lines = step.get("lines", []) if step.get("lines", []) is Array else []
	cast = step.get("cast", {}) if step.get("cast", {}) is Dictionary else {}
	_configured = true
	_ending = false
	_finished_sent = false
	_auto = false
	_skip = false
	_auto_timer = 0.0
	_skip_timer = 0.0
	_log_open = false
	cursor = clampi(int(progress.get("cursor", 0)), 0, lines.size())
	_prefill_history()
	if _built:
		_apply_step()

func _prefill_history() -> void:
	_history.clear()
	for index in mini(cursor, lines.size()):
		var raw: Variant = lines[index]
		if not (raw is Dictionary):
			continue
		var line: Dictionary = raw
		var who:= str(line.get("who", "narrator"))
		if who == "narrator":
			continue
		var entry:= {"name": _speaker_name(who), "text": _line_text(line, "body")}
		if not str(entry["text"]).is_empty():
			_history.append(entry)

func set_compact_layout(enabled: bool) -> void:
	phone_layout = enabled
	if _built:
		_layout()

func is_ending() -> bool:
	return _ending

func current_cursor() -> int:
	return cursor

func close_scene() -> void:
	if _ending:
		return
	_ending = true
	_typing = false
	_auto = false
	_skip = false
	closed.emit()
	queue_free()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	z_index = BACKDROP_Z
	clip_contents = true
	_build()
	_layout()
	_apply_step()
	if not reduced_motion:
		modulate.a = 0.0
		var tween:= create_tween()
		tween.tween_property(self, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if is_inside_tree():
		grab_focus()

func _build() -> void:
	if _built:
		return
	_built = true

	_fallback = ColorRect.new()
	_fallback.name = "Fallback"
	_fallback.color = BG_FALLBACK
	_fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fallback)

	_bg = TextureRect.new()
	_bg.name = "Bg"
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_bg)

	_sprites_root = Control.new()
	_sprites_root.name = "Sprites"
	_sprites_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sprites_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_sprites_root)

	_caption_label = Label.new()
	_caption_label.name = "Caption"
	_caption_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.94))
	_caption_label.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.08, 0.9))
	_caption_label.add_theme_constant_override("outline_size", 8)
	_caption_label.visible = false
	add_child(_caption_label)

	_dialog = PanelContainer.new()
	_dialog.name = "DialogueBox"
	_dialog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialog.anchor_left = 0.0
	_dialog.anchor_right = 1.0
	_dialog.anchor_top = 1.0
	_dialog.anchor_bottom = 1.0
	_dialog.add_theme_stylebox_override("panel", _panel_style())
	add_child(_dialog)

	_dialog_box = VBoxContainer.new()
	_dialog_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialog_box.add_theme_constant_override("separation", 6)
	_dialog.add_child(_dialog_box)

	var top_row:= HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_theme_constant_override("separation", 8)
	_dialog_box.add_child(top_row)

	_name_label = Label.new()
	_name_label.name = "Speaker"
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_label.add_theme_color_override("font_color", NAME_COLOR)
	top_row.add_child(_name_label)

	_progress_label = Label.new()
	_progress_label.name = "Progress"
	_progress_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_progress_label.add_theme_color_override("font_color", HINT_COLOR)
	top_row.add_child(_progress_label)

	_body_label = Label.new()
	_body_label.name = "Body"
	_body_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_label.add_theme_color_override("font_color", BODY_COLOR)
	_dialog_box.add_child(_body_label)

	var bottom_row:= HBoxContainer.new()
	bottom_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_row.add_theme_constant_override("separation", 6)
	_dialog_box.add_child(bottom_row)

	_hint_label = Label.new()
	_hint_label.name = "Hint"
	_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hint_label.text = _t("vn.tap_to_continue", "Click or press Space to continue")
	_hint_label.add_theme_color_override("font_color", HINT_COLOR)
	bottom_row.add_child(_hint_label)

	_controls = HBoxContainer.new()
	_controls.name = "Controls"
	_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_controls.add_theme_constant_override("separation", 6)
	bottom_row.add_child(_controls)

	_auto_button = _control_button("AUTO", _toggle_auto)
	_skip_button = _control_button("SKIP", _toggle_skip)
	_log_button = _control_button("LOG", _toggle_log)
	_speed_button = _control_button("1×", _cycle_speed)
	_controls.add_child(_auto_button)
	_controls.add_child(_skip_button)
	_controls.add_child(_log_button)
	_controls.add_child(_speed_button)
	_refresh_controls()

	_build_log_panel()
	resized.connect(_layout)

func _build_log_panel() -> void:
	_log_panel = PanelContainer.new()
	_log_panel.name = "LogPanel"
	_log_panel.visible = false
	_log_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_log_panel.add_theme_stylebox_override("panel", _log_style())
	add_child(_log_panel)

	var box:= VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_log_panel.add_child(box)

	var head:= HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	box.add_child(head)
	var title:= Label.new()
	title.text = _t("vn.log_title", "Dialogue history")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_color_override("font_color", NAME_COLOR)
	title.name = "LogTitle"
	head.add_child(title)
	var close:= _control_button("×", _toggle_log)
	close.name = "LogClose"
	head.add_child(close)

	var scroll:= ScrollContainer.new()
	scroll.name = "LogScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)

	_log_box = VBoxContainer.new()
	_log_box.name = "LogLines"
	_log_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_log_box)

func _log_style() -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = LOG_BG
	style.border_color = PANEL_LINE
	style.set_border_width_all(maxi(int(round(1.5 * _u)), 1))
	style.set_corner_radius_all(int(round(18.0 * _u)))
	var pad:= int(round(20.0 * _u))
	style.content_margin_left = pad
	style.content_margin_right = pad
	style.content_margin_top = pad
	style.content_margin_bottom = pad
	return style

func _panel_style() -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = PANEL_BG
	style.border_color = PANEL_LINE
	style.border_width_left = maxi(int(round(1.5 * _u)), 1)
	style.border_width_right = maxi(int(round(1.5 * _u)), 1)
	style.border_width_top = maxi(int(round(1.5 * _u)), 1)
	style.border_width_bottom = maxi(int(round(1.5 * _u)), 1)
	style.set_corner_radius_all(int(round(20.0 * _u)))
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = int(round(14.0 * _u))
	var pad_x:= int(round(26.0 * _u))
	var pad_top:= int(round(14.0 * _u))
	var pad_bottom:= int(round(12.0 * _u))
	style.content_margin_left = pad_x
	style.content_margin_right = pad_x
	style.content_margin_top = pad_top
	style.content_margin_bottom = pad_bottom
	return style

func _layout() -> void:
	if not _built:
		return
	var w:= size.x
	var h:= size.y
	if w <= 0.0 or h <= 0.0:
		return
	_hint_label.text = _t("vn.tap_short", "Tap to continue") if phone_layout else _t("vn.tap_to_continue", "Click or press Space to continue")
	var side_margin: float
	var bottom_margin: float
	var box_height: float
	if phone_layout:
		_u = clampf(minf(w / 860.0, h / 1700.0), 0.6, 2.4)
		side_margin = w * 0.04
		bottom_margin = h * 0.06
		box_height = clampf(h * 0.21, 260.0 * _u, h * 0.34)
	else:
		# Desktop. Root stretch is off (1 px = 1 px), so the design ratio would
		# shrink the VN below its design size on 1320x960 / 1366x768 windows.
		_u = clampf(minf(w / 1600.0, h / 1000.0), DESKTOP_UNIT_FLOOR, 2.4)
		side_margin = w * 0.055
		bottom_margin = h * 0.03
		# The floor keeps the design box height, so the dialog content (3-line
		# body + controls at unit 1.0) can never push the box past the window
		# edge on short windows such as 1024x640.
		box_height = clampf(h * 0.28, 280.0 * _u, h * 0.45)

	_dialog.add_theme_stylebox_override("panel", _panel_style())
	_dialog.offset_left = side_margin
	_dialog.offset_right = - side_margin
	_dialog.offset_top = - box_height - bottom_margin
	_dialog.offset_bottom = - bottom_margin

	if phone_layout:
		_caption_label.position = Vector2(side_margin + 4.0 * _u, h * 0.062)
	else:
		_caption_label.position = Vector2(side_margin + 6.0 * _u, h * 0.045)
	_caption_label.add_theme_font_size_override("font_size", int(round(22.0 * _u)))
	_caption_label.add_theme_constant_override("outline_size", int(round(8.0 * _u)))

	_log_panel.offset_left = side_margin
	_log_panel.offset_right = - side_margin
	_log_panel.offset_top = h * (0.10 if phone_layout else 0.12)
	_log_panel.offset_bottom = - (box_height + bottom_margin + 12.0 * _u)
	_log_panel.add_theme_stylebox_override("panel", _log_style())

	_dialog_box.add_theme_constant_override("separation", int(round(6.0 * _u)))
	_name_label.add_theme_font_size_override("font_size", int(round((26.0 if phone_layout else 25.0) * _u)))
	_progress_label.add_theme_font_size_override("font_size", int(round((20.0 if phone_layout else 15.0) * _u)))
	_body_label.add_theme_font_size_override("font_size", int(round((30.0 if phone_layout else 28.0) * _u)))
	_hint_label.add_theme_font_size_override("font_size", int(round((20.0 if phone_layout else 15.0) * _u)))
	for button in _control_buttons:
		button.add_theme_font_size_override("font_size", int(round((20.0 if phone_layout else 13.0) * _u)))
		button.custom_minimum_size = Vector2(0.0, (38.0 if phone_layout else 30.0) * _u)
		_style_control(button)
	var log_title: Label = _log_panel.find_child("LogTitle", true, false) as Label
	if log_title != null:
		log_title.add_theme_font_size_override("font_size", int(round((24.0 if phone_layout else 20.0) * _u)))

	var dialog_top:= h - box_height - bottom_margin
	var count:= maxi(_sprite_nodes.size(), 1)
	for who in _sprite_nodes:
		var node: TextureRect = _sprite_nodes[who]
		if node == null or node.texture == null:
			continue
		var source:= node.texture.get_size()
		if source.x <= 0.0 or source.y <= 0.0:
			continue
		var ratio:= source.x / source.y
		var max_width: float = w * (0.52 if count > 1 else 0.78) if phone_layout else w * (0.43 if count > 1 else 0.56)
		var height: float = minf(h * 0.58, dialog_top * 0.92) if phone_layout else h * 0.88
		var width: float = height * ratio
		if width > max_width:
			width = max_width
			height = width / ratio
		var left_side:= str(_cast_side.get(who, "left")) == "left"
		var x: float
		var y: float
		if phone_layout:
			x = w * 0.06 if left_side else w - width - w * 0.06
			y = dialog_top - height + 4.0 * _u
		else:
			var margin: float = w * (0.045 if count > 1 else 0.08)
			x = margin if left_side else w - width - margin
			y = h - height - h * 0.015
		node.position = Vector2(round(x), round(y))
		node.size = Vector2(round(width), round(height))
	_sync_log_fonts()

func _sync_log_fonts() -> void:
	if _log_box == null:
		return
	for child in _log_box.get_children():
		var name_label: Label = child.find_child("LogName", true, false) as Label
		var body_label: Label = child.find_child("LogBody", true, false) as Label
		if name_label != null:
			name_label.add_theme_font_size_override("font_size", int(round((22.0 if phone_layout else 16.0) * _u)))
		if body_label != null:
			body_label.add_theme_font_size_override("font_size", int(round((26.0 if phone_layout else 19.0) * _u)))

func _style_control(button: Button) -> void:
	if button == null:
		return
	var style:= StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.09)
	style.set_corner_radius_all(int(round(8.0 * _u)))
	style.content_margin_left = int(round(10.0 * _u))
	style.content_margin_right = int(round(10.0 * _u))
	style.content_margin_top = int(round(4.0 * _u))
	style.content_margin_bottom = int(round(4.0 * _u))
	button.add_theme_stylebox_override("normal", style)
	var hover:= style.duplicate()
	hover.bg_color = Color(1, 1, 1, 0.18)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)

func _control_button(text: String, callback: Callable) -> Button:
	var button:= Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.add_theme_color_override("font_color", CONTROL_COLOR)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.pressed.connect(callback)
	_control_buttons.append(button)
	return button

func _refresh_controls() -> void:
	if _auto_button == null:
		return
	_auto_button.add_theme_color_override("font_color", CONTROL_ACTIVE if _auto else CONTROL_COLOR)
	_skip_button.add_theme_color_override("font_color", CONTROL_ACTIVE if _skip else CONTROL_COLOR)
	_log_button.add_theme_color_override("font_color", CONTROL_ACTIVE if _log_open else CONTROL_COLOR)
	_speed_button.text = SPEED_LABELS[clampi(_speed_index, 0, SPEED_LABELS.size() - 1)]
	_speed_button.add_theme_color_override("font_color", CONTROL_ACTIVE if _speed_index != 0 else CONTROL_COLOR)

func _sync_cast_nodes() -> void:
	if _sprites_root == null:
		return
	for child in _sprites_root.get_children():
		_sprites_root.remove_child(child)
		child.free()
	_sprite_nodes.clear()
	_cast_sprites.clear()
	_cast_side.clear()
	_cast_expr.clear()
	var sides:= ["left", "right"]
	var captured:= 0
	for who in cast:
		var who_id:= str(who)
		var entry: Dictionary = cast[who] if cast[who] is Dictionary else {}
		var side:= str(entry.get("side", sides[captured % 2]))
		_cast_side[who_id] = side if side in ["left", "right"] else sides[captured % 2]
		_cast_sprites[who_id] = entry.get("sprites", {}) if entry.get("sprites", {}) is Dictionary else {}
		captured += 1

		var sprite:= TextureRect.new()
		sprite.name = "Sprite_" + who_id
		sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sprite.stretch_mode = TextureRect.STRETCH_SCALE
		sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sprite.visible = false
		_sprites_root.add_child(sprite)
		_sprite_nodes[who_id] = sprite

func _apply_step() -> void:
	if not _built or not _configured:
		return
	var bg_path:= str(step.get("bg", ""))
	var bg_texture: Texture2D = TextureProvider.load_texture(bg_path) if not bg_path.is_empty() else null
	_bg.texture = bg_texture
	_bg.visible = bg_texture != null
	var caption:= str(step.get("caption", "")).strip_edges()
	_caption_label.text = caption
	_caption_label.visible = not caption.is_empty()
	_sync_cast_nodes()
	for who in _sprite_nodes:
		_set_expr(who, "")
	if lines.is_empty():
		call_deferred("_finish")
		return
	_show_current()

func _show_current() -> void:
	if cursor < 0 or cursor >= lines.size():
		call_deferred("_finish")
		return
	var raw: Variant = lines[cursor]
	var line: Dictionary = raw if raw is Dictionary else {}
	var who:= str(line.get("who", "narrator"))
	var expr:= str(line.get("expr", ""))

	var shown_name:= _speaker_name(who)
	_name_label.text = shown_name
	_name_label.visible = not shown_name.is_empty()

	if _cast_sprites.has(who):
		_set_expr(who, expr)
	elif not who.is_empty() and who != "mc" and who != "narrator":
		_set_expr(who, expr)

	var text:= _line_text(line, "body")
	var audio_who:= who
	_body_label.text = text
	_type_total = text.length()
	_type_accum = 0.0
	_auto_timer = 0.0
	_progress_label.text = "%d / %d" % [cursor + 1, lines.size()]
	if who != "narrator":
		_play_line_sound()
		var entry:= {"name": shown_name, "text": text}
		_history.append(entry)
		if _history.size() > LOG_MAX:
			_history = _history.slice(_history.size() - LOG_MAX)
	if _log_open:
		_populate_log()
	var factor: float = SPEED_FACTORS[clampi(_speed_index, 0, SPEED_FACTORS.size() - 1)]
	if reduced_motion or factor <= 0.0 or _type_total <= 0:
		_typing = false
		_body_label.visible_characters = -1
		_arm_auto()
	else:
		_typing = true
		_body_label.visible_characters = 0
	_layout()
	progressed.emit(cursor)

func _arm_auto() -> void:
	if not _auto:
		return
	_auto_timer = clampf(AUTO_BASE + float(_type_total) * AUTO_PER_CHAR, AUTO_BASE, AUTO_MAX)

func _line_text(line: Dictionary, field: String) -> String:
	if _text_of.is_valid():
		var value: Variant = _text_of.call(line, field)
		return str(value) if value != null else ""
	return TextCatalog.content_field(line, field, "")

func _speaker_name(who: String) -> String:
	if who == "narrator" or who.is_empty():
		return ""
	if who == "mc":
		if _name_of.is_valid():
			var named: Variant = _name_of.call(who)
			var text:= str(named) if named != null else ""
			if not text.strip_edges().is_empty():
				return text
		return _t("vn.you", "You")
	if _name_of.is_valid():
		var other: Variant = _name_of.call(who)
		var other_text:= str(other) if other != null else ""
		if not other_text.strip_edges().is_empty():
			return other_text
	if _repository != null:
		var profile: Dictionary = _repository.get_profile(who)
		if not profile.is_empty():
			return TextCatalog.content_field(profile, "name", who)
	return who.capitalize()

func _set_expr(who: String, expr: String) -> void:
	if not _cast_sprites.has(who):
		return
	var sprites: Dictionary = _cast_sprites[who]
	if sprites.is_empty():
		return
	var chosen:= expr
	if chosen.is_empty() or not sprites.has(chosen):
		chosen = "neutral" if sprites.has("neutral") else str(sprites.keys()[0])
	if str(_cast_expr.get(who, "")) == chosen:
		return
	_cast_expr[who] = chosen
	var node: TextureRect = _sprite_nodes.get(who)
	if node == null:
		return
	var texture: Texture2D = TextureProvider.load_texture(str(sprites[chosen]))
	if texture == null:
		node.visible = false
		return
	node.texture = texture
	node.visible = true
	if reduced_motion:
		node.modulate.a = 1.0
	else:
		node.modulate.a = 0.0
		var tween:= create_tween()
		tween.tween_property(node, "modulate:a", 1.0, SPRITE_FADE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _t(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)

func _play_line_sound() -> void:
	if not is_inside_tree():
		return
	var player: Node = get_tree().root.get_node_or_null("SoundPlayer")
	if player != null and player.has_method("play_message"):
		player.call("play_message")

func _toggle_auto() -> void:
	_auto = not _auto
	if _auto:
		_skip = false
		if not _typing:
			_arm_auto()
	else:
		_auto_timer = 0.0
	_refresh_controls()

func _toggle_skip() -> void:
	_skip = not _skip
	_skip_timer = 0.0
	if _skip:
		_auto = false
	_refresh_controls()

func _cycle_speed() -> void:
	_speed_index = (_speed_index + 1) % SPEED_LABELS.size()
	if _speed_index == 3 and _typing:
		_typing = false
		_body_label.visible_characters = -1
		_arm_auto()
	_refresh_controls()

func _toggle_log() -> void:
	if _log_panel == null:
		return
	_log_open = not _log_open
	_log_panel.visible = _log_open
	if _log_open:
		_populate_log()
	_refresh_controls()

func _populate_log() -> void:
	if _log_box == null:
		return
	for child in _log_box.get_children():
		_log_box.remove_child(child)
		child.free()
	if _history.is_empty():
		var empty:= Label.new()
		empty.text = _t("vn.log_empty", "Nothing yet.")
		empty.add_theme_color_override("font_color", HINT_COLOR)
		_log_box.add_child(empty)
		return
	for entry in _history:
		var block:= VBoxContainer.new()
		block.add_theme_constant_override("separation", 2)
		var speaker:= Label.new()
		speaker.name = "LogName"
		speaker.text = str(entry.get("name", ""))
		speaker.add_theme_color_override("font_color", NAME_COLOR)
		speaker.add_theme_font_size_override("font_size", int(round((22.0 if phone_layout else 16.0) * _u)))
		block.add_child(speaker)
		var body:= Label.new()
		body.name = "LogBody"
		body.text = str(entry.get("text", ""))
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.add_theme_color_override("font_color", BODY_COLOR)
		body.add_theme_font_size_override("font_size", int(round((26.0 if phone_layout else 19.0) * _u)))
		block.add_child(body)
		_log_box.add_child(block)
	_sync_log_fonts()

func _is_advance_key(keycode: int) -> bool:
	return keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_RIGHT]

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button:= event as InputEventMouseButton
		if button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			_advance()

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key:= event as InputEventKey
	if not key.pressed or key.echo:
		return
	if _is_advance_key(key.keycode):
		if is_inside_tree():
			get_viewport().set_input_as_handled()
		_advance()
		return
	match key.keycode:
		KEY_A:
			_toggle_auto()
		KEY_S:
			_toggle_skip()
		KEY_L:
			_toggle_log()
		KEY_ESCAPE:
			if _log_open:
				_toggle_log()

func _advance() -> void:
	if _ending or _finished_sent:
		return
	if _log_open:
		_toggle_log()
		return
	if lines.is_empty():
		_finish()
		return
	if _typing:
		_typing = false
		_type_accum = 0.0
		_body_label.visible_characters = -1
		_arm_auto()
		return
	if cursor + 1 >= lines.size():
		_finish()
		return
	cursor += 1
	_show_current()

func _finish() -> void:
	if _finished_sent:
		return
	_finished_sent = true
	_typing = false
	_auto = false
	_skip = false
	finished.emit()
	close_scene()

func _process(delta: float) -> void:
	if _ending or _finished_sent:
		return
	if _log_open:
		return
	if _typing:
		var factor: float = SPEED_FACTORS[clampi(_speed_index, 0, SPEED_FACTORS.size() - 1)]
		if factor <= 0.0:
			_typing = false
			_body_label.visible_characters = -1
			_arm_auto()
		else:
			_type_accum += delta * TYPE_CHARS_PER_SECOND * factor
			if _type_accum >= float(_type_total):
				_typing = false
				_body_label.visible_characters = -1
				_arm_auto()
			else:
				_body_label.visible_characters = int(_type_accum)
	if _skip:
		_skip_timer -= delta
		if _skip_timer <= 0.0:
			_skip_timer = SKIP_INTERVAL
			if _typing:
				_typing = false
				_body_label.visible_characters = -1
			else:
				_advance()
		return
	if _auto and not _typing:
		_auto_timer -= delta
		if _auto_timer <= 0.0:
			_auto_timer = 0.0
			_advance()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout()
