extends Node
class_name AchievementSync

# Sinkronisasi achievement ke server sudah tidak dipakai.
# Semua pencapaian tersimpan lokal lewat AchievementsScript.

const AchievementsScript = preload("res://src/services/achievements.gd")

signal synced(ok: bool, count: int, total: int)

var coin: NovaCoin = null

var server_count: = -1
var server_total: = -1
var busy: = false


func request_sync(_delay: float = 0.0) -> void :
	pass


func sync() -> void :
	synced.emit(false, server_count, server_total)


static func payload() -> Dictionary:
	return {
		"unlocked": AchievementsScript.unlocked_ids(),
		"version": str(ProjectSettings.get_setting("application/config/version", "")),
	}


func apply_response(_response: Dictionary) -> Array:
	return []
