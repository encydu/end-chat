extends SceneTree

## B0 probe — root stretch policy (option A) for desktop vs phone.
##
## Runs the real main.tscn windowed (needs a real display for screenshots) with an
## isolated --script profile and measures the root window stretch, shell geometry,
## window content scale and effective font pixels for a set of app windows.
##
## Stretch modes:
##   --stretch=policy  : code under test (UiMode.apply_root_stretch()).
##   --stretch=project : baseline emulation of the pre-B0 code, which never touched
##                       content_scale and therefore ran on the project.godot defaults
##                       (canvas_items / 1600x1000 / expand). The probe re-applies those
##                       project values right after main._ready() and before layout.
##
## Profile:
##   default      : wipe user:// (script-only files) and write a complete profile
##                  (mode/resolution from --mode/--w/--h).
##   --no-wipe    : keep the existing script profile (restart / persisted-mode test).
##   --switch=phone|desktop : after the first measurement, call UiMode.set_mode() live
##                  (same call the Settings toggle triggers) and measure the result.
##
## Output: JSON written to --out=<file>; optional PNG screenshots to --shots=<dir>.

const DisplayScript = preload("res://src/infrastructure/display_preferences.gd")
const ProfileScript = preload("res://src/infrastructure/onboarding_state.gd")
const PrefsScript = preload("res://src/services/ui_preferences.gd")
const UserPathsScript = preload("res://src/core/user_paths.gd")
const UiModeScript = preload("res://src/onboarding/ui_mode.gd")

var out_path:= ""
var shots_dir:= ""
var label:= ""
var want_w:= 1320
var want_h:= 960
var mode:= "desktop"
var stretch:= "policy"
var wipe:= true
var switch_to:= ""
var extra_frames:= 0
var apps: Array = []
var shot_label:= ""

var game: Control
var report:= {"cases": []}

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out_path = arg.get_slice("=", 1)
		elif arg.begins_with("--shots="): shots_dir = arg.get_slice("=", 1)
		elif arg.begins_with("--label="): label = arg.get_slice("=", 1)
		elif arg.begins_with("--w="): want_w = int(arg.get_slice("=", 1))
		elif arg.begins_with("--h="): want_h = int(arg.get_slice("=", 1))
		elif arg.begins_with("--mode="): mode = arg.get_slice("=", 1)
		elif arg.begins_with("--stretch="): stretch = arg.get_slice("=", 1)
		elif arg == "--no-wipe": wipe = false
		elif arg.begins_with("--switch="): switch_to = arg.get_slice("=", 1)
		elif arg.begins_with("--extra-frames="): extra_frames = int(arg.get_slice("=", 1))
		elif arg.begins_with("--apps="): apps = Array(arg.get_slice("=", 1).split(",", false))
		elif arg.begins_with("--shot="): shot_label = arg.get_slice("=", 1)
	call_deferred("_run")

func frames(count: int) -> void:
	for _i in range(count): await process_frame

func _stretch_name(mode_value: int) -> String:
	match mode_value:
		Window.CONTENT_SCALE_MODE_DISABLED: return "disabled"
		Window.CONTENT_SCALE_MODE_CANVAS_ITEMS: return "canvas_items"
		Window.CONTENT_SCALE_MODE_VIEWPORT: return "viewport"
	return "unknown(%d)" % mode_value

func _aspect_name(value: int) -> String:
	match value:
		Window.CONTENT_SCALE_ASPECT_IGNORE: return "ignore"
		Window.CONTENT_SCALE_ASPECT_KEEP: return "keep"
		Window.CONTENT_SCALE_ASPECT_KEEP_WIDTH: return "keep_width"
		Window.CONTENT_SCALE_ASPECT_KEEP_HEIGHT: return "keep_height"
		Window.CONTENT_SCALE_ASPECT_EXPAND: return "expand"
	return "unknown(%d)" % value

func _apply_project_stretch() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(
		int(ProjectSettings.get_setting("display/window/size/viewport_width", 1600)),
		int(ProjectSettings.get_setting("display/window/size/viewport_height", 1000)))
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.content_scale_factor = 1.0

func _root_state() -> Dictionary:
	return {
		"window_size": [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y],
		"root_size": [root.size.x, root.size.y],
		"content_scale_mode": _stretch_name(root.content_scale_mode),
		"content_scale_size": [root.content_scale_size.x, root.content_scale_size.y],
		"content_scale_aspect": _aspect_name(root.content_scale_aspect),
		"content_scale_factor": root.content_scale_factor,
		"stretch_scale": snappedf(root.get_stretch_transform().get_scale().x, 0.0001),
		"final_scale": snappedf(root.get_final_transform().get_scale().x, 0.0001),
		"visible_rect": [snappedf(root.get_visible_rect().size.x, 0.01), snappedf(root.get_visible_rect().size.y, 0.01)],
	}

func _text_samples(view: Node) -> Array:
	var samples: Array = []
	var stack: Array = [view]
	while not stack.is_empty() and samples.size() < 12:
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		var text:= ""
		if node is Label:
			text = (node as Label).text
		elif node is Button:
			text = (node as Button).text
		if text.strip_edges().is_empty():
			continue
		var control:= node as Control
		if control == null or not control.is_visible_in_tree():
			continue
		var fs:= control.get_theme_font_size("font_size")
		var canvas_scale:= control.get_global_transform_with_canvas().get_scale().x
		var local_scale:= control.get_global_transform().get_scale().x
		samples.append({
			"text": text.strip_edges().substr(0, 28),
			"fs": fs,
			"node_scale": snappedf(local_scale, 0.0001),
			"canvas_scale": snappedf(canvas_scale, 0.0001),
			"eff_px_canvas": snappedf(float(fs) * canvas_scale, 0.01),
			"eff_px_stretch": snappedf(float(fs) * local_scale * root.get_stretch_transform().get_scale().x, 0.01),
		})
	return samples

func _shell_class(shell: Variant) -> String:
	if shell == null or not is_instance_valid(shell):
		return ""
	if shell is OsDesktopShell:
		return "OsDesktopShell"
	if shell is PhoneShell:
		return "PhoneShell"
	return str(shell.get_class())

func _measure_game_layer(layer: String, case: Dictionary) -> void:
	var shell: Variant = game.shell
	var info:= {
		"layer": layer,
		"root": _root_state(),
		"ui_mode_get_mode": UiModeScript.get_mode(),
		"ui_mode_native_desktop": UiModeScript.uses_native_desktop_pixels(),
		"shell_class": _shell_class(shell),
		"shell_size": [snappedf((shell as Control).size.x, 0.01), snappedf((shell as Control).size.y, 0.01)] if shell is Control else [],
	}
	if shell is OsDesktopShell:
		var desk:= shell as OsDesktopShell
		info["work_area"] = [desk.window_manager.work_area.position.x, desk.window_manager.work_area.position.y, desk.window_manager.work_area.size.x, desk.window_manager.work_area.size.y]
		info["top_height"] = DesktopAppearanceSettings.top_height()
		info["title_height"] = DesktopAppearanceSettings.title_height()
		info["dock_reserve"] = DesktopAppearanceSettings.dock_reserve()
	if shell is PhoneShell:
		var phone_shell:= shell as PhoneShell
		info["phone_device_rect"] = [phone_shell._device_rect.position.x, phone_shell._device_rect.position.y, phone_shell._device_rect.size.x, phone_shell._device_rect.size.y] if "_device_rect" in phone_shell else []
	case["layers"].append(info)

func _measure_app(app_id: String, layer: String) -> Dictionary:
	var view: Variant = game.app_views.get(app_id)
	var info:= {"app": app_id, "layer": layer, "opened": view != null}
	var shell: Variant = game.shell
	if view is Control and is_instance_valid(view):
		var control:= view as Control
		info["view_size"] = [snappedf(control.size.x, 0.01), snappedf(control.size.y, 0.01)]
		info["view_min"] = [snappedf(control.get_combined_minimum_size().x, 0.01), snappedf(control.get_combined_minimum_size().y, 0.01)]
		info["view_global_scale"] = snappedf(control.get_global_transform().get_scale().x, 0.0001)
		info["view_canvas_scale"] = snappedf(control.get_global_transform_with_canvas().get_scale().x, 0.0001)
		info["text_samples"] = _text_samples(control)
	if shell is OsDesktopShell:
		var win: OsWindow = (shell as OsDesktopShell).window_manager.get_app_window(app_id)
		if win != null:
			var frame_rect:= win.get_frame_rect()
			info["window_rect"] = [snappedf(frame_rect.position.x, 0.01), snappedf(frame_rect.position.y, 0.01), snappedf(frame_rect.size.x, 0.01), snappedf(frame_rect.size.y, 0.01)]
			info["host_size"] = [snappedf(win._content_host.size.x, 0.01), snappedf(win._content_host.size.y, 0.01)]
			info["slot_scale"] = snappedf(win._screen_slot.scale.x, 0.0001)
			info["slot_size"] = [snappedf(win._screen_slot.size.x, 0.01), snappedf(win._screen_slot.size.y, 0.01)]
			info["native_layout"] = bool(win._screen.get_meta("desktop_native_layout", false)) if win._screen != null else false
			info["min_window_size"] = [snappedf(win.min_window_size.x, 0.01), snappedf(win.min_window_size.y, 0.01)]
	return info

func _shot(case: Dictionary, name: String) -> void:
	if shots_dir.is_empty():
		return
	var img: Image = root.get_texture().get_image()
	if img == null:
		case["shots"].append({"name": name, "error": "null image"})
		return
	DirAccess.make_dir_recursive_absolute(shots_dir)
	var path:= shots_dir.path_join(name + ".png")
	var err:= img.save_png(path)
	case["shots"].append({
		"name": name,
		"path": path.replace("\\", "/"),
		"size": [img.get_width(), img.get_height()],
		"save": err,
		"sha256": FileAccess.get_sha256(path) if err == OK else "",
		"bytes": FileAccess.get_file_as_bytes(path).size() if err == OK else 0,
	})

func _open_app(app_id: String) -> void:
	if game.shell == null:
		return
	game._open_app(app_id)
	await frames(10)

func _measure_case(name: String, do_shot: bool) -> Dictionary:
	var case:= {
		"name": name,
		"requested": {"mode": mode, "w": want_w, "h": want_h, "stretch": stretch, "wipe": wipe, "switch_to": switch_to},
		"engine": str(Engine.get_version_info().get("string", "")),
		"user_dir": ProjectSettings.globalize_path("user://"),
		"layers": [],
		"apps": {},
		"shots": [],
	}
	_measure_game_layer("shell", case)
	if do_shot:
		_shot(case, name + "__shell")
	for app_id in apps:
		await _open_app(app_id)
		if not case["apps"].has(app_id):
			case["apps"][app_id] = []
		(case["apps"][app_id] as Array).append(_measure_app(app_id, "after_open"))
		await frames(6)
		if do_shot:
			_shot(case, name + "__" + app_id)
	return case

func _run() -> void:
	if not UserPathsScript.is_script_run():
		print("B0 PROBE requires --script")
		quit(1)
		return
	if wipe:
		_prepare_profile()
	await frames(2)
	if stretch == "project" and mode == "desktop":
		_apply_project_stretch()
	game = load("res://src/main.tscn").instantiate()
	root.add_child(game)
	if stretch == "project" and mode == "desktop":
		# main._ready() applies the B0 policy; the baseline emulation puts the project
		# defaults back before the first layout pass, which is what pre-B0 code did.
		_apply_project_stretch()
	await frames(14)
	game._after_intro(false)
	if is_instance_valid(game._intro_overlay):
		game._intro_overlay.queue_free()
	game._intro_overlay = null
	await frames(10)
	if DisplayServer.window_get_size() != Vector2i(want_w, want_h):
		DisplayServer.window_set_size(Vector2i(want_w, want_h))
		await frames(10)
	if stretch == "project" and mode == "desktop":
		_apply_project_stretch()
		await frames(4)
	if extra_frames > 0:
		await frames(extra_frames)
	var first:= await _measure_case(label if not label.is_empty() else (mode + "_" + str(want_w) + "x" + str(want_h) + "_" + stretch), not shots_dir.is_empty())
	report["cases"].append(first)
	if not switch_to.is_empty():
		UiModeScript.set_mode(switch_to)
		await frames(16)
		mode = switch_to
		if DisplayServer.window_get_size() != Vector2i(want_w, want_h) and switch_to == "desktop":
			await frames(4)
		var switched:= await _measure_case("switch_to_" + switch_to, not shots_dir.is_empty())
		report["cases"].append(switched)
	if not out_path.is_empty():
		DirAccess.make_dir_recursive_absolute(out_path.get_base_dir())
		var file:= FileAccess.open(out_path, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(report, "  "))
	print("B0 PROBE done label=", label, " mode=", mode, " stretch=", stretch, " window=", DisplayServer.window_get_size(), " root=", root.size, " cs=", _stretch_name(root.content_scale_mode), " out=", out_path)
	quit(0)

func _prepare_profile() -> void:
	UserPathsScript.wipe()
	var prefs = DisplayScript.new()
	prefs.set_display(Vector2i(want_w, want_h), false)
	prefs.set_mode(mode)
	var profile = ProfileScript.new()
	profile.language = "id"
	profile.language_selected = true
	profile.age_confirmed = true
	profile.disclaimer_confirmed = true
	profile.first_name = "Inspector"
	profile.last_name = "Preview"
	profile.nova_seen = true
	profile.save_state()
	PrefsScript.set_language_id("id")
	PrefsScript.set_changelog_seen(str(ProjectSettings.get_setting("application/config/version", "")))
