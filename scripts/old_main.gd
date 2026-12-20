extends Node3D

const UI_SCRIPT := preload("res://scripts/gui.gd")
const TowerBuilderScript := preload("res://scripts/tower_builder.gd")
const DIE_SCRIPT := preload("res://scripts/die.gd")
const PhysicsControllerScript := preload("res://scripts/physics_controller.gd")
const DIE_TYPES := ["d4", "d6", "d8", "d10", "d12", "d20", "d100"]
const TRAY_OFFSET := Vector3(1.5, 0.0, 0.0)
const TRAY_ROTATION := deg_to_rad(25.0)
const RAIN_SCREEN_MARGIN := 56.0
const RAIN_HEIGHT_VARIATION := 2.0
const ROLL_DURATION := 10.0
const FALL_RECOVERY_DELAY := 3.0

var _ui: CanvasLayer
var _dice: Array[Die] = []
var _physics_controller: PhysicsControllerScript
var _camera: Camera3D
var _light: DirectionalLight3D
var _roll_camera_position := Vector3.ZERO
var _roll_camera_basis := Basis.IDENTITY
var _roll_light_energy := 1.4
var _roll_light_basis := Basis.IDENTITY
var _finish_timer: Timer
var _last_counts: Dictionary
var _last_physics := true
var _last_audio := true
var _roll_active := false
var _fall_times: Dictionary = {}

func _ready() -> void:
	randomize()
	_build_environment()
	var tower := TowerBuilderScript.build(self)
	tower.position = TRAY_OFFSET
	tower.rotation.y = TRAY_ROTATION

	_ui = UI_SCRIPT.new()
	_ui.roll_requested.connect(_roll)
	_ui.exit_requested.connect(get_tree().quit)
	add_child(_ui)

	_finish_timer = Timer.new()
	_finish_timer.one_shot = true
	_finish_timer.timeout.connect(_finish_roll)
	add_child(_finish_timer)
	_physics_controller = PhysicsControllerScript.new()
	add_child(_physics_controller)
	_physics_controller.connect("on_die_settled", Callable(self, "_on_physics_controller_die_settled"))

func _physics_process(delta: float) -> void:
	if _roll_active:
		_track_fallen_dice(delta)

func _build_environment() -> void:
	_camera = Camera3D.new()
	_camera.current = true
	_camera.look_at_from_position(Vector3(8.0, 15.0, 12.0), TRAY_OFFSET, Vector3.UP)
	add_child(_camera)
	_roll_camera_position = _camera.global_position
	_roll_camera_basis = _camera.global_basis

	_light = DirectionalLight3D.new()
	_light.rotation_degrees = Vector3(-50, -35, 0)
	_light.light_energy = _roll_light_energy
	_light.shadow_enabled = true
	add_child(_light)
	_roll_light_basis = _light.global_basis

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
	_restore_roll_view()
	_last_counts = counts.duplicate()
	_last_physics = physics_enabled
	_last_audio = audio_enabled
	_clear_dice()
	_roll_active = physics_enabled
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_enabled and audio_manager:
		audio_manager.play_dice_roll()

	var spawn_types: Array[String] = []
	for die_type: String in DIE_TYPES:
		for _index in range(int(counts.get(die_type, 0))):
			spawn_types.append(die_type)
	spawn_types.shuffle()

	var spawn_slots: Array[Vector2i] = []
	for row in range(7):
		for column in range(10):
			spawn_slots.append(Vector2i(column, row))
	spawn_slots.shuffle()

	for index in range(spawn_types.size()):
		var die_type := spawn_types[index]
		var spawn_slot := spawn_slots[index]
		var die := DIE_SCRIPT.new()
		die.configure(die_type, physics_enabled)
		die.audio_enabled = audio_enabled
		var spawn_margin := die.size_radius() + 0.25
		var spawn_position := TRAY_OFFSET + Vector3(
			clampf(-4.5 + spawn_slot.x, -6.5 + spawn_margin, 6.5 - spawn_margin),
			0.0,
			clampf(-3.0 + spawn_slot.y, -5.0 + spawn_margin, 5.0 - spawn_margin),
		).rotated(Vector3.UP, TRAY_ROTATION)
		if physics_enabled:
			spawn_position.y = _screen_top_spawn_height(spawn_position) + randf_range(
				0.0, RAIN_HEIGHT_VARIATION
			)
		else:
			spawn_position.y = 6.5 + spawn_slot.y * 0.18
		die.position = spawn_position
		die.rotation = Vector3(randf(), randf(), randf()) * TAU
		add_child(die)
		_dice.append(die)
		if physics_enabled:
			_apply_drop_impulses(die)
		else:
			die.freeze = true
			die.reveal()

	_finish_timer.start(ROLL_DURATION if physics_enabled else 0.2)

func _apply_drop_impulses(die: Die) -> void:
	var toward_center := (TRAY_OFFSET - die.global_position) * 0.28
	die.apply_impulse(Vector3(
		randf_range(-1.8, 1.8) + toward_center.x,
		randf_range(-0.8, 0.15),
		randf_range(-1.8, 1.8) + toward_center.z,
	), Vector3.ZERO)
	die.apply_torque_impulse(Vector3(randf_range(-7.0, 7.0), randf_range(-7.0, 7.0), randf_range(-7.0, 7.0)))

func _track_fallen_dice(delta: float) -> void:
	for die in _dice:
		if not _fall_times.has(die):
			var below_tray := die.global_position.y < -TowerBuilderScript.TRAY_THICKNESS - die.size_radius()
			var off_edge := _is_outside_tray(die) and (die.global_position.y < 0.0 or die.freeze)
			if not below_tray and not off_edge:
				continue
			_fall_times[die] = 0.0
		_fall_times[die] += delta
		if _fall_times[die] < FALL_RECOVERY_DELAY:
			continue
		_fall_times.erase(die)
		var spawn_position := TRAY_OFFSET + Vector3(
			randf_range(-3.0, 3.0), 0.0, randf_range(-3.0, 3.0)
		).rotated(Vector3.UP, TRAY_ROTATION)
		spawn_position.y = _screen_top_spawn_height(spawn_position) + randf_range(0.0, RAIN_HEIGHT_VARIATION)
		die.reset_for_drop(spawn_position)
		_apply_drop_impulses(die)
		_finish_timer.start(ROLL_DURATION)

func _is_outside_tray(die: Die) -> bool:
	var local_position := (die.global_position - TRAY_OFFSET).rotated(Vector3.UP, -TRAY_ROTATION)
	return absf(local_position.x) > TowerBuilderScript.TRAY_SIZE.x * 0.5 \
		or absf(local_position.z) > TowerBuilderScript.TRAY_SIZE.y * 0.5

func _screen_top_spawn_height(landing_position: Vector3) -> float:
	var viewport_height := get_viewport().get_visible_rect().size.y
	var screen_top_ratio := tan(deg_to_rad(_camera.fov * 0.5)) * (
		1.0 + 2.0 * RAIN_SCREEN_MARGIN / viewport_height
	)
	# Solve for the world-space rise that projects just above the camera's top edge.
	var offset := landing_position - _camera.global_position
	var camera_up := _camera.global_basis.y
	var camera_forward := -_camera.global_basis.z
	var depth := camera_forward.dot(offset)
	var vertical_offset := camera_up.dot(offset)
	var height_per_unit := camera_up.y - screen_top_ratio * camera_forward.y
	return maxf((screen_top_ratio * depth - vertical_offset) / height_per_unit, 0.0)

func _on_physics_controller_die_settled(die: Die) -> void:
	if not _fall_times.has(die):
		_fall_times[die] = 0.0
	_fall_times[die] += 0.1
	if _fall_times[die] >= FALL_RECOVERY_DELAY:
		_fall_times.erase(die)
		_finish_roll()

func _finish_roll() -> void:
	if _roll_active:
		_track_fallen_dice(0.0)
		if not _fall_times.is_empty():
			return
		for die in _dice:
			if _is_outside_tray(die):
				_finish_timer.start(0.25)
				return
	_roll_active = false
	_arrange_settled_dice()
	_ui.set_result(_dice)
	var audio_manager := get_node_or_null("/root/AudioManager")
	if _last_audio and not _dice.is_empty() and audio_manager:
		audio_manager.play_win()

func _arrange_settled_dice() -> void:
	_dice.sort_custom(func(a: Die, b: Die) -> bool:
		if a.die_type != b.die_type:
			return DIE_TYPES.find(a.die_type) < DIE_TYPES.find(b.die_type)
		return a.result > b.result
	)
	var grouped: Array[Array] = []
	for die_type in DIE_TYPES:
		var group: Array = _dice.filter(func(die: Die) -> bool: return die.die_type == die_type)
		if group.is_empty():
			continue
		var die_width: float = group[0].footprint_width()
		var spacing := die_width + 0.04
		var max_row_length := mini(10, maxi(1, floori((17.4 + 0.04) / spacing)))
		for offset in range(0, group.size(), max_row_length):
			grouped.append(group.slice(offset, mini(offset + max_row_length, group.size())))

	var columns := 1
	var total_depth := 0.0
	for group: Array in grouped:
		columns = maxi(columns, group.size())
		group[0].settle_flat()
		group[0].align_to_grid(TRAY_ROTATION)
		total_depth += group[0].footprint_depth() + 0.08

	var z_cursor := -total_depth * 0.5
	for row in range(grouped.size()):
		var group: Array = grouped[row]
		var die_width: float = group[0].footprint_width()
		var spacing := die_width + 0.08
		var start_x := -(group.size() - 1) * spacing * 0.5
		var row_depth: float = group[0].footprint_depth() + 0.08
		var row_z := z_cursor + row_depth * 0.5
		for column in range(group.size()):
			var die: Die = group[column]
			die.settle_flat()
			die.align_to_grid(TRAY_ROTATION)
			var layout_position := Vector3(
				start_x + column * spacing,
				0.0,
				row_z,
			).rotated(Vector3.UP, TRAY_ROTATION)
			die.position.x = TRAY_OFFSET.x + layout_position.x
			die.position.z = TRAY_OFFSET.z + layout_position.z
			die.settle_flat()
		z_cursor += row_depth
	_frame_result_group()

func _frame_result_group() -> void:
	var center := TRAY_OFFSET
	var minimum := Vector3(INF, INF, INF)
	var maximum := Vector3(-INF, -INF, -INF)
	for die: Die in _dice:
		for vertex in die.get_mesh_bounds():
			var world_vertex := die.to_global(vertex)
			minimum = minimum.min(world_vertex)
			maximum = maximum.max(world_vertex)
	center = (minimum + maximum) * 0.5
	_camera.look_at_from_position(
		center + Vector3(0.0, 8.0, 0.0),
		center + Vector3(0.0, 0.3, 0.0),
		Vector3.FORWARD.rotated(Vector3.UP, TRAY_ROTATION),
	)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var viewport_size := get_viewport().get_visible_rect().size
	var aspect_ratio := viewport_size.x / viewport_size.y
	var group_size := maximum - minimum
	_camera.size = maxf(group_size.z + 0.5, (group_size.x + 0.5) / aspect_ratio)
	_light.shadow_enabled = false
	_light.light_energy = 1.8
	_light.look_at_from_position(TRAY_OFFSET + Vector3.UP * 12.0, TRAY_OFFSET, Vector3.FORWARD)

func _restore_roll_view() -> void:
	_camera.global_position = _roll_camera_position
	_camera.global_basis = _roll_camera_basis
	_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	_light.shadow_enabled = true
	_light.light_energy = _roll_light_energy
	_light.global_basis = _roll_light_basis

func _clear_dice() -> void:
	_finish_timer.stop()
	_roll_active = false
	_fall_times.clear()
	for die in _dice:
		die.queue_free()
	_dice.clear()
