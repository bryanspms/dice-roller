extends Node

@export var max_polyphony = 10
@export var base_volume = 0.8
@export var velocity_pitch_scale = 0.05
@export var velocity_volume_scale = 0.1

var active_sounds = []

func _ready():
	# Initialize audio manager
	pass

func play_impact_sound(velocity: Vector3):
	if active_sounds.size() >= max_polyphony:
		return

	# Calculate pitch and volume based on velocity magnitude
	var velocity_magnitude = velocity.length()
	var pitch = 1.0 + (velocity_magnitude * velocity_pitch_scale)
	var volume = base_volume + (velocity_magnitude * velocity_volume_scale)
	
	# Limit volume to avoid clipping
	volume = clamp(volume, 0.2, 1.5)
	
	# Select audio based on velocity magnitude
	var audio_file = ""
	if velocity_magnitude < 0.5:
		audio_file = "res://audio/thud.wav"
	elif velocity_magnitude < 1.5:
		audio_file = "res://audio/clatter.wav"
	else:
		audio_file = "res://audio/clack.wav"
	
	# Play sound
	var audio_stream_player = AudioStreamPlayer.new()
	audio_stream_player.stream = load(audio_file)
	audio_stream_player.pitch_scale = pitch
	audio_stream_player.volume_db = linear_to_db(volume)
	add_child(audio_stream_player)
	audio_stream_player.finished.connect(_on_sound_finished.bind(audio_stream_player))
	audio_stream_player.play()
	
	# Track active sound
	active_sounds.append(audio_stream_player)
	
func _on_sound_finished(player):
	active_sounds.erase(player)
	player.queue_free()
