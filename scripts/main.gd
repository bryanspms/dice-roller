extends Node3D

const UI_SCRIPT := preload("res://scripts/gui.gd")
const TowerBuilderScript := preload("res://scripts/tower_builder.gd")
const DIE_SCRIPT := preload("res://scripts/die.gd")
const DIE_TYPES := ["d4", "d6", "d8", "d10", "d12", "d20", "d100"]

var _ui: CanvasLayer
var _dice: Array[Die] = []
var _finish_timer: Timer
var _last_counts: Dictionary
var _last_physics := true
var _last_audio := true

func _ready() -> void:
	randomize()
	_build_environment()
	TowerBuilderScript.build(self)

	_ui = UI_SCRIPT.new()
	_ui.roll_requested.connect(_roll)
	_ui.reroll_requested.connect(_reroll)
	_ui.exit_requested.connect(get_tree().quit)
	add_child(_ui)

	_finish_timer = Timer.new()
	_finish_timer.one_shot = true
	_finish_timer.timeout.connect(_finish_roll)
	add_child(_finish_timer)

func _build_environment() -> void:
	var camera := Camera3D.new()
	camera.current = true
	camera.look_at_from_position(Vector3(9, 9, 13), Vector3(0, 1.5, 0), Vector3.UP)
	add_child(camera)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50, -35, 0)
	light.light_energy = 1.4
	light.shadow_enabled = true
	add_child(light)

	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.04, 0.06, 0.09)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.45, 0.55, 0.68)
	environment.ambient_light_energy = 0.8
	world.environment = environment
	add_child(world)

func _roll(counts: Dictionary, physics_enabled: bool, audio_enabled: bool) -> void:
	_last_counts = counts.duplicate()
	_last_physics = physics_enabled
	_last_audio = audio_enabled
	_clear_dice()
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_enabled and audio_manager:
		audio_manager.play_dice_roll()

	var column := 0
	var row := 0
	for die_type in DIE_TYPES:
		for _index in range(int(counts.get(die_type, 0))):
			var die := DIE_SCRIPT.new()
			die.configure(die_type, physics_enabled)
			die.audio_enabled = audio_enabled
			die.position = Vector3(-3.5 + column * 1.2, 5.5 + row * 0.3, -0.6 + (column % 2) * 0.8)
			die.rotation = Vector3(randf(), randf(), randf()) * TAU
			add_child(die)
			_dice.append(die)
			if physics_enabled:
				die.apply_impulse(Vector3(randf_range(-2.0, 2.0), randf_range(-1.0, 0.5), randf_range(-2.0, 2.0)))
				die.apply_torque_impulse(Vector3(randf_range(-3.0, 3.0), randf_range(-3.0, 3.0), randf_range(-3.0, 3.0)))
			else:
				die.freeze = true
				die.reveal()
			column += 1
			if column >= 7:
				column = 0
				row += 1

	_finish_timer.start(10.0 if physics_enabled else 0.2)

func _reroll() -> void:
	if _last_counts.is_empty():
		return
	_roll(_last_counts, _last_physics, _last_audio)

func _finish_roll() -> void:
	for die: Die in _dice:
		die.force_settle()
	_ui.set_result(_dice)
	var audio_manager := get_node_or_null("/root/AudioManager")
	if _last_audio and not _dice.is_empty() and audio_manager:
		audio_manager.play_win()

func _clear_dice() -> void:
	_finish_timer.stop()
	for die in _dice:
		die.queue_free()
	_dice.clear()
