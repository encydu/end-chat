class_name QuestsScreen
extends Control

const JournalScript = preload("res://src/services/game_journal.gd")
const Design = preload("res://src/presentation/design_system.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")
const ChatAvatarScript = preload("res://src/ui/chat/chat_avatar.gd")
const ChatGlyphScript = preload("res://src/ui/chat/chat_glyph.gd")

signal quest_started(thread_id: String, block_id: String)

const PHONE_UI_SCALE:= 1.95

const CHARS:= [
	{"id": "lucia_baru", "name": "Lucia", "quest": "lucia_baru", "character": "lucia_phone",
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
# story with a single quest (e.g. lucia_baru) does not list the others.
func _chars() -> Array:
	if engine == null or engine.repository == null: return CHARS
	var quest_ids:= {}
	for quest in engine.repository.quests:
		quest_ids[str((quest as Dictionary).get("id", ""))] = true
	var out:= []
	for entry in CHARS:
		if quest_ids.has(str((entry as Dictionary).get("quest", ""))):
			out.append(entry)
	return out if not out.is_empty() else CHARS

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
	return engine.flags.size() + engine.unlocked_threads.size()\
	+ engine.unlocked_media.size() * 31\
	+ engine.armed_quests.size() * 1000 + engine.started_quests.size() * 100000

var _journal_snapshot:= ""

func refresh(animate:= false) -> void:
	if _list == null or engine == null: return
	_journal_state()
	_revision = _current_revision()
	_char_index = clampi(_char_index, 0, _chars().size() - 1)
	var tint: Color = _chars()[_char_index]["tint"]
	_backdrop.texture = HalloweenTheme.texture(_ambient(tint))
	_rebuild_tabs()

	for child in _stage.get_children():
		_stage.remove_child(child)
		child.queue_free()
	_stage.add_child(_char_page(_chars()[_char_index], animate))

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
	_char_index = wrapi(index, 0, _chars().size())
	refresh(true)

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
	if not phone_layout: return _desktop_char_page(char_data, animate)
	var tint: Color = char_data["tint"]
	var page:= Control.new()
	page.name = "CharPage"
	page.clip_contents = true
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var watermark:= Label.new()
	watermark.text = str(char_data["name"])
	watermark.add_theme_font_size_override("font_size", _i(120) if _stack and not phone_layout else _i(170))
	watermark.add_theme_color_override("font_color", Color(0, 0, 0, 0))
	watermark.add_theme_color_override("font_outline_color", Color(tint, 0.2))
	watermark.add_theme_constant_override("outline_size", maxi(_i(2), 2))
	watermark.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	watermark.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	watermark.offset_right = - _s(4.0)
	watermark.offset_top = - _s(26.0)
	watermark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(watermark)

	var footlight:= TextureRect.new()
	footlight.texture = _linear_glow(tint)
	footlight.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	footlight.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	footlight.offset_top = - _s(3.0)
	footlight.offset_left = _s(16.0)
	footlight.offset_right = - _s(16.0)
	footlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(footlight)

	var content: BoxContainer = VBoxContainer.new() if _piled() else HBoxContainer.new()
	content.add_theme_constant_override("separation", _i(14) if _piled() else _i(34))
	if _piled():

		var view:= UiKit.scroll(page)
		view.name = "CharScroll"
		view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content.size_flags_vertical = Control.SIZE_EXPAND_FILL
		view.add_child(content)
	else:
		content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		page.add_child(content)
	content.add_child(_portrait_panel(char_data, animate))
	var info:= _info_panel(char_data)
	if _piled():
		content.add_child(info)
	else:

		content.add_child(info)
		var spacer:= Control.new()
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spacer.size_flags_stretch_ratio = 0.001
		content.add_child(spacer)

		var balance:= func() -> void:
			var total:= content.size.x - 2.0 * _s(34.0)
			if total <= 0.0: return
			var wanted:= maxf(total / _s(880.0) - 1.9, 0.001)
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

func _portrait_panel(char_data: Dictionary, animate:= false) -> Control:
	var tint: Color = char_data["tint"]
	var art:= Control.new()
	art.name = "CharArt"
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if _piled():
		art.custom_minimum_size = Vector2(0.0, _s(230.0))
	else:
		art.custom_minimum_size = Vector2(_s(240.0), 0.0)
		art.size_flags_stretch_ratio = 0.9

	var halo:= TextureRect.new()
	halo.texture = _radial_glow(Color(tint, 0.16))
	halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	halo.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	halo.offset_top = - _s(110.0)
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(halo)

	var texture:= HalloweenTheme.texture(TextureProvider.load_texture(str(char_data["portrait"])))
	if texture != null:
		var portrait:= TextureRect.new()
		portrait.name = "CharPortrait"
		portrait.texture = texture
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_SCALE
		art.add_child(portrait)
		var fit:= _fit_portrait.bind(weakref(art), weakref(portrait), texture)
		art.resized.connect(fit)
		call_deferred("_fit_portrait", weakref(art), weakref(portrait), texture)
		if animate:
			portrait.modulate.a = 0.0

			call_deferred("_enter_portrait", weakref(portrait), phone_layout, _s(90.0))
	else:
		var avatar:= ChatAvatarScript.new()
		avatar.name = "CharPortrait"
		avatar.surface = Design.SURFACE
		avatar.configure(null, str(char_data["name"]).substr(0, 1), tint)
		avatar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.add_child(avatar)
	return art

func _fit_portrait(art_ref: WeakRef, portrait_ref: WeakRef, texture: Texture2D) -> void:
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

func _enter_portrait(portrait_ref: WeakRef, phone: bool, distance: float) -> void:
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

func _info_panel(char_data: Dictionary) -> Control:
	var tint: Color = char_data["tint"]
	var char_id:= str(char_data["id"])
	var info:= VBoxContainer.new()
	info.add_theme_constant_override("separation", _i(14))
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var soon:= is_soon(char_data)

	if not soon:
		var status_pill:= PanelContainer.new()
		status_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var status_style:= Design.panel(tint, _s(999.0))
		status_style.content_margin_left = _s(16.0)
		status_style.content_margin_right = _s(16.0)
		status_style.content_margin_top = _s(6.0)
		status_style.content_margin_bottom = _s(6.0)
		status_pill.add_theme_stylebox_override("panel", status_style)
		var status:= UiKit.plain_label(
			_t("quests.char.%s.status" % char_id, str(char_data["name"]).to_upper()),
			_i(14), Design.PAPER)
		status.name = "CharStatus"
		status_pill.add_child(status)
		info.add_child(status_pill)

	var name_row:= UiKit.row(info, _i(14))
	name_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var display_name:= UiKit.plain_label(str(char_data["name"]), _i(64) if phone_layout else _i(40 if _desktop_short else 48),
		Design.INK.lerp(tint, 0.22))
	display_name.name = "CharName"
	display_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_row.add_child(display_name)
	if soon:
		var soon_pill:= PanelContainer.new()
		soon_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		soon_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var soon_style:= Design.panel(tint, _s(999.0))
		soon_style.content_margin_left = _s(16.0)
		soon_style.content_margin_right = _s(16.0)
		soon_style.content_margin_top = _s(6.0)
		soon_style.content_margin_bottom = _s(6.0)
		soon_pill.add_theme_stylebox_override("panel", soon_style)
		var soon_label:= UiKit.plain_label(_t("quests.coming_soon", "Coming Soon"), _i(15), Design.PAPER)
		soon_label.name = "CharSoon"
		soon_pill.add_child(soon_label)
		name_row.add_child(soon_pill)

	if not phone_layout and not soon: info.add_child(_quest_card(char_data))
	var traits: Container = UiKit.row(info, _i(8)) if phone_layout else UiKit.flow(info, _i(8), _i(8))
	for slot in ["trait1", "trait2", "trait3"]:
		var text:= _t("quests.char.%s.%s" % [char_id, slot], "")
		if text.is_empty(): continue
		var chip:= PanelContainer.new()
		var chip_style:= Design.panel(Color(tint, 0.12), _s(999.0), Color(tint, 0.5))
		chip_style.content_margin_left = _s(14.0)
		chip_style.content_margin_right = _s(14.0)
		chip_style.content_margin_top = _s(5.0)
		chip_style.content_margin_bottom = _s(5.0)
		chip.add_theme_stylebox_override("panel", chip_style)
		chip.add_child(UiKit.plain_label(text, _i(15) if phone_layout else _i(13), tint.lightened(0.25)))
		traits.add_child(chip)

	var desc_text:= _t("quests.char.%s.desc" % char_id, "")
	if not desc_text.is_empty():
		var desc:= UiKit.plain_label(desc_text, _i(17) if phone_layout else _i(15), Design.MUTED.lightened(0.3))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(0.0, 0.0)
		info.add_child(desc)

	if soon:
		info.add_child(_soon_card(char_data))
		return info
	if phone_layout:
		info.add_child(_photos_card(char_data))
		info.add_child(_quest_card(char_data))
	else:
		info.add_child(_photos_card(char_data))
	return info

func _soon_card(char_data: Dictionary) -> Control:
	var tint: Color = char_data["tint"]
	var card:= _card(tint)
	var line:= UiKit.plain_label(
		_t("quests.soon_story", "Her story arrives in a future update."),
		_i(18), Design.MUTED.lightened(0.2))
	line.name = "QuestState"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(line)
	return card

func _card(tint: Color) -> PanelContainer:
	var card:= PanelContainer.new()
	var style:= Design.panel(Color(0, 0, 0, 0.28) if phone_layout else Color("241632"), _s(18.0), Color(tint, 0.3))
	if not phone_layout:
		style.shadow_color = Color(0.03, 0.01, 0.06, 0.22)
		style.shadow_size = 12
		style.shadow_offset = Vector2(0, 5)
	style.content_margin_left = _s(18.0)
	style.content_margin_right = _s(18.0)
	style.content_margin_top = _s(14.0)
	style.content_margin_bottom = _s(14.0)
	card.add_theme_stylebox_override("panel", style)
	return card

func _photos_card(char_data: Dictionary) -> Control:
	var tint: Color = char_data["tint"]
	var stats:= _photo_stats(str(char_data["collection"]))
	var card:= _card(tint)
	var block:= VBoxContainer.new()
	block.add_theme_constant_override("separation", _i(8))
	card.add_child(block)

	var line:= UiKit.row(block, _i(10))
	var glyph:= ChatGlyphScript.new()
	glyph.kind = "photo"
	glyph.color = tint
	glyph.custom_minimum_size = Vector2(_s(22.0), _s(22.0))
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(glyph)
	line.add_child(UiKit.plain_label(
		_t("quests.photos", "Unlocked photos"), _i(17), Design.MUTED.lightened(0.35)))
	var spacer:= Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(spacer)
	var count:= UiKit.plain_label("%d / %d" % [stats.x, stats.y], _i(20), Design.INK)
	count.name = "PhotoCount"
	line.add_child(count)

	var bar:= ProgressBar.new()
	bar.name = "PhotoBar"
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0.0, _s(11.0))
	bar.max_value = maxf(float(stats.y), 1.0)
	bar.value = float(stats.x)
	bar.add_theme_stylebox_override("background", Design.panel(Color(1, 1, 1, 0.08), _s(5.0)))
	bar.add_theme_stylebox_override("fill", Design.panel(tint, _s(5.0)))
	block.add_child(bar)
	return card

func _photo_stats(collection: String) -> Vector2i:
	var media: Dictionary = engine.repository.media
	var ids:= {}
	for media_id in engine.repository.gallery_media:
		ids[str(media_id)] = true
	for media_id in engine.unlocked_media:
		if media.has(str(media_id)): ids[str(media_id)] = true
	var total:= 0
	var opened:= 0
	for media_id in ids:
		if str(media.get(media_id, {}).get("collection", "")) != collection: continue
		total += 1
		if engine.unlocked_media.has(media_id): opened += 1
	return Vector2i(opened, total)

func _quest_card(char_data: Dictionary) -> Control:
	var tint: Color = char_data["tint"]
	var quest:= _quest_of(str(char_data["quest"]))
	if quest.is_empty():
		return Control.new()
	var card:= _card(tint)
	var block:= VBoxContainer.new()
	block.add_theme_constant_override("separation", _i(12))
	card.add_child(block)
	if not phone_layout:
		block.add_child(OsTheme.label(_t("quests.next_step", "Your next story moment").to_upper(), _i(11), tint))
	var state:= _state_of(quest, current_step(quest))
	var line:= UiKit.plain_label(str(state["subtitle"]), _i(18),
		Design.INK if bool(state["lit"]) else Design.MUTED.lightened(0.2))
	line.name = "QuestState"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	block.add_child(line)
	var label:= str(state["action"])
	if not label.is_empty():
		var button:= _action_button(label, bool(state["armed"]), state["press"], tint, _i(20))
		button.name = "ActionButton"
		button.custom_minimum_size = Vector2(0.0, _s(60.0))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		block.add_child(button)
	return card

func _quest_of(quest_id: String) -> Dictionary:
	for quest in engine.repository.quests:
		if str(quest.get("id", "")) == quest_id:
			return quest
	return {}

func _ambient(tint: Color) -> Texture2D:
	var key:= tint.to_html() + str(phone_layout)
	if _ambient_cache.has(key): return _ambient_cache[key]
	var gradient:= Gradient.new()
	var paper:= Design.PAPER if phone_layout else Color("160c25")
	var deep:= paper.lerp(tint, 0.16)
	gradient.colors = PackedColorArray([deep, paper.lerp(tint, 0.05), paper])
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	var texture:= GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	texture.width = 4
	texture.height = 256
	_ambient_cache[key] = texture
	return texture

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
	var page:= Control.new()
	page.name = "CharPage"
	page.clip_contents = true
	OsTheme.full_rect(page)
	var layout: BoxContainer = VBoxContainer.new() if _stack else HBoxContainer.new()
	layout.add_theme_constant_override("separation", _i(24))
	if _stack:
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
	var art:= _portrait_panel(data, animate)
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
	var info:= _info_panel(data)
	if _stack:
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

func _radial_glow(tint: Color) -> Texture2D:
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

func _linear_glow(tint: Color) -> Texture2D:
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

func _state_of(quest: Dictionary, step: Dictionary) -> Dictionary:
	if step.is_empty():
		return {"subtitle": _empty_reason(quest),
			"action": "", "lit": false, "armed": false, "press": Callable()}
	if not _requirements_met(step):
		var closed_reason:= _closed_route_reason(step)
		if not closed_reason.is_empty():
			return {"subtitle": closed_reason,
				"action": "", "lit": false, "armed": false, "press": Callable()}

		var waiting:= _waiting_for_step(quest, step)
		if not waiting.is_empty():
			return {"subtitle": waiting,
				"action": "", "lit": false, "armed": false, "press": Callable()}
		return {"subtitle": _t("quests.locked_main", "The story isn’t there yet"),
			"action": "", "lit": false, "armed": false, "press": Callable()}

	var title:= TextCatalog.content_field(step, "title", str(step.get("id", "")))
	var at:= str(step.get("start_time", ""))
	var quest_id:= str(quest.get("id", ""))

	if engine.is_step_started(str(step.get("id", ""))):
		return {"subtitle": "%s · %s" % [title, _t("quests.running", "under way")],
			"action": _t("quests.open", "Open"), "lit": true, "armed": false,
			"press": _open.bind(step)}

	var tomorrow:= bool(step.get("next_day", false))
	if engine.is_quest_armed(quest_id):
		var scheduled:= _t("quests.scheduled_tomorrow", "Set for tomorrow at %s") % at if tomorrow\
		else _t("quests.scheduled", "Set for %s") % at

		if not engine.can_disarm_quest(quest_id):
			return {"subtitle": scheduled,
				"action": _t("quests.locked_on", "Locked in"), "lit": true, "armed": true,
				"press": Callable()}
		return {"subtitle": scheduled,
			"action": _t("quests.disarm", "Cancel"), "lit": true, "armed": true,
			"press": engine.disarm_quest.bind(quest_id)}

	if not engine.can_take_quest(quest_id):

		var holder:= engine.busy_quest()
		return {"subtitle": _t("quests.another_running_named", "Finish %s’s storyline first") % _char_name(holder) if not holder.is_empty()
				else _t("quests.another_running", "Another storyline is under way"),
			"action": "", "lit": false, "armed": false, "press": Callable()}

	if at.is_empty():
		return {"subtitle": title, "action": _t("quests.open", "Open"),
			"lit": true, "armed": false, "press": _start.bind(quest_id, step)}
	var when := _t("quests.at_tomorrow", "%s · tomorrow at %s") % [title, at] if tomorrow\
	else _t("quests.at", "%s · at %s") % [title, at]
	return {"subtitle": when ,
		"action": _t("quests.arm", "Set up"), "lit": true, "armed": false,
		"press": engine.arm_quest.bind(quest_id, step)}

func _action_button(label: String, armed: bool, press: Callable, accent: Color, font_size: int) -> Button:
	var button:= Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", font_size)
	button.text = label
	var tint:= Design.LINE if armed else accent

	button.add_theme_color_override("font_color",
		Design.PAPER if tint.get_luminance() > 0.5 else Design.INK)
	button.add_theme_stylebox_override("normal", Design.panel(tint, _s(13.0), tint))
	button.add_theme_stylebox_override("hover", Design.panel(tint.lightened(0.14), _s(13.0), tint))
	button.add_theme_stylebox_override("pressed", Design.panel(tint.darkened(0.08), _s(13.0), tint))
	if press.is_valid():
		button.pressed.connect(press)
	else:
		button.disabled = true
		button.add_theme_color_override("font_disabled_color", Design.MUTED)
		button.add_theme_stylebox_override("disabled", Design.panel(Design.LINE, _s(13.0), Design.LINE))
	return button

func current_step(quest: Dictionary) -> Dictionary:
	return engine.next_quest_step(quest)

const NTR_QUESTS:= ["lina", "sonia"]

func _empty_reason(quest: Dictionary) -> String:
	var ntr:= SaveCompatibility.is_ntr_route(engine)
	if ntr and NTR_QUESTS.has(str(quest.get("id", ""))) and not SaveCompatibility.ntr_content_ready(engine):
		return _t("quests.route_ntr_locked", "Your save follows the NTR route. Its continuation — “A helping hand” with Ruth, then “The big day”, “Sunscreen” and “I don't feel it” with Lucia — is paid content (%s). It will open here as soon as you have it.") % _ntr_tier_label()
	var dead: Dictionary = engine.dead_steps(quest)
	if dead.is_empty():
		return _t("quests.soon", "Nothing yet")
	for raw in quest.get("steps", []):
		if not dead.has(str((raw as Dictionary).get("id", ""))):
			return _t("quests.route_end", "You’ve played everything written for your route, for now.")
	if ntr:
		return _t("quests.route_ntr_nothing", "Your save follows the NTR route: you turned down NieR's plan, and her story isn't played on this route. Your continuation goes through Ruth and Lucia: “A helping hand”, then “The big day”.")
	if bool(engine.flags.get("route_catfish_refused", false))\
	and not bool(engine.flags.get("route_catfish", false)):
		return _t("quests.route_refused_nothing", "You turned down NieR's plan, and that story isn't written for your route. The quest selector shows what exists for each route; Settings → Unblock the story replays the beginning accepting his plan.")
	return _t("quests.route_other", "Her story plays on the other prologue route: the one where you turn down NieR's plan.")

func _ntr_tier_label() -> String:
	return ContentAudience.label("public")

func _requirements_met(step: Dictionary) -> bool:
	return engine.requirements_met(step.get("requirements", []))

func _closed_route_reason(step: Dictionary) -> String:

	var gate_flags:= ["catfish_hello", "route_catfish", "second_line_ready"]
	if bool(engine.flags.get("route_catfish_refused", false))\
	and not bool(engine.flags.get("route_catfish", false)):
		for requirement in step.get("requirements", []):
			if gate_flags.has(str(requirement.get("flag", ""))) and bool(requirement.get("value", true)):

				if SaveCompatibility.is_ntr_route(engine):
					return _t("quests.catfish_refused_ntr", "You turned down NieR's plan: that story plays on the other route, not on the NTR route. Your continuation goes through Ruth and Lucia, here in Quests.")
				return _t("quests.catfish_refused", "You turned down NieR's plan: on this route, that part isn't written. To play it now, open Settings → Unblock the story — the game replays the beginning accepting his plan.")

	if bool(engine.flags.get("route_catfish", false))\
	and not bool(engine.flags.get("second_line_ready", false)):
		for requirement in step.get("requirements", []):
			if str(requirement.get("flag", "")) in ["second_line_ready", "catfish_hello"]\
			and bool(requirement.get("value", true)):
				return _t("quests.doubleline_missing", "You're missing DoubleLine: open NieR's conversation and tap his link to install it. What comes next is right behind it.")
	if not bool(engine.flags.get("laura_route_locked", false)):
		return ""
	for requirement in step.get("requirements", []):
		if str(requirement.get("flag", "")) == "laura_route_slow_romance"\
		and bool(requirement.get("value", true)):
			return _t("quests.laura_route_closed", "Lucia closed her private messages after your choice. Reload a save from before the photo incident to follow her route.")
	return ""

func _waiting_for_step(quest: Dictionary, step: Dictionary) -> String:
	if engine == null or engine.repository == null:
		return ""

	var candidates: Array = TesterJump.needs_list(step)
	var needs: Dictionary = {}
	var alive: Dictionary = {}
	for raw in candidates:
		var other_quest_dict:= TesterJump.quest_of(engine, str((raw as Dictionary).get("quest", "")))
		if other_quest_dict.is_empty() or engine.dead_steps(other_quest_dict).has(str((raw as Dictionary).get("step", ""))): continue
		if alive.is_empty(): alive = raw

		var other_step:= _step_of(other_quest_dict, str((raw as Dictionary).get("step", "")))
		if other_step.is_empty(): continue
		var other_done:= str(other_step.get("done_flag", ""))
		if other_done.is_empty() or not bool(engine.flags.get(other_done, false)):
			needs = raw;break
	if needs.is_empty(): needs = alive
	if needs.is_empty() and not candidates.is_empty(): needs = candidates[0]
	if needs.is_empty():
		return ""
	var other_quest:= str(needs.get("quest", ""))
	var other_id:= str(needs.get("step", ""))
	for listed in engine.repository.quests:
		if str((listed as Dictionary).get("id", "")) != other_quest:
			continue
		for other in (listed as Dictionary).get("steps", []):
			if str((other as Dictionary).get("id", "")) != other_id:
				continue
			var done:= str((other as Dictionary).get("done_flag", ""))
			if not done.is_empty() and bool(engine.flags.get(done, false)):
				return ""
			return _t("quests.needs_step", "Finish %s's quest “%s” to continue %s's.") % [
				_char_name(other_quest), TextCatalog.content_field(other, "title", other_id),
				_char_name(str(quest.get("id", "")))]
	return ""

static func _step_of(quest: Dictionary, step_id: String) -> Dictionary:
	for other in quest.get("steps", []):
		if str((other as Dictionary).get("id", "")) == step_id: return other
	return {}

func _char_name(quest_id: String) -> String:
	for entry in CHARS:
		if str((entry as Dictionary).get("quest", "")) == quest_id:
			return str((entry as Dictionary).get("name", quest_id))
	return quest_id.capitalize()

func _open(step: Dictionary) -> void:
	quest_started.emit(str(step.get("thread", "")), str(step.get("block", "")))

func _start(quest_id: String, step: Dictionary) -> void:
	engine.start_quest_step(quest_id, step)
	quest_started.emit(str(step.get("thread", "")), str(step.get("block", "")))

func _t(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)
