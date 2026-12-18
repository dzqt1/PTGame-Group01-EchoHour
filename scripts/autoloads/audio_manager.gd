extends Node

@export var move_stream: AudioStream
@export var undo_stream: AudioStream
@export var win_stream: AudioStream
@export var lose_stream: AudioStream
@export var music_stream: AudioStream

var _music_player: AudioStreamPlayer

func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	add_child(_music_player)

	if music_stream != null:
		_music_player.stream = music_stream
		_music_player.play()

func play_move() -> void:
	_play_sfx(move_stream)

func play_undo() -> void:
	_play_sfx(undo_stream)

func play_win() -> void:
	_play_sfx(win_stream)

func play_lose() -> void:
	_play_sfx(lose_stream)

func _play_sfx(stream: AudioStream) -> void:
	if stream == null:
		return

	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = "SFX"
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
