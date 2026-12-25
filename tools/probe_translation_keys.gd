extends SceneTree

## Translation key coverage probe (headless).
##
##   godot --headless --path <worktree> --script res://tools/probe_translation_keys.gd
##
## Scans src/**/*.gd for literal, fully-qualified UI keys passed to the text
## helpers (ui_text / _t / _text / tr_os / translate) and checks that every key
## exists, is non-empty, and keeps the same %s/%d placeholders in all five UI
## locale files under translations/. Keys built at runtime from a prefix
## (e.g. "story_tree.kind_%s") are checked by their static prefix callers.

const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const UiPreferencesScript = preload("res://src/services/ui_preferences.gd")

const LOCALES := ["en", "id", "es", "fr", "pt_br"]
const SRC_ROOT := "res://src"
const TRANSLATIONS_ROOT := "res://translations"
const KEY_CALL := "(?m)\\b(?:ui_text|_t|_text|tr_os|translate)\\(\\s*\"([a-z][a-z0-9_]*(?:\\.[a-z0-9_]+)+)\""

var _checks := 0
var _failures: Array[String] = []

func _initialize() -> void:
	var keys: Dictionary = {}  # key -> first file that uses it
	_collect_keys(SRC_ROOT, keys)

	var tables: Dictionary = {}
	for locale in LOCALES:
		tables[locale] = _load_locale(locale)

	var missing: Array[String] = []
	for key in keys.keys():
		for locale in LOCALES:
			var table: Dictionary = tables[locale]
			if not table.has(key) or str(table.get(key, "")).strip_edges().is_empty():
				missing.append("%s [%s] <- %s" % [str(key), locale, str(keys[key])])
		_check_placeholders(key, tables)

	missing.sort()
	print("literal_keys=%d locales=%d missing_entries=%d" % [keys.size(), LOCALES.size(), missing.size()])
	for entry in missing:
		print("MISSING " + entry)
	_check(missing.is_empty(), "every literal UI key exists in all %d locales (%d missing entries)" % [LOCALES.size(), missing.size()])
	_check_runtime_lookup(keys, tables)

	print("== RESULT ==")
	print("checks=%d failures=%d" % [_checks, _failures.size()])
	for failure in _failures:
		print("FAIL: " + failure)
	print("TRANSLATION KEYS PROBE: " + ("PASS" if _failures.is_empty() else "FAIL"))
	quit(0 if _failures.is_empty() else 1)

func _collect_keys(dir_path: String, keys: Dictionary) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for name in dir.get_files():
		if name.get_extension() == "gd":
			_scan_file(dir_path.path_join(name), keys)
	for sub in dir.get_directories():
		_collect_keys(dir_path.path_join(sub), keys)

func _scan_file(path: String, keys: Dictionary) -> void:
	var text := FileAccess.get_file_as_string(path)
	var regex := RegEx.create_from_string(KEY_CALL)
	for found in regex.search_all(text):
		var key := found.get_string(1)
		if not keys.has(key):
			keys[key] = path.trim_prefix("res://")

func _load_locale(locale: String) -> Dictionary:
	var path := TRANSLATIONS_ROOT.path_join("%s.json" % locale)
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	var table: Variant = (parsed as Dictionary).get("ui", {}) if parsed is Dictionary else {}
	_check(table is Dictionary and not (table as Dictionary).is_empty(), "%s.json has a non-empty ui table" % locale)
	return table if table is Dictionary else {}

func _check_placeholders(key: String, tables: Dictionary) -> void:
	var reference := _placeholder_signature(str((tables["en"] as Dictionary).get(key, "")))
	for locale in LOCALES:
		if locale == "en":
			continue
		var table: Dictionary = tables[locale]
		if not table.has(key):
			continue  # already reported as missing
		var signature := _placeholder_signature(str(table.get(key, "")))
		_check(signature == reference, "%s [%s] keeps placeholders of en (%s vs %s)" % [key, locale, signature, reference])

func _placeholder_signature(text: String) -> String:
	var regex := RegEx.create_from_string("%(?:s|d|02d|\\.[0-9]+f)")
	var tokens: Array[String] = []
	for found in regex.search_all(text):
		tokens.append(found.get_string(0))
	return ",".join(tokens)

func _check_runtime_lookup(keys: Dictionary, tables: Dictionary) -> void:
	var previous := UiPreferencesScript.get_language_id()
	for locale in LOCALES:
		var table: Dictionary = tables[locale]
		UiPreferencesScript.set_language_id(locale)
		for key in keys.keys():
			if not table.has(key):
				continue  # already reported as missing
			var expected := str(table[key])
			var got := TextCatalogScript.ui_text(str(key), "__probe_missing__")
			if got != expected:
				_check(false, "ui_text(%s) in %s resolves to the locale entry" % [str(key), locale])
			else:
				_check(true, "ui_text resolves")
	UiPreferencesScript.set_language_id(previous)

func _check(condition: bool, description: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(description)
