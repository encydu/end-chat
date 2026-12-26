extends RefCounted
## Status-bar, notification-sheet and banner builders split out of
## phone_status_bar.gd. Static functions take the bar as `host` and mirror the
## original bodies one-to-one (same nodes, names, offsets, styles, texts).
## Clock/skip refresh, notification history, flyout bookkeeping and the public
## API stay on the bar. Font/geometry constants below mirror the public
## constants of phone_status_bar.gd with identical values.

const MusicMiniPlayerScript = preload("res://src/ui/music_mini_player.gd")
const PulseDotScript = preload("res://src/ui/pulse_dot.gd")

const CLOCK_FONT:= 34
const DATE_FONT:= 26
const GLYPH_SIZE:= 40.0
const BELL_SIZE:= 64.0

const BANNER_MARGIN:= 24.0
const BANNER_HEIGHT:= 150.0
const BANNER_TITLE_FONT:= 30
const BANNER_BODY_FONT:= 25

static func build(host) -> void:
	host._canvas = Control.new()
	host._canvas.name = "Canvas"
	host._canvas.mouse_filter = Control.MOUSE_FILTER_PASS
	host._canvas.size = Vector2(PhoneTheme.DESIGN_WIDTH, PhoneTheme.STATUS_BAR_HEIGHT)
	host.add_child(host._canvas)

	host._bar = Panel.new()
	host._bar.name = "Bar"
	host._bar.mouse_filter = Control.MOUSE_FILTER_STOP
	host._bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	host._bar.offset_left = 0.0
	host._bar.offset_top = 0.0
	host._bar.offset_right = 0.0
	host._bar.offset_bottom = 0.0
	host._bar.add_theme_stylebox_override("panel", PhoneTheme.flat(PhoneTheme.CHROME, 0.0))
	host._canvas.add_child(host._bar)

	var row:= HBoxContainer.new()
	row.name = "Row"
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_constant_override("separation", 18)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 40.0
	row.offset_top = 0.0
	row.offset_right = -40.0
	row.offset_bottom = 0.0
	host._canvas.add_child(row)

	host._clock_label = PhoneTheme.label("", CLOCK_FONT, PhoneTheme.TEXT)
	host._clock_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(host._clock_label)

	host._date_label = PhoneTheme.label("", DATE_FONT, PhoneTheme.TEXT_DIM)
	host._date_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(host._date_label)

	host._skip_button = Button.new()
	host._skip_button.name = "SkipAhead"
	host._skip_button.focus_mode = Control.FOCUS_NONE
	host._skip_button.visible = false
	host._skip_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host._skip_button.add_theme_font_size_override("font_size", DATE_FONT)
	host._skip_button.add_theme_color_override("font_color", PhoneTheme.TEXT)
	host._skip_button.add_theme_stylebox_override("normal", PhoneTheme.flat(PhoneTheme.ACCENT_SOFT, 16.0))
	host._skip_button.add_theme_stylebox_override("hover", PhoneTheme.flat(PhoneTheme.SURFACE_HOVER, 16.0))
	host._skip_button.add_theme_stylebox_override("pressed", PhoneTheme.flat(PhoneTheme.SURFACE_PRESSED, 16.0))
	host._skip_button.pressed.connect(host._on_skip_pressed)

	var skip_dot:= PulseDotScript.create(9.0)
	skip_dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip_dot.offset_left = -18.0
	skip_dot.offset_top = -12.0
	skip_dot.offset_right = 20.0
	skip_dot.offset_bottom = 26.0
	host._skip_button.add_child(skip_dot)
	row.add_child(host._skip_button)

	var spacer:= Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	HalloweenTheme.add_trim(spacer)

	host._status_slot = HBoxContainer.new()
	host._status_slot.name = "StatusSlot"
	host._status_slot.mouse_filter = Control.MOUSE_FILTER_PASS
	host._status_slot.alignment = BoxContainer.ALIGNMENT_END
	host._status_slot.add_theme_constant_override("separation", 12)
	host._status_slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(host._status_slot)

	host._build_bell(row)

	var quick_button:= Button.new()
	quick_button.name = "ControlCenter"
	quick_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	quick_button.custom_minimum_size = Vector2(GLYPH_SIZE * 3.0 + 24.0, maxf(BELL_SIZE, PhoneTheme.TOUCH_MIN))
	PhoneTheme.style_touch_button(quick_button, BELL_SIZE * 0.5)
	quick_button.pressed.connect(host.toggle_control_center)
	row.add_child(quick_button)

	var glyph_row:= HBoxContainer.new()
	glyph_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph_row.alignment = BoxContainer.ALIGNMENT_CENTER
	glyph_row.add_theme_constant_override("separation", 12)
	glyph_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	glyph_row.offset_left = 0.0
	glyph_row.offset_top = 0.0
	glyph_row.offset_right = 0.0
	glyph_row.offset_bottom = 0.0
	quick_button.add_child(glyph_row)

	for glyph_kind in ["signal", "wifi", "battery"]:
		var glyph:= PhoneGlyph.new()
		glyph.kind = glyph_kind
		glyph.color = PhoneTheme.TEXT_DIM
		glyph.thickness = 0.09
		glyph.custom_minimum_size = Vector2(GLYPH_SIZE, GLYPH_SIZE)
		glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glyph_row.add_child(glyph)

	host._bar.gui_input.connect(host._on_bar_input)

static func build_bell(host, row: HBoxContainer) -> void:
	host._bell_button = Button.new()
	host._bell_button.name = "Notifications"
	host._bell_button.text = ""
	host._bell_button.custom_minimum_size = Vector2(maxf(BELL_SIZE, PhoneTheme.TOUCH_MIN), maxf(BELL_SIZE, PhoneTheme.TOUCH_MIN))
	host._bell_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	PhoneTheme.style_touch_button(host._bell_button, BELL_SIZE * 0.5)
	host._bell_button.pressed.connect(host.toggle_notification_center)
	row.add_child(host._bell_button)

	var dot:= Panel.new()
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.offset_left = -9.0
	dot.offset_top = -9.0
	dot.offset_right = 9.0
	dot.offset_bottom = 9.0
	dot.add_theme_stylebox_override("panel", PhoneTheme.flat(PhoneTheme.TEXT_DIM, 9.0))
	host._bell_button.add_child(dot)

	host._bell_badge = Panel.new()
	host._bell_badge.name = "Badge"
	host._bell_badge.visible = false
	host._bell_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._bell_badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	host._bell_badge.offset_left = -22.0
	host._bell_badge.offset_top = 8.0
	host._bell_badge.offset_right = -6.0
	host._bell_badge.offset_bottom = 24.0
	host._bell_badge.add_theme_stylebox_override("panel", PhoneTheme.flat(PhoneTheme.BADGE, 8.0))
	host._bell_button.add_child(host._bell_badge)

static func ensure_sheet(host) -> void:
	if host._sheet != null or host.flyout_host == null:
		return

	host._sheet = PanelContainer.new()
	host._sheet.name = "NotificationSheet"
	host._sheet.visible = false
	host._sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	host._sheet.add_theme_stylebox_override("panel", PhoneTheme.flat(PhoneTheme.CHROME_SOLID, 28.0, 1.0, PhoneTheme.STROKE))
	host.flyout_host.add_child(host._sheet)

	var margin:= MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, 20)
	host._sheet.add_child(margin)

	var column:= UiKit.column(margin, 12, false)

	column.add_child(MusicMiniPlayerScript.create({
		"ink": PhoneTheme.TEXT,
		"dim": PhoneTheme.TEXT_DIM,
		"faint": PhoneTheme.TEXT_FAINT,
		"accent": PhoneTheme.ACCENT,
		"title_size": int(round(26 * host._scale)),
		"label_size": int(round(22 * host._scale)),
		"touch": PhoneTheme.TOUCH_MIN * 0.62,
	}))
	column.add_child(host._sheet_rule())

	var heading:= PhoneTheme.label(
		PhoneTheme.tr_phone("notifications", "Notifications"),
		int(round(26 * host._scale)),
		PhoneTheme.TEXT_DIM
	)
	heading.name = "Heading"
	column.add_child(heading)

	host._sheet_empty = PhoneTheme.label(
		PhoneTheme.tr_phone("notifications_empty", "Nothing new"),
		int(round(24 * host._scale)),
		PhoneTheme.TEXT_FAINT
	)
	column.add_child(host._sheet_empty)

	host._sheet_list = VBoxContainer.new()
	host._sheet_list.add_theme_constant_override("separation", 10)
	column.add_child(host._sheet_list)

	host.register_flyout(host._sheet)

static func sheet_rule() -> ColorRect:
	var rule:= ColorRect.new()
	rule.color = PhoneTheme.STROKE
	rule.custom_minimum_size = Vector2(0.0, 1.0)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule

static func make_notification_row(host, record: Dictionary) -> Control:
	var button:= Button.new()
	button.custom_minimum_size = Vector2(0.0, 74.0 * host._scale)
	PhoneTheme.style_touch_button(button, 18.0 * host._scale, PhoneTheme.TEXT, PhoneTheme.SURFACE)
	button.pressed.connect( func() -> void:
		host.close_flyouts()
		host.notification_activated.emit(record.get("payload", {}))
	)

	var margin:= MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.offset_left = 0.0
	margin.offset_top = 0.0
	margin.offset_right = 0.0
	margin.offset_bottom = 0.0
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_%s" % side, int(round(14 * host._scale)))
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, int(round(8 * host._scale)))
	button.add_child(margin)

	var column:= VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 2)
	margin.add_child(column)

	var title:= PhoneTheme.label(str(record.get("title", "")), int(round(24 * host._scale)), PhoneTheme.TEXT)
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(title)

	var body_text:= str(record.get("body", "")).strip_edges()
	if not body_text.is_empty():
		var body:= PhoneTheme.label(body_text, int(round(21 * host._scale)), PhoneTheme.TEXT_DIM)
		body.clip_text = true
		body.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		column.add_child(body)

	return button

static func ensure_banner(host) -> void:
	if host._banner != null or host.flyout_host == null:
		return

	host._banner = Button.new()
	host._banner.name = "Banner"
	host._banner.visible = false
	PhoneTheme.style_touch_button(host._banner, 28.0, PhoneTheme.TEXT, PhoneTheme.CHROME_SOLID)
	host._banner.pressed.connect(host._activate_banner)
	host.flyout_host.add_child(host._banner)

	var margin:= MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.offset_left = 0.0
	margin.offset_top = 0.0
	margin.offset_right = 0.0
	margin.offset_bottom = 0.0
	host._banner.add_child(margin)

	var column:= UiKit.column(margin, 6, false)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER

	host._banner_title = PhoneTheme.label("", BANNER_TITLE_FONT, PhoneTheme.TEXT)
	host._banner_title.clip_text = true
	host._banner_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(host._banner_title)

	host._banner_body = PhoneTheme.label("", BANNER_BODY_FONT, PhoneTheme.TEXT_DIM)
	host._banner_body.clip_text = true
	host._banner_body.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(host._banner_body)

static func layout_banner(host) -> void:
	if host._banner == null or host.flyout_host == null:
		return

	var margin: float = BANNER_MARGIN * host._scale
	host._banner.size = Vector2(
		maxf(host.flyout_host.size.x - margin * 2.0, 1.0),
		BANNER_HEIGHT * host._scale
	)
	host._banner.position = Vector2(margin, PhoneTheme.STATUS_BAR_HEIGHT * host._scale + margin)

static func apply_banner_fonts(host) -> void:
	var pad:= int(round(BANNER_MARGIN * host._scale))
	var margin: MarginContainer = host._banner.get_child(0)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_%s" % side, pad)
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, int(round(pad * 0.5)))
	host._banner_title.add_theme_font_size_override("font_size", int(round(BANNER_TITLE_FONT * host._scale)))
	host._banner_body.add_theme_font_size_override("font_size", int(round(BANNER_BODY_FONT * host._scale)))
