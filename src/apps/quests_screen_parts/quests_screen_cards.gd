extends RefCounted

# Builder panel info & kartu karakter QuestsScreen (dipindah dari quests_screen.gd, perilaku sama).
# Semua fungsi statis menerima host (QuestsScreen) sebagai parameter pertama bila perlu.

const Design = preload("res://src/presentation/design_system.gd")
const ChatGlyphScript = preload("res://src/ui/chat/chat_glyph.gd")

static func _info_panel(host, char_data: Dictionary) -> Control:
	var tint: Color = char_data["tint"]
	var char_id:= str(char_data.get("key", char_data.get("id", "")))
	var info:= VBoxContainer.new()
	info.add_theme_constant_override("separation", host._i(14))
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var soon = host.is_soon(char_data)

	if not soon:
		var status_pill:= PanelContainer.new()
		status_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var status_style = Design.panel(tint, host._s(999.0))
		status_style.content_margin_left = host._s(16.0)
		status_style.content_margin_right = host._s(16.0)
		status_style.content_margin_top = host._s(6.0)
		status_style.content_margin_bottom = host._s(6.0)
		status_pill.add_theme_stylebox_override("panel", status_style)
		var status:= UiKit.plain_label(
			host._t("quests.char.%s.status" % char_id, str(char_data["name"]).to_upper()),
			host._i(14), Design.PAPER)
		status.name = "CharStatus"
		status_pill.add_child(status)
		info.add_child(status_pill)

	var name_row = UiKit.row(info, host._i(14))
	name_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var display_name = UiKit.plain_label(str(char_data["name"]), host._i(64) if host.phone_layout else host._i(40 if host._desktop_short else 48),
		Design.INK.lerp(tint, 0.22))
	display_name.name = "CharName"
	display_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_row.add_child(display_name)
	if soon:
		var soon_pill:= PanelContainer.new()
		soon_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		soon_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var soon_style = Design.panel(tint, host._s(999.0))
		soon_style.content_margin_left = host._s(16.0)
		soon_style.content_margin_right = host._s(16.0)
		soon_style.content_margin_top = host._s(6.0)
		soon_style.content_margin_bottom = host._s(6.0)
		soon_pill.add_theme_stylebox_override("panel", soon_style)
		var soon_label = UiKit.plain_label(host._t("quests.coming_soon", "Coming Soon"), host._i(15), Design.PAPER)
		soon_label.name = "CharSoon"
		soon_pill.add_child(soon_label)
		name_row.add_child(soon_pill)

	if not host.phone_layout and not soon: info.add_child(host._quest_card(char_data))
	var traits: Container = UiKit.row(info, host._i(8)) if host.phone_layout else UiKit.flow(info, host._i(8), host._i(8))
	for slot in ["trait1", "trait2", "trait3"]:
		var text = host._t("quests.char.%s.%s" % [char_id, slot], "")
		if text.is_empty(): continue
		var chip:= PanelContainer.new()
		var chip_style = Design.panel(Color(tint, 0.12), host._s(999.0), Color(tint, 0.5))
		chip_style.content_margin_left = host._s(14.0)
		chip_style.content_margin_right = host._s(14.0)
		chip_style.content_margin_top = host._s(5.0)
		chip_style.content_margin_bottom = host._s(5.0)
		chip.add_theme_stylebox_override("panel", chip_style)
		chip.add_child(UiKit.plain_label(text, host._i(15) if host.phone_layout else host._i(13), tint.lightened(0.25)))
		traits.add_child(chip)

	var desc_text = host._t("quests.char.%s.desc" % char_id, "")
	if not desc_text.is_empty():
		var desc = UiKit.plain_label(desc_text, host._i(17) if host.phone_layout else host._i(15), Design.MUTED.lightened(0.3))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(0.0, 0.0)
		info.add_child(desc)

	if soon:
		info.add_child(host._soon_card(char_data))
		return info
	if host.phone_layout:
		info.add_child(host._photos_card(char_data))
		info.add_child(host._quest_card(char_data))
	else:
		info.add_child(host._photos_card(char_data))
	return info

static func _soon_card(host, char_data: Dictionary) -> Control:
	var tint: Color = char_data["tint"]
	var card = host._card(tint)
	var line:= UiKit.plain_label(
		host._t("quests.soon_story", "Her story arrives in a future update."),
		host._i(18), Design.MUTED.lightened(0.2))
	line.name = "QuestState"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(line)
	return card

static func _card(host, tint: Color) -> PanelContainer:
	var card:= PanelContainer.new()
	var style = Design.panel(Color(0, 0, 0, 0.28) if host.phone_layout else Color("241632"), host._s(18.0), Color(tint, 0.3))
	if not host.phone_layout:
		style.shadow_color = Color(0.03, 0.01, 0.06, 0.22)
		style.shadow_size = 12
		style.shadow_offset = Vector2(0, 5)
	style.content_margin_left = host._s(18.0)
	style.content_margin_right = host._s(18.0)
	style.content_margin_top = host._s(14.0)
	style.content_margin_bottom = host._s(14.0)
	card.add_theme_stylebox_override("panel", style)
	return card

static func _photos_card(host, char_data: Dictionary) -> Control:
	var tint: Color = char_data["tint"]
	var stats = host._photo_stats(str(char_data["collection"]))
	var card = host._card(tint)
	var block:= VBoxContainer.new()
	block.add_theme_constant_override("separation", host._i(8))
	card.add_child(block)

	var line = UiKit.row(block, host._i(10))
	var glyph = ChatGlyphScript.new()
	glyph.kind = "photo"
	glyph.color = tint
	glyph.custom_minimum_size = Vector2(host._s(22.0), host._s(22.0))
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(glyph)
	line.add_child(UiKit.plain_label(
		host._t("quests.photos", "Unlocked photos"), host._i(17), Design.MUTED.lightened(0.35)))
	var spacer:= Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(spacer)
	var count = UiKit.plain_label("%d / %d" % [stats.x, stats.y], host._i(20), Design.INK)
	count.name = "PhotoCount"
	line.add_child(count)

	var bar:= ProgressBar.new()
	bar.name = "PhotoBar"
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0.0, host._s(11.0))
	bar.max_value = maxf(float(stats.y), 1.0)
	bar.value = float(stats.x)
	bar.add_theme_stylebox_override("background", Design.panel(Color(1, 1, 1, 0.08), host._s(5.0)))
	bar.add_theme_stylebox_override("fill", Design.panel(tint, host._s(5.0)))
	block.add_child(bar)
	return card

static func _quest_card(host, char_data: Dictionary) -> Control:
	var tint: Color = char_data["tint"]
	var quest = host._quest_of(str(char_data["quest"]))
	if quest.is_empty():
		return Control.new()
	var card = host._card(tint)
	var block:= VBoxContainer.new()
	block.add_theme_constant_override("separation", host._i(12))
	card.add_child(block)
	if not host.phone_layout:
		block.add_child(OsTheme.label(host._t("quests.next_step", "Your next story moment").to_upper(), host._i(11), tint))
	var state = host._state_of(quest, host.current_step(quest))
	var line = UiKit.plain_label(str(state["subtitle"]), host._i(18),
		Design.INK if bool(state["lit"]) else Design.MUTED.lightened(0.2))
	line.name = "QuestState"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	block.add_child(line)
	var label:= str(state["action"])
	if not label.is_empty():
		var button = host._action_button(label, bool(state["armed"]), state["press"], tint, host._i(20))
		button.name = "ActionButton"
		button.custom_minimum_size = Vector2(0.0, host._s(60.0))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		block.add_child(button)
	return card
