extends RefCounted
## Widget factories, formatters and progress calculations split out of achievements_screen.gd.
##
## Static functions receive the screen as `host` and mirror the original methods
## one-to-one: same node order, names, meta, style boxes and text keys.
## The screen keeps one-line delegates so every entry point stays callable.

const AchievementsScript = preload("res://src/services/achievements.gd")
const UiPreferencesScript = preload("res://src/services/ui_preferences.gd")
const NovaCoinScript = preload("res://src/services/nova_coin.gd")

static func add_hero(host, column: VBoxContainer) -> void:
	var count:= AchievementsScript.unlocked_count()
	var total:= AchievementsScript.total()
	var ratio:= float(count) / maxf(total, 1)
	var card:= PanelContainer.new()
	card.name = "Hero"
	card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	column.add_child(card)

	var backdrop:= HeroBackdrop.new()
	backdrop.radius = host._px(18)
	backdrop.glow = host.GOLD
	backdrop.unit = host._scale
	card.add_child(backdrop)
	var inner:= UiKit.pad_all(card, host._px(20))

	var row:= UiKit.row(inner, host._px(20), true, true)
	var ring:= Ring.new()
	ring.name = "Ring"
	ring.custom_minimum_size = Vector2.ONE * host._px(96)
	ring.thickness = host._px(6)
	ring.gold = host.GOLD
	ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ring)
	var trophy:= TextureRect.new()
	trophy.texture = OsAppCatalog.icon("achievements")
	trophy.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	trophy.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	trophy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trophy.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var inset: int = host._px(20)
	trophy.offset_left = inset
	trophy.offset_top = inset
	trophy.offset_right = - inset
	trophy.offset_bottom = - inset
	ring.add_child(trophy)

	var text:= UiKit.column(row, host._px(5), true, true)
	var caption:= UiKit.plain_label(host._t("caption"), host._px(11), host.GOLD)
	text.add_child(caption)

	var numbers:= UiKit.row(text, host._px(8))
	var got:= UiKit.plain_label(str(count), host._px(40), host.GOLD_SOFT)
	got.name = "Count"
	numbers.add_child(got)
	var of:= UiKit.plain_label("/ %d" % total, host._px(20), host.DIM)
	of.name = "Total"
	of.size_flags_vertical = Control.SIZE_SHRINK_END
	of.custom_minimum_size.y = host._px(40)
	of.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	numbers.add_child(of)

	var bar: ProgressBar = host._bar(ratio, host.GOLD, host._px(8))
	bar.name = "HeroBar"
	text.add_child(bar)

	var secrets:= 0
	for entry in AchievementsScript.catalogue():
		if bool((entry as Dictionary).get("secret", false)) and not AchievementsScript.is_unlocked(str(entry.id)): secrets += 1
	var percent:= int(floor(100.0 * ratio))
	var line: String = host._t("percent").replace("{p}", str(percent))
	if secrets > 0: line += "  ·  " + host._t("secrets_left").replace("{n}", str(secrets))
	text.add_child(UiKit.wrapped_label(line, host._px(13), host.DIM))

	var recent:= AchievementsScript.unlocked_ids()
	if not recent.is_empty():
		var last:= UiKit.wrapped_label(host._t("latest").replace("{name}", AchievementsScript.name_of(str(recent.back()))), host._px(13), host.GOLD_SOFT)
		last.name = "Latest"
		last.max_lines_visible = 2
		last.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		text.add_child(last)

	host._intro.append( func(tween: Tween) -> void:
		ring.ratio = 0.0
		bar.value = 0.0
		got.text = "0"
		tween.tween_property(ring, "ratio", ratio, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(bar, "value", ratio, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_method( func(v: float) -> void: got.text = str(int(round(v))), 0.0, float(count), 0.8)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT))
	ring.ratio = ratio

class HeroBackdrop:
	extends Control
	var radius:= 18
	var glow:= Color("ffc94d")
	var unit:= 1.0
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var box:= StyleBoxFlat.new()
		box.bg_color = Color("1f1131")
		box.set_corner_radius_all(radius)
		box.anti_aliasing = true
		draw_style_box(box, Rect2(Vector2.ZERO, size))

		var center:= Vector2(minf(size.y * 0.5, size.x * 0.2) + 20.0 * unit, size.y * 0.5)
		var reach:= size.y * 0.5 - 2.0
		for i in 10:
			var k:= 1.0 - i / 10.0
			draw_circle(center, reach * k, Color(glow, 0.022))
		var border:= StyleBoxFlat.new()
		border.bg_color = Color(0, 0, 0, 0)
		border.set_corner_radius_all(radius)
		border.set_border_width_all(maxi(int(round(unit)), 1))
		border.border_color = Color(glow, 0.32)
		border.anti_aliasing = true
		draw_style_box(border, Rect2(Vector2.ZERO, size))

class Ring:
	extends Control
	var thickness:= 6.0
	var gold:= Color("ffc94d")
	var ratio:= 0.0:
		set(value):
			ratio = clampf(value, 0.0, 1.0)
			queue_redraw()
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c:= size * 0.5
		var r:= minf(size.x, size.y) * 0.5 - thickness
		draw_circle(c, r + thickness * 0.5, Color(0, 0, 0, 0.25))
		draw_arc(c, r, 0.0, TAU, 72, Color(1, 1, 1, 0.08), thickness, true)
		if ratio <= 0.001: return
		var start:= - PI / 2.0
		var end:= start + TAU * ratio
		draw_arc(c, r, start, end, maxi(int(72 * ratio), 4), gold, thickness, true)
		var tip:= c + Vector2(cos(end), sin(end)) * r
		draw_circle(tip, thickness * 0.85, Color("fff1c4"))
		draw_circle(c + Vector2(cos(start), sin(start)) * r, thickness * 0.5, gold)

static func add_filters(host, column: VBoxContainer) -> void:
	var count:= AchievementsScript.unlocked_count()
	var total:= AchievementsScript.total()
	var flow:= UiKit.flow(column, host._px(8), host._px(8))
	flow.name = "Filters"
	for spec in [["all", host._t("filter_all"), total], ["unlocked", host._t("filter_unlocked"), count], ["locked", host._t("filter_locked"), total - count]]:
		var button:= Button.new()
		button.name = "Filter_" + str(spec[0])
		button.text = "%s  %d" % [spec[1], spec[2]]
		button.focus_mode = Control.FOCUS_ALL
		button.custom_minimum_size = Vector2(0, host._px(48))
		button.add_theme_font_size_override("font_size", host._px(13))
		var active: bool = host._filter == str(spec[0])
		host._style_button(button, OsTheme.ACCENT if active else Color(1, 1, 1, 0.06), host.INK if active else host.DIM, active)
		button.pressed.connect(host._set_filter.bind(str(spec[0])))
		flow.add_child(button)

static func add_category(host, column: VBoxContainer, category_id: String, ids: Array) -> void:
	var all_ids:= AchievementsScript.ids_of_category(category_id)
	var done:= 0
	for id in all_ids:
		if AchievementsScript.is_unlocked(str(id)): done += 1
	var complete:= done == all_ids.size()
	var section:= UiKit.column(column, host._px(6), true)
	section.name = "Category_" + category_id
	var spacer:= Control.new()
	spacer.custom_minimum_size.y = host._px(10)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	section.add_child(spacer)
	var head:= UiKit.row(section, host._px(10), true, true)
	var title:= UiKit.plain_label(AchievementsScript.category_name(category_id), host._px(17), host.GOLD_SOFT if complete else host.INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.clip_text = true
	head.add_child(title)
	if complete: head.add_child(host._tag(host._t("complete"), host.GOLD))
	var tally:= UiKit.plain_label("%d / %d" % [done, all_ids.size()], host._px(13), host.GOLD if complete else host.FAINT)
	head.add_child(tally)
	var bar: ProgressBar = host._bar(float(done) / maxf(all_ids.size(), 1), host.GOLD if complete else Color(host.GOLD, 0.6), host._px(3))
	bar.name = "CategoryBar"
	section.add_child(bar)
	for id in ids:
		var card: Control = host._achievement_card(str(id), category_id)
		column.add_child(card)
		host._cascade.append(card)

static func achievement_card(host, id: String, category_id: String) -> Control:
	var unlocked:= AchievementsScript.is_unlocked(id)
	var hidden:= not unlocked and AchievementsScript.is_secret(id)
	var card:= PanelContainer.new()
	card.name = "Achievement_" + id
	card.set_meta("achievement_id", id)
	card.set_meta("state", "unlocked" if unlocked else ("secret" if hidden else "locked"))
	var style: StyleBoxFlat = host._flat(host.CARD_DONE if unlocked else host.CARD, host._px(12))
	style.set_border_width_all(1)
	style.border_color = host.STROKE_DONE if unlocked else host.STROKE
	style.content_margin_left = host._px(14)
	style.content_margin_right = host._px(14)
	style.content_margin_top = host._px(12)
	style.content_margin_bottom = host._px(12)
	card.add_theme_stylebox_override("panel", style)

	var row:= UiKit.row(card, host._px(14), true, false)
	row.add_child(host._medal(category_id, unlocked, hidden))
	var fresh: bool = unlocked and host._fresh_ids.has(id)
	if fresh:
		card.set_meta("fresh", true)
		style.border_color = Color(host.GOLD, 0.85)
		style.set_border_width_all(maxi(host._px(1.5), 1))

	var text:= UiKit.column(row, host._px(4), true)
	var name_label:= UiKit.wrapped_label(host._t("secret_name") if hidden else AchievementsScript.name_of(id), host._px(15), host.INK if unlocked else host.DIM)
	name_label.name = "Name"
	if fresh:
		var name_row:= UiKit.row(text, host._px(8), true, true)
		name_row.add_child(name_label)
		var badge: Control = host._tag(host._t("new"), host.GOLD, true)
		badge.name = "New"
		name_row.add_child(badge)
		host._pulses.append(badge)
	else:
		text.add_child(name_label)
	var description:= UiKit.wrapped_label(host._t("secret_desc") if hidden else AchievementsScript.description_of(id), host._px(13), host.DIM if unlocked else host.FAINT)
	description.name = "Description"
	text.add_child(description)

	if unlocked:
		var stamp:= AchievementsScript.unlocked_at(id)
		if stamp > 0:
			var date:= UiKit.plain_label(host._t("unlocked_on").replace("{date}", host._format_date(stamp)), host._px(11), host.GOLD)
			date.name = "Date"
			text.add_child(date)
		return card
	if hidden: return card

	var measure: Dictionary = AchievementsScript.get_achievement(id).get("measure", {})
	var meta:= UiKit.row(text, host._px(10), true, true)
	var progress: Dictionary = host._progress_of(id)
	if not progress.is_empty():
		var bar: ProgressBar = host._bar(clampf(float(progress.value) / maxf(float(progress.target), 1.0), 0.0, 1.0), Color(host.GOLD, 0.75), host._px(6))
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.name = "Progress"
		meta.add_child(bar)
		var value:= UiKit.plain_label(str(progress.text), host._px(11), host.DIM)
		value.name = "ProgressValue"
		meta.add_child(value)
		host._progress_rows[id] = {"bar": bar, "value": value}
		var target_value:= bar.value
		host._intro.append( func(tween: Tween) -> void:
			bar.value = 0.0
			tween.tween_property(bar, "value", target_value, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT))
	elif str(measure.get("kind", "")) == "novacoin_balance":
		meta.add_child(UiKit.plain_label(host._t("needs_novacoin"), host._px(11), Color(host.DISCORD, 1.0).lightened(0.35)))
	var tier:= AchievementsScript.tier_of(id)
	if tier == "incoming" or tier == "supporter":
		if meta.get_child_count() == 0:
			var spacer:= Control.new()
			spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			meta.add_child(spacer)
		meta.add_child(host._tag(host._t("tier_" + tier), OsTheme.ACCENT_TEXT if tier == "incoming" else host.GOLD))
	if meta.get_child_count() == 0: meta.queue_free()
	return card

class Medal:
	extends Control
	var state:= "locked"
	var gold:= Color("ffc94d")
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var r:= minf(size.x, size.y) * 0.5
		var c:= size * 0.5
		match state:
			"unlocked":
				draw_circle(c, r, Color(gold, 0.18))
				draw_arc(c, r - maxf(r * 0.06, 1.0), 0.0, TAU, 48, gold, maxf(r * 0.1, 1.5), true)
				var points:= PackedVector2Array()
				for i in 10:
					var radius:= r * (0.5 if i % 2 == 0 else 0.21)
					var angle:= - PI / 2.0 + i * PI / 5.0
					points.append(c + Vector2(cos(angle), sin(angle)) * radius + Vector2(0, r * 0.03))
				draw_colored_polygon(points, gold)
			"secret":
				draw_circle(c, r, Color(1, 1, 1, 0.04))
				draw_arc(c, r - 1.0, 0.0, TAU, 48, Color(1, 1, 1, 0.12), maxf(r * 0.05, 1.0), true)
			_:
				var ink:= Color(1, 1, 1, 0.22)
				draw_circle(c, r, Color(1, 1, 1, 0.04))
				draw_arc(c, r - 1.0, 0.0, TAU, 48, Color(1, 1, 1, 0.09), maxf(r * 0.05, 1.0), true)
				var body:= Rect2(c + Vector2( - r * 0.3, - r * 0.05), Vector2(r * 0.6, r * 0.45))
				draw_rect(body, ink)
				draw_arc(c + Vector2(0, - r * 0.05), r * 0.2, PI, TAU, 16, ink, maxf(r * 0.09, 1.5), true)

static func medal(host, _category_id: String, unlocked: bool, hidden: bool) -> Control:
	var medal:= Medal.new()
	medal.name = "Medal"
	medal.state = "unlocked" if unlocked else ("secret" if hidden else "locked")
	medal.gold = host.GOLD
	var side: int = host._px(42)
	medal.custom_minimum_size = Vector2(side, side)
	medal.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if hidden:
		var mark:= UiKit.centered_label("?", host._px(18), host.FAINT)
		mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		medal.add_child(mark)
	return medal

static func tag(host, text: String, tint: Color, solid: bool = false) -> Control:
	var tag:= PanelContainer.new()
	tag.name = "Tier"
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tag.size_flags_horizontal = Control.SIZE_SHRINK_END
	var style: StyleBoxFlat = host._flat(Color(tint, 0.9 if solid else 0.12), host._px(8))
	style.set_border_width_all(1)
	style.border_color = Color(tint, 0.4)
	style.content_margin_left = host._px(7)
	style.content_margin_right = host._px(7)
	style.content_margin_top = host._px(1)
	style.content_margin_bottom = host._px(1)
	tag.add_theme_stylebox_override("panel", style)
	var label:= UiKit.plain_label(text, host._px(11), Color("2a1600") if solid else tint)
	tag.add_child(label)
	return tag

static func progress_of(host, id: String) -> Dictionary:
	if AchievementsScript.is_unlocked(id) or AchievementsScript.is_secret(id): return {}
	var measure: Dictionary = AchievementsScript.get_achievement(id).get("measure", {})
	var value:= 0.0
	var target:= 0.0
	var kind:= "count"
	match str(measure.get("kind", "")):
		"counter":
			value = AchievementsScript.counter(str(measure.get("counter", "")))
			target = float(measure.get("min", 0))
		"playtime":
			value = AchievementsScript.playtime()
			target = float(measure.get("seconds", 0))
			kind = "time"
		"wallet_balance":
			if measure.has("below"): return {}
			value = WalletState.get_balance(AchievementsScript.DEVICE) + WalletState.get_pots_total(AchievementsScript.DEVICE)
			if bool(measure.get("without_cheat", false)): value -= WalletState.get_cheat_total(AchievementsScript.DEVICE)
			target = float(measure.get("min", 0))
			kind = "money"
		"novacoin_balance":
			var coin: NovaCoin = host._coin()
			if coin == null or not host._is_linked() or coin.balance < 0: return {}
			value = coin.balance
			target = float(measure.get("min", 0))
		"story_day":
			value = host._engine.day if host._engine != null else 0
			target = float(measure.get("min", 0))
		"flag_number":
			value = float(host._engine.flags.get(str(measure.get("flag", "")), 0)) if host._engine != null else 0.0
			target = float(measure.get("min", 0))
		"achievement_count":
			value = AchievementsScript.unlocked_count()
			target = float(measure.get("min", 0)) if str(measure.get("count", "")) != "all" else float(AchievementsScript.total() - 1)
		"gallery_unlocked":
			if host._engine == null: return {}
			var collection:= str(measure.get("collection", ""))
			if str(measure.get("count", "")) == "all":
				var ids:= AchievementsScript.gallery_ids(host._engine, str(measure.get("scope", "game")), collection)
				var opened:= {}
				for media_id in host._engine.unlocked_media: opened[str(media_id)] = true
				for media_id in ids:
					if opened.has(str(media_id)): value += 1
				target = ids.size()
			else:
				for media_id in host._engine.unlocked_media:
					var record: Dictionary = host._engine.repository.media.get(str(media_id), {}) if host._engine.repository != null else {}
					if record.is_empty() or bool(record.get("playtest", false)): continue
					if not collection.is_empty() and str(record.get("collection", "")) != collection: continue
					value += 1
				target = float(measure.get("min", 0))
		"apps_opened", "browser_sites":
			var wanted: Array = measure.get("ids", [])
			if wanted.size() < 2: return {}
			var seen: Array = AchievementsScript.seen_apps() if str(measure.kind) == "apps_opened" else AchievementsScript.seen_sites()
			for item in wanted:
				if seen.has(str(item)): value += 1
			target = wanted.size()
		_:
			return {}

	if target < 2.0: return {}
	value = clampf(value, 0.0, target)
	return {"value": value, "target": target, "text": host._format_progress(value, target, kind)}

static func format_progress(host, value: float, target: float, kind: String) -> String:
	match kind:
		"time": return "%s / %s" % [host._format_duration(value), host._format_duration(target)]
		"money": return "%s / %s" % [host._format_money(value), host._format_money(target)]
	return "%s / %s" % [NovaCoinScript.format_amount(int(floor(value))), NovaCoinScript.format_amount(int(round(target)))]

static func format_duration(host, seconds: float) -> String:
	var minutes:= int(floor(seconds / 60.0))
	var hours:= minutes / 60
	if hours <= 0: return "%d min" % minutes
	if minutes % 60 == 0 or hours >= 10: return "%d h" % hours
	return "%d h %02d" % [hours, minutes % 60]

static func format_money(host, amount: float) -> String:
	return host._trim_zero_decimals(WalletState.format_amount(floor(amount)))

static func trim_zero_decimals(host, text: String) -> String:
	for suffix in [",00", ".00"]:
		if text.ends_with(suffix): return text.substr(0, text.length() - suffix.length())
	return text

static func format_date(host, unix: int) -> String:
	var bias:= int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var date:= Time.get_date_dict_from_unix_time(unix + bias)
	if UiPreferencesScript.get_language_id() == "en":
		return "%s %d, %d" % [host.MONTHS_EN[clampi(int(date.month) - 1, 0, 11)], int(date.day), int(date.year)]
	return "%02d/%02d/%d" % [int(date.day), int(date.month), int(date.year)]

static func flat(host, fill: Color, radius: int = 0) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	style.anti_aliasing = true
	return style

static func bar(host, ratio: float, tint: Color, height: int) -> ProgressBar:
	var bar:= ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.step = 0.0
	bar.value = clampf(ratio, 0.0, 1.0)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, height)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", host._flat(host.TRACK, int(height / 2.0)))
	bar.add_theme_stylebox_override("fill", host._flat(tint, int(height / 2.0)))
	return bar

static func style_button(host, button: Button, fill: Color, ink: Color, strong: bool = true) -> void:
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var tone:= fill
		if state == "hover": tone = fill.lightened(0.12) if strong else Color(1, 1, 1, 0.1)
		elif state == "pressed": tone = fill.darkened(0.15)
		var style: StyleBoxFlat = host._flat(tone, host._px(10))
		style.content_margin_left = host._px(14)
		style.content_margin_right = host._px(14)
		style.content_margin_top = host._px(4)
		style.content_margin_bottom = host._px(4)
		if state == "focus":
			style = host._flat(Color(0, 0, 0, 0), host._px(10))
			style.set_border_width_all(maxi(host._px(1.5), 1))
			style.border_color = ink
		button.add_theme_stylebox_override(state, style)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(key, ink)

