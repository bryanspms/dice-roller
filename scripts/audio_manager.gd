extends Node

var _roll: AudioStreamPlayer
var _win: AudioStreamPlayer
var _lose: AudioStreamPlayer
var _last_collision_ms := 0

func _ready() -> void:
	_roll = _add_player("res://audio/dice_roll.wav")
	_win = _add_player("res://audio/win.wav")
	_lose = _add_player("res://audio/lose.wav")

func play_dice_roll() -> void:
	_roll.play()

func play_win() -> void:
	_win.play()

func play_lose() -> void:
	_lose.play()

func play_collision(speed: float) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_collision_ms < 80:
		return
	_last_collision_ms = now
	_roll.volume_db = clampf(-20.0 + speed * 2.0, -20.0, -2.0)
	_roll.play()

func _add_player(path: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = load(path)
	add_child(player)
	return player
