class_name BugReport
extends Node

# Laporan bug lokal: ditulis ke user://reports/ tanpa server.

const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const GameJournalScript = preload("res://src/services/game_journal.gd")
const UiPreferencesScript = preload("res://src/services/ui_preferences.gd")
const DisplayModeScript = preload("res://src/services/display_mode.gd")

const TEXT_MAX:= 2000
const SESSIONS_SENT:= 4
const LOG_EACH_MAX:= 500000
const LOG_TOTAL_MAX:= 1500000
const SEVERITIES:= ["blocking", "major", "minor", "suggestion"]
const WEBHOOK_FILE:= "res://content/bug_report_webhook.local.json"
const WEBHOOK_ENV:= "ENDCHAT_WEBHOOK_URL"
const HTTP_TIMEOUT:= 25.0
const DISCORD_CONTENT_MAX:= 1900

signal finished(ok: bool, message: String, report_id: String)

var sending:= false
var last_id:= ""
var _http: HTTPRequest
var _pending_id:= ""
var _pending_path:= ""
var _pending_severity:= ""

static func webhook_url() -> String:
	var url:= ""
	if FileAccess.file_exists(WEBHOOK_FILE):
		url = FileAccess.get_file_as_string(WEBHOOK_FILE).strip_edges()
	if url.is_empty():
		url = OS.get_environment(WEBHOOK_ENV).strip_edges()
	return url

static func severity_label(severity: String) -> String:
	match severity:
		"blocking": return TextCatalogScript.ui_text("report.sev_blocking", "I can't play anymore")
		"major": return TextCatalogScript.ui_text("report.sev_major", "Annoying")
		"minor": return TextCatalogScript.ui_text("report.sev_minor", "Minor")
		_: return TextCatalogScript.ui_text("report.sev_suggestion", "Suggestion")

static func reports_dir() -> String:
	return UserPaths.directory("reports")

static func context() -> Dictionary:
	var ctx:= {
		"version": str(ProjectSettings.get_setting("application/config/version", "0")),
		"platform": OS.get_name(),
		"language": UiPreferencesScript.get_language_id(),
		"mode": "phone" if DisplayModeScript.is_phone() else "desktop",
		"channel": "playtest" if (OS.has_feature("playtest") or OS.has_feature("debug") or OS.has_feature("editor")) else "release",
	}
	if Engine.has_meta("ec_story_engine"):
		var engine = Engine.get_meta("ec_story_engine")
		if engine != null:
			ctx["story_day"] = int(engine.day)
			ctx["story_day_id"] = str(engine.day_id)
			ctx["story_time"] = str(engine.clock)
			ctx["threads"] = engine.unlocked_threads.duplicate()
	return ctx

static func journals() -> Array:
	var out: Array = []
	var loop:= Engine.get_main_loop() as SceneTree
	var node: Node = loop.root.get_node_or_null("GameJournal") if loop != null and loop.root != null else null
	var current:= ""
	if node != null and node.has_method("text"):
		current = str(node.call("text"))
	elif FileAccess.file_exists(GameJournalScript.path()):
		current = FileAccess.get_file_as_string(GameJournalScript.path())
	var first:= _tail(current, LOG_EACH_MAX)
	out.append({"name": "session-en-cours.txt", "text": first})
	var budget: int = LOG_TOTAL_MAX - first.length()
	for session in GameJournalScript.session_paths().slice(0, SESSIONS_SENT - 1):
		if budget <= 0:
			break
		var text:= _tail(FileAccess.get_file_as_string(session), mini(LOG_EACH_MAX, budget))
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

func send(text: String, severity: String) -> void:
	if sending:
		return
	var body_text:= text.strip_edges()
	if body_text.length() < 10:
		finished.emit.call_deferred(false, TextCatalogScript.ui_text("report.err_short", "Describe a bit more what happened (at least 10 characters)."), "")
		return
	if not SEVERITIES.has(severity):
		severity = "minor"
	sending = true
	var payload:= context()
	payload["text"] = body_text.left(TEXT_MAX)
	payload["severity"] = severity
	payload["logs"] = journals()
	DirAccess.make_dir_recursive_absolute(reports_dir())
	var stamp:= Time.get_datetime_string_from_system().replace(":", "-").replace("T", "-")
	var report_id:= "local-%s" % stamp
	var path:= reports_dir().path_join(report_id + ".json")
	var raw_json:= JSON.stringify(payload, "  ")
	var file:= FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		sending = false
		finished.emit(false, TextCatalogScript.ui_text("report.err_unreachable", "Server unreachable. Try again in a moment."), "")
		return
	file.store_string(raw_json)
	file.close()
	last_id = report_id
	GameJournalScript.write("report", "report saved", {"id": last_id, "severity": severity})
	var url:= webhook_url()
	if url.is_empty():
		sending = false
		finished.emit(true, TextCatalogScript.ui_text("report.sent_local", "Webhook is not configured — the report is saved locally: %s") % path, report_id)
		return
	_pending_id = report_id
	_pending_path = path
	_pending_severity = severity
	if not _ensure_http():
		sending = false
		finished.emit(false, TextCatalogScript.ui_text("report.err_saved_local", "Couldn't reach the server. The report is saved locally: %s") % path, report_id)
		return
	var content:= _discord_content(payload, body_text)
	var boundary:= "----ENDCHAT%s" % str(Time.get_ticks_usec())
	var body:= ""
	body += "--%s\r\n" % boundary
	body += "Content-Disposition: form-data; name=\"payload_json\"\r\n"
	body += "Content-Type: application/json\r\n\r\n"
	body += JSON.stringify({"username": "END CHAT Reports", "content": content})
	body += "\r\n--%s\r\n" % boundary
	body += "Content-Disposition: form-data; name=\"files[0]\"; filename=\"%s.json\"\r\n" % report_id
	body += "Content-Type: application/json\r\n\r\n"
	body += raw_json
	body += "\r\n--%s--\r\n" % boundary
	var headers:= ["Content-Type: multipart/form-data; boundary=" + boundary]
	var err:= _http.request(url, headers, HTTPClient.METHOD_POST, body)
	if err != OK:
		sending = false
		finished.emit(false, TextCatalogScript.ui_text("report.err_saved_local", "Couldn't reach the server. The report is saved locally: %s") % path, report_id)

func _ensure_http() -> bool:
	if _http != null and is_instance_valid(_http):
		return true
	if not is_inside_tree():
		return false
	_http = HTTPRequest.new()
	_http.name = "WebhookRequest"
	_http.timeout = HTTP_TIMEOUT
	add_child(_http)
	_http.request_completed.connect(_on_webhook_completed)
	return true

func _discord_content(payload: Dictionary, body_text: String) -> String:
	var level:= str(payload.get("severity", "minor"))
	var content:= "**END CHAT report** · `%s` · %s\n" % [level, str(payload.get("version", "?"))]
	content += "%s · %s · %s · %s\n\n" % [str(payload.get("platform", "?")), str(payload.get("language", "?")), str(payload.get("mode", "?")), str(payload.get("channel", "?"))]
	if payload.has("story_day"):
		content += "Day %s (%s) · %s\n\n" % [str(payload.get("story_day", 1)), str(payload.get("story_day_id", "")), str(payload.get("story_time", ""))]
	content += body_text.left(DISCORD_CONTENT_MAX - content.length())
	if content.length() > DISCORD_CONTENT_MAX:
		content = content.left(DISCORD_CONTENT_MAX)
	return content

func _on_webhook_completed(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	sending = false
	var id:= _pending_id
	var ok:= result == HTTPRequest.RESULT_SUCCESS and response_code in [200, 204]
	if ok:
		last_id = id
		GameJournalScript.write("report", "report sent", {"id": id, "severity": _pending_severity})
		finished.emit(true, TextCatalogScript.ui_text("report.sent", "Sent, thank you! Reference %s — the team has your journal.") % id, id)
		return
	GameJournalScript.write("report", "report webhook failed", {
		"id": id, "code": response_code, "result": result, "severity": _pending_severity})
	finished.emit(false, TextCatalogScript.ui_text("report.err_saved_local", "Couldn't reach the server. The report is saved locally: %s") % _pending_path, id)
