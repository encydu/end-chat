class_name UserPaths














const SCRIPT_SUFFIX: = "-script"

static func is_script_run() -> bool:
	return OS.get_cmdline_args().has("--script")



static func file(name: String) -> String:
	if not is_script_run():
		return "user://%s" % name
	var dot: = name.rfind(".")
	if dot <= 0:
		return "user://%s%s" % [name, SCRIPT_SUFFIX]
	return "user://%s%s%s" % [name.substr(0, dot), SCRIPT_SUFFIX, name.substr(dot)]

static func directory(name: String) -> String:
	return "user://%s%s" % [name, SCRIPT_SUFFIX] if is_script_run() else "user://%s" % name






const ENGINE_DIRECTORIES: = ["logs", "shader_cache", "objectdb_snapshots", "vulkan"]













static func wipe() -> int:
	var directory: = DirAccess.open("user://")
	if directory == null: return 0
	var removed: = 0
	for name in directory.get_files():
		if not _is_ours(name): continue
		if directory.remove(name) == OK: removed += 1
	for name in directory.get_directories():
		if ENGINE_DIRECTORIES.has(name) or not _is_ours(name): continue
		if remove_tree("user://".path_join(name)): removed += 1
	return removed



static func _is_ours(name: String) -> bool:
	return name.contains(SCRIPT_SUFFIX) if is_script_run() else true


static func remove_tree(path: String) -> bool:
	var directory: = DirAccess.open(path)
	if directory == null: return false
	for name in directory.get_files():
		directory.remove(name)
	for name in directory.get_directories():
		remove_tree(path.path_join(name))
	return DirAccess.remove_absolute(path) == OK
