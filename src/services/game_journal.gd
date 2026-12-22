extends Node





















const MAX_ENTRIES: = 4000




const FILE_NAME: = "journal.txt"
const SESSION_PREFIX: = "session-"
const SESSIONS_KEPT: = 12

var enabled: = true

var _lines: Array[String] = []
var _file: FileAccess
var _broken: = false
var _started_at: = 0

static func directory() -> String:
	return UserPaths.directory("journal")

static func path() -> String:
	return directory().path_join(FILE_NAME)


static func session_paths() -> Array[String]:
	var out: Array[String] = []
	var handle: = DirAccess.open(directory())
	if handle == null:
		return out
	for name in handle.get_files():
		if name.begins_with(SESSION_PREFIX) and name.ends_with(".txt"):
			out.append(directory().path_join(name))
	out.sort()
	out.reverse()
	return out


static func previous_path() -> String:
	var sessions: = session_paths()
	return sessions[0] if not sessions.is_empty() else ""

func _ready() -> void :
	name = "GameJournal"
	_started_at = Time.get_ticks_msec()
	_open()
	_write_header()



func _exit_tree() -> void :
	archive_session()






static func write(category: String, message: String, data: Dictionary = {}) -> void :
	var loop: = Engine.get_main_loop() as SceneTree
	if loop == null or loop.root == null:
		return
	var node: = loop.root.get_node_or_null("GameJournal")
	if node != null:
		node.note(category, message, data)

static func write_problem(category: String, message: String, data: Dictionary = {}) -> void :
	write(category, "⚠ " + message, data)



func note(category: String, message: String, data: Dictionary = {}) -> void :
	if not enabled:
		return
	var line: = "%s  %-9s %s" % [_stamp(), category.to_upper(), message]
	if not data.is_empty():
		var bits: Array[String] = []
		for key in data:
			bits.append("%s=%s" % [str(key), _short(data[key])])
		line += "  {%s}" % ", ".join(bits)
	_lines.append(line)
	if _lines.size() > MAX_ENTRIES:
		_lines = _lines.slice(_lines.size() - MAX_ENTRIES)
	_append(line)


func problem(category: String, message: String, data: Dictionary = {}) -> void :
	note(category, "⚠ " + message, data)

func lines() -> Array[String]:
	return _lines.duplicate()

func text() -> String:
	return "\n".join(_lines)



func _open() -> void :
	if _broken:
		return
	var folder: = directory()
	DirAccess.make_dir_recursive_absolute(folder)




	if FileAccess.file_exists(path()):
		_archive_file(path())
	_file = FileAccess.open(path(), FileAccess.WRITE)
	if _file == null:
		_broken = true
		return



func archive_session() -> void :
	if _file != null:
		_file.close()
		_file = null
	if FileAccess.file_exists(path()):
		_archive_file(path())



static func _archive_file(source: String) -> void :
	var modified: = FileAccess.get_modified_time(source)
	var when : = Time.get_datetime_dict_from_unix_time(modified if modified > 0 else int(Time.get_unix_time_from_system()))
	var base: = "%s%04d%02d%02d-%02d%02d%02d" % [SESSION_PREFIX, when .year, when .month, when .day, when .hour, when .minute, when .second]
	var target: = directory().path_join(base + ".txt")
	var n: = 2
	while FileAccess.file_exists(target):
		target = directory().path_join("%s-%d.txt" % [base, n])
		n += 1
	if DirAccess.rename_absolute(source, target) != OK:
		DirAccess.remove_absolute(source)
		return
	var sessions: = session_paths()
	for index in range(SESSIONS_KEPT, sessions.size()):
		DirAccess.remove_absolute(sessions[index])

func _append(line: String) -> void :
	if _file == null or _broken:
		return
	_file.store_line(line)



	_file.flush()

func _write_header() -> void :
	var version: = str(ProjectSettings.get_setting("application/config/version", "?"))
	note("session", "──────── nouvelle session ────────")
	note("session", "END CHAT", {
		"version": version, 
		"system": OS.get_name(), 
		"model": OS.get_model_name(), 
		"langue": TranslationServer.get_locale(), 
		"debug": OS.is_debug_build(), 
	})





func _stamp() -> String:
	var ms: = Time.get_ticks_msec() - _started_at
	return "[%02d:%02d:%02d.%03d]" % [ms / 3600000, (ms / 60000) % 60, (ms / 1000) % 60, ms % 1000]

func _short(value: Variant) -> String:
	var out: = str(value)
	if out.length() > 140:
		out = out.substr(0, 137) + "…"
	return out.replace("\n", "⏎")





func export_file() -> String:
	var folder: = directory()
	DirAccess.make_dir_recursive_absolute(folder)
	var stamp: = Time.get_datetime_string_from_system(false, true).replace(":", "-").replace(" ", "_")
	var destination: = folder.path_join("journal-%s.txt" % stamp)
	var out: = FileAccess.open(destination, FileAccess.WRITE)
	if out == null:
		return ""


	var sessions: = session_paths().slice(0, 3)
	sessions.reverse()
	for session in sessions:
		out.store_line("════════ session %s ════════" % session.get_file().trim_prefix(SESSION_PREFIX).trim_suffix(".txt"))
		out.store_string(FileAccess.get_file_as_string(session))
		out.store_line("")
	out.store_line("════════ session en cours ════════")
	out.store_string(text())
	out.store_line("")
	out.close()
	return ProjectSettings.globalize_path(destination)




func reveal() -> bool:
	if OS.has_feature("mobile"):
		return false
	var folder: = ProjectSettings.globalize_path(directory())
	OS.shell_open("file://" + folder)
	return true

func copy_to_clipboard() -> void :
	DisplayServer.clipboard_set(text())
