class_name MusicPlayer
extends Node

const UiPreferences = preload("res://src/services/ui_preferences.gd")
const MusicLibraryScript = preload("res://src/domain/music_library.gd")
const AchievementsScript = preload("res://src/services/achievements.gd")

signal changed

enum Repeat{OFF, ALL, ONE}

const META_KEY:= "ec_music_player"
const VOLUME_SAVE_DELAY:= 0.6

var _stream_player: AudioStreamPlayer
var _volume_save_timer: Timer

var _order: Array[int] = []

var _cursor:= -1
var _shuffle:= false
var _repeat:= Repeat.ALL
var _wanted_volume:= 0.7

static func instance() -> MusicPlayer:
	if not Engine.has_meta(META_KEY): return null
	var found: Variant = Engine.get_meta(META_KEY)
	return found as MusicPlayer if is_instance_valid(found) else null

func _init() -> void:
	name = "MusicPlayer"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_stream_player = AudioStreamPlayer.new()
	_stream_player.bus = "Master"
	_stream_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_stream_player.finished.connect(_on_finished)
	add_child(_stream_player)
	_volume_save_timer = Timer.new()
	_volume_save_timer.name = "VolumeSave"
	_volume_save_timer.one_shot = true
	_volume_save_timer.wait_time = VOLUME_SAVE_DELAY
	_volume_save_timer.timeout.connect(_flush_volume_save)
	add_child(_volume_save_timer)
	Engine.set_meta(META_KEY, self)
	_wanted_volume = UiPreferences.get_music_volume()
	_shuffle = UiPreferences.get_music_shuffle()
	_repeat = _repeat_from(UiPreferences.get_music_repeat())
	_rebuild_order()

	_cue(UiPreferences.get_music_track())

func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE: return
	if Engine.has_meta(META_KEY) and Engine.get_meta(META_KEY) == self:
		Engine.remove_meta(META_KEY)

func _exit_tree() -> void:
	if _volume_save_timer != null and not _volume_save_timer.is_stopped():
		_volume_save_timer.stop()
		UiPreferences.set_music_volume(_wanted_volume)

func current() -> Dictionary:
	if _cursor < 0 or _cursor >= _order.size(): return {}
	return MusicLibraryScript.at(_order[_cursor])

func current_id() -> String:
	return str(current().get("id", ""))

func is_playing() -> bool:
	return _stream_player != null and _stream_player.playing

func position() -> float:
	if _stream_player == null or _stream_player.stream == null: return 0.0
	return _stream_player.get_playback_position()

func duration() -> float:
	if _stream_player == null or _stream_player.stream == null: return 0.0
	return _stream_player.stream.get_length()

func shuffle() -> bool: return _shuffle
func repeat_mode() -> int: return _repeat
func volume() -> float: return _wanted_volume

func play_track(track_id: String) -> void:
	var index:= MusicLibraryScript.index_of(track_id)
	if index < 0: return
	var slot:= _order.find(index)
	if slot < 0:
		_rebuild_order()
		slot = _order.find(index)
		if slot < 0: return
	_cursor = slot
	_load_current()
	_start()
	AchievementsScript.bump("slutify_tracks")

func toggle() -> void:
	if is_playing(): pause()
	else: play()

func play() -> void:
	if _stream_player == null: return
	if _stream_player.stream == null:

		if _order.is_empty(): _rebuild_order()
		if _order.is_empty(): return
		_cursor = 0
		_load_current()
	_start()

func pause() -> void:
	if _stream_player == null or not _stream_player.playing: return
	_stream_player.stream_paused = true
	changed.emit()

func next() -> void:
	_step(1)
	AchievementsScript.bump("slutify_tracks")

func previous() -> void:
	if is_playing() and position() > 3.0:
		seek_to(0.0)
		return
	_step(-1)

func seek_to(seconds: float) -> void:
	if _stream_player == null or _stream_player.stream == null: return
	var target:= clampf(seconds, 0.0, maxf(duration() - 0.05, 0.0))
	var was_paused:= _stream_player.stream_paused
	if not _stream_player.playing and not was_paused: _start()
	_stream_player.seek(target)
	if was_paused: _stream_player.stream_paused = true
	changed.emit()

func set_volume(value: float) -> void:
	_wanted_volume = clampf(value, 0.0, 1.0)
	_schedule_volume_save()
	_apply_volume()
	changed.emit()

func _schedule_volume_save() -> void:
	if _volume_save_timer == null:
		UiPreferences.set_music_volume(_wanted_volume)
		return
	_volume_save_timer.start(VOLUME_SAVE_DELAY)

func _flush_volume_save() -> void:
	UiPreferences.set_music_volume(_wanted_volume)

func set_shuffle(value: bool) -> void:
	if _shuffle == value: return
	_shuffle = value
	UiPreferences.set_music_shuffle(value)
	var playing_id:= current_id()
	if value: _order.clear()
	_rebuild_order()

	if not playing_id.is_empty():
		var slot:= _order.find(MusicLibraryScript.index_of(playing_id))
		if slot >= 0: _cursor = slot
	changed.emit()

func cycle_repeat() -> void:
	_repeat = ((_repeat + 1) % 3) as Repeat
	UiPreferences.set_music_repeat(_repeat_name(_repeat))
	changed.emit()

func refresh_library() -> void:
	var playing_id:= current_id()
	MusicLibraryScript.rescan()
	_rebuild_order()
	var slot:= _order.find(MusicLibraryScript.index_of(playing_id)) if not playing_id.is_empty() else -1
	_cursor = slot
	if slot < 0 and _stream_player != null:
		_stream_player.stop()
		_stream_player.stream_paused = false
		_stream_player.stream = null
	changed.emit()

func _step(direction: int) -> void:
	if _order.is_empty(): _rebuild_order()
	if _order.is_empty(): return
	if _cursor < 0:
		_cursor = 0
	else:
		_cursor = posmod(_cursor + direction, _order.size())
	_load_current()
	_start()

func _start() -> void:
	if _stream_player == null or _stream_player.stream == null: return
	_apply_volume()
	if _stream_player.stream_paused:
		_stream_player.stream_paused = false
	elif not _stream_player.playing:
		_stream_player.play()
	changed.emit()

func _load_current() -> void:
	var track:= current()
	if track.is_empty():
		_stream_player.stop()
		_stream_player.stream = null
		return
	_stream_player.stop()
	_stream_player.stream_paused = false
	_stream_player.stream = MusicLibraryScript.stream(str(track["id"]))
	UiPreferences.set_music_track(str(track["id"]))

func _cue(track_id: String) -> void:
	if track_id.is_empty(): return
	var index:= MusicLibraryScript.index_of(track_id)
	if index < 0: return
	var slot:= _order.find(index)
	if slot < 0: return
	_cursor = slot
	_load_current()
	changed.emit()

func _on_finished() -> void:
	match _repeat:
		Repeat.ONE:
			_load_current()
			_start()
		Repeat.ALL:
			_step(1)
			_start()
		_:

			if _cursor + 1 >= _order.size():
				_stream_player.stop()
				changed.emit()
			else:
				_step(1)
				_start()

func _rebuild_order() -> void:
	var previous: Array[int] = []
	for index in _order: previous.append(index)
	_order.clear()
	for index in range(MusicLibraryScript.size()): _order.append(index)
	if not _shuffle: return
	if previous.is_empty():
		_order.shuffle()
		return
	var kept: Array[int] = []
	for index in previous:
		if index >= 0 and index < MusicLibraryScript.size() and not kept.has(index):
			kept.append(index)
	var fresh: Array[int] = []
	for index in range(MusicLibraryScript.size()):
		if not kept.has(index): fresh.append(index)
	fresh.shuffle()
	for index in fresh:
		kept.insert(randi() % (kept.size() + 1), index)
	_order = kept

func _apply_volume() -> void:
	if _stream_player == null: return

	_stream_player.volume_db = -80.0 if _wanted_volume <= 0.001 else linear_to_db(_wanted_volume)

static func _repeat_from(value: String) -> Repeat:
	match value:
		"off": return Repeat.OFF
		"one": return Repeat.ONE
		_: return Repeat.ALL

static func _repeat_name(value: int) -> String:
	match value:
		Repeat.OFF: return "off"
		Repeat.ONE: return "one"
		_: return "all"

static func format_time(seconds: float) -> String:
	if seconds <= 0.0 or not is_finite(seconds): return "0:00"
	var total:= int(round(seconds))
	return "%d:%02d" % [total / 60, total % 60]
