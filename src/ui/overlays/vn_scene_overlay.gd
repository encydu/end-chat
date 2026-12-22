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

const TYPE_CHARS_PER_SECOND:= 42.0
const SPRITE_FADE:= 0.18
const BACKDROP_Z:= 880

var step: Dictionary = {}
var lines: Array = []
var cast: Dictionary = {}
var cursor: int = 0

var reduced_motion: bool = false
var phone_layout: bool = false

var _text_of: Callable = Callable()
var _repository: StoryRepository

var _built: bool = false
var _configured: bool = false
var _ending: bool = false
var _finished_sent: bool = false
var _typing: bool = false
var _type_accum: float = 0.0
var _type_total: int = 0
var _u: float = 1.0

var _fallback: ColorRect
var _bg: TextureRect
var _sprites_root: Control
var _dialog: PanelContainer
var _dialog_box: VBoxContainer
var _name_label: Label
var _body_label: Label
var _hint_label: Label

var _sprite_nodes: Dictionary = {}
var _cast_sprites: Dictionary = {}
var _cast_side: Dictionary = {}
var _cast_expr: Dictionary = {}

func configure(value: Dictionary, progress: Dictionary, text_of: Callable, story: StoryRepository) -> void:
	step = value if value is Dictionary else {}
	_text_of = text_of
	_repository = story
	lines = step.get("lines", []) if step.get("lines", []) is Array else []
	cast = step.get("cast", {}) if step.get("cast", {}) is Dictionary else {}
	_configured = true
	_ending = false
	_finished_sent = false
	cursor = clampi(int(progress.get("cursor", 0)), 0, lines.size())
	if _built:
		_apply_step()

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

	_name_label = Label.new()
	_name_label.name = "Speaker"
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_label.add_theme_color_override("font_color", NAME_COLOR)
	_dialog_box.add_child(_name_label)

	_body_label = Label.new()
	_body_label.name = "Body"
	_body_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_label.add_theme_color_override("font_color", BODY_COLOR)
	_dialog_box.add_child(_body_label)

	_hint_label = Label.new()
	_hint_label.name = "Hint"
	_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_label.text = _t("vn.tap_to_continue", "Click or press Space to continue")
	_hint_label.add_theme_color_override("font_color", HINT_COLOR)
	_dialog_box.add_child(_hint_label)

	resized.connect(_layout)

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
	var pad_top:= int(round(16.0 * _u))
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
	_u = clampf(minf(w / 1600.0, h / 1000.0), 0.6, 2.4)
	if phone_layout:
		_u = maxf(_u, 1.25)

	_dialog.add_theme_stylebox_override("panel", _panel_style())
	var side_margin:= w * (0.055 if not phone_layout else 0.045)
	var bottom_margin:= h * 0.03
	var box_height:= clampf(h * (0.26 if not phone_layout else 0.24), 120.0, h * 0.42)
	_dialog.offset_left = side_margin
	_dialog.offset_right = - side_margin
	_dialog.offset_top = - box_height - bottom_margin
	_dialog.offset_bottom = - bottom_margin

	_dialog_box.add_theme_constant_override("separation", int(round(6.0 * _u)))
	_name_label.add_theme_font_size_override("font_size", int(round(24.0 * _u)))
	_body_label.add_theme_font_size_override("font_size", int(round(29.0 * _u)))
	_hint_label.add_theme_font_size_override("font_size", int(round(16.0 * _u)))

	var count:= maxi(_sprite_nodes.size(), 1)
	for who in _sprite_nodes:
		var node: TextureRect = _sprite_nodes[who]
		if node == null or node.texture == null:
			continue
		var source:= node.texture.get_size()
		if source.x <= 0.0 or source.y <= 0.0:
			continue
		var ratio:= source.x / source.y
		var max_width:= w * (0.43 if count > 1 else 0.56)
		var height:= h * 0.88
		var width:= height * ratio
		if width > max_width:
			width = max_width
			height = width / ratio
		var margin:= w * (0.045 if count > 1 else 0.08)
		var left_side:= str(_cast_side.get(who, "left")) == "left"
		var x:= margin if left_side else w - width - margin
		var y:= h - height - h * 0.015
		node.position = Vector2(round(x), round(y))
		node.size = Vector2(round(width), round(height))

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

	_name_label.text = _speaker_name(who)
	_name_label.visible = not _name_label.text.is_empty()

	if _cast_sprites.has(who):
		_set_expr(who, expr)
	elif not who.is_empty() and who != "mc" and who != "narrator":
		_set_expr(who, expr)

	var text:= _line_text(line, "body")
	if who != "narrator":
		_play_line_sound()
	_body_label.text = text
	_type_total = text.length()
	_type_accum = 0.0
	if reduced_motion or _type_total <= 0:
		_typing = false
		_body_label.visible_characters = -1
	else:
		_typing = true
		_body_label.visible_characters = 0

	_layout()
	progressed.emit(cursor)

func _line_text(line: Dictionary, field: String) -> String:
	if _text_of.is_valid():
		var value: Variant = _text_of.call(line, field)
		return str(value) if value != null else ""
	return TextCatalog.content_field(line, field, "")

func _speaker_name(who: String) -> String:
	if who == "narrator" or who.is_empty():
		return ""
	if who == "mc":
		return _t("vn.you", "You")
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
	if not _is_advance_key(key.keycode):
		return
	if is_inside_tree():
		get_viewport().set_input_as_handled()
	_advance()

func _advance() -> void:
	if _ending or _finished_sent:
		return
	if lines.is_empty():
		_finish()
		return
	if _typing:
		_typing = false
		_type_accum = 0.0
		_body_label.visible_characters = -1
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
	finished.emit()
	close_scene()

func _process(delta: float) -> void:
	if not _typing:
		return
	_type_accum += delta * TYPE_CHARS_PER_SECOND
	if _type_accum >= float(_type_total):
		_typing = false
		_body_label.visible_characters = -1
		return
	_body_label.visible_characters = int(_type_accum)

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout()
