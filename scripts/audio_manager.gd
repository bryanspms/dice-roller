extends Node

const COLLISION_POOL_SIZE := 4
const MUSIC_DUCK_DB := -42.0
const MUSIC_FADE_OUT := 0.6
const MUSIC_FADE_IN := 1.0

signal shake_finished

var _shake: AudioStreamPlayer
var _music: AudioStreamPlayer
var _win: AudioStreamPlayer
var _lose: AudioStreamPlayer
var _collision_players: Array[AudioStreamPlayer] = []
var _next_collision_index := 0
var _last_collision_ms := 0
var _music_volume := 0.5
var _music_tween: Tween
var _result_audio_active := false
var _music_enabled := true

func _ready() -> void:
	_music = _add_player(
		"res://audio/echoes_of_lumen-battle-cinematic-heroic-orchestra-586988.mp3"
	)
	_music.volume_db = linear_to_db(_music_volume)
	_music.stream.loop = true
	_shake = _add_player("res://audio/shake-dice.wav")
	_shake.finished.connect(func() -> void: shake_finished.emit())
	_win = _add_player("res://audio/win.wav")
	_lose = _add_player("res://audio/lose.wav")
	_lose.volume_db = linear_to_db(0.675)
	for _i in range(COLLISION_POOL_SIZE):
		_collision_players.append(_add_player("res://audio/dice_roll.wav"))

func _exit_tree() -> void:
	_music.stop()

func play_dice_roll() -> void:
	_shake.play()

func set_music_volume(volume: float) -> void:
	_music_volume = clampf(volume, 0.0, 1.0)
	if not _result_audio_active:
		_music.volume_db = linear_to_db(_music_volume)

func set_music_enabled(enabled: bool) -> void:
	_music_enabled = enabled
	if DisplayServer.get_name() == "headless":
		return
	if enabled:
		_music.stream_paused = false
		if not _music.playing:
			_music.play()
	else:
		_music.stream_paused = true

func start_background_music() -> void:
	if _music_enabled:
		set_music_enabled(true)

func play_win() -> void:
	if not _music_enabled:
		_win.play()
		return
	_result_audio_active = true
	_start_music_tween(MUSIC_DUCK_DB, MUSIC_FADE_OUT)
	await get_tree().create_timer(MUSIC_FADE_OUT).timeout
	_win.play()
	await _win.finished
	_result_audio_active = false
	_start_music_tween(linear_to_db(_music_volume), MUSIC_FADE_IN)

func play_exit_sequence() -> void:
	if _music_enabled:
		_start_music_tween(MUSIC_DUCK_DB, MUSIC_FADE_OUT)
		await get_tree().create_timer(MUSIC_FADE_OUT).timeout
	_lose.play()
	await _lose.finished

func _start_music_tween(target_db: float, duration: float) -> void:
	if _music_tween:
		_music_tween.kill()
	_music_tween = create_tween()
	_music_tween.tween_property(_music, "volume_db", target_db, duration)

func play_collision(speed: float) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_collision_ms < 80:
		return
	_last_collision_ms = now
	var player := _collision_players[_next_collision_index]
	_next_collision_index = (_next_collision_index + 1) % _collision_players.size()
	player.volume_db = clampf(-20.0 + speed * 2.0, -20.0, -2.0)
	player.play()

func _add_player(path: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = load(path)
	add_child(player)
	return player
