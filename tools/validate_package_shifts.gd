extends SceneTree

const PackageState = preload("res://src/domain/package_shift_state.gd")
const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const DATA_PATH:= "res://content/minigames/package_shifts.json"
const BENIGN:= ["cosmetic_damage", "double_label", "printed_room_mismatch"]
const SUSPICIOUS:= ["unregistered_tracking", "unknown_recipient", "weight_mismatch", "seal_breached"]
const KNOWN:= ["cosmetic_damage", "double_label", "printed_room_mismatch", "unregistered_tracking", "unknown_recipient", "weight_mismatch", "seal_breached"]
const SIZES:= ["small", "medium", "large", "flat"]

var _errors: Array[String] = []
var _warnings: Array[String] = []
var _seen_packages:= {}
var _locale_keys:= {}

func _init() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if not (parsed is Dictionary):
		_error(DATA_PATH, "JSON tidak terbaca sebagai object")
		_finish()
		return
	_validate(parsed)
	_collect_script_text_keys()
	var with_locales:= OS.get_cmdline_user_args().has("--translations")
	if with_locales: _validate_locales()
	for warning in _warnings: print("WARN: " + warning)
	_finish()

func _validate(root: Dictionary) -> void:
	if int(root.get("schema", 0)) != 1: _error("root", "schema wajib 1")
	var rooms:= {}
	var ids:= {}
	var residents: Variant = root.get("residents", [])
	if not (residents is Array) or residents.size() != 5:
		_error("residents", "harus berisi tepat lima penghuni")
	else:
		for record in residents:
			var path:= "residents"
			if not (record is Dictionary): _error(path, "harus object"); continue
			_check_text(record, "name_key", "packages.resident")
			var room:= str(record.get("room", ""))
			var id:= str(record.get("id", ""))
			if room.lstrip("0123456789").length() > 0 or room.length() != 3:
				_error(path, "kamar harus tiga digit: " + room)
			if room.is_empty() or rooms.has(room): _error(path, "kamar ganda/kosong: " + room)
			if id.is_empty() or ids.has(id): _error(path, "ID penghuni ganda/kosong: " + id)
			rooms[room] = id
			ids[id] = true
	var all_shifts: Variant = root.get("shifts", [])
	if not (all_shifts is Array):
		_error("shifts", "harus array"); return
	if all_shifts.size() != 3: _error("shifts", "rilis awal harus 3 shift")
	var seen_shifts:= {}
	var total:= 0
	for raw_shift in all_shifts:
		if not (raw_shift is Dictionary): _error("shift", "harus object"); continue
		var shift: Dictionary = raw_shift
		var shift_id:= str(shift.get("id", ""))
		var path:= "shift/" + shift_id
		if shift_id.is_empty() or seen_shifts.has(shift_id): _error(path, "ID shift kosong/ganda")
		seen_shifts[shift_id] = true
		var needed:= str(shift.get("unlock_after", ""))
		if not needed.is_empty() and not seen_shifts.has(needed): _error(path, "prasyarat harus shift sebelumnya: " + needed)
		_check_text(shift, "title_key", "packages.shift")
		_check_text(shift, "description_key", "packages.shift")
		var bonus: Variant = shift.get("bonus", {})
		if not (bonus is Dictionary):
			_error(path, "bonus harus object")
		else:
			for key in ["base", "per_perfect"]:
				var amount:= float(bonus.get(key, -1.0))
				if amount < 0.0 or not is_finite(amount): _error(path, "bonus %s tidak valid" % key)
			if float(bonus.get("base", 0)) + float(bonus.get("per_perfect", 0)) * 6 <= 0.0:
				_error(path, "bonus shift harus positif")
		var cases: Variant = shift.get("packages", [])
		if not (cases is Array):
			_error(path, "packages harus array"); continue
		if cases.size() != 6: _error(path, "setiap shift berisi enam paket" )
		for raw_package in cases:
			total += 1
			if not (raw_package is Dictionary):
				_error(path, "paket harus object"); continue
			_validate_package(raw_package, shift_id, path, rooms, ids)
	if total != 18: _error("root", "harus tepat 18 paket; ditemukan %d" % total)

func _validate_package(p: Dictionary, shift_id: String, parent: String, rooms: Dictionary, ids: Dictionary) -> void:
	var id:= str(p.get("id", ""))
	var path:= "%s/%s" % [parent, id]
	if id.is_empty() or _seen_packages.has(id): _error(path, "ID paket kosong/ganda")
	_seen_packages[id] = true
	if PackageState.find_package(id).get("id", "") != id: _error(path, "katalog domain tidak menemukan paket")
	for key in ["title_key", "printed_recipient", "printed_room", "tracking_code", "sender", "contents_key", "condition", "reason_key"]:
		if str(p.get(key, "")).is_empty(): _error(path, "field kosong: " + key)
	_check_text(p, "title_key", "packages.case")
	_check_text(p, "contents_key", "packages.contents")
	_check_text(p, "reason_key", "packages.reason")
	if p.has("tutorial_key"):
		_check_text(p, "tutorial_key", "packages.tutorial")
		if str(p.get("tutorial_tool", "")) != "" and not PackageState.TOOLS.has(p.tutorial_tool):
			_error(path, "nama alat tutorial tidak dikenal")
	var declared:= float(p.get("declared_weight", -1.0))
	if declared <= 0.0 or not is_finite(declared): _error(path, "berat deklarasi harus positif")
	var style: Variant = p.get("style", {})
	if not (style is Dictionary) or not SIZES.has(style.get("size", "")): _error(path, "size tidak valid")
	var tools: Variant = p.get("inspection", {})
	if not (tools is Dictionary):
		_error(path, "inspection harus object"); return
	for tool_id in PackageState.TOOLS:
		if not (tools.get(tool_id, {}) is Dictionary) or (tools[tool_id] as Dictionary).is_empty():
			_error(path, "hasil alat tidak lengkap: " + tool_id)
	var scan: Variant = tools.get("scan", {})
	if scan is Dictionary:
		var registered:= bool(scan.get("registered", false))
		if registered:
			var recipient:= str(scan.get("recipient_id", ""))
			var room:= str(scan.get("room", ""))
			if not ids.has(recipient): _error(path, "penerima resi tidak dikenal: " + recipient)
			if not rooms.has(room): _error(path, "kamar resi tidak valid: " + room)
			if rooms.get(room, "") != recipient: _error(path, "nama dan kamar pada resi tidak cocok")
		elif str(scan.get("recipient_id", "")) != "":
			_warn(path, "resi tidak terdaftar tetapi masih menyebut penerima; ini boleh, tetapi periksa ceritanya")
	var weight: Variant = tools.get("weight", {})
	if weight is Dictionary:
		var actual:= float(weight.get("actual", -1.0))
		var tolerance:= float(weight.get("tolerance", 0.0))
		if actual < 0.0 or tolerance <= 0.0: _error(path, "berat/toleransi tidak valid")
		var outside:= absf(actual - declared) > tolerance + 0.0001
		if outside != (p.get("anomalies", []) as Array).has("weight_mismatch"):
			_error(path, "selisih berat dan tag weight_mismatch berbeda")
	var wrap: Variant = tools.get("wrap", {})
	if wrap is Dictionary:
		_check_text(wrap, "condition_key", "packages.wrap")
		if bool(wrap.get("tampered", false)) != (p.get("anomalies", []) as Array).has("seal_breached"):
			_error(path, "kondisi segel dan tag seal_breached berbeda")
	var expected: Variant = p.get("expected", {})
	if not (expected is Dictionary):
		_error(path, "jawaban wajib object")
	else:
		var room:= str(expected.get("room", ""))
		var verdict:= str(expected.get("verdict", ""))
		if not rooms.has(room): _error(path, "jawaban kamar tidak dikenal: " + room)
		if not [PackageState.SAFE, PackageState.REPORT].has(verdict): _error(path, "verdict jawaban tidak valid")
		var anomalies: Array = p.get("anomalies", [])
		for tag in anomalies:
			if not KNOWN.has(tag): _error(path, "tag tidak didukung: " + str(tag))
		for required in [registered_required("unregistered_tracking", not bool(scan.get("registered", false)), "unregistered_tracking"),
			registered_required("unknown_recipient", not ids.has(str(scan.get("recipient_id", ""))), "unknown_recipient")]:
			if anomalies.has(required.tag) != required.value: _error(path, "tag tidak cocok dengan fakta resi: " + required.tag)
		if str(p.get("printed_room", "")) != room and not anomalies.has("printed_room_mismatch"):
			_error(path, "label salah kamar perlu tag printed_room_mismatch")
		if verdict == PackageState.REPORT:
			if anomalies.is_empty(): _error(path, "laporan mencurigakan tanpa bukti")
			var has_reason:= false
			for tag in anomalies:
				if SUSPICIOUS.has(tag): has_reason = true
			if not has_reason: _error(path, "kerusakan kosmetik saja tidak cukup untuk laporan")
		else:
			for tag in anomalies:
				if not BENIGN.has(tag): _error(path, "paket aman memiliki anomali berbahaya: " + str(tag))
	var proofs: Variant = p.get("proof_tools", [])
	if not (proofs is Array) or (str(expected.get("verdict", "")) == PackageState.REPORT and proofs.is_empty()):
		_error(path, "kasus mencurigakan harus mempunyai alat pembukti")
	else:
		for proof in proofs:
			if not PackageState.TOOLS.has(proof): _error(path, "alat pembukti tidak valid: " + str(proof))
	var comment: Variant = p.get("comment", {})
	if comment is Dictionary and not comment.is_empty():
		if not ids.has(str(comment.get("resident_id", ""))): _error(path, "pengirim komentar tidak dikenal")
		_check_text(comment, "correct_key", "packages.reaction")
		_check_text(comment, "wrong_key", "packages.reaction")

func registered_required(tag: String, value: bool, _description: String) -> Dictionary:
	return {"tag": tag, "value": value}

func _check_text(record: Dictionary, key: String, prefix: String) -> void:
	var value:= str(record.get(key, ""))
	if not value.begins_with(prefix + "."): _error("text", "%s harus dimulai %s.: %s" % [key, prefix, value])
	else: _locale_keys[value] = true

func _collect_script_text_keys() -> void:
	_locale_keys["app.package_inspector"] = true
	for path in ["res://src/apps/package_inspector_screen.gd", "res://src/apps/package_inspector/package_card.gd", "res://src/main.gd"]:
		var source:= FileAccess.get_file_as_string(path)
		var offset:= 0
		while true:
			var start:= source.find('"packages.', offset)
			if start < 0: break
			var end:= source.find('"', start + 1)
			if end < 0: break
			var key:= source.substr(start + 1, end - start - 1)
			if not key.ends_with("."): _locale_keys[key] = true
			offset = end + 1
	for tool in PackageState.TOOLS:
		_locale_keys["packages.tool." + tool] = true
		_locale_keys["packages.tool." + tool + "_hint"] = true

func _validate_locales() -> void:
	for code in TextCatalogScript.get_language_ids():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://translations/%s.json" % code))
		var ui: Dictionary = parsed.get("ui", {}) if parsed is Dictionary else {}
		for key in _locale_keys:
			if str(ui.get(key, "")).strip_edges().is_empty(): _error("locales", "%s tidak punya teks %s" % [code, key])

func _error(path: String, reason: String) -> void:
	_errors.append(path + ": " + reason)

func _warn(path: String, reason: String) -> void:
	_warnings.append(path + ": " + reason)

func _finish() -> void:
	for message in _errors: print("ERROR: " + message)
	if _errors.is_empty():
		print("Paket Lobi: clean (3 shifts, 18 packages, 5 residents, %d text keys)." % _locale_keys.size())
	else:
		print("Paket Lobi: %d error(s)." % _errors.size())
	quit(0 if _errors.is_empty() else 1)
