class_name SavesView
extends PanelContainer

const TextCatalog = preload("res://src/services/text_catalog.gd")
const SaveRepositoryScript = preload("res://src/infrastructure/save_repository.gd")

signal save_requested(slot_id: String)
signal load_requested(slot_id: String)
signal delete_requested(slot_id: String)
signal rename_requested(slot_id: String, label: String)

const BG:= Color("0f0a1c")
const SURFACE:= Color("1b1430")
const ELEVATED:= Color("241a3f")
const EMPTY:= Color("161027")
const INK:= Color("f2eefc")
const MUTED:= Color("9c93b8")
const FAINT:= Color("6f6690")
const ACCENT:= Color("7c4dff")
const ACCENT_BRIGHT:= Color("a882ff")
const DONE:= Color("35c66b")
const WARN:= Color("ffb340")
const DANGER:= Color("e0486a")

var repository: SaveRepository
var engine: StoryEngine

var _scale:= 1.0
var _column: VBoxContainer
var _margin: MarginContainer
var _overlay: Control

var _status:= ""

func attach(saves: SaveRepository, story_engine: StoryEngine) -> void:
	repository = saves
	engine = story_engine
	if _column == null: _build()
	refresh()

func setup(value: StoryEngine) -> void:
	engine = value
	if _column == null: _build()
	refresh()

func set_compact_layout(compact: bool) -> void:
	_scale = 1.35 if compact else 1.0
	_apply_layout_scale()
	if _column != null: refresh()

func report(message: String) -> void:
	_status = message
	refresh()

func _s(value: float) -> float: return value * _scale
func _i(value: float) -> int: return int(round(value * _scale))
func _t(key: String, fallback: String) -> String: return TextCatalog.ui_text(key, fallback)

func _meta(entry: Dictionary) -> Dictionary:
	var value: Variant = entry.get("meta", {})
	return value if value is Dictionary else {}

func _int(value: Variant, fallback: int = 0) -> int:
	if value is int: return value
	if value is float: return int(value)
	if value is String and (value as String).strip_edges().is_valid_int(): return int((value as String).strip_edges())
	return fallback

func _float(value: Variant, fallback: float = 0.0) -> float:
	if value is int or value is float: return float(value)
	if value is String and (value as String).strip_edges().is_valid_float(): return float((value as String).strip_edges())
	return fallback

func _build() -> void:
	add_theme_stylebox_override("panel", _box(BG, 0))
	_margin = MarginContainer.new()
	add_child(_margin)

	var scroll:= ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	DragScroll.attach(scroll)
	scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_margin.add_child(scroll)

	_column = VBoxContainer.new()
	_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_column)
	_apply_layout_scale()

func _apply_layout_scale() -> void:
	if _margin != null and is_instance_valid(_margin):
		for side in ["left", "right"]: _margin.add_theme_constant_override("margin_" + side, _i(30))
		_margin.add_theme_constant_override("margin_top", _i(26))
		_margin.add_theme_constant_override("margin_bottom", _i(26))
	if _column != null and is_instance_valid(_column):
		_column.add_theme_constant_override("separation", _i(14))

func refresh() -> void:
	if _column == null: return
	for child in _column.get_children():
		_column.remove_child(child)
		child.queue_free()

	_column.add_child(_heading())
	if repository == null: return

	_column.add_child(_section_title(_t("saves.section_auto", "AUTOMATIC RESUME")))
	_column.add_child(_make_card(SaveRepositoryScript.AUTO_SLOT))

	_column.add_child(_spacer(_i(4)))
	_column.add_child(_section_title(_t("saves.section_quick", "QUICK SAVE")))
	_column.add_child(_make_card(SaveRepositoryScript.QUICK_SLOT))

	_column.add_child(_spacer(_i(4)))
	_column.add_child(_section_title(_t("saves.section_slots", "SLOTS")))
	for slot_id in SaveRepositoryScript.manual_slot_ids():
		_column.add_child(_make_card(slot_id))

func _heading() -> Control:
	var column:= VBoxContainer.new()
	column.add_theme_constant_override("separation", _i(4))

	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", _i(10))
	column.add_child(row)

	var title:= Label.new()
	title.text = _t("saves.title", "Saves")
	title.add_theme_font_size_override("font_size", _i(26))
	title.add_theme_color_override("font_color", INK)
	row.add_child(title)
	row.add_child(_pill("v%s" % SaveMigrations.current_game_version(), MUTED))

	var hint:= Label.new()
	hint.text = _t("saves.hint", "Your game records itself. Slots are there to keep several routes, and they survive the game's updates.")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", _i(13))
	hint.add_theme_color_override("font_color", MUTED)
	column.add_child(hint)

	var shortcuts:= Label.new()
	shortcuts.text = _t("saves.shortcuts", "F5 quick save · F9 quick load")
	shortcuts.add_theme_font_size_override("font_size", _i(13))
	shortcuts.add_theme_color_override("font_color", FAINT)
	column.add_child(shortcuts)

	if not _status.is_empty():
		var status:= Label.new()
		status.text = _status
		status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		status.add_theme_font_size_override("font_size", _i(13))
		status.add_theme_color_override("font_color", DONE)
		column.add_child(status)
	return column

func _section_title(text: String) -> Control:
	var label:= Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", _i(13))
	label.add_theme_color_override("font_color", FAINT)
	return label

func _make_card(slot_id: String) -> Control:
	var entry:= repository.read(slot_id)
	# A save from a newer build is shown (red pill) but never loaded: read() returns {} for it.
	var blocked:= false
	if entry.is_empty():
		var raw:= repository.peek(slot_id)
		if SaveMigrations.is_from_the_future(raw):
			entry = raw
			blocked = true
	var filled:= not entry.is_empty()

	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style:= _box(ELEVATED if filled else EMPTY, _i(16), _i(18), _i(16))
	if filled and slot_id == SaveRepositoryScript.AUTO_SLOT:
		style.border_width_left = _i(3)
		style.border_color = ACCENT
	card.add_theme_stylebox_override("panel", style)

	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", _i(16))
	card.add_child(row)
	row.add_child(_badge(slot_id, filled))

	var text:= VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", _i(4))
	row.add_child(text)

	var heading:= HBoxContainer.new()
	heading.add_theme_constant_override("separation", _i(8))
	text.add_child(heading)

	var name_label:= Label.new()
	name_label.text = _slot_name(slot_id, entry)
	name_label.add_theme_font_size_override("font_size", _i(17))
	name_label.add_theme_color_override("font_color", INK if filled else FAINT)
	heading.add_child(name_label)
	if filled:
		for pill in _state_pills(entry):
			heading.add_child(pill)

	if filled:
		text.add_child(_line(_progress_text(entry), _i(13), MUTED))
		text.add_child(_line(_contents_text(entry), _i(13), FAINT))
		text.add_child(_line(_stamp_text(entry), _i(13), FAINT))
	else:
		text.add_child(_line(_t("saves.empty_help", "Free slot. Save here to keep this route aside."), _i(13), FAINT))

	row.add_child(_actions(slot_id, entry, blocked))
	return card

func _badge(slot_id: String, filled: bool) -> Control:
	var tint:= ACCENT_BRIGHT if filled else FAINT
	var badge:= PanelContainer.new()
	badge.custom_minimum_size = Vector2(_s(48), _s(48))
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.add_theme_stylebox_override("panel", _box(Color(tint, 0.18), _i(24)))
	var label:= Label.new()
	label.text = _badge_glyph(slot_id)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", _i(18))
	label.add_theme_color_override("font_color", tint)
	badge.add_child(label)
	return badge

func _badge_glyph(slot_id: String) -> String:
	if SaveRepositoryScript.is_manual_slot(slot_id):
		return slot_id.trim_prefix(SaveRepositoryScript.MANUAL_PREFIX)
	return _slot_name(slot_id, {}).substr(0, 1).to_upper()

func _slot_name(slot_id: String, entry: Dictionary) -> String:
	var label:= str(entry.get("label", "")).strip_edges()
	if not label.is_empty(): return label
	match slot_id:
		SaveRepositoryScript.AUTO_SLOT: return _t("saves.slot_auto", "Current game")
		SaveRepositoryScript.QUICK_SLOT: return _t("saves.slot_quick", "Quick save")
		_: return _t("saves.slot_manual", "Slot %s") % slot_id.trim_prefix(SaveRepositoryScript.MANUAL_PREFIX)

func _progress_text(entry: Dictionary) -> String:
	var meta:= _meta(entry)
	var day:= str(meta.get("day_title", ""))
	if day.is_empty() and engine != null:
		day = engine.repository.day_title(str(meta.get("day_id", "")))
	if day.is_empty():
		day = _t("saves.unknown_day", "Unknown day")
	var parts: Array[String] = [day]
	parts.append(_t("saves.day", "Day %d") % _int(meta.get("day", 1), 1))
	var clock:= str(meta.get("clock", ""))
	if not clock.is_empty(): parts.append(clock)
	return " · ".join(parts)

func _contents_text(entry: Dictionary) -> String:
	var meta:= _meta(entry)
	var parts: Array[String] = [
		_count(_int(meta.get("threads", 0)), "saves.thread_one", "%d conversation", "saves.threads", "%d conversations"),
		_count(_int(meta.get("media", 0)), "saves.media_one", "%d photo", "saves.media", "%d photos"),
		_count(_int(meta.get("choices", 0)), "saves.choice_one", "%d choice", "saves.choices", "%d choices"),
	]
	var balance:= _float(meta.get("balance", 0.0))
	if balance != 0.0:
		parts.append("%.2f €" % balance)
	return " · ".join(parts)

func _count(value: int, single_key: String, single_fallback: String, plural_key: String, plural_fallback: String) -> String:
	if value <= 1:
		return _t(single_key, single_fallback) % value
	return _t(plural_key, plural_fallback) % value

func _stamp_text(entry: Dictionary) -> String:
	var parts: Array[String] = [_relative_time(_int(entry.get("updated_at", 0)))]
	var playtime:= _float(entry.get("playtime", 0.0))
	if playtime >= 60.0:
		parts.append(_t("saves.playtime", "%s played") % _duration(playtime))
	var version:= str(entry.get("game_version", ""))
	if not version.is_empty():
		parts.append("v%s" % version)
	return " · ".join(parts)

func _state_pills(entry: Dictionary) -> Array[Control]:
	var pills: Array[Control] = []
	if SaveMigrations.is_from_the_future(entry):
		pills.append(_pill(_t("saves.newer", "newer version"), DANGER))
		return pills
	var version:= str(entry.get("game_version", ""))
	var current:= SaveMigrations.current_game_version()
	if not version.is_empty() and version != current:
		pills.append(_pill(_t("saves.migrated", "carried over from v%s") % version, WARN))
	elif version.is_empty():
		pills.append(_pill(_t("saves.legacy", "old format"), WARN))
	return pills

func _actions(slot_id: String, entry: Dictionary, blocked: bool = false) -> Control:
	var filled:= not entry.is_empty()
	var column:= BoxContainer.new()
	column.vertical = _scale > 1.0
	column.alignment = BoxContainer.ALIGNMENT_END
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.add_theme_constant_override("separation", _i(6))

	if filled and not blocked:
		column.add_child(_button(_t("saves.load", "Load"), ACCENT, ACCENT_BRIGHT, func() -> void:
			_ask(_t("saves.confirm_load_title", "Load “%s”?") % _slot_name(slot_id, entry),
				_t("saves.confirm_load_body", "The game on screen right now will be replaced. It stays in the automatic resume."),
				_t("saves.load", "Load"),
				func() -> void: load_requested.emit(slot_id))))

	if slot_id != SaveRepositoryScript.AUTO_SLOT:
		var save_label:= _t("saves.overwrite", "Overwrite") if filled else _t("saves.save_here", "Save here")
		column.add_child(_button(save_label, Color(ACCENT, 0.45), ACCENT, func() -> void:
			if not filled:
				save_requested.emit(slot_id)
				return
			_ask(_t("saves.confirm_save_title", "Overwrite “%s”?") % _slot_name(slot_id, entry),
				_t("saves.confirm_save_body", "This save will be replaced by your current game. There is no undo."),
				_t("saves.overwrite", "Overwrite"),
				func() -> void: save_requested.emit(slot_id))))

	if filled and SaveRepositoryScript.is_manual_slot(slot_id):
		column.add_child(_button(_t("saves.rename", "Rename"), Color(SURFACE, 0.9), ELEVATED, func() -> void:
			_ask_name(slot_id, _slot_name(slot_id, entry))))

	if filled and slot_id != SaveRepositoryScript.AUTO_SLOT:
		column.add_child(_button(_t("saves.delete", "Delete"), Color(DANGER, 0.25), DANGER, func() -> void:
			_ask(_t("saves.confirm_delete_title", "Delete “%s”?") % _slot_name(slot_id, entry),
				_t("saves.confirm_delete_body", "This save will be erased. You will not get it back."),
				_t("saves.delete", "Delete"),
				func() -> void: delete_requested.emit(slot_id))))
	return column

func _ask(title: String, body: String, confirm_label: String, action: Callable) -> void:
	var column:= _open_overlay()
	column.add_child(_line(title, _i(17), INK, true))
	column.add_child(_line(body, _i(13), MUTED, true))
	column.add_child(_dialog_buttons(confirm_label, action))

func _ask_name(slot_id: String, current: String) -> void:
	var column:= _open_overlay()
	column.add_child(_line(_t("saves.rename_title", "Name for this save"), _i(17), INK, true))

	var field:= LineEdit.new()
	field.text = current
	field.max_length = 40
	field.custom_minimum_size.y = _s(38)
	field.add_theme_font_size_override("font_size", _i(14))
	field.add_theme_color_override("font_color", INK)
	field.add_theme_stylebox_override("normal", _box(EMPTY, _i(10), _i(12), _i(8)))
	field.add_theme_stylebox_override("focus", _box(Color(ACCENT, 0.35), _i(10), _i(12), _i(8)))
	column.add_child(field)
	field.grab_focus()
	field.select_all()

	var commit:= func() -> void:
		var value:= field.text.strip_edges()
		_close_overlay()
		rename_requested.emit(slot_id, value)
	field.text_submitted.connect( func(_text: String) -> void: commit.call())
	column.add_child(_dialog_buttons(_t("saves.rename_confirm", "Rename"), commit))

func _open_overlay() -> VBoxContainer:
	_close_overlay()
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_overlay)

	var scrim:= ColorRect.new()
	scrim.color = Color(0.02, 0.015, 0.05, 0.72)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.add_child(scrim)

	var centre:= CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(centre)

	var panel:= PanelContainer.new()
	panel.custom_minimum_size.x = minf(_s(400), maxf(size.x - _s(60), _s(260)))
	var style:= _box(SURFACE, _i(18), _i(24), _i(22))
	for side in ["left", "right", "top", "bottom"]:
		style.set("border_width_" + side, 1)
	style.border_color = Color(ACCENT, 0.5)
	panel.add_theme_stylebox_override("panel", style)
	centre.add_child(panel)

	var column:= VBoxContainer.new()
	column.add_theme_constant_override("separation", _i(14))
	panel.add_child(column)
	return column

func _dialog_buttons(confirm_label: String, action: Callable) -> Control:
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", _i(10))
	row.alignment = BoxContainer.ALIGNMENT_END

	var cancel:= _button(_t("saves.cancel", "Cancel"), ELEVATED, EMPTY, _close_overlay)
	cancel.custom_minimum_size = Vector2(_s(110), _s(38))
	row.add_child(cancel)

	var confirm:= _button(confirm_label, ACCENT, ACCENT_BRIGHT, func() -> void:
		_close_overlay()
		action.call())
	confirm.custom_minimum_size = Vector2(_s(150), _s(38))
	row.add_child(confirm)
	return row

func _close_overlay() -> void:
	if _overlay == null or not is_instance_valid(_overlay): return
	_overlay.queue_free()
	_overlay = null

func handle_back() -> bool:
	if _overlay != null and is_instance_valid(_overlay):
		_close_overlay()
		return true
	return false

func _button(text: String, normal: Color, hover: Color, action: Callable) -> Button:
	var button:= Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(_s(124), _s(36))
	button.add_theme_font_size_override("font_size", _i(13))
	button.add_theme_color_override("font_color", INK)
	button.add_theme_stylebox_override("normal", _box(normal, _i(10)))
	button.add_theme_stylebox_override("hover", _box(hover, _i(10)))
	button.add_theme_stylebox_override("pressed", _box(Color(hover, 0.75), _i(10)))
	button.pressed.connect(action)
	return button

func _pill(text: String, tint: Color) -> Control:
	var pill:= PanelContainer.new()
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_theme_stylebox_override("panel", _box(Color(tint, 0.2), _i(9), _i(9), _i(3)))
	var label:= Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", _i(11))
	label.add_theme_color_override("font_color", tint)
	pill.add_child(label)
	return pill

func _line(text: String, font_size: int, color: Color, wrap: bool = false) -> Label:
	var label:= Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label

func _spacer(height: int) -> Control:
	var spacer:= Control.new()
	spacer.custom_minimum_size.y = height
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return spacer

func _relative_time(stamp: int) -> String:
	if stamp <= 0: return _t("saves.unknown_time", "unknown date")
	var elapsed:= int(Time.get_unix_time_from_system()) - stamp
	if elapsed < 60: return _t("saves.just_now", "just now")
	if elapsed < 3600: return _t("saves.minutes_ago", "%d min ago") % int(elapsed / 60.0)
	if elapsed < 86400: return _t("saves.hours_ago", "%d h ago") % int(elapsed / 3600.0)
	var parts:= Time.get_datetime_dict_from_unix_time(stamp)
	return "%02d/%02d/%04d %02d:%02d" % [int(parts.day), int(parts.month), int(parts.year), int(parts.hour), int(parts.minute)]

func _duration(seconds: float) -> String:
	var hours:= int(seconds / 3600.0)
	var minutes:= int(fmod(seconds, 3600.0) / 60.0)
	if hours <= 0: return _t("saves.minutes", "%d min") % minutes
	return _t("saves.hours_minutes", "%d h %02d") % [hours, minutes]

func _box(color: Color, radius: int, pad_h: int = 0, pad_v: int = 0) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.content_margin_left = pad_h
	style.content_margin_right = pad_h
	style.content_margin_top = pad_v
	style.content_margin_bottom = pad_v
	return style
