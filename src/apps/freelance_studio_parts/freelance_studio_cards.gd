extends RefCounted
# Builder kartu/bidang FreelanceStudioScreen (dipindah dari
# freelance_studio_screen.gd tanpa perubahan perilaku). Fungsi statis menerima
# `host` (instance FreelanceStudioScreen); pemanggilan lewat delegator host
# menjaga node, nama, teks, dan urutan tetap identik.

const EndChatTheme = preload("res://src/presentation/endchat_theme.gd")
const FreelanceStateScript = preload("res://src/domain/freelance_state.gd")
const FreelanceDataScript = preload("res://src/domain/freelance_data.gd")
const SitePreviewScene = preload("res://src/apps/site_preview.gd")

const ACCENT:= Color(0.588, 0.365, 0.898, 1.0)
const POSITIVE:= Color(0.204, 0.78, 0.451, 1.0)
const NEGATIVE:= Color(1.0, 0.42, 0.42, 1.0)

static func make_check_row(host, check: Dictionary) -> Control:
	var ok:= bool(check.get("ok", false))
	var chosen:= str(check.get("chosen", ""))
	var tint:= POSITIVE if ok else (EndChatTheme.LABEL_QUATERNARY if chosen.is_empty() else NEGATIVE)

	var row:= HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 16)

	var dot:= PanelContainer.new()
	dot.custom_minimum_size = Vector2(52.9, 52.9)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.add_theme_stylebox_override("panel", host._panel_style(Color(tint, 0.2), 11, Color(tint, 0.6)))
	row.add_child(dot)

	var glyph: Label = host._make_label("✓" if ok else ("·" if chosen.is_empty() else "✗"), 13, tint)
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dot.add_child(glyph)

	var text:= UiKit.column(row, 2)

	var wanted: Label = host._make_label(str(check.get("wanted", "")), 15, EndChatTheme.LABEL)
	wanted.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wanted.clip_text = true
	wanted.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.add_child(wanted)

	var label: String = host._slot_title(str(check.get("slot", "")))
	var detail:= label if chosen.is_empty() else "%s · %s" % [label, chosen]
	var sub: Label = host._make_label(detail, 13, tint if not ok else EndChatTheme.LABEL_TERTIARY)
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub.clip_text = true
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.add_child(sub)

	return row

static func make_component_card(host, entry: Dictionary, category: String, build: Dictionary, chosen: String) -> Control:
	var entry_id:= str(entry.get("id", ""))
	var selected:= entry_id == chosen

	var panel:= PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	panel.add_theme_stylebox_override("panel", host._card_style(selected))
	panel.gui_input.connect(host._on_card_input.bind(entry_id))
	panel.mouse_entered.connect( func() -> void:
		if not selected:
			panel.add_theme_stylebox_override("panel", host._card_style_hover())
	)
	panel.mouse_exited.connect( func() -> void:
		panel.add_theme_stylebox_override("panel", host._card_style(selected))
	)

	var margin:= UiKit.pad_all(panel, 19)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var column:= UiKit.column(margin, 16)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var thumb: Control = SitePreviewScene.new()
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thumb.custom_minimum_size.y = maxf(host._thumb_width, 279.0) / host._thumb_ratio()
	var thumb_build:= build.duplicate()
	thumb_build[host._slot] = entry_id
	thumb.configure(thumb_build, category)
	thumb.company = str(host._current_job().get("company", ""))
	thumb.focus = host._slot
	column.add_child(thumb)

	var row:= UiKit.row(column, 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var text:= UiKit.column(row, 3)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var name_label: Label = host._make_label(
		FreelanceDataScript.component_name(category, host._slot, entry_id),
		16,
		EndChatTheme.LABEL
	)
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if selected:
		name_label.add_theme_font_override("font", host._bold_font())
	text.add_child(name_label)

	var note: Label = host._make_label(
		FreelanceDataScript.component_note(category, host._slot, entry_id),
		13,
		EndChatTheme.LABEL_TERTIARY
	)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_child(note)

	if selected:
		var tick: Label = host._make_label("✓", 18, ACCENT)
		tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(tick)

	return panel

static func build_color_grid(host, job: Dictionary) -> Control:
	var build: Dictionary = job.get("build", {})
	var chosen:= str(build.get(host._slot, ""))
	var other:= str(build.get("color_2" if host._slot == "color_1" else "color_1", ""))

	var column:= VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 22)

	var heading: Label = host._make_label(
		host._text("studio.color_hint", "Pick the exact shade the client named."),
		14,
		EndChatTheme.LABEL_TERTIARY
	)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(heading)

	var grid:= HFlowContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	column.add_child(grid)

	for color_id in FreelanceDataScript.COLOR_ORDER:
		grid.add_child(make_color_card(host, str(color_id), chosen, other))

	return column

static func make_color_card(host, color_id: String, chosen: String, other: String) -> Control:
	var selected:= color_id == chosen
	var taken:= color_id == other and not selected
	var tint:= FreelanceDataScript.color_of(color_id)

	var panel:= PanelContainer.new()
	panel.custom_minimum_size = Vector2(192.2, 142.6)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	panel.add_theme_stylebox_override("panel", host._card_style(selected))
	panel.gui_input.connect(host._on_color_input.bind(color_id))

	var margin:= UiKit.pad_all(panel, 16)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var column:= UiKit.column(margin, 12, false)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var swatch:= Panel.new()
	swatch.custom_minimum_size.y = 58.9
	swatch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	swatch.add_theme_stylebox_override("panel", host._panel_style(
		Color(tint, 0.35) if taken else tint,
		9,
		Color(1.0, 1.0, 1.0, 0.45) if selected else Color(1.0, 1.0, 1.0, 0.12)
	))
	column.add_child(swatch)

	var label: Label = host._make_label(FreelanceDataScript.color_label(color_id), 14, EndChatTheme.LABEL if not taken else EndChatTheme.LABEL_QUATERNARY)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(label)

	return panel

static func make_rating_block(host, stars: int, tint: Color) -> Control:
	var column:= VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)

	var row:= UiKit.row(column, 14)

	var glyphs: Label = host._make_label(FreelanceStateScript.star_glyphs(stars), 30, tint)
	glyphs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(glyphs)

	var caption: Label = host._make_label(
		host._text("studio.rating_line", "%d out of 5") % stars,
		18,
		EndChatTheme.LABEL_SOFT
	)
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(caption)

	var band:= FreelanceStateScript.budget_range(host._active_device_id)
	var effect: Label = host._make_label(
		host._text("studio.rating_effect", "Next briefs: %s to %s") % [
			host._money(float(band[0])),
			host._money(float(band[1])),
		],
		15,
		EndChatTheme.LABEL_TERTIARY
	)
	effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	effect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(effect)

	return column
static func show_card(host, tint: Color, title_text: String, stars: int, body_text: String, wrong: Array) -> void:
	host._close_overlay()

	host._overlay = Control.new()
	host._overlay.name = "StudioResult"
	host._overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	host._overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	host.add_child(host._overlay)

	var scrim:= ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.0, 0.0, 0.0, 0.62)
	host._overlay.add_child(scrim)

	var centre:= CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	host._overlay.add_child(centre)

	var card:= PanelContainer.new()
	card.custom_minimum_size.x = minf(868.0, maxf(host.size.x - 124.0, 465.0))
	card.add_theme_stylebox_override("panel", host._panel_style(EndChatTheme.SURFACE_RAISED, 18, Color(tint, 0.5)))
	centre.add_child(card)

	var column:= UiKit.column(UiKit.pad(card, 43, 40, 43, 40), 28)

	var title: Label = host._make_label(title_text, 22, tint)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_override("font", host._bold_font())
	column.add_child(title)

	column.add_child(host._make_rating_block(stars, tint))

	var body: Label = host._make_label(body_text, 16, EndChatTheme.LABEL_SOFT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(body)

	if not wrong.is_empty():
		var intro: Label = host._make_label(
			host._text("studio.result_wrong", "What did not match:"),
			15,
			EndChatTheme.LABEL_SECONDARY
		)
		intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		intro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_child(intro)
		for check in wrong:
			column.add_child(host._make_check_row(check))

	var close: Button = host._make_button(host._text("studio.result_close", "Close"), tint, true)
	close.pressed.connect(host._close_overlay)
	column.add_child(close)
