extends Node
class_name NovaCoin

# NovaCoin lokal: tidak ada server, tidak ada Discord.
# Saldo disimpan di user://novacoin.json dan diatur manual.

const TextCatalogScript = preload("res://src/services/text_catalog.gd")

const STEP:= 1000

signal changed
signal link_finished(ok: bool, message: String)
signal balance_moved(delta: int)

var balance:= 0:
	set(value):
		var before:= balance
		balance = value
		if before >= 0 and value >= 0 and value != before:
			balance_moved.emit(value - before)
var holder:= ""
var linked:= true
var reachable:= true
var busy:= false

static func path() -> String:
	return UserPaths.file("novacoin.json")

static func api_url() -> String:
	# Tidak ada server: kosong berarti semua panggilan jaringan dilewati.
	return ""

static func server_available() -> bool:
	return false

static func stored_token() -> String:
	# Penanda lokal: tidak ada token server lagi.
	return "local"

static func account_linked() -> bool:
	# Akun tertaut nyata hanya bila server tersedia dan token server tersimpan.
	var token:= stored_token()
	return server_available() and not token.is_empty() and token != "local"

static func format_amount(amount: int) -> String:
	if amount < 0:
		return "…"
	var digits:= str(amount)
	var out:= ""
	var count:= 0
	for i in range(digits.length() - 1, -1, -1):
		out = digits[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = " " + out
	return out

func _ready() -> void:
	_load()

func _load() -> void:
	if not FileAccess.file_exists(path()):
		balance = 0
		return
	var file:= FileAccess.open(path(), FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		balance = maxi(0, int(parsed.get("balance", 0)))

func _save() -> void:
	var file:= FileAccess.open(path(), FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({"balance": balance}))
	file.close()

func refresh() -> void:
	_load()
	changed.emit()

func add(amount: int) -> void:
	if amount == 0:
		return
	balance = maxi(0, balance + amount)
	_save()
	changed.emit()

func spend(amount: int) -> bool:
	if amount <= 0 or balance < amount:
		return false
	balance -= amount
	_save()
	changed.emit()
	return true

func link(_code: String) -> void:
	link_finished.emit(true, TextCatalogScript.ui_text("novacoin.linked_ok", "Account linked! Your NovaCoins now follow you into the game."))

func unlink() -> void:
	balance = 0
	_save()
	changed.emit()
