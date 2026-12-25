class_name QuestsScreen
extends Control

const JournalScript = preload("res://src/services/game_journal.gd")
const Design = preload("res://src/presentation/design_system.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")
const ChatAvatarScript = preload("res://src/ui/chat/chat_avatar.gd")
const ChatGlyphScript = preload("res://src/ui/chat/chat_glyph.gd")
const QuestsPages = preload("res://src/apps/quests_screen_parts/quests_screen_pages.gd")
const QuestsCards = preload("res://src/apps/quests_screen_parts/quests_screen_cards.gd")
const QuestsState = preload("res://src/apps/quests_screen_parts/quests_screen_state.gd")

signal quest_started(thread_id: String, block_id: String)

const PHONE_UI_SCALE:= 1.95

const CHARS:= [
	{"id": "lucia_baru", "key": "lucia", "name": "Lucia", "quest": "lucia_baru", "character": "lucia_phone",
		"collection": "Lucia", "tint": Color("e05a7a"),
		"portrait": "res://assets/quests/chars/lucia.png"},
	{"id": "lucia", "name": "Lucia", "quest": "lucia", "character": "lucia_phone",
		"collection": "Lucia", "tint": Color("b89bff"),
		"portrait": "res://assets/quests/chars/lucia.png"},
	{"id": "quinn", "name": "Quinn", "quest": "quinn", "character": "quinn_phone",
		"collection": "Quinn", "tint": Color("f5c04a"),
		"portrait": "res://assets/quests/chars/quinn.png"},
	{"id": "ixevia", "name": "Ixevia", "quest": "ixevia", "character": "ixevia_phone",
		"collection": "Ixevia", "tint": Color("ff7fbf"),
		"portrait": "res://assets/quests/chars/ixevia.png"},
	{"id": "enuma", "name": "Enuma", "quest": "enuma", "character": "enuma_phone",
		"collection": "Enuma", "tint": Color("c3d0e8"),
		"portrait": "res://assets/quests/chars/enuma.png"},
	{"id": "noire", "name": "Noire", "quest": "noire", "character": "noire_phone",
		"collection": "Noire", "tint": Color("e05a7a"),
		"portrait": "res://assets/quests/chars/noire.png"},
]

func is_soon(char_data: Dictionary) -> bool:
	if not bool(char_data.get("soon", false)): return false
	if engine == null or engine.repository == null: return true
	var quest_id:= str(char_data.get("quest", ""))
	for quest in engine.repository.quests:
		if str((quest as Dictionary).get("id", "")) == quest_id:
			return ((quest as Dictionary).get("steps", []) as Array).is_empty()
	return true

# Only heroines whose quest exists in the loaded story are shown, so a
# story with a single quest (e.g. lucia_baru) does not list the others and
# no placeholder heroine is invented when no quest matches.
func _chars() -> Array:
	if engine == null or engine.repository == null: return []
	var quest_ids:= {}
	for quest in engine.repository.quests:
		quest_ids[str((quest as Dictionary).get("id", ""))] = true
	var out:= []
	for entry in CHARS:
		if quest_ids.has(str((entry as Dictionary).get("quest", ""))):
			out.append(entry)
	return out

var engine: StoryEngine
var phone_layout:= false

var _list: VBoxContainer
var _tabs: HBoxContainer
var _stage: Control
var _backdrop: TextureRect
var _char_index:= 0
var _revision:= -1

var _stack:= false

var _scale_step:= 0
var _ambient_cache: Dictionary = {}
var _desktop_intro: Label
var _desktop_short:= false

func setup(value: StoryEngine) -> void:
	engine = value
	if not DesktopAppearanceSettings.events.changed.is_connected(refresh): DesktopAppearanceSettings.events.changed.connect(refresh)
	set_meta("desktop_native_layout", true)
	_build()

func set_compact_layout(enabled: bool) -> void:
	if phone_layout == enabled: return
	phone_layout = enabled
	if _list == null: return
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_list = null
	_backdrop = null
	_revision = -1
	_build()

const DESIGN_HEIGHT:= 950.0

func _ui_scale() -> float:
	var by_height:= clampf(size.y / DESIGN_HEIGHT, 1.0, 2.1) if size.y > 0.0 else 1.0
	return maxf(by_height, PHONE_UI_SCALE) if phone_layout else by_height

func _s(value: float) -> float:
	return value * _ui_scale()

func _i(value: int) -> int:
	return int(round(float(value) * _ui_scale()))

func get_max_logical_width() -> float:
	return 3600.0

func _build() -> void:
	if _list != null: return

	_backdrop = TextureRect.new()
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)

	var margin:= UiKit.pad(self, _i(26), _i(20), _i(26), _i(14))

	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_list = UiKit.column(margin, _i(14))
	if not phone_layout:
		var heading:= UiKit.row(_list, 14)
		var words:= UiKit.column(heading, 3)
		words.add_child(OsTheme.label(OsAppCatalog.title("quests"), _i(28)))
		_desktop_intro = OsTheme.label(_t("quests.desktop_intro", "Every conversation opens new possibilities."), _i(13), OsTheme.TEXT_DIM)
		words.add_child(_desktop_intro)
		var mark:= OsTheme.label("✦", _i(30), OsTheme.ACCENT_TEXT)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		heading.add_child(mark)

	_tabs = HBoxContainer.new()
	_tabs.name = "CharTabs"
	_tabs.add_theme_constant_override("separation", _i(10))
	_tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	_tabs.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if phone_layout else Control.SIZE_EXPAND_FILL
	_list.add_child(_tabs)

	_stage = Control.new()
	_stage.name = "CharStage"
	_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.add_child(_stage)

	if not resized.is_connected(_on_resized): resized.connect(_on_resized)
	_stack = _wants_stack()
	_scale_step = roundi(_ui_scale() * 10.0)
	refresh(true)
	_call_nova()

func _wants_stack() -> bool:
	if size.x <= 0.0: return phone_layout
	if not phone_layout: return size.x < _s(780.0)
	var threshold:= _s(940.0) if _stack else _s(880.0)
	return size.x < size.y or size.x < threshold

func _on_resized() -> void:
	var wanted:= _wants_stack()
	var step:= roundi(_ui_scale() * 10.0)
	var short:= not phone_layout and size.y < 600
	if is_instance_valid(_desktop_intro): _desktop_intro.visible = not short
	if wanted == _stack and step == _scale_step and short == _desktop_short: return
	_desktop_short = short
	_stack = wanted
	_scale_step = step
	refresh()

func _piled() -> bool:
	return phone_layout or _stack

func _call_nova() -> void:
	if not Engine.has_meta("ec_nova_hint"): return
	var hint: Callable = Engine.get_meta("ec_nova_hint")
	if hint.is_valid(): hint.call("quests")

func _process(_delta: float) -> void:
	if engine == null or not is_visible_in_tree(): return

	if _current_revision() == _revision: return
	refresh()

func _current_revision() -> int:
	# Everything the screen can show: day, clock, flag and variable values,
	# unlocked content, armed quests and started steps. Hashed in C++ so the
	# per-frame check stays cheap even with hundreds of flags.
	return hash([engine.day, engine.day_id, engine.clock, engine.flags, engine.variables,
		engine.unlocked_threads, engine.unlocked_media, engine.armed_quests,
		engine.started_quests, engine.started_steps])

var _journal_snapshot:= ""

func refresh(animate:= false) -> void:
	if _list == null or engine == null: return
	_journal_state()
	_revision = _current_revision()
	var chars:= _chars()
	_char_index = clampi(_char_index, 0, maxi(chars.size() - 1, 0))
	_rebuild_tabs()
	if not chars.is_empty():
		var tint: Color = chars[_char_index]["tint"]
		_backdrop.texture = HalloweenTheme.texture(_ambient(tint))

	for child in _stage.get_children():
		_stage.remove_child(child)
		child.queue_free()
	if chars.is_empty():
		_stage.add_child(_empty_page())
	else:
		_stage.add_child(_char_page(chars[_char_index], animate))

func _journal_state() -> void:
	var busy:= engine.busy_quest()
	var waiting: Array[String] = []
	var locked: Array[String] = []
	for quest in engine.repository.quests:
		var q: Dictionary = quest
		var qid:= str(q.get("id", ""))
		var step: Dictionary = current_step(q)
		if step.is_empty(): continue
		if not _requirements_met(step):
			locked.append(qid)
		elif not busy.is_empty() and busy != qid:
			waiting.append(qid)
	var snapshot:= "%s|%s|%s|%s" % [busy, str(waiting), str(locked), str(engine.armed_quests.keys())]
	if snapshot == _journal_snapshot:
		return
	_journal_snapshot = snapshot
	var data:= {
		"ligne tenue par": busy if not busy.is_empty() else "personne",
		"armed": str(engine.armed_quests.keys()),
		"en attente": str(waiting),
		"pas encore ouvertes": str(locked),
		"day": engine.day, "time": engine.clock,
	}

	if engine.nothing_can_move() and not engine.can_skip_ahead()\
	and engine.pending_side_quests() == 0 and not engine.is_story_exhausted():
		JournalScript.write_problem("quests", "DEAD END: nothing can advance while content remains (line: %s)"
			%(busy if not busy.is_empty() else "libre"), data)
	else:
		JournalScript.write("quests", "screen state", data)

func _show_char(index: int) -> void:
	var count:= _chars().size()
	if count <= 0: return
	_char_index = wrapi(index, 0, count)
	refresh(true)

func _empty_page() -> Control:
	var page:= Control.new()
	page.name = "CharPage"
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var line:= UiKit.centered_label(_t("quests.soon", "Nothing yet"), _i(18), Design.MUTED.lightened(0.25))
	line.name = "QuestState"
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_child(line)
	return page

func _rebuild_tabs() -> void:
	for child in _tabs.get_children():
		_tabs.remove_child(child)
		child.queue_free()
	if not phone_layout:
		_build_desktop_tabs()
		return
	for i in _chars().size():
		var char_data: Dictionary = _chars()[i]
		var tint: Color = char_data["tint"]
		var open:= i == _char_index
		var slot:= VBoxContainer.new()
		slot.add_theme_constant_override("separation", _i(6))

		var face:= Button.new()
		face.name = "CharTab_%s" % str(char_data["id"])
		face.focus_mode = Control.FOCUS_NONE
		var side:= _s(96.0) if open else _s(84.0)
		face.custom_minimum_size = Vector2(side, side)
		face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var ring:= Design.panel(Color(tint, 0.14) if open else Color(0, 0, 0, 0.2),
			side * 0.5, tint if open else Color(tint, 0.35))
		ring.border_width_left = int(_s(3.0))
		ring.border_width_right = int(_s(3.0))
		ring.border_width_top = int(_s(3.0))
		ring.border_width_bottom = int(_s(3.0))
		for state in ["normal", "hover", "pressed"]:
			face.add_theme_stylebox_override(state, ring)
		var avatar:= ChatAvatarScript.new()
		avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		avatar.surface = Design.PAPER
		var who:= str(char_data["character"])
		avatar.configure(
			TextureProvider.load_texture(str(engine.repository.get_profile(who).get("avatar", ""))),
			str(char_data["name"]).substr(0, 1), tint)
		avatar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var inset:= _s(7.0)
		avatar.offset_left = inset
		avatar.offset_top = inset
		avatar.offset_right = - inset
		avatar.offset_bottom = - inset
		avatar.modulate = Color(1, 1, 1, 1.0 if open else 0.55)
		face.add_child(avatar)
		face.pressed.connect(_show_char.bind(i))
		slot.add_child(face)

		var name_tag:= UiKit.plain_label(str(char_data["name"]),
			_i(17) if open else _i(15), tint.lightened(0.2) if open else Design.MUTED)
		name_tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		slot.add_child(name_tag)

		if is_soon(char_data):
			var soon_tag:= UiKit.plain_label(_t("quests.coming_soon", "Coming Soon"),
				_i(11), tint.lightened(0.3) if open else Color(tint, 0.7))
			soon_tag.name = "SoonTag_%s" % str(char_data["id"])
			soon_tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			slot.add_child(soon_tag)
		_tabs.add_child(slot)

func _char_page(char_data: Dictionary, animate:= false) -> Control:
	return QuestsPages._char_page(self, char_data, animate)

func _portrait_panel(char_data: Dictionary, animate:= false) -> Control:
	return QuestsPages._portrait_panel(self, char_data, animate)

func _fit_portrait(art_ref: WeakRef, portrait_ref: WeakRef, texture: Texture2D) -> void:
	QuestsPages._fit_portrait(art_ref, portrait_ref, texture)

func _enter_portrait(portrait_ref: WeakRef, phone: bool, distance: float) -> void:
	QuestsPages._enter_portrait(portrait_ref, phone, distance)

func _info_panel(char_data: Dictionary) -> Control:
	return QuestsCards._info_panel(self, char_data)

func _soon_card(char_data: Dictionary) -> Control:
	return QuestsCards._soon_card(self, char_data)

func _card(tint: Color) -> PanelContainer:
	return QuestsCards._card(self, tint)

func _photos_card(char_data: Dictionary) -> Control:
	return QuestsCards._photos_card(self, char_data)

func _photo_stats(collection: String) -> Vector2i:
	return QuestsState._photo_stats(self, collection)

func _quest_card(char_data: Dictionary) -> Control:
	return QuestsCards._quest_card(self, char_data)

func _quest_of(quest_id: String) -> Dictionary:
	return QuestsState._quest_of(self, quest_id)

func _ambient(tint: Color) -> Texture2D:
	return QuestsPages._ambient(self, tint)

func _build_desktop_tabs() -> void:
	for i in _chars().size():
		var data: Dictionary = _chars()[i]
		var tint: Color = data.tint
		var selected:= i == _char_index
		var button:= Button.new()
		button.name = "CharTab_" + str(data.id)
		button.custom_minimum_size = Vector2(0, _s(68 if _desktop_short else 82))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.tooltip_text = data.name
		var rest:= OsTheme.flat(Color(tint, 0.13) if selected else Color(0.07, 0.035, 0.12, 0.55), 14, 1, Color(tint, 0.7 if selected else 0.15))
		OsTheme.style_ghost_button(button, 14)
		button.add_theme_stylebox_override("normal", rest)
		var content:= VBoxContainer.new()
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.alignment = BoxContainer.ALIGNMENT_CENTER
		content.add_theme_constant_override("separation", _i(4))
		OsTheme.full_rect(content)
		button.add_child(content)
		var face:= ChatAvatarScript.new()
		face.custom_minimum_size = Vector2(_s(38), _s(38))
		face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.surface = Color("211330")
		face.configure(TextureProvider.load_texture(str(engine.repository.get_profile(str(data.character)).get("avatar", ""))), str(data.name).left(1), tint)
		content.add_child(face)
		var name_label:= OsTheme.label(str(data.name), _i(13), tint.lightened(0.2) if selected else OsTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(name_label)
		if is_soon(data):
			var soon:= OsTheme.label(_t("quests.coming_soon", "Coming Soon"), _i(10), OsTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
			soon.name = "SoonTag_" + str(data.id)
			content.add_child(soon)
		button.pressed.connect(_show_char.bind(i))
		_tabs.add_child(button)

func _desktop_char_page(data: Dictionary, animate: bool) -> Control:
	return QuestsPages._desktop_char_page(self, data, animate)

func _radial_glow(tint: Color) -> Texture2D:
	return QuestsPages._radial_glow(tint)

func _linear_glow(tint: Color) -> Texture2D:
	return QuestsPages._linear_glow(tint)

func _state_of(quest: Dictionary, step: Dictionary) -> Dictionary:
	return QuestsState._state_of(self, quest, step)

func _action_button(label: String, armed: bool, press: Callable, accent: Color, font_size: int) -> Button:
	var button:= Button.new()
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", font_size)
	button.text = label
	var tint:= Design.LINE if armed else accent

	button.add_theme_color_override("font_color",
		Design.PAPER if tint.get_luminance() > 0.5 else Design.INK)
	button.add_theme_stylebox_override("normal", Design.panel(tint, _s(13.0), tint))
	button.add_theme_stylebox_override("hover", Design.panel(tint.lightened(0.14), _s(13.0), tint))
	button.add_theme_stylebox_override("pressed", Design.panel(tint.darkened(0.08), _s(13.0), tint))
	var focus:= Design.panel(Color(0, 0, 0, 0), _s(13.0), tint.lightened(0.45))
	focus.draw_center = false
	var focus_width:= maxi(_i(3.0), 2)
	focus.border_width_left = focus_width
	focus.border_width_top = focus_width
	focus.border_width_right = focus_width
	focus.border_width_bottom = focus_width
	button.add_theme_stylebox_override("focus", focus)
	if press.is_valid():
		button.pressed.connect(press)
	else:
		button.disabled = true
		button.add_theme_color_override("font_disabled_color", Design.MUTED)
		button.add_theme_stylebox_override("disabled", Design.panel(Design.LINE, _s(13.0), Design.LINE))
	return button

func current_step(quest: Dictionary) -> Dictionary:
	return engine.next_quest_step(quest)

func _empty_reason(quest: Dictionary) -> String:
	return QuestsState._empty_reason(self, quest)

func _requirements_met(step: Dictionary) -> bool:
	return QuestsState._requirements_met(self, step)

func _waiting_for_step(quest: Dictionary, step: Dictionary) -> String:
	return QuestsState._waiting_for_step(self, quest, step)

static func _step_of(quest: Dictionary, step_id: String) -> Dictionary:
	return QuestsState._step_of(quest, step_id)

func _char_name(quest_id: String) -> String:
	return QuestsState._char_name(self, quest_id)

func _open(step: Dictionary) -> void:
	quest_started.emit(str(step.get("thread", "")), str(step.get("block", "")))

func _start(quest_id: String, step: Dictionary) -> void:
	engine.start_quest_step(quest_id, step)
	quest_started.emit(str(step.get("thread", "")), str(step.get("block", "")))

func _t(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)
