extends SceneTree

const SceneScript = preload("res://src/apps/package_inspector_screen.gd")
const PackageState = preload("res://src/domain/package_shift_state.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")

const SHELL_DESIGN_HEIGHT:= 1920.0
const SHELL_SCALE_MIN:= 0.3
const SHELL_SCALE_MAX:= 0.62
const SHELL_MAX_LOGICAL_WIDTH:= 2200.0

var screen: Control
var phone:= false
var desktop_shell:= false
var host:= Vector2i(1320, 860)
var mode:= "inspection"
var locale:= "id"
var shot:= ""

func _initialize() -> void:
	_mode_from_args()
	call_deferred("_run")

func _mode_from_args() -> void:
	for arg in OS.get_cmdline_user_args():
		for key in ["mode", "locale", "shot", "host", "shell"]:
			if arg.begins_with("--%s=" % key):
				var value:= arg.get_slice("=", 1)
				match key:
					"mode": mode = value
					"locale": locale = value
					"shot": shot = value
					"host": host = _parse_size(value)
					"shell": desktop_shell = value == "desktop"
	if mode.begins_with("desktop"):
		desktop_shell = true
		mode = mode.trim_prefix("desktop_")
		if mode == "desktop": mode = "inspection"
	phone = not desktop_shell and mode.begins_with("phone")
	if desktop_shell:
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		root.size = host
		root.title = "PAKET LOBI — Preview (desktop %dx%d)" % [host.x, host.y]
	elif phone:
		root.content_scale_size = Vector2i(1080, 2144)
		root.size = Vector2i(500, 1000)
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		root.title = "PAKET LOBI — Preview"
	else:
		root.content_scale_size = Vector2i(1600, 1000)
		root.size = Vector2i(1500, 930)
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		root.title = "PAKET LOBI — Preview"

func _parse_size(value: String) -> Vector2i:
	var parts:= value.to_lower().split("x")
	if parts.size() != 2: return Vector2i(1320, 860)
	return Vector2i(maxi(1, int(parts[0])), maxi(1, int(parts[1])))

func _run() -> void:
	PackageState.reset()
	UiPreferences.set_language_id(locale)
	screen = SceneScript.new()
	screen.name = "PreviewScreen"
	if desktop_shell:
		_mount_desktop_shell()
	else:
		screen.size = root.content_scale_size
		root.add_child(screen)
	screen.set_compact_layout(phone)
	if desktop_shell and not DisplayServer.get_name().begins_with("headless"):
		# The OS may have opened the window larger than the requested host size.
		DisplayServer.window_set_size(host)
		root.size = host
	await frames(3)
	mode = mode.trim_prefix("phone_")
	if mode != "hub": await _start_shift()
	if mode in ["inspection", "inspected", "result"]:
		for tool in PackageState.TOOLS: await press("Tool_" + tool)
	if mode == "inspected": await press("FlipParcel")
	if mode == "result":
		await press("Room_412")
		await press("SendSafe")
	if mode == "summary":
		while PackageState.has_active_shift(screen._device()):
			var entry:= PackageState.current_package(screen._device())
			var expected: Dictionary = entry.expected
			await press("Room_" + str(expected.room))
			await press("SendSafe" if str(expected.verdict) == PackageState.SAFE else "Report")
			await press("NextPackage")
	await create_timer(0.5).timeout
	if not shot.is_empty():
		DirAccess.make_dir_recursive_absolute("user://package-inspector-previews")
		var path:= "user://package-inspector-previews/" + shot + ".png"
		var image: Image = root.get_texture().get_image() if root.get_texture() != null else null
		if image != null and desktop_shell:
			# Keep exactly the emulated host area so the PNG is the physical host pixels.
			var crop:= Vector2i(mini(host.x, image.get_width()), mini(host.y, image.get_height()))
			image = image.get_region(Rect2i(Vector2i.ZERO, crop))
		var result:= ERR_UNAVAILABLE if image == null else image.save_png(path)
		print("PREVIEW: ", ProjectSettings.globalize_path(path), " (", result, ")")
		dump_layout()
	quit()

func _mount_desktop_shell() -> void:
	# Emulates os_window._apply_content_scale(): a screen that sets desktop_native_layout
	# renders at content scale 1.0, so design px == physical px.
	var slot:= Control.new()
	slot.name = "DesktopShellSlot"
	root.add_child(slot)
	slot.add_child(screen)
	screen.position = Vector2.ZERO
	var native_layout:= bool(screen.get_meta("desktop_native_layout", false))
	var content_scale:= 1.0 if native_layout else clampf(float(host.y) / SHELL_DESIGN_HEIGHT, SHELL_SCALE_MIN, SHELL_SCALE_MAX)
	var logical:= Vector2(minf(float(host.x) / content_scale, SHELL_MAX_LOGICAL_WIDTH), float(host.y) / content_scale)
	slot.scale = Vector2(content_scale, content_scale)
	slot.size = logical
	slot.position = Vector2((float(host.x) - logical.x * content_scale) * 0.5, 0.0)

func _start_shift() -> void:
	await press("StartShift_orientation_lobby")

func press(tag: String) -> void:
	var node:= screen.find_child(tag, true, false)
	if node is Button and not node.disabled:
		node.emit_signal("pressed")
		await process_frame
	else:
		push_error("Preview action not available: %s" % tag)

func dump_layout() -> void:
	if desktop_shell and screen.get_parent() is Control:
		var parent_control:= screen.get_parent() as Control
		print("HOST ", host, " scale=", parent_control.scale.x, " slot=", parent_control.get_global_rect())
	for node in screen.find_children("PackagePage", "Control", true, false):
		print("PAGE ", node.get_global_rect())
	for tag in ["PackagesTitle", "PackageProgress", "PackageCard", "FlipParcel", "Tool_scan", "SendSafe"]:
		var node:= screen.find_child(tag, true, false)
		if node is Control:
			print("LAYOUT ", tag, " rect=", node.get_global_rect(), " minimum=", node.get_combined_minimum_size())

func frames(count: int) -> void:
	for _i in range(count): await process_frame
