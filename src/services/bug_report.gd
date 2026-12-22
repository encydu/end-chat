class_name BugReport
extends Node

# Laporan bug lokal: ditulis ke user://reports/ tanpa server.

const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const GameJournalScript = preload("res://src/services/game_journal.gd")
const UiPreferencesScript = preload("res://src/services/ui_preferences.gd")
const DisplayModeScript = preload("res://src/services/display_mode.gd")

const TEXT_MAX: = 2000
const SESSIONS_SENT: = 4
const LOG_EACH_MAX: = 500000
const LOG_TOTAL_MAX: = 1500000
const SEVERITIES: = ["blocking", "major", "minor", "suggestion"]

signal finished(ok: bool, message: String, report_id: String)

var sending: = false
var last_id: = ""

static func severity_label(severity: String) -> String:
	match severity:
		"blocking": return TextCatalogScript.ui_text("report.sev_blocking", "I can't play anymore")
		"major": return TextCatalogScript.ui_text("report.sev_major", "Annoying")
		"minor": return TextCatalogScript.ui_text("report.sev_minor", "Minor")
		_: return TextCatalogScript.ui_text("report.sev_suggestion", "Suggestion")

static func reports_dir() -> String:
	return UserPaths.directory("reports")

static func context() -> Dictionary:
	return {
		"version": str(ProjectSettings.get_setting("application/config/version", "0")),
		"platform": OS.get_name(),
		"language": UiPreferencesScript.get_language_id(),
		"mode": "phone" if DisplayModeScript.is_phone() else "desktop",
		"channel": "playtest" if OS.has_feature("playtest") else "release",
	}

static func journals() -> Array:
	var out: Array = []
	var loop: = Engine.get_main_loop() as SceneTree
	var node: Node = loop.root.get_node_or_null("GameJournal") if loop != null and loop.root != null else null
	var current: = ""
	if node != null and node.has_method("text"):
		current = str(node.call("text"))
	elif FileAccess.file_exists(GameJournalScript.path()):
		current = FileAccess.get_file_as_string(GameJournalScript.path())
	var first: = _tail(current, LOG_EACH_MAX)
	out.append({"name": "session-en-cours.txt", "text": first})
	var budget: int = LOG_TOTAL_MAX - first.length()
	for session in GameJournalScript.session_paths().slice(0, SESSIONS_SENT - 1):
		if budget <= 0:
			break
		var text: = _tail(FileAccess.get_file_as_string(session), mini(LOG_EACH_MAX, budget))
		out.append({"name": session.get_file(), "text": text})
		budget -= text.length()
	return out

static func journal_text() -> String:
	var parts: Array[String] = []
	for entry in journals():
		parts.append("════════ %s ════════\n%s" % [str(entry["name"]), str(entry["text"])])
	return "\n".join(parts)

static func _tail(text: String, limit: int) -> String:
	if text.length() <= limit:
		return text
	return "[... start truncated ...]\n" + text.substr(text.length() - limit)

func send(text: String, severity: String) -> void :
	if sending:
		return
	var body_text: = text.strip_edges()
	if body_text.length() < 10:
		finished.emit.call_deferred(false, TextCatalogScript.ui_text("report.err_short", "Describe a bit more what happened (at least 10 characters)."), "")
		return
	if not SEVERITIES.has(severity):
		severity = "minor"
	sending = true
	var payload: = context()
	payload["text"] = body_text.left(TEXT_MAX)
	payload["severity"] = severity
	payload["logs"] = journals()
	DirAccess.make_dir_recursive_absolute(reports_dir())
	var stamp: = Time.get_datetime_string_from_system().replace(":", "-").replace("T", "-")
	var report_id: = "local-%s" % stamp
	var path: = reports_dir().path_join(report_id + ".json")
	var file: = FileAccess.open(path, FileAccess.WRITE)
	sending = false
	if file == null:
		finished.emit(false, TextCatalogScript.ui_text("report.err_unreachable", "Server unreachable. Try again in a moment."), "")
		return
	file.store_string(JSON.stringify(payload, "  "))
	file.close()
	last_id = report_id
	GameJournalScript.write("report", "report saved", {"id": last_id, "severity": severity})
	finished.emit(true, TextCatalogScript.ui_text("report.sent", "Sent, thank you! Reference %s — the team has your journal.") % last_id, last_id)
