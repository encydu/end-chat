extends SceneTree
## Verifies the story source-language decision (Indonesian = source).
##
## Run:
##   Godot --headless --path . --script tools/test_source_language.gd
##
## Exit code 0 = all checks pass, 1 = at least one failure.

const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const UiPreferencesScript = preload("res://src/services/ui_preferences.gd")

var _checks:= 0
var _failures: Array[String] = []
var _previous_language:= ""

func _init() -> void:
	_previous_language = UiPreferencesScript.get_language_id()

	_check(TextCatalogScript.SOURCE_LANGUAGE == "id", "SOURCE_LANGUAGE is \"id\"")
	_check(TextCatalogScript.canonical_language("de") == "en", "unknown locale falls back to \"en\"")
	_check(TextCatalogScript.canonical_language("id") == "id", "locale \"id\" is canonical")

	var source:= "Pesan dari sumber Bahasa Indonesia."
	var sample:= {"sender": "source_language_tester", "body": source}

	_set_language("id")
	_check(TextCatalogScript.content_field(sample, "body") == source, "id locale returns the source as-is")

	for language in ["en", "es", "fr", "pt_br"]:
		_set_language(language)
		_check(TextCatalogScript.content_field(sample, "body") == source,
			"%s locale without body_%s falls back to the ID source" % [language, language])

	var translated_en:= sample.duplicate()
	translated_en["body_en"] = "Message from the Indonesian source."
	_set_language("en")
	_check(TextCatalogScript.content_field(translated_en, "body") == translated_en["body_en"],
		"en locale uses body_en when present")
	_check(TextCatalogScript.content_field(translated_en, "body") != source,
		"en locale does not return the source when body_en is present")

	var translated_fr:= sample.duplicate()
	translated_fr["body_fr"] = "Message depuis la source indonésienne."
	_set_language("fr")
	_check(TextCatalogScript.content_field(translated_fr, "body") == translated_fr["body_fr"],
		"fr locale uses body_fr when present")

	var translated_es:= sample.duplicate()
	translated_es["body_es"] = "Mensaje desde la fuente indonesia."
	_set_language("es")
	_check(TextCatalogScript.content_field(translated_es, "body") == translated_es["body_es"],
		"es locale uses body_es when present")

	var translated_pt:= sample.duplicate()
	translated_pt["body_pt_br"] = "Mensagem da fonte indonésia."
	_set_language("pt_br")
	_check(TextCatalogScript.content_field(translated_pt, "body") == translated_pt["body_pt_br"],
		"pt_br locale uses body_pt_br when present")

	var with_id:= sample.duplicate()
	with_id["body_id"] = "Teks _id tidak dipakai untuk locale sumber."
	_set_language("id")
	_check(TextCatalogScript.content_field(with_id, "body") == source,
		"id locale returns the base source field, not body_id")

	var choice:= {"sender": "source_language_tester", "label": "Bantu"}
	var choice_en:= choice.duplicate()
	choice_en["label_en"] = "Help"
	_set_language("en")
	_check(TextCatalogScript.content_field(choice, "label") == choice["label"],
		"en locale without label_en falls back to the ID source")
	_check(TextCatalogScript.content_field(choice_en, "label") == choice_en["label_en"],
		"en locale uses label_en when present")

	_restore_language()
	_finish()

func _set_language(code: String) -> void:
	UiPreferencesScript._language = code

func _restore_language() -> void:
	UiPreferencesScript._language = _previous_language

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)

func _finish() -> void:
	for failure in _failures:
		print("FAIL: ", failure)
	if _failures.is_empty():
		print("Source language: clean (%d checks)." % _checks)
	else:
		print("Source language: %d failure(s) out of %d checks." % [_failures.size(), _checks])
	quit(0 if _failures.is_empty() else 1)
