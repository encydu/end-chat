class_name JsonDocument
extends RefCounted




static func read_optional(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file: = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	return JSON.parse_string(file.get_as_text())

static func read(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_error("Missing JSON document: %s" % path)
		return null
	var file: = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Cannot open JSON document: %s" % path)
		return null
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed == null:
		push_error("Invalid JSON document: %s" % path)
	return parsed
