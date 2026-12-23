extends "res://tools/preview_lobby_narrative.gd"

const StoryContextScript = preload("res://src/services/story_context.gd")
const CinematicCardScript = preload("res://src/ui/overlays/day_card_overlay.gd")
const ORIENTATION_URL:= "package://shift/orientation_lobby"
const BUSY_URL:= "package://shift/busy_evening"

## Regression untuk jalur manual, view yang dipakai ulang, hold, dan pending-link asing.
func _play_from_chat() -> void:
	game._on_day_completed(game.repository.first_day_id())
	await frames(6)
	game._open_app("package_inspector")
	await frames(5)
	var existing: Variant = game.app_views.get("package_inspector")
	_check(existing != null, "Paket Lobi can be mounted before using its chat invitation")
	if existing == null: return
	var instance_before: int = existing.get_instance_id()
	await _open_guard_thread()
	if not await _wait_for_choice(): return
	await _choose_answer(1)
	await _wait_for_history("lobby_later_message")
	_check(bool(game.engine.flags.get("lobby_work_deferred", false)), "deferral records the workflow flag")
	_check(bool(game.engine.flags.get("lobby_job_deferred", false)), "deferral preserves the legacy flag")
	_check(game.engine.get_pending_link(LobbyScript.THREAD_ID).is_empty(), "Lain kali has no pending job link")
	_check(LobbyScript.can_start_shift(game.engine, "orientation_lobby"), "the valid first shift passes can_start_shift")
	_check(not LobbyScript.can_start_shift(game.engine, "busy_evening"), "the locked second shift is rejected by can_start_shift")

	# Gunakan controller yang sama seperti pemicu link di Pesan, bukan shortcut domain.
	game._on_site_requested(ORIENTATION_URL)
	_check(PackageScript.active_shift_id(DEVICE) == "orientation_lobby", "manual URL starts valid work after Lain kali")
	_check(existing.get_instance_id() == instance_before, "the existing inspector view is reused")
	_check(game.app_views.get("package_inspector") == existing, "opening the job does not recreate the view")
	_check(not bool(game.engine.flags.get("lobby_work_deferred", false)), "actual manual work clears workflow deferral")
	_check(not bool(game.engine.flags.get("lobby_job_deferred", false)), "actual manual work clears legacy deferral")
	_check(PackageScript.current_view(DEVICE).index == 0, "the existing view opens at the first case without reset")

	# Pending-link di thread lain tidak boleh dikonsumsi oleh pekerjaan lobi.
	game.engine.pending_links["mc_lucia"] = {"id": "fixture_other_pending", "kind": "link", "url": ORIENTATION_URL, "blocking": true}
	print("PENDING before other-thread request: ", JSON.stringify(game.engine.pending_links))
	_check(game.engine.pending_links.has("mc_lucia"), "the real engine has the foreign pending fixture")
	game._on_site_requested(ORIENTATION_URL)
	print("PENDING after other-thread request: ", JSON.stringify(game.engine.pending_links))
	_check(str(game.engine.pending_links.get("mc_lucia", {}).get("url", "")) == ORIENTATION_URL, "another thread's pending link is not acknowledged")
	game.engine.pending_links.erase("mc_lucia")

	# Shift terkunci pada thread lobi sendiri juga tidak boleh diakui.
	game.engine.pending_links[THREAD] = {"id": "fixture_locked_shift", "kind": "link", "url": BUSY_URL, "blocking": true}
	game._on_site_requested(BUSY_URL)
	_check(str(game.engine.pending_links[THREAD].get("url", "")) == BUSY_URL, "a different pending job is not acknowledged")
	_check(PackageScript.active_shift_id(DEVICE) == "orientation_lobby", "locked shift cannot replace the active one")
	game.engine.pending_links.erase(THREAD)

	await frames(2)
	print("INSPECTOR: visible=", existing.visible, " tree_visible=", existing.is_visible_in_tree(), " parent=", existing.get_parent().get_path(), " mode=", existing._mode, " shift=", PackageScript.active_shift_id(DEVICE))
	_check(game._package_shift_holds_story(), "active existing view holds the main story")
	game._reconcile_story_hold()
	_check(StoryContextScript.is_story_held(), "hold is reconciled synchronously before a new cinematic")
	var card: CinematicOverlay = CinematicCardScript.new()
	card.configure("Paket Lobi", "Cinematic test")
	game._show_cinematic(card)
	await frames(3)
	_check(game.cinematic == null, "active shift prevents cinematic creation instead of covering the desk")
	_check(not is_instance_valid(card), "the unused cinematic is discarded safely")
	game._process(0.0)
	_check(StoryContextScript.is_story_held(), "the normal frame loop preserves the shift hold")
	_check(game.cinematic == null, "later story processing still cannot spawn an overlay")

	# Pindah aplikasi harus melepas hold tanpa menghapus progres shift.
	game.shell.close_app("package_inspector")
	await frames(3)
	game._reconcile_story_hold()
	_check(not game._package_shift_holds_story(), "parking the inspector releases the story hold")
	_check(PackageScript.active_shift_id(DEVICE) == "orientation_lobby", "leaving the inspector preserves the unfinished shift")
	await capture("lobby-regression-")
