extends Node

const COLLISION_POOL_SIZE := 4

var _roll: AudioStreamPlayer
var _win: AudioStreamPlayer
var _collision_players: Array[AudioStreamPlayer] = []
var _next_collision_index := 0
var _last_collision_ms := 0

func _ready() -> void:
	_roll = _add_player("res://audio/dice_roll.wav")
	_win = _add_player("res://audio/win.wav")
	for _i in range(COLLISION_POOL_SIZE):
		_collision_players.append(_add_player("res://audio/dice_roll.wav"))

func play_dice_roll() -> void:
	_roll.play()

func play_win() -> void:
	_win.play()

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
