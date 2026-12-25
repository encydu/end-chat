extends RefCounted
# Builder panel utama FreelanceStudioScreen (dipindah dari
# freelance_studio_screen.gd tanpa perubahan perilaku). Fungsi statis menerima
# `host` (instance FreelanceStudioScreen); pemanggilan lewat delegator host
# menjaga node, nama, teks, dan urutan tetap identik.

const EndChatTheme = preload("res://src/presentation/endchat_theme.gd")
const SitePreviewScene = preload("res://src/apps/site_preview.gd")

const ACCENT:= Color(0.588, 0.365, 0.898, 1.0)
const POSITIVE:= Color(0.204, 0.78, 0.451, 1.0)
const PANES:= ["stage", "picker", "brief"]

static func build(host) -> void:
	UiKit.clear(host.root)

	host.root.add_child(host._build_header())
	host.root.add_child(host._make_rule())

	host._body = HBoxContainer.new()
	host._body.name = "StudioBody"
	host._body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host._body.add_theme_constant_override("separation", 0)
	host.root.add_child(host._body)

	host._body.add_child(host._build_brief_panel())
	host._body.add_child(host._build_stage_panel())
	host._body.add_child(host._build_picker_panel())

static func build_header(host) -> Control:
	var panel:= PanelContainer.new()
	panel.add_theme_stylebox_override("panel", host._panel_style(EndChatTheme.SURFACE, 0))

	var margin:= UiKit.pad(panel, 37, 25, 37, 25)

	var column:= UiKit.column(margin, 22, false)

	var top:= UiKit.row(column, 22)

	top.add_child(host._make_app_icon())

	var titles:= UiKit.column(top, 3, true, true)

	var title: Label = host._make_label("Wixel", 25, EndChatTheme.LABEL)
	title.add_theme_font_override("font", host._bold_font())
	titles.add_child(title)
	titles.add_child(host._make_label(
		host._text("studio.subtitle", "Assemble the site, then send it over"),
		14,
		EndChatTheme.LABEL_TERTIARY
	))

	host._start_button = host._make_button(host._text("studio.start", "Start the build"), ACCENT, true)
	host._start_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host._start_button.name = "StudioStart"
	host._start_button.visible = false
	host._start_button.pressed.connect(host._on_start_pressed)
	top.add_child(host._start_button)

	host._timer_panel = PanelContainer.new()

	host._timer_panel.name = "StudioTimer"
	host._timer_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host._timer_panel.visible = false
	top.add_child(host._timer_panel)

	var timer_box: HBoxContainer = UiKit.row(UiKit.pad(host._timer_panel, 22, 12, 22, 12), 12)

	host._timer_dial = Control.new()
	host._timer_dial.custom_minimum_size = Vector2(26, 26)
	host._timer_dial.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host._timer_dial.draw.connect(host._draw_timer_dial)
	timer_box.add_child(host._timer_dial)

	var timer_text:= UiKit.column(timer_box, 0, true, true)
	timer_text.add_child(host._make_label(
		host._text("studio.time_left", "TIME LEFT"),
		11,
		EndChatTheme.LABEL_TERTIARY
	))
	host._timer_label = host._make_label("", 27, ACCENT)
	host._timer_label.add_theme_font_override("font", host._bold_font())
	timer_text.add_child(host._timer_label)

	host._deliver_button = host._make_button(host._text("studio.deliver", "Deliver to client"), POSITIVE, true)
	host._deliver_button.name = "StudioDeliver"
	host._deliver_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host._deliver_button.pressed.connect(host._on_deliver_pressed)
	top.add_child(host._deliver_button)

	host._project_row = HFlowContainer.new()
	host._project_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._project_row.add_theme_constant_override("h_separation", 12)
	host._project_row.add_theme_constant_override("v_separation", 12)
	column.add_child(host._project_row)

	host._pane_row = HBoxContainer.new()
	host._pane_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._pane_row.add_theme_constant_override("separation", 12)
	host._pane_row.visible = false
	column.add_child(host._pane_row)

	for pane in PANES:
		var button: Button = host._make_segment(host._pane_label(pane))
		button.pressed.connect(host._on_pane_pressed.bind(pane))
		host._pane_buttons[pane] = button
		host._pane_row.add_child(button)

	return panel

static func build_brief_panel(host) -> Control:
	host._brief_panel = PanelContainer.new()
	host._brief_panel.name = "StudioBrief"
	host._brief_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host._brief_panel.add_theme_stylebox_override("panel", host._panel_style(EndChatTheme.SURFACE, 0))

	var scroll:= ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	DragScroll.attach(scroll)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host._brief_panel.add_child(scroll)

	var margin:= MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 31)
	margin.add_theme_constant_override("margin_right", 31)
	margin.add_theme_constant_override("margin_top", 31)
	margin.add_theme_constant_override("margin_bottom", 40)
	scroll.add_child(margin)

	host._brief_column = VBoxContainer.new()
	host._brief_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._brief_column.add_theme_constant_override("separation", 28)
	margin.add_child(host._brief_column)

	return host._brief_panel

static func build_stage_panel(host) -> Control:
	host._stage_panel = PanelContainer.new()
	host._stage_panel.name = "StudioStage"
	host._stage_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._stage_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host._stage_panel.add_theme_stylebox_override("panel", host._panel_style(EndChatTheme.SURFACE_GROUPED, 0))

	var margin: MarginContainer = UiKit.pad(host._stage_panel, 40, 37, 40, 40)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var column:= UiKit.column(margin, 0)
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var row:= UiKit.row(column, 0, true)

	var left_gap:= Control.new()
	left_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left_gap)

	var chrome:= PanelContainer.new()
	chrome.add_theme_stylebox_override("panel", host._chrome_style())
	row.add_child(chrome)

	var right_gap:= Control.new()
	right_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right_gap)

	var bottom_gap:= Control.new()
	bottom_gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(bottom_gap)

	host._stage_frame = VBoxContainer.new()
	host._stage_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._stage_frame.add_theme_constant_override("separation", 0)
	chrome.add_child(host._stage_frame)

	host._stage_frame.add_child(host._build_chrome_bar())

	host._preview = SitePreviewScene.new()
	host._preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._stage_frame.add_child(host._preview)

	return host._stage_panel

static func build_chrome_bar(host) -> Control:
	var bar:= MarginContainer.new()
	bar.add_theme_constant_override("margin_left", 22)
	bar.add_theme_constant_override("margin_right", 22)
	bar.add_theme_constant_override("margin_top", 16)
	bar.add_theme_constant_override("margin_bottom", 16)

	var row:= UiKit.row(bar, 19)

	var dots:= UiKit.row(row, 9, false, true)

	for tint in [Color(1.0, 0.37, 0.35), Color(1.0, 0.74, 0.2), Color(0.16, 0.79, 0.25)]:
		var dot:= Panel.new()
		dot.custom_minimum_size = Vector2(26.5, 26.5)
		dot.add_theme_stylebox_override("panel", host._panel_style(Color(tint, 0.85), 6))
		dots.add_child(dot)

	var pill:= PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_theme_stylebox_override("panel", host._panel_style(Color(1.0, 1.0, 1.0, 0.07), 9))
	row.add_child(pill)

	var pill_margin:= UiKit.pad(pill, 19, 6, 19, 8)

	host._address_label = host._make_label("", 13, EndChatTheme.LABEL_TERTIARY)
	host._address_label.clip_text = true
	host._address_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	# B6 P2-02: elipsis URL pratinjau disengaja; tooltip menampilkan alamat lengkap.
	host._address_label.mouse_filter = Control.MOUSE_FILTER_STOP
	pill_margin.add_child(host._address_label)

	return bar

static func build_picker_panel(host) -> Control:
	host._picker_panel = PanelContainer.new()
	host._picker_panel.name = "StudioPicker"
	host._picker_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host._picker_panel.add_theme_stylebox_override("panel", host._panel_style(EndChatTheme.SURFACE, 0))

	var column:= VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 0)
	host._picker_panel.add_child(column)

	var slot_margin:= UiKit.pad(column, 28, 28, 28, 22)

	host._slot_row = HFlowContainer.new()
	host._slot_row.name = "StudioSlots"
	host._slot_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# B6: jarak 12 px membuat baris chip meluber ~1 px di desktop_default pt_br ("Rodapé");
	# 8 px memberi ruang agar HFlowContainer membungkus rapi tanpa keluar layar.
	host._slot_row.add_theme_constant_override("h_separation", 8)
	host._slot_row.add_theme_constant_override("v_separation", 12)
	slot_margin.add_child(host._slot_row)

	column.add_child(host._make_rule())

	var scroll:= ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	DragScroll.attach(scroll)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)

	var margin:= MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 25)
	margin.add_theme_constant_override("margin_bottom", 37)
	scroll.add_child(margin)

	host._choice_column = VBoxContainer.new()
	host._choice_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._choice_column.add_theme_constant_override("separation", 19)
	margin.add_child(host._choice_column)

	return host._picker_panel
