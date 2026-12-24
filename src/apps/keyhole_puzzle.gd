class_name KeyholePuzzle
extends Control

const TextCatalog = preload("res://src/services/text_catalog.gd")

signal solved
signal failed
signal mistake
signal cancelled
signal hint_used

const BG_DIM:= Color(0.03, 0.02, 0.07, 0.88)
const PANEL:= Color("1a1230")
const ELEVATED:= Color("34265c")
const BORDER:= Color("513d8a")
const AMBER:= Color("c4a8ff")
const AMBER_DIM:= Color("8b5cff")
const TEXT:= Color("f5f1ff")
const MUTED:= Color("b3a8d4")
const DANGER:= Color("ff6b73")

var packet_id:= ""
var target_title:= ""
var digit_count:= 4
var unique_digits:= true
var max_attempts:= 4
var attempts_left:= 4
var code_digits: Array = []
var entry: Array = []
var revealed: Dictionary = {}
var hint_taken:= false
var finished:= false
var ui_scale:= 1.0
var native_design:= false

var _card: PanelContainer
var _title_label: Label
var _sub_label: Label
var _slots_row: HBoxContainer
var _feedback_label: Label
var _attempts_label: Label
var _hint_label: Label
var _history_box: VBoxContainer
var _history_scroll: ScrollContainer
var _keypad: GridContainer
var _unlock_button: Button
var _hint_button: Button
var _cancel_button: Button
var _slot_nodes: Array = []

static func feedback(secret_code: Array, guess: Array) -> Dictionary:
	var exact:= 0
	var secret_left: Array = []
	var guess_left: Array = []
	for i in range(mini(secret_code.size(), guess.size())):
		if int(secret_code[i]) == int(guess[i]):
			exact += 1
		else:
			secret_left.append(int(secret_code[i]))
			guess_left.append(int(guess[i]))
	var misplaced:= 0
	for d in guess_left:
		var idx:= secret_left.find(int(d))
		if idx >= 0:
			misplaced += 1
			secret_left.remove_at(idx)
	return {"exact": exact, "misplaced": misplaced}

func _ready() -> void:
	theme = KeyholeStyle.build_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var scrim:= ColorRect.new()
	scrim.color = BG_DIM
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(scrim)
	var lock_art:= TextureRect.new()
	lock_art.texture = KeyholeStyle.art_tex("keyhole_lock")
	lock_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lock_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	lock_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lock_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lock_art)
	var lock_shade:= ColorRect.new()
	lock_shade.color = Color(0.03, 0.02, 0.07, 0.62)
	lock_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lock_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lock_shade)
# Overlay bisa digulir: di host pendek (mis. 504x527) kartu PIN lebih tinggi
# dari viewport. ScrollContainer + VBox center: saat muat tetap di tengah,
# saat tidak muat konten digulir tanpa memotong tombol bawah.
	var scroll:= ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scroll)
	var vcenter:= VBoxContainer.new()
	vcenter.alignment = BoxContainer.ALIGNMENT_CENTER
	vcenter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vcenter.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vcenter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(vcenter)
	var hcenter:= HBoxContainer.new()
	hcenter.alignment = BoxContainer.ALIGNMENT_CENTER
	hcenter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hcenter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vcenter.add_child(hcenter)
	var margin:= MarginContainer.new()
	margin.add_theme_constant_override("margin_left", _i(16))
	margin.add_theme_constant_override("margin_right", _i(16))
	margin.add_theme_constant_override("margin_top", _i(16))
	margin.add_theme_constant_override("margin_bottom", _i(16))
	hcenter.add_child(margin)
	_card = PanelContainer.new()
	_card.custom_minimum_size.x = _s(360.0)
	_card.add_theme_stylebox_override("panel", _box(PANEL, _i(28), _i(24), _i(22), BORDER))
	margin.add_child(_card)
	_build()

func configure(packet: Dictionary, title: String, scale_value: float = 1.0, native_layout: bool = false) -> void:
	packet_id = str(packet.get("id", ""))
	target_title = title
	ui_scale = maxf(scale_value, 0.5)
	native_design = native_layout
	var pz: Dictionary = packet.get("puzzle", {}) if packet.get("puzzle", {}) is Dictionary else {}
	digit_count = clampi(int(pz.get("digits", 4)), 4, 6)
	unique_digits = bool(pz.get("unique", true))
	max_attempts = clampi(int(pz.get("attempts", 4)), 1, 8)
	attempts_left = max_attempts
	entry.clear()
	revealed.clear()
	hint_taken = false
	finished = false
	code_digits = _build_secret()
	if _card != null:
		_build()

func _build_secret() -> Array:
	var rng:= RandomNumberGenerator.new()
	rng.seed = hash("keyhole:" + packet_id)
	var out: Array = []
	var guard := 0
	while out.size() < digit_count and guard < 200:
		guard += 1
		var d:= rng.randi_range(0, 9)
		if unique_digits and out.has(d): continue
		out.append(d)
	while out.size() < digit_count:
		out.append(out.size() % 10)
	return out

func _s(value: float) -> float:
	return value * ui_scale

func _i(value: float) -> int:
	return maxi(int(round(value * ui_scale)), 1)

# Desktop native (root stretch off => design px == physical px): floor huruf
# judul 18 -> 20, caption 11/12 -> 14, body 13/14 -> 16. Phone memakai px aslinya.
const NATIVE_FONT:= {11: 14, 12: 14, 13: 16, 14: 16, 18: 20}

func _font(size: int, native_floor: int = 0) -> int:
	if not native_design:
		return _i(float(size))
	return _i(float(maxi(int(NATIVE_FONT.get(size, size)), native_floor)))

func _box(color: Color, radius: int, pad_x: int, pad_y: int, border: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var box:= StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.content_margin_left = pad_x
	box.content_margin_right = pad_x
	box.content_margin_top = pad_y
	box.content_margin_bottom = pad_y
	if border.a > 0.0:
		box.set_border_width_all(1)
		box.border_color = border
	if radius >= 21:
		box.shadow_color = Color(0, 0, 0, 0.35)
		box.shadow_size = int(radius * 0.4)
		box.shadow_offset = Vector2(0, 3)
	return box

func _label(text: String, size: int, color: Color) -> Label:
	var label:= Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", _font(size))
	label.add_theme_color_override("font_color", color)
	return label

func _build() -> void:
	if _card == null:
		return
	for child in _card.get_children():
		_card.remove_child(child)
		child.queue_free()
	_slot_nodes.clear()
	var col:= VBoxContainer.new()
	col.add_theme_constant_override("separation", _i(10))
	_card.add_child(col)

	_title_label = _label(_t("keyhole.sync_title", "Sync · %s") % target_title, 18, TEXT)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_title_label)
	_sub_label = _label(_t("keyhole.sync_sub", "Enter the %d-digit passcode to fetch the new packet.") % digit_count, 12, MUTED)
	_sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_sub_label)

	_slots_row = HBoxContainer.new()
	_slots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_slots_row.add_theme_constant_override("separation", _i(8))
	col.add_child(_slots_row)
	for i in range(digit_count):
		var slot:= PanelContainer.new()
		slot.custom_minimum_size = Vector2(_s(54.0), _s(54.0))
		slot.add_theme_stylebox_override("panel", _box(ELEVATED, _i(27), _i(4), _i(6), BORDER))
		var value_label:= _label("·", 26, TEXT)
		value_label.add_theme_font_override("font", KeyholeStyle.mono("bold"))
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slot.add_child(value_label)
		_slots_row.add_child(slot)
		_slot_nodes.append({"panel": slot, "label": value_label})

	_feedback_label = _label("", 12, MUTED)
	_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_feedback_label)

	_attempts_label = _label("", 11, MUTED)
	_attempts_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_attempts_label)

	_history_scroll = ScrollContainer.new()
	_history_scroll.custom_minimum_size.y = _s(64.0)
	_history_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_history_scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	col.add_child(_history_scroll)
	_history_box = VBoxContainer.new()
	_history_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_history_box.add_theme_constant_override("separation", _i(4))
	_history_scroll.add_child(_history_box)

	_keypad = GridContainer.new()
	_keypad.columns = 3
	_keypad.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_keypad.add_theme_constant_override("h_separation", _i(8))
	_keypad.add_theme_constant_override("v_separation", _i(8))
	col.add_child(_keypad)
	for n in range(1, 10):
		_keypad.add_child(_keypad_button(str(n), func() -> void: _press_digit(n)))
	var backspace:= _keypad_button("", _backspace, "delete")
	_keypad.add_child(backspace)
	_keypad.add_child(_keypad_button("0", func() -> void: _press_digit(0)))
	var clear:= _keypad_button("C", _clear_entry)
	_keypad.add_child(clear)

	var actions:= HBoxContainer.new()
	actions.add_theme_constant_override("separation", _i(8))
	col.add_child(actions)
	_unlock_button = _text_button(_t("keyhole.unlock", "Unlock"), AMBER_DIM, Color("f7f4ff"), 14, "lock-keyhole")
	_unlock_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_unlock_button.pressed.connect(_submit)
	actions.add_child(_unlock_button)
	_hint_button = _text_button(_t("keyhole.puzzle_hint", "Hint (−risk)"), ELEVATED, TEXT, 12, "key-round")
	_hint_button.pressed.connect(_take_hint)
	actions.add_child(_hint_button)

	_hint_label = _label("", 11, AMBER_DIM)
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_hint_label)

	_cancel_button = _text_button(_t("keyhole.puzzle_cancel", "Put the phone down"), Color(0, 0, 0, 0), MUTED, 12, "x")
	_cancel_button.pressed.connect(func() -> void:
		if not finished:
			cancelled.emit()
	)
	col.add_child(_cancel_button)
	_refresh()

func _keypad_button(text: String, action: Callable, icon_name: String = "") -> Button:
	var button:= Button.new()
	button.text = text
	button.add_theme_font_override("font", KeyholeStyle.mono("medium"))
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(_s(78.0), _s(58.0))
	button.add_theme_font_size_override("font_size", _i(22.0))
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", TEXT)
	button.add_theme_stylebox_override("normal", _box(ELEVATED, _i(29), _i(8), _i(8), BORDER))
	button.add_theme_stylebox_override("hover", _box(Color("453173"), _i(29), _i(8), _i(8), AMBER_DIM))
	button.add_theme_stylebox_override("pressed", _box(AMBER_DIM, _i(29), _i(8), _i(8), AMBER))
	button.add_theme_stylebox_override("disabled", _box(Color("241842"), _i(29), _i(8), _i(8), BORDER))
	if not icon_name.is_empty():
		KeyholeStyle.apply_icon(button, icon_name, _i(18), TEXT)
	button.pressed.connect(action)
	return button

func _text_button(text: String, bg: Color, fg: Color, font_size: int, icon_name: String = "") -> Button:
	var button:= Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	if not icon_name.is_empty():
		KeyholeStyle.apply_icon(button, icon_name, _i(15), fg)
	button.custom_minimum_size.y = _s(46.0)
	button.add_theme_font_size_override("font_size", _font(font_size, 16))
	button.add_theme_color_override("font_color", fg)
	button.add_theme_color_override("font_hover_color", fg)
	button.add_theme_color_override("font_disabled_color", MUTED)
	if bg.a <= 0.0:
		button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		button.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		button.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		button.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
	else:
		button.add_theme_stylebox_override("normal", _box(bg, _i(21), _i(12), _i(8)))
		button.add_theme_stylebox_override("hover", _box(bg.lightened(0.12), _i(21), _i(12), _i(8)))
		button.add_theme_stylebox_override("pressed", _box(bg.darkened(0.12), _i(21), _i(12), _i(8)))
		button.add_theme_stylebox_override("disabled", _box(ELEVATED, _i(21), _i(12), _i(8)))
	return button

func _remaining_slots() -> int:
	return digital_fit(digit_count - revealed.size())

func digital_fit(value: int) -> int:
	return maxi(value, 0)

func _full_guess() -> Array:
	var out: Array = []
	var e:= 0
	for i in range(digit_count):
		if revealed.has(i):
			out.append(int(revealed[i]))
		elif e < entry.size():
			out.append(int(entry[e]))
			e += 1
		else:
			out.append(-1)
	return out

func _press_digit(digit: int) -> void:
	if finished: return
	if entry.size() >= _remaining_slots(): return
	if unique_digits:
		if entry.has(digit): return
		for i in range(digit_count):
			if revealed.has(i) and int(revealed[i]) == digit: return
	entry.append(digit)
	_refresh()

func mark_hint_taken(value: bool = true) -> void:
	hint_taken = value
	_refresh()

func _backspace() -> void:
	if finished: return
	if not entry.is_empty():
		entry.pop_back()
	_refresh()

func _clear_entry() -> void:
	if finished: return
	entry.clear()
	_refresh()

func _submit() -> void:
	if finished: return
	if entry.size() < _remaining_slots():
		_feedback_label.text = _t("keyhole.fillslots", "Fill every slot first.")
		_feedback_label.add_theme_color_override("font_color", MUTED)
		return
	var guess:= _full_guess()
	var result:= feedback(code_digits, guess)
	if int(result.get("exact", 0)) == digit_count:
		finished = true
		_feedback_label.text = _t("keyhole.puzzle_solved", "Unlocked.")
		_feedback_label.add_theme_color_override("font_color", AMBER)
		_refresh()
		solved.emit()
		return
	attempts_left -= 1
	_add_history(guess, result)
	mistake.emit()
	entry.clear()
	if attempts_left <= 0:
		finished = true
		_feedback_label.text = _t("keyhole.attempts_out", "Too many attempts. Put the phone down and try again later.")
		_feedback_label.add_theme_color_override("font_color", DANGER)
		_refresh()
		failed.emit()
		return
	_feedback_label.text = "%s · %s" % [
		_t("keyhole.feedback_exact", "%d correct place") % int(result.get("exact", 0)),
		_t("keyhole.feedback_misplaced", "%d wrong place") % int(result.get("misplaced", 0))
	]
	_feedback_label.add_theme_color_override("font_color", TEXT)
	_refresh()

func _add_history(guess: Array, result: Dictionary) -> void:
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", _i(8))
	var digits_text:= ""
	for d in guess:
		digits_text += ("%d" % int(d) if int(d) >= 0 else "·")
	var guess_label:= _label(digits_text, 13, TEXT)
	guess_label.add_theme_font_override("font", KeyholeStyle.mono("medium"))
	guess_label.custom_minimum_size.x = _s(70.0)
	row.add_child(guess_label)
	var marks:= ""
	for i in range(int(result.get("exact", 0))):
		marks += "●"
	for i in range(int(result.get("misplaced", 0))):
		marks += "○"
	var marks_label:= _label(marks if not marks.is_empty() else "—", 14, AMBER)
	marks_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(marks_label)
	_history_box.add_child(row)
	if _history_scroll != null:
		call_deferred("_scroll_history")

func _scroll_history() -> void:
	if _history_scroll != null and is_instance_valid(_history_scroll):
		_history_scroll.scroll_vertical = int(_history_scroll.get_v_scroll_bar().max_value)

func _take_hint() -> void:
	if finished or hint_taken: return
	hint_taken = true
	var index:= -1
	for i in range(digit_count):
		if not revealed.has(i):
			index = i
			break
	if index < 0: return
	revealed[index] = code_digits[index]
	_hint_label.text = _t("keyhole.hint_reveal", "Hint: digit %d is %d.") % [index + 1, int(code_digits[index])]
	entry.clear()
	_feedback_label.text = ""
	_refresh()
	hint_used.emit()

func _refresh() -> void:
	if _slot_nodes.is_empty(): return
	var guess:= _full_guess()
	for i in range(digit_count):
		var node_entry: Dictionary = _slot_nodes[i]
		var value_label: Label = node_entry["label"]
		var slot: PanelContainer = node_entry["panel"]
		var value:= int(guess[i]) if i < guess.size() else -1
		value_label.text = ("%d" % value) if value >= 0 else "·"
		value_label.add_theme_color_override("font_color", AMBER if revealed.has(i) else TEXT)
		var border:= AMBER_DIM if revealed.has(i) else BORDER
		slot.add_theme_stylebox_override("panel", _box(ELEVATED, _i(27), _i(4), _i(6), border))
	if _attempts_label != null:
		_attempts_label.text = _t("keyhole.attempts", "Attempts left: %d") % attempts_left
	if _unlock_button != null:
		_unlock_button.disabled = finished or entry.size() < _remaining_slots()
	if _hint_button != null:
		_hint_button.disabled = finished or hint_taken
	if _keypad != null:
		for child in _keypad.get_children():
			if child is Button:
				(child as Button).disabled = finished

func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or finished: return
	if not (event is InputEventKey): return
	var key:= event as InputEventKey
	if not key.pressed or key.echo: return
	if key.keycode >= KEY_0 and key.keycode <= KEY_9:
		_press_digit(key.keycode - KEY_0)
		get_viewport().set_input_as_handled()
	elif key.keycode >= KEY_KP_0 and key.keycode <= KEY_KP_9:
		_press_digit(key.keycode - KEY_KP_0)
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_BACKSPACE:
		_backspace()
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
		_submit()
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_ESCAPE:
		cancelled.emit()
		get_viewport().set_input_as_handled()

func _t(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)
