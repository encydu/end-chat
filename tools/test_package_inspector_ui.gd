extends SceneTree

const SceneScript = preload("res://src/apps/package_inspector_screen.gd")
const PackageState = preload("res://src/domain/package_shift_state.gd")

var screen: Control
var _checks:= 0
var _failures: Array[String] = []
var _finished_count:= 0
var _reported_correct:= 0
var _save_events:= 0
var _summary: Dictionary = {}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	UiPreferencesScript_call("en")
	root.content_scale_size = Vector2i(1600, 1000)
	screen = SceneScript.new()
	screen.size = Vector2(1600, 1000)
	root.add_child(screen)
	screen.shift_finished.connect(_on_finished)
	screen.case_resolved.connect(func(result: Dictionary):
		if bool(result.security_ok) and str(result.decision) == PackageState.REPORT: _reported_correct += 1)
	screen.progress_changed.connect(func(): _save_events += 1)
	await frames(3)
	_check(screen._mode == "hub", "app opens the shift hub")
	_check(screen.find_child("StartShift_busy_evening", true, false).disabled, "locked shift cannot open")
	press("StartShift_orientation_lobby")
	await frames(2)
	_check(screen._mode == "inspection", "start button opens an inspection")
	_check(screen.holds_story(), "an active story-safe shift is marked")
	for id in PackageState.TOOLS:
		press("Tool_" + id)
		await frames(1)
	_check(PackageState.current_view(screen._device()).used_tools.size() == 3, "all tool buttons reveal evidence")
	var host:= Control.new()
	root.add_child(host)
	screen.reparent(host)
	host.hide()
	_check(not screen.holds_story(), "parking the view releases the story hold")
	host.show()
	await frames(1)
	_check(screen.holds_story(), "unparking restores the active story hold")
	_check(screen.find_child("SendSafe", true, false).disabled, "safe send starts disabled")
	var flipped: bool = screen._card.flipped
	press("FlipParcel")
	_check(screen._card.flipped != flipped, "flip button really turns the package")
	press("Room_412")
	_check(not screen.find_child("SendSafe", true, false).disabled, "selecting a room enables safe sending")
	_check(PackageState.current_view(screen._device()).selected_room == "412", "room button updates the model")
	press("SendSafe")
	await frames(2)
	_check(screen._mode == "result", "submission opens a result screen")
	_check(PackageState.current_view(screen._device()).result.perfect, "correct submission is awarded perfect")
	_check(screen.find_child("NextPackage", true, false) != null, "next action is visible")
	press("NextPackage")
	await frames(2)
	while PackageState.has_active_shift(screen._device()):
		var current: Dictionary = PackageState.current_view(screen._device())
		if not bool(current.resolved):
			var full:= PackageState.current_package(screen._device())
			press("Room_" + str(full.expected.room))
			press("SendSafe" if str(full.expected.verdict) == PackageState.SAFE else "Report")
			await frames(2)
		if bool(current.resolved) and int(current.index) == int(current.count) - 1:
			press_enter()
		else:
			press("NextPackage")
		await frames(2)
	_check(screen._mode == "summary", "six guides lead to the shift summary")
	_check(_finished_count == 1, "shift-finished signal is emitted exactly once")
	_check(_reported_correct == 2, "correct reports go to the integration signal")
	_check(_summary.get("grade", "") == "S" and _summary.get("accuracy", 0) == 100, "summary contains the real gameplay score")
	_check(_save_events >= 15, "progress commits request autosaves")
	_check(not screen.holds_story(), "summary releases the main-story hold")
	var data:= PackageState.get_save_data()
	PackageState.load_save_data(data)
	screen.on_back()
	_check(screen._mode == "hub", "summary can return to shift selection")
	screen.set_compact_layout(true)
	screen.size = Vector2(1080, 2144)
	press("StartShift_orientation_lobby")
	for id in PackageState.TOOLS: press("Tool_" + id)
	await frames(4)
	_check(screen._mode == "inspection", "phone continues in the inspection state")
	var scroll:= screen.find_children("", "ScrollContainer", true, false)
	_check(not scroll.is_empty(), "phone has a scrollable inspection")
	_check(_no_horizontal_overflow(), "phone controls fit the width")
	var snapshot:= PackageState.get_save_data()
	PackageState.reset()
	PackageState.load_save_data(snapshot)
	screen.refresh()
	await frames(3)
	_check(PackageState.current_view(screen._device()).used_tools.size() == 3, "active phone shift survives reload")
	_check(screen.holds_story(), "restored active shift holds story again")
	UiPreferencesScript_call("id")
	screen.refresh()
	await frames(2)
	_check(_no_horizontal_overflow(), "Indonesian text does not overflow phone width")
	screen.request_close()
	var sound:= root.get_node_or_null("SoundPlayer")
	if sound != null: sound.stop_all()
	screen.queue_free()
	await frames(3)
	if _failures.is_empty(): print("Package inspector UI: PASS (%d checks)" % _checks)
	else:
		for failure in _failures: print("FAIL: " + failure)
		print("Package inspector UI: %d failures/%d checks" % [_failures.size(), _checks])
	quit(0 if _failures.is_empty() else 1)

func UiPreferencesScript_call(language: String) -> void:
	var prefs = load("res://src/services/ui_preferences.gd")
	prefs.set_language_id(language)

func press(tag: String) -> void:
	var node:= screen.find_child(tag, true, false)
	_check(node != null, "button exists: " + tag)
	if node is Button:
		_check(not node.disabled, "button enabled: " + tag)
		node.emit_signal("pressed")

func press_enter() -> void:
	var next_control := screen.find_child("NextPackage", true, false)
	_check(next_control != null and next_control is Button, "the final action can receive keyboard focus")
	if not next_control is Button: return
	next_control.grab_focus()
	var event := InputEventKey.new()
	event.keycode = KEY_ENTER
	event.pressed = true
	Input.parse_input_event(event)
	await frames(1)
	var released := event.duplicate()
	released.pressed = false
	Input.parse_input_event(released)
	await frames(1)

func _on_finished(summary: Dictionary) -> void:
	_finished_count += 1
	_summary = summary.duplicate(true)
	_check(screen._finishing, "finishing flag is active before the result emitter returns")
	press("NextPackage")
	screen._next_step()
	screen._complete_shift()
	_check(_finished_count == 1, "duplicate mouse, keyboard, and completion callbacks are blocked")

func _no_horizontal_overflow() -> bool:
	for node in screen.find_children("", "Control", true, false):
		if node.is_visible_in_tree() and node.get_global_rect().position.x < -2.0:
			print("OVERFLOW LEFT: ", node.name, node.get_global_rect())
			return false
		if node.is_visible_in_tree() and node.get_global_rect().end.x > root.content_scale_size.x + 2.0:
			print("OVERFLOW RIGHT: ", node.name, node.get_global_rect())
			return false
	return true

func _check(condition: bool, description: String) -> void:
	_checks += 1
	if not condition: _failures.append(description)

func frames(count: int) -> void:
	for _i in range(count): await process_frame
