class_name VnSceneOverlay
extends Control

signal progressed(cursor: int)
signal finished
signal closed

const TextCatalog = preload("res://src/services/text_catalog.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")
const VnSceneBuild = preload("res://src/ui/overlays/vn_scene_build.gd")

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

func _prefill_history() -> void: VnSceneBuild.prefill_history(self)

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

func _build() -> void: VnSceneBuild.build(self)

func _build_log_panel() -> void: VnSceneBuild.build_log_panel(self)

func _log_style() -> StyleBoxFlat: return VnSceneBuild.log_style(self)

func _panel_style() -> StyleBoxFlat: return VnSceneBuild.panel_style(self)

func _layout() -> void: VnSceneBuild.layout(self)

func _sync_log_fonts() -> void: VnSceneBuild.sync_log_fonts(self)

func _style_control(button: Button) -> void: VnSceneBuild.style_control(self, button)

func _control_button(text: String, callback: Callable) -> Button: return VnSceneBuild.control_button(self, text, callback)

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

func _populate_log() -> void: VnSceneBuild.populate_log(self)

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
