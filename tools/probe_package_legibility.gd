extends SceneTree

const SceneScript = preload("res://src/apps/package_inspector_screen.gd")
const PackageState = preload("res://src/domain/package_shift_state.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")

const SHELL_DESIGN_HEIGHT:= 1920.0
const SHELL_SCALE_MIN:= 0.3
const SHELL_SCALE_MAX:= 0.62
const SHELL_MAX_LOGICAL_WIDTH:= 2200.0
const PHONE_HOME:= Vector2i(500, 1000)
const PHONE_DESIGN:= Vector2i(1080, 2144)

var _hosts: Array[Vector2i] = [Vector2i(1320, 860)]
var _modes: Array[String] = ["hub", "inspection"]
var _phone_modes: Array[String] = ["hub", "inspection"]
var _locales: Array[String] = ["id"]
var _details:= true
var _slot: Control
var _screen: Control
var _totals:= {"scenarios": 0, "clipped": 0, "overflow": 0, "below12": 0}

func _initialize() -> void:
	_parse_args()
	call_deferred("_run")

func _parse_args() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--hosts="):
			_hosts.clear()
			for part in arg.get_slice("=", 1).split(","):
				var size_parts:= part.to_lower().split("x")
				if size_parts.size() == 2:
					_hosts.append(Vector2i(int(size_parts[0]), int(size_parts[1])))
		elif arg.begins_with("--modes="):
			_modes = _list(arg.get_slice("=", 1))
		elif arg.begins_with("--phone_modes="):
			_phone_modes = _list(arg.get_slice("=", 1))
		elif arg.begins_with("--locales="):
			_locales = _list(arg.get_slice("=", 1))
		elif arg.begins_with("--details="):
			_details = arg.get_slice("=", 1) != "0"

func _list(value: String) -> Array[String]:
	var result: Array[String] = []
	for item in value.split(","):
		if not item.is_empty(): result.append(item)
	return result

func _run() -> void:
	for locale in _locales:
		for host in _hosts:
			for mode in _modes:
				await _run_scenario(host, mode, locale, false)
		for mode in _phone_modes:
			await _run_scenario(PHONE_HOME, mode, locale, true)
	print("TOTAL scenarios=%d clipped=%d overflow=%d below12=%d" % [
		int(_totals.scenarios), int(_totals.clipped), int(_totals.overflow), int(_totals.below12)])
	quit(0)

func _run_scenario(host: Vector2i, mode: String, locale: String, phone_mode: bool) -> void:
	PackageState.reset()
	UiPreferences.set_language_id(locale)
	await _clear_scene()
	var s:= 1.0
	var logical:= Vector2(1080, 2144)
	var visual_scale:= 1.0
	if phone_mode:
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		root.content_scale_size = PHONE_DESIGN
		root.size = PHONE_HOME
		visual_scale = minf(float(PHONE_HOME.x) / float(PHONE_DESIGN.x), float(PHONE_HOME.y) / float(PHONE_DESIGN.y))
		logical = Vector2(PHONE_DESIGN)
		_screen = SceneScript.new()
		_screen.name = "ProbeScreen"
		_screen.size = logical
		root.add_child(_screen)
		_screen.set_compact_layout(true)
	else:
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		root.size = host
		# Mirrors os_window._apply_content_scale(): native screens skip the shell content scale.
		_slot = Control.new()
		_slot.name = "DesktopShellSlot"
		_slot.position = Vector2.ZERO
		root.add_child(_slot)
		_screen = SceneScript.new()
		_screen.name = "ProbeScreen"
		_slot.add_child(_screen)
		_screen.position = Vector2.ZERO
		var native_layout:= bool(_screen.get_meta("desktop_native_layout", false))
		s = 1.0 if native_layout else clampf(float(host.y) / SHELL_DESIGN_HEIGHT, SHELL_SCALE_MIN, SHELL_SCALE_MAX)
		logical = Vector2(minf(float(host.x) / s, SHELL_MAX_LOGICAL_WIDTH), float(host.y) / s)
		visual_scale = s
		_slot.scale = Vector2(s, s)
		_slot.size = logical
		_screen.set_compact_layout(false)
	await frames(3)
	if mode != "hub":
		await press("StartShift_orientation_lobby")
		if mode in ["inspection", "result"]:
			for tool in PackageState.TOOLS: await press("Tool_" + tool)
		if mode == "result":
			await press("Room_412")
			await press("SendSafe")
		if mode == "summary":
			while PackageState.has_active_shift(_screen._device()):
				var entry: Dictionary = PackageState.current_package(_screen._device())
				var expected: Dictionary = entry.expected
				await press("Room_" + str(expected.room))
				await press("SendSafe" if str(expected.verdict) == PackageState.SAFE else "Report")
				await press("NextPackage")
	await frames(4)
	_report(host, mode, locale, phone_mode, s, logical, visual_scale)

func _clear_scene() -> void:
	if _screen != null and is_instance_valid(_screen):
		var parent:= _screen.get_parent()
		if parent != null: parent.remove_child(_screen)
		_screen.queue_free()
	if _slot != null and is_instance_valid(_slot):
		if _slot.get_parent() != null: _slot.get_parent().remove_child(_slot)
		_slot.queue_free()
	_screen = null
	_slot = null
	await process_frame
	await process_frame

func press(tag: String) -> void:
	if _screen == null: return
	var node:= _screen.find_child(tag, true, false)
	if node is Button and not node.disabled and node.is_visible_in_tree():
		node.emit_signal("pressed")
		await process_frame
	else:
		print("PROBE_MISSING_ACTION tag=", tag)

func _report(host: Vector2i, mode: String, locale: String, phone_mode: bool, s: float, logical: Vector2, visual_scale: float) -> void:
	var screen_rect:= _screen.get_global_rect()
	var scale_factor:= 1.90
	if not phone_mode:
		if _screen.has_method("_ui_scale"):
			scale_factor = float(_screen.call("_ui_scale"))
		else:
			scale_factor = 1.0
	var all_sizes: Array[float] = []
	var body_sizes: Array[float] = []
	var title_sizes: Array[float] = []
	var below12: Array[Dictionary] = []
	var below14_count:= 0
	var small_font_entries: Array[Dictionary] = []
	var labels:= 0
	var buttons:= 0
	var clipped_labels:= 0
	var clipped_details: Array[String] = []
	var overflow_count:= 0
	var overflow_details: Array[String] = []
	var button_under_min:= 0

	var label_nodes: Array = _screen.find_children("*", "Label", true, false)
	for node in label_nodes:
		var label:= node as Label
		if label == null or not label.is_visible_in_tree() or label.text.strip_edges().is_empty(): continue
		labels += 1
		var fs:= label.get_theme_font_size("font_size")
		var screen_px:= float(fs) * visual_scale
		var design:= float(fs) / maxf(scale_factor, 0.001)
		_append_metric(all_sizes, body_sizes, title_sizes, screen_px, design)
		if screen_px < 12.0:
			below12.append({"text": _clip_text(label.text), "px": screen_px, "design": design, "kind": "label", "node": str(label.name)})
		if screen_px < 14.0: below14_count += 1
		small_font_entries.append({"text": _clip_text(label.text), "px": screen_px, "kind": "label", "node": str(label.name), "font": fs})
		var lines:= label.get_line_count()
		var visible_lines:= label.get_visible_line_count()
		if visible_lines < lines:
			clipped_labels += 1
			clipped_details.append("label-clip '%s' lines=%d visible=%d size=%s" % [_clip_text(label.text), lines, visible_lines, str(label.size)])
		var min_size:= label.get_combined_minimum_size()
		if label.size.x + 0.5 < min_size.x or label.size.y + 0.5 < min_size.y:
			clipped_labels += 1
			clipped_details.append("label-min '%s' size=%s min=%s" % [_clip_text(label.text), str(label.size), str(min_size)])
		overflow_count += _check_bounds(label, screen_rect, overflow_details, "label")
	var button_nodes: Array = _screen.find_children("*", "Button", true, false)
	for node in button_nodes:
		var button:= node as Button
		if button == null or not button.is_visible_in_tree() or button.text.strip_edges().is_empty(): continue
		buttons += 1
		var fs:= button.get_theme_font_size("font_size")
		var screen_px:= float(fs) * visual_scale
		var design:= float(fs) / maxf(scale_factor, 0.001)
		_append_metric(all_sizes, body_sizes, title_sizes, screen_px, design)
		if screen_px < 12.0:
			below12.append({"text": _clip_text(button.text), "px": screen_px, "design": design, "kind": "button", "node": str(button.name)})
		if screen_px < 14.0: below14_count += 1
		small_font_entries.append({"text": _clip_text(button.text), "px": screen_px, "kind": "button", "node": str(button.name), "font": fs})
		var min_size:= button.get_combined_minimum_size()
		if button.size.x + 0.5 < min_size.x or button.size.y + 0.5 < min_size.y:
			button_under_min += 1
			overflow_count += 1
			overflow_details.append("button-min '%s' size=%s min=%s" % [_clip_text(button.text), str(button.size), str(min_size)])
		var font:= button.get_theme_font("font")
		if font != null:
			var inner:= button.size.x - _horizontal_padding(button)
			if button.autowrap_mode != TextServer.AUTOWRAP_OFF:
				if inner > 0.0:
					var wrapped:= font.get_multiline_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, inner, fs)
					if wrapped.x > inner + 1.0 or wrapped.y > button.size.y + 1.0:
						overflow_count += 1
						overflow_details.append("button-wrap '%s' wrapped=%s inner=%.1f size=%s" % [_clip_text(button.text), str(wrapped), inner, str(button.size)])
				else:
					overflow_count += 1
					overflow_details.append("button-wrap-zero '%s' inner=%.1f size=%s" % [_clip_text(button.text), inner, str(button.size)])
			else:
				var text_width:= font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				if text_width > inner + 1.0:
					overflow_count += 1
					overflow_details.append("button-text '%s' text_w=%.1f inner=%.1f size_w=%.1f" % [_clip_text(button.text), text_width, inner, button.size.x])
		overflow_count += _check_bounds(button, screen_rect, overflow_details, "button")
	# Bounds check all visible Controls (including containers) against screen and scroll viewports.
	for node in _screen.find_children("*", "Control", true, false):
		var control:= node as Control
		if control == null or not control.is_visible_in_tree(): continue
		if control is Label or control is Button: continue
		overflow_count += _check_bounds(control, screen_rect, overflow_details, str(control.name))
	var actions:= _check_actions(mode)
	var sorted_all:= _sorted(all_sizes)
	var sorted_body:= _sorted(body_sizes)
	var sorted_title:= _sorted(title_sizes)
	var min_px:= sorted_all[0] if not sorted_all.is_empty() else 0.0
	var body_min:= sorted_body[0] if not sorted_body.is_empty() else 0.0
	var body_med:= _median(sorted_body)
	var body_max:= sorted_body[sorted_body.size() - 1] if not sorted_body.is_empty() else 0.0
	var title_min:= sorted_title[0] if not sorted_title.is_empty() else 0.0
	var title_med:= _median(sorted_title)
	var title_max:= sorted_title[sorted_title.size() - 1] if not sorted_title.is_empty() else 0.0
	var clipped:= clipped_labels
	_totals.scenarios += 1
	_totals.clipped += clipped
	_totals.overflow += overflow_count
	_totals.below12 += below12.size()
	print("RESULT host=%dx%d mode=%s locale=%s s=%.4f logical=%dx%d ui_scale=%.3f native=%s labels=%d buttons=%d min_screen_font=%.2f body_min=%.2f body_median=%.2f body_max=%.2f title_min=%.2f title_median=%.2f title_max=%.2f below12=%d below14=%d clipped=%d overflow=%d button_under_min=%d actions=%s" % [
		host.x, host.y, mode, locale, (s if not phone_mode else visual_scale), int(round(logical.x)), int(round(logical.y)), scale_factor, str(bool(_screen.get_meta("desktop_native_layout", false))), labels, buttons,
		min_px, body_min, body_med, body_max, title_min, title_med, title_max, below12.size(), below14_count, clipped, overflow_count, button_under_min, actions])
	if _details:
		for detail in clipped_details: print("CLIPPED ", detail)
		for detail in overflow_details: print("OVERFLOW ", detail)
		below12.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.px) < float(b.px))
		var limit:= mini(below12.size(), 40)
		for i in range(limit):
			var item: Dictionary = below12[i]
			print("UNDER12 kind=%s node=%s px=%.2f design=%.1f text='%s'" % [str(item.kind), str(item.node), float(item.px), float(item.design), str(item.text)])
		if below12.size() > limit:
			print("UNDER12 ... %d more" % (below12.size() - limit))
		if _screen.get("_card") != null:
			var card: Variant = _screen.get("_card")
			var card_scale: Variant = card.get("ui_scale")
			print("CARD compact=%s ui_scale=%s" % [str(card.get("compact")), str(card_scale)])

func _append_metric(all_sizes: Array[float], body_sizes: Array[float], title_sizes: Array[float], px: float, design: float) -> void:
	all_sizes.append(px)
	if design >= 19.0:
		title_sizes.append(px)
	else:
		body_sizes.append(px)

func _check_bounds(control: Control, screen_rect: Rect2, details: Array[String], kind: String) -> int:
	var count:= 0
	var rect:= control.get_global_rect()
	if rect.position.x < screen_rect.position.x - 1.0 or rect.end.x > screen_rect.end.x + 1.0:
		details.append("%s-h '%s' rect=%s screen=%s" % [kind, str(control.name), str(rect), str(screen_rect)])
		count += 1
	var scroll:= _scroll_ancestor(control)
	if scroll != null:
		var scroll_rect:= scroll.get_global_rect()
		if rect.position.x < scroll_rect.position.x - 1.0 or rect.end.x > scroll_rect.end.x + 1.0:
			details.append("%s-scroll-h '%s' rect=%s scroll=%s" % [kind, str(control.name), str(rect), str(scroll_rect)])
			count += 1
	else:
		if rect.position.y < screen_rect.position.y - 1.0 or rect.end.y > screen_rect.end.y + 1.0:
			details.append("%s-v '%s' rect=%s screen=%s" % [kind, str(control.name), str(rect), str(screen_rect)])
			count += 1
	return count

func _scroll_ancestor(control: Control) -> ScrollContainer:
	var current:= control.get_parent()
	while current != null:
		if current is ScrollContainer: return current as ScrollContainer
		current = current.get_parent()
	return null

func _check_actions(mode: String) -> String:
	var expected: Array[String] = []
	match mode:
		"hub": expected = ["StartShift_orientation_lobby"]
		"inspection": expected = ["SendSafe", "Report", "FlipParcel", "Tool_scan", "Tool_weight", "Tool_wrap"]
		"result": expected = ["NextPackage"]
		"summary": expected = ["ReplayShift", "ShiftList"]
	var missing: Array[String] = []
	var zero: Array[String] = []
	for tag in expected:
		var node:= _screen.find_child(tag, true, false)
		if not (node is Button) or not node.is_visible_in_tree():
			missing.append(tag)
			continue
		var button:= node as Button
		if button.size.x <= 0.0 or button.size.y <= 0.0: zero.append(tag)
	if missing.is_empty() and zero.is_empty(): return "ok"
	return "missing:%s zero:%s" % [",".join(missing), ",".join(zero)]

func _horizontal_padding(button: Button) -> float:
	var style:= button.get_theme_stylebox("normal")
	if style == null: return 0.0
	return style.get_minimum_size().x

func _clip_text(value: String) -> String:
	var single:= value.replace("\n", " ").replace("\r", " ")
	if single.length() > 40: return single.substr(0, 40) + "…"
	return single

func _sorted(values: Array[float]) -> Array[float]:
	var copy:= values.duplicate()
	copy.sort()
	return copy

func _median(values: Array[float]) -> float:
	if values.is_empty(): return 0.0
	var count:= values.size()
	if count % 2 == 1: return values[count / 2]
	return (values[count / 2 - 1] + values[count / 2]) * 0.5

func frames(count: int) -> void:
	for _i in range(count): await process_frame
