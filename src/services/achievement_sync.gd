extends Node
class_name AchievementSync

# Sinkronisasi achievement ke server sudah tidak dipakai.
# Semua pencapaian tersimpan lokal lewat AchievementsScript.
# Tidak ada server: sync selalu melaporkan gagal (ok=false).

const AchievementsScript = preload("res://src/services/achievements.gd")

signal synced(ok: bool, count: int, total: int)

var coin: NovaCoin = null

var server_count:= -1
var server_total:= -1
var busy:= false

func is_available() -> bool:
	return false

func request_sync(_delay: float = 0.0) -> void:
	server_count = -1
	server_total = -1
	synced.emit(false, server_count, server_total)

func sync() -> void:
	server_count = -1
	server_total = -1
	synced.emit(false, server_count, server_total)

static func payload() -> Dictionary:
	return {
		"unlocked": AchievementsScript.unlocked_ids(),
		"version": str(ProjectSettings.get_setting("application/config/version", "")),
	}

func apply_response(_response: Dictionary) -> Array:
	return []
