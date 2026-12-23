class_name LobbyNarrative
extends RefCounted

const DATA_PATH:= "res://content/minigames/lobby_dialogue.json"
const THREAD_ID:= "mc_lobby_guard"
const FLAG_SEEN:= "lobby_offer_seen"
const FLAG_ACCEPTED:= "lobby_job_accepted"
const FLAG_DEFERRED:= "lobby_job_deferred"
const FLAG_WORK_DEFERRED:= "lobby_work_deferred"
const FLAG_ACTIVE_SHIFT:= "lobby_active_shift"
const FLAG_WORK_STARTED:= "lobby_work_started"
const FLAG_PAID_PREFIX:= "lobby_paid_"
const SHIFT_PREFIX:= "package://shift/"
const NO_SHIFT:= ""
const StoryJournal = preload("res://src/services/game_journal.gd")
const PackageShiftScript = preload("res://src/domain/package_shift_state.gd")

enum Action { START, RESUME, REVIEW, UNAVAILABLE }

static var _dialogue: Dictionary = {}

## Tambahkan hanya namespace baru, idempoten, dan tanpa menulis flow master ke disk.
static func install(repository: StoryRepository) -> void:
	if repository == null or not _load_dialogue(): return
	var profile: Dictionary = _dialogue.get("profile", {})
	if not repository.profiles.has(str(profile.get("id", ""))):
		repository.profiles[str(profile.get("id", ""))] = profile.duplicate(true)
	var thread: Dictionary = _dialogue.get("thread", {})
	if not _has_thread(repository, str(thread.get("id", ""))):
		repository.threads.append(thread.duplicate(true))
	if not repository.flow.has("blocks"): return
	var source: Dictionary = _dialogue.get("blocks", {})
	var blocks: Dictionary = repository.flow.blocks
	for block_id in source:
		if not blocks.has(block_id): blocks[block_id] = (source[block_id] as Array).duplicate(true)

static func preferred_shift(engine: StoryEngine) -> String:
	if engine == null: return NO_SHIFT
	var device:= _device(engine)
	var active:= PackageShiftScript.active_shift_id(device)
	if not active.is_empty(): return active
	for shift in PackageShiftScript.shifts():
		var shift_id:= str(shift.get("id", ""))
		if PackageShiftScript.is_shift_unlocked(device, shift_id) and not PackageShiftScript.completed_for(device, shift_id): return shift_id
	return NO_SHIFT

static func offer_once(engine: StoryEngine) -> bool:
	if engine == null: return false
	install(engine.repository)
	if _already_offered(engine): return false
	var shift_id:= preferred_shift(engine)
	if shift_id.is_empty(): return false
	# Save yang sudah menyelesaikan shift harus menuju shift belum selesai.
	# Hanya URL dalam namespace LOBBY_ runtime yang disesuaikan.
	if not _set_offered_shift(engine, shift_id): return false
	if engine.repository.get_thread(THREAD_ID).is_empty(): return false
	# Flag dan history berada dalam snapshot StoryEngine, bukan variabel sesi UI.
	engine.flags[FLAG_SEEN] = true
	engine.flags[FLAG_ACTIVE_SHIFT] = shift_id
	engine.route_thread(THREAD_ID, "LOBBY_JOB_OFFER")
	engine.unlock_thread(THREAD_ID)
	StoryJournal.write("lobby", "guard job offer", {"thread": THREAD_ID, "shift": shift_id})
	return true

static func observe_progress(engine: StoryEngine) -> void:
	# Pilihan tetap diproses oleh StoryEngine biasa. Ini hanya mencerminkan
	# hasil blok ke flag berseri untuk snapshot, termasuk restore save lama.
	if engine == null: return
	match str(engine.thread_state.get(THREAD_ID, {}).get("block", "")):
		"LOBBY_ACCEPT":
			engine.flags[FLAG_ACCEPTED] = true
			_set_deferred(engine, false)
		"LOBBY_LATER":
			if bool(engine.flags.get(FLAG_WORK_STARTED, false)): return
			_set_deferred(engine, true)

static func _set_deferred(engine: StoryEngine, deferred: bool) -> void:
	if engine == null: return
	engine.flags[FLAG_DEFERRED] = deferred
	engine.flags[FLAG_WORK_DEFERRED] = deferred

static func _set_offered_shift(engine: StoryEngine, shift_id: String) -> bool:
	if PackageShiftScript.shift(shift_id).is_empty(): return false
	for step in engine.repository.get_block("LOBBY_ACCEPT"):
		if str(step.get("kind", "")) != "link": continue
		step["url"] = SHIFT_PREFIX + shift_id
		return true
	return false

static func note_shift_started(engine: StoryEngine, shift_id: String) -> void:
	if engine == null: return
	if PackageShiftScript.active_shift_id(_device(engine)) != shift_id: return
	engine.flags[FLAG_ACCEPTED] = true
	engine.flags[FLAG_WORK_STARTED] = true
	engine.flags[FLAG_ACTIVE_SHIFT] = shift_id
	_set_deferred(engine, false)
	StoryJournal.write("lobby", "shift started", {"shift": shift_id})

static func on_day_completed(engine: StoryEngine, day_id: String) -> bool:
	if engine == null or day_id != engine.repository.first_day_id(): return false
	return offer_once(engine)

static func reconcile_after_restore(engine: StoryEngine) -> bool:
	if engine == null or _already_offered(engine): return false
	# Save lama tidak memainkan Hari 1 ulang demi undangan.
	# Pemain yang belum menyelesaikan Hari 1 terus mengikuti event normalnya.
	if engine.day > 1: return offer_once(engine)
	# Save lama dapat sudah melewati Hari 1 sebelum open_next_day memperbarui
	# counter. Riwayat day_end adalah bukti cerita yang sah, bukan flag tiruan.
	for thread_id in engine.unlocked_threads:
		for message in engine.get_history(thread_id):
			if str(message.get("kind", "")) == "day_end":
				return offer_once(engine)
	return false
	return offer_once(engine)

## Validasi seluruh ID dan prasyarat sebelum membuka apa pun dari chat.
## URL valid tidak menjamin aksi: shift masih harus tersedia atau aktif.
static func can_start_shift(engine: StoryEngine, shift_id: String) -> bool:
	if engine == null or shift_id.is_empty() or PackageShiftScript.shift(shift_id).is_empty(): return false
	var active:= PackageShiftScript.active_shift_id(_device(engine))
	if active == shift_id: return true
	if not active.is_empty(): return false
	return PackageShiftScript.is_shift_unlocked(_device(engine), shift_id)

static func start_from_link(engine: StoryEngine, url: String) -> Action:
	if engine == null or _device(engine).is_empty(): return Action.UNAVAILABLE
	if not url.begins_with(SHIFT_PREFIX): return Action.UNAVAILABLE
	var shift_id:= url.trim_prefix(SHIFT_PREFIX)
	if shift_id.is_empty() or shift_id.contains("/") or PackageShiftScript.shift(shift_id).is_empty(): return Action.UNAVAILABLE
	var device:= _device(engine)
	if not can_start_shift(engine, shift_id): return Action.UNAVAILABLE
	var active:= PackageShiftScript.active_shift_id(device)
	if not active.is_empty(): return Action.RESUME if shift_id == active else Action.UNAVAILABLE
	if PackageShiftScript.completed_for(device, shift_id): return Action.REVIEW
	if not PackageShiftScript.is_shift_unlocked(device, shift_id): return Action.UNAVAILABLE
	if not PackageShiftScript.start_shift(device, shift_id): return Action.UNAVAILABLE
	note_shift_started(engine, shift_id)
	return Action.START

## main.gd memanggil ini hanya setelah klaim dan kredit Wallet benar-benar berhasil.
static func on_shift_paid(engine: StoryEngine, summary: Dictionary, bonus: float) -> bool:
	if engine == null: return false
	install(engine.repository)
	if not _already_offered(engine): return false
	if bonus <= 0.0: return false
	var shift_id:= str(summary.get("shift_id", ""))
	var paid_flag:= FLAG_PAID_PREFIX + shift_id
	if not PackageShiftScript.completed_for(_device(engine), shift_id): return false
	if bool(engine.flags.get(paid_flag, false)): return false
	var message_block:= _payment_block(summary)
	if engine.repository.get_block(message_block).is_empty(): return false
	engine.flags[paid_flag] = true
	engine.flags[FLAG_ACTIVE_SHIFT] = NO_SHIFT
	engine.route_thread(THREAD_ID, message_block)
	StoryJournal.write("lobby", "shift payment narration", {"shift": shift_id, "bonus": bonus})
	return true

static func has_offer_pending(engine: StoryEngine) -> bool:
	return _already_offered(engine)

static func guard_name(engine: StoryEngine) -> String:
	if engine == null: return "Lobby security"
	return engine.get_profile_name("lobby_guard")

static func _payment_block(summary: Dictionary) -> String:
	return "LOBBY_PAID_PERFECT" if int(summary.get("accuracy", 0)) >= 100 else "LOBBY_PAID_REVIEW"

static func _already_offered(engine: StoryEngine) -> bool:
	if bool(engine.flags.get(FLAG_SEEN, false)): return true
	for step in engine.get_history(THREAD_ID):
		if str(step.get("id", "")) == "lobby_offer_choice": return true
	return false

static func _has_thread(repository: StoryRepository, id: String) -> bool:
	for entry in repository.threads:
		if str(entry.get("id", "")) == id: return true
	return false

static func _device(engine: StoryEngine) -> String:
	if engine == null: return NO_SHIFT
	return str(engine.repository.story.get("player_profile", "mc_main"))

static func _load_dialogue() -> bool:
	if not _dialogue.is_empty(): return true
	if not FileAccess.file_exists(DATA_PATH): return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if parsed is Dictionary and parsed.get("schema", 0) == 1:
		_dialogue = parsed
		return true
	return false
