class_name BugReportPanel
extends PanelContainer








const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const BugReportScript = preload("res://src/services/bug_report.gd")

const WIDTH: = 360.0

const INK: = Color(0.949, 0.953, 0.965)
const DIM: = Color(0.647, 0.663, 0.702)
const FAINT: = Color(0.463, 0.478, 0.518)
const OK: = Color(0.49, 0.89, 0.69)
const BAD: = Color(1.0, 0.45, 0.55)
const CORAL: = Color(1.0, 0.55, 0.42)
const FACE: = Color(0.075, 0.058, 0.125, 0.98)
const FIELD: = Color(1.0, 1.0, 1.0, 0.06)



const SEVERITY_TINTS: = {
	"blocking": Color(1.0, 0.36, 0.42), 
	"major": Color(1.0, 0.62, 0.36), 
	"minor": Color(0.98, 0.83, 0.42), 
	"suggestion": Color(0.49, 0.72, 1.0), 
}

var service: BugReport
var scale_unit: = 1.0

var _severity: = "major"
var _severity_buttons: Dictionary = {}
var _text: TextEdit
var _send: Button
var _status: Label
var _counter: Label

static func create(report: BugReport, unit: float) -> BugReportPanel:
	var panel: = BugReportPanel.new()
	panel.service = report
	panel.scale_unit = unit
	return panel

func _ready() -> void :
	name = "BugReportPanel"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(WIDTH * scale_unit, 0.0)
	var face: = StyleBoxFlat.new()
	face.bg_color = FACE
	face.set_corner_radius_all(int(round(14.0 * scale_unit)))
	face.set_border_width_all(1)
	face.border_color = Color(1.0, 1.0, 1.0, 0.12)
	face.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	face.shadow_size = int(round(24.0 * scale_unit))
	face.shadow_offset = Vector2(0.0, 8.0 * scale_unit)
	face.anti_aliasing = true
	add_theme_stylebox_override("panel", face)
	_build()
	if service != null and not service.finished.is_connected(_on_finished):
		service.finished.connect(_on_finished)

func _px(value: float) -> int:
	return int(round(value * scale_unit))

func _t(key: String, fallback: String) -> String:
	return TextCatalogScript.ui_text(key, fallback)

func _build() -> void :
	var margin: = UiKit.pad(self, _px(18), _px(16), _px(18), _px(16))
	var column: = UiKit.column(margin, _px(10), false)

	var title: = UiKit.plain_label(_t("report.title", "Report a problem"), _px(18), INK)
	title.name = "Title"
	column.add_child(title)
	var pitch: = UiKit.wrapped_label(_t("report.pitch", "Tell us what happened. Your game journal, version and platform go with it — nothing personal."), _px(12), DIM)
	column.add_child(pitch)


	column.add_child(UiKit.plain_label(_t("report.severity", "How bad is it?"), _px(12), FAINT))
	var pills: = UiKit.flow(column, _px(6), _px(6))
	pills.name = "Severities"
	for severity in BugReportScript.SEVERITIES:
		var pill: = Button.new()
		pill.name = "Severity_" + severity
		pill.text = BugReportScript.severity_label(severity)
		pill.focus_mode = Control.FOCUS_NONE
		pill.custom_minimum_size = Vector2(0.0, 28.0 * scale_unit)
		pill.add_theme_font_size_override("font_size", _px(12))
		pill.pressed.connect(_pick.bind(severity))
		pills.add_child(pill)
		_severity_buttons[severity] = pill
	_paint_pills()



	_text = TextEdit.new()
	_text.name = "Text"
	_text.placeholder_text = _t("report.placeholder", "What you were doing, what happened, what you expected…")
	_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_text.scroll_fit_content_height = false
	_text.custom_minimum_size = Vector2(0.0, 110.0 * scale_unit)
	_text.add_theme_font_size_override("font_size", _px(13))
	var field: = StyleBoxFlat.new()
	field.bg_color = FIELD
	field.set_corner_radius_all(_px(10))
	field.set_content_margin_all(_px(8))
	_text.add_theme_stylebox_override("normal", field)
	_text.add_theme_stylebox_override("focus", field)
	_text.text_changed.connect(_on_text_changed)
	column.add_child(_text)
	_counter = UiKit.plain_label("", _px(10), FAINT)
	_counter.name = "Counter"
	_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(_counter)
	_on_text_changed()

	_send = UiKit.sized_button(_t("report.send", "Send with my journal"), Vector2(0.0, 34.0 * scale_unit), _px(13), Control.SIZE_EXPAND_FILL)
	_send.name = "Send"
	var send_face: = StyleBoxFlat.new()
	send_face.bg_color = CORAL
	send_face.set_corner_radius_all(_px(17))
	_send.add_theme_stylebox_override("normal", send_face)
	var send_hover: = send_face.duplicate()
	send_hover.bg_color = CORAL.lightened(0.12)
	_send.add_theme_stylebox_override("hover", send_hover)
	_send.add_theme_stylebox_override("pressed", send_hover)
	var send_off: = send_face.duplicate()
	send_off.bg_color = Color(CORAL, 0.35)
	_send.add_theme_stylebox_override("disabled", send_off)
	_send.add_theme_color_override("font_color", Color(0.12, 0.06, 0.08))
	_send.add_theme_color_override("font_disabled_color", Color(0.12, 0.06, 0.08, 0.6))
	_send.pressed.connect(_submit)
	column.add_child(_send)

	_status = UiKit.wrapped_label("", _px(11), FAINT)
	_status.name = "Status"
	_status.visible = false
	column.add_child(_status)
	var inner: = (WIDTH - 36.0) * scale_unit
	for label in [pitch, _status]:
		(label as Control).size = Vector2(inner, 0.0)

func _pick(severity: String) -> void :
	_severity = severity
	_paint_pills()

func _paint_pills() -> void :
	for severity in _severity_buttons:
		var pill: Button = _severity_buttons[severity]
		var tint: Color = SEVERITY_TINTS.get(severity, CORAL)
		var on: bool = str(severity) == _severity
		var face: = StyleBoxFlat.new()
		face.bg_color = Color(tint, 0.85) if on else Color(1.0, 1.0, 1.0, 0.06)
		face.set_corner_radius_all(_px(14))
		face.set_border_width_all(1)
		face.border_color = tint if on else Color(1.0, 1.0, 1.0, 0.12)
		face.content_margin_left = _px(10)
		face.content_margin_right = _px(10)
		for state in ["normal", "hover", "pressed"]:
			pill.add_theme_stylebox_override(state, face)
		pill.add_theme_color_override("font_color", Color(0.1, 0.06, 0.1) if on else DIM)
		pill.add_theme_color_override("font_hover_color", Color(0.1, 0.06, 0.1) if on else INK)

func _on_text_changed() -> void :
	if _counter == null or _text == null:
		return
	_counter.text = "%d / %d" % [_text.text.length(), BugReportScript.TEXT_MAX]
	if _text.text.length() > BugReportScript.TEXT_MAX:
		_text.text = _text.text.left(BugReportScript.TEXT_MAX)

func _submit() -> void :
	if service == null or _text == null:
		return
	_set_status(_t("report.sending", "Sending the message and the journal…"), FAINT)
	_send.disabled = true
	service.send(_text.text, _severity)

func _on_finished(ok: bool, message: String, _report_id: String) -> void :
	_send.disabled = false
	_set_status(message, OK if ok else BAD)
	if ok and _text != null:
		_text.text = ""
		_on_text_changed()

func _set_status(text: String, color: Color) -> void :
	if _status == null:
		return
	_status.text = text
	_status.visible = not text.is_empty()
	_status.add_theme_color_override("font_color", color)



func focus_text() -> void :
	_set_status("", FAINT)
	if _text != null:
		_text.grab_focus()
