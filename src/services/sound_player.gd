extends Node















const UiPreferences = preload("res://src/services/ui_preferences.gd")

const MESSAGE_PATH: = "res://assets/audio/message.mp3"
const NOTIFICATION_PATH: = "res://assets/audio/notification.mp3"
const VOICE_COUNT: = 4

var _message: AudioStream
var _notification: AudioStream
var _voices: Array[AudioStreamPlayer] = []
var _next_voice: = 0

func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS
	_message = _load_stream(MESSAGE_PATH)
	_notification = _load_stream(NOTIFICATION_PATH)
	for index in range(VOICE_COUNT):
		var player: = AudioStreamPlayer.new()
		player.bus = "Master"
		add_child(player)
		_voices.append(player)

func play_message() -> void :
	_play(_message)

func play_notification() -> void :
	_play(_notification)

func _play(stream: AudioStream) -> void :
	if stream == null: return
	var volume: = UiPreferences.get_sfx_volume()
	if volume <= 0.0: return
	var player: = _free_voice()
	player.stream = stream
	player.volume_db = linear_to_db(volume)
	player.play()



func _free_voice() -> AudioStreamPlayer:
	for player in _voices:
		if not player.playing:
			return player
	var player: = _voices[_next_voice]
	_next_voice = (_next_voice + 1) % _voices.size()
	return player



func _load_stream(path: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		push_warning("Son introuvable : %s" % path)
		return null
	return load(path) as AudioStream
