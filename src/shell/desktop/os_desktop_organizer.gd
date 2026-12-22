class_name OsDesktopOrganizer
extends Control



signal changed
signal app_requested(app_id: String)
var _overlay: Control

func _ready() -> void :
	OsTheme.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func close() -> void :
	if is_instance_valid(_overlay):
		remove_child(_overlay)
		_overlay.queue_free()
	_overlay = null

func _dialog(title: String, width: float = 520.0) -> VBoxContainer:
	close()
	_overlay = Control.new()
	_overlay.name = "OrganizationDialog"
	OsTheme.full_rect(_overlay)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_overlay)
	var shade: = ColorRect.new()
	shade.color = Color(0.025, 0.01, 0.06, 0.58)
	OsTheme.full_rect(shade)
	_overlay.add_child(shade)
	shade.gui_input.connect( func(event: InputEvent) -> void :
		if event is InputEventMouseButton and event.pressed: close())
	var center: = CenterContainer.new()
	OsTheme.full_rect(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(center)
	var card: = PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.custom_minimum_size.x = minf(width, get_viewport_rect().size.x - 48.0)
	card.add_theme_stylebox_override("panel", OsTheme.elevated(OsTheme.FLYOUT, 22, 32))
	center.add_child(card)
	var body: = UiKit.column(UiKit.pad(card, 24, 22, 24, 24), 18)
	var header: = UiKit.row(body, 16)
	var heading: = OsTheme.clipped_label(title, 24)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var dismiss: = _button("×", false)
	dismiss.tooltip_text = OsTheme.tr_os("close_window", "Close window")
	dismiss.custom_minimum_size = Vector2(36, 36)
	dismiss.pressed.connect(close)
	header.add_child(dismiss)
	body.add_child(OsTheme.separator())
	card.modulate.a = 0.0
	OsTheme.tween(card).tween_property(card, "modulate:a", 1.0, 0.16)
	return body

func edit_name(id: String = "") -> void :
	var body: = _dialog(OsTheme.tr_os("new_folder", "New folder") if id.is_empty() else OsTheme.tr_os("rename", "Rename"))
	var input: = LineEdit.new()
	input.name = "NameInput"
	input.max_length = 60
	input.custom_minimum_size.y = 46
	OsTheme.style_line_edit(input)
	input.text = OsTheme.tr_os("folder", "Folder") if id.is_empty() else DesktopOrganization.label(id, OsAppCatalog.title(id))
	body.add_child(input)
	var hint: = OsTheme.label(OsTheme.tr_os("rename_hint", "Only the name on your desktop changes."), 13, OsTheme.TEXT_DIM)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(hint)
	var actions: = UiKit.row(body, 10)
	actions.alignment = BoxContainer.ALIGNMENT_END
	var cancel: = _button(OsTheme.tr_os("cancel", "Cancel"), false)
	cancel.pressed.connect(close)
	actions.add_child(cancel)
	var save: = _button(OsTheme.tr_os("confirm_name", "Save name"), true)
	save.name = "SaveName"
	actions.add_child(save)
	var submit: = func() -> void :
		if DesktopOrganization.clean_name(input.text).is_empty(): return
		var ok: = not DesktopOrganization.create_folder(input.text).is_empty() if id.is_empty() else DesktopOrganization.rename(id, input.text)
		if ok:
			close()
			changed.emit()
		else: hint.text = OsTheme.tr_os("desktop_write_error", "Your desktop could not be saved. Please try again.")
	save.pressed.connect(submit)
	input.text_submitted.connect( func(_value: String) -> void : submit.call())
	input.text_changed.connect( func(value: String) -> void : save.disabled = DesktopOrganization.clean_name(value).is_empty())
	input.grab_focus.call_deferred()
	input.select_all.call_deferred()

func choose_folder(app_id: String) -> void :
	var body: = _dialog(OsTheme.tr_os("move_to_folder", "Move to folder"))
	var scroll: = ScrollContainer.new()
	scroll.custom_minimum_size.y = minf(300.0, get_viewport_rect().size.y - 240.0)
	OsTheme.style_scroll(scroll)
	body.add_child(scroll)
	var list: = UiKit.column(scroll, 8)
	var locations: Array = [DesktopOrganization.DOCUMENTS]
	locations.append_array(DesktopOrganization.folders().keys())
	for id in locations:
		if not DesktopOrganization.can_move(app_id, id): continue
		var button: = _button(DesktopOrganization.label(id), false)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = DesktopOrganization.parent_of(app_id) == id
		button.pressed.connect( func() -> void :
			if DesktopOrganization.move_item(app_id, id):
				close()
				changed.emit())
		list.add_child(button)

func _button(text: String, accent: bool) -> Button:
	var button: = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 40)
	button.add_theme_font_size_override("font_size", 14)
	if accent: OsTheme.style_accent_button(button)
	else: OsTheme.style_ghost_button(button, 10, OsTheme.TEXT, OsTheme.HOVER, OsTheme.PRESSED, OsTheme.CARD)
	return button

func _unhandled_key_input(event: InputEvent) -> void :
	if _overlay != null and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()
