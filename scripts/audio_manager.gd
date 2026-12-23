extends Node

const COLLISION_POOL_SIZE := 4
const MUSIC_DUCK_DB := -42.0
const MUSIC_FADE_OUT := 0.6
const MUSIC_FADE_IN := 1.0
const MUSIC_TRACKS := {
	"none": {"label": "None", "path": ""},
	"586988": {"label": "Battle Cinematic Heroic Orchestra - echoes_of_lumen", "path": "res://audio/echoes_of_lumen-battle-cinematic-heroic-orchestra-586988.mp3"},
	"636089": {"label": "Epic Cinematic - AtlasAudio", "path": "res://audio/atlasaudio-epic-cinematic-636089.mp3"},
	"617074": {"label": "Cinematic Background - NastelBom", "path": "res://audio/nastelbom-cinematic-cinematic-background-617074.mp3"},
	"635578": {"label": "Orchestral 635578 - AtlasAudio", "path": "res://audio/atlasaudio-cinematic-orchestral-635578.mp3"},
	"639608": {"label": "Orchestral 639608 - AtlasAudio", "path": "res://audio/atlasaudio-cinematic-orchestral-639608.mp3"},
	"633037": {"label": "Suspense Cinematic - Sub_Clair", "path": "res://audio/sub_clair-suspense-cinematic-633037.mp3"},
	"640145": {"label": "Emotional Cinematic - AtlasAudio", "path": "res://audio/atlasaudio-emotional-cinematic-640145.mp3"},
	"617072": {"label": "Cinematic Theme - NastelBom", "path": "res://audio/nastelbom-cinematic-cinematic-theme-617072.mp3"},
	"645573": {"label": "Cinematic Motivational - AtlasAudio", "path": "res://audio/atlasaudio-cinematic-motivational-645573.mp3"},
	"646753": {"label": "Inspired Cinematic - AtlasAudio", "path": "res://audio/atlasaudio-inspired-cinematic-646753.mp3"},
	"641098": {"label": "Music 641098 - ikoliks_aj", "path": "res://audio/ikoliks_aj-cinematic-cinematic-music-641098.mp3"},
	"409347": {"label": "Inspiring Cinematic Music - Tunetank", "path": "res://audio/tunetank-inspiring-cinematic-music-409347.mp3"},
	"623748": {"label": "Music 623748 - NastelBom", "path": "res://audio/nastelbom-cinematic-cinematic-music-623748.mp3"},
}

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
var _music_started := false
var _exiting := false
var _music_track := "none"

func _ready() -> void:
	_music = AudioStreamPlayer.new()
	add_child(_music)
	_music.volume_db = linear_to_db(_music_volume)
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
	if not _result_audio_active and not _exiting:
		if _music_tween:
			_music_tween.kill()
		_music.volume_db = linear_to_db(_music_volume)

func set_music_track(id: String) -> bool:
	var valid := MUSIC_TRACKS.has(id)
	if not valid:
		push_warning("Unknown background music preference: %s" % id)
		id = "none"
	var stream: AudioStreamMP3
	var path: String = MUSIC_TRACKS[id]["path"]
	if not path.is_empty():
		stream = load(path) as AudioStreamMP3
		if stream == null:
			push_error("Could not load background music: %s" % path)
			id = "none"
			valid = false
		else:
			stream.loop = true
	_music.stop()
	_music.stream = stream
	_music_track = id
	_music.stream_paused = false
	if _music_tween:
		_music_tween.kill()
	_music.volume_db = MUSIC_DUCK_DB if _result_audio_active or _exiting else linear_to_db(_music_volume)
	if _music_started and _music_enabled and not _exiting and stream != null \
			and DisplayServer.get_name() != "headless":
		_music.play()
	return valid

func set_music_enabled(enabled: bool) -> void:
	_music_enabled = enabled
	if not enabled:
		_music.stream_paused = true
		if _music_tween:
			_music_tween.kill()
		_music.volume_db = MUSIC_DUCK_DB if _result_audio_active or _exiting else linear_to_db(_music_volume)
	elif _music_started and not _exiting and _music.stream != null \
			and DisplayServer.get_name() != "headless":
		_music.volume_db = MUSIC_DUCK_DB if _result_audio_active else linear_to_db(_music_volume)
		_music.stream_paused = false
		if not _music.playing:
			_music.play()

func start_background_music() -> void:
	_music_started = true
	set_music_enabled(_music_enabled)

func play_win() -> void:
	if not _music_enabled or not _music.playing or _music.stream_paused:
		_win.play()
		return
	_result_audio_active = true
	_start_music_tween(MUSIC_DUCK_DB, MUSIC_FADE_OUT)
	await get_tree().create_timer(MUSIC_FADE_OUT).timeout
	_win.play()
	await _win.finished
	_result_audio_active = false
	if not _exiting and _music_enabled and _music.playing and not _music.stream_paused:
		_start_music_tween(linear_to_db(_music_volume), MUSIC_FADE_IN)

func play_exit_sequence() -> void:
	_exiting = true
	if _music_enabled and _music.playing and not _music.stream_paused:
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
