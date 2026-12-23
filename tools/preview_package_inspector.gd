extends SceneTree

const SceneScript = preload("res://src/apps/package_inspector_screen.gd")
const PackageState = preload("res://src/domain/package_shift_state.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")

var screen: Control
var phone:= false
var mode:= "inspection"
var locale:= "id"
var shot:= ""

func _initialize() -> void:
	_mode_from_args()
	call_deferred("_run")

func _mode_from_args() -> void:
	for arg in OS.get_cmdline_user_args():
		for key in ["mode", "locale", "shot"]:
			if arg.begins_with("--%s=" % key):
				var value:= arg.get_slice("=", 1)
				match key:
					"mode": mode = value
					"locale": locale = value
					"shot": shot = value
	phone = mode.begins_with("phone")
	if phone:
		root.content_scale_size = Vector2i(1080, 2144)
		root.size = Vector2i(500, 1000)
	else:
		root.content_scale_size = Vector2i(1600, 1000)
		root.size = Vector2i(1500, 930)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.title = "PAKET LOBI — Preview"

func _run() -> void:
	PackageState.reset()
	UiPreferences.set_language_id(locale)
	screen = SceneScript.new()
	screen.name = "PreviewScreen"
	screen.size = root.content_scale_size
	root.add_child(screen)
	screen.set_compact_layout(phone)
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
		var result:= root.get_texture().get_image().save_png("user://package-inspector-previews/" + shot + ".png")
		print("PREVIEW: ", ProjectSettings.globalize_path("user://package-inspector-previews/" + shot + ".png"), " (", result, ")")
		dump_layout()
	quit()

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
	for node in screen.find_children("PackagePage", "Control", true, false):
		print("PAGE ", node.get_global_rect())
	for tag in ["PackagesTitle", "PackageProgress", "PackageCard", "FlipParcel", "Tool_scan", "SendSafe"]:
		var node:= screen.find_child(tag, true, false)
		if node is Control:
			print("LAYOUT ", tag, " rect=", node.get_global_rect(), " minimum=", node.get_combined_minimum_size())

func frames(count: int) -> void:
	for _i in range(count): await process_frame
