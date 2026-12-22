extends Node3D

const UI_SCRIPT := preload("res://scripts/gui.gd")
const TowerBuilderScript := preload("res://scripts/tower_builder.gd")
const DIE_SCRIPT := preload("res://scripts/die.gd")
const DIE_TYPES := ["d4", "d6", "d8", "d10", "d12", "d20", "d100"]
const TRAY_OFFSET := Vector3(1.5, 0.0, 0.0)
const TRAY_ROTATION := deg_to_rad(25.0)
const RAIN_SCREEN_MARGIN := 56.0
const RAIN_HEIGHT_VARIATION := 2.0
const ROLL_DURATION := 10.0
const FALL_RECOVERY_DELAY := 3.0
const ROW_SPACING := 0.18
const DROP_BATCH_SIZE := 4
const DROP_BATCH_INTERVAL := 0.35
const DROP_SPREAD_IMPULSE := 3.2
const ZOOM_STEP := 0.12
const MIN_ROLL_FOV := 35.0
const MAX_ROLL_FOV := 75.0
const AUTO_ZOOM_TARGET_FOV := 58.0
const AUTO_ZOOM_DEGREES_PER_SECOND := 1.8
const MIN_RESULT_SIZE := 3.0
const MAX_RESULT_SIZE := 40.0
const RESULT_ZOOM_FACTOR := 0.1
const NEBULA_CREDIT_CROP := 74.0 / (720.0 - 74.0)

var _ui: CanvasLayer
var _dice: Array[Die] = []
var _camera: Camera3D
var _light: DirectionalLight3D
var _background_video: VideoStreamPlayer
var _background_credit: PanelContainer
var _background_credit_width := 0.0
var _roll_camera_position := Vector3.ZERO
var _roll_camera_basis := Basis.IDENTITY
var _roll_camera_fov := 75.0
var _roll_light_energy := 1.4
var _roll_light_basis := Basis.IDENTITY
var _finish_timer: Timer
var _drop_timer: Timer
var _last_counts: Dictionary
var _last_physics := true
var _last_audio := true
var _roll_active := false
var _auto_zoom_active := false
var _showing_results := false
var _roll_request_id := 0
var _fall_times: Dictionary = {}
var _pending_drops: Array[Die] = []
var _current_dice_color := UI_SCRIPT.DEFAULT_DICE_COLOR
var _current_markings_color := UI_SCRIPT.DEFAULT_MARKINGS_COLOR

func _ready() -> void:
	randomize()
	_build_environment()
	var tower := TowerBuilderScript.build(self)
	tower.position = TRAY_OFFSET
	tower.rotation.y = TRAY_ROTATION

	_ui = UI_SCRIPT.new()
	_ui.roll_requested.connect(_roll)
	_ui.zoom_requested.connect(_zoom_camera)
	_ui.exit_requested.connect(_exit)
	_ui.dice_colors_changed.connect(_set_dice_colors)
	_ui.background_video_changed.connect(_set_background_video)
	_ui.back_requested.connect(_back_to_roll_view)
	_ui.tray_color_changed.connect(func(color: Color) -> void:
		TowerBuilderScript.set_tray_color(tower, color)
	)
	_ui.tray_transparency_changed.connect(func(transparent: bool) -> void:
		TowerBuilderScript.set_tray_transparent(tower, transparent)
	)
	add_child(_ui)
	var panel := _ui.get_child(0) as Control
	panel.resized.connect(_position_background_credit)
	get_viewport().size_changed.connect(_position_background_credit)
	_position_background_credit()
	_set_background_video(_ui.background_video.get_selected_metadata())
	TowerBuilderScript.set_tray_color(tower, _ui.tray_color.color)
	TowerBuilderScript.set_tray_transparent(tower, _ui._transparent.button_pressed)
	_set_dice_colors(_ui.dice_color.color, _ui.markings_color.color)

	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager:
		audio_manager.start_background_music()

	_finish_timer = Timer.new()
	_finish_timer.one_shot = true
	_finish_timer.timeout.connect(_finish_roll)
	add_child(_finish_timer)

	_drop_timer = Timer.new()
	_drop_timer.one_shot = true
	_drop_timer.timeout.connect(_release_drop_batch)
	add_child(_drop_timer)

func _physics_process(delta: float) -> void:
	if _roll_active:
		_track_fallen_dice(delta)
		_update_auto_zoom(delta)

func _exit() -> void:
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager:
		await audio_manager.play_exit_sequence()
	get_tree().quit()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_camera(1.0)
			get_viewport().set_input_as_handled()
		elif mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_camera(-1.0)
			get_viewport().set_input_as_handled()
	elif event is InputEventMagnifyGesture:
		var magnify_event := event as InputEventMagnifyGesture
		_zoom_camera((magnify_event.factor - 1.0) / ZOOM_STEP)
		get_viewport().set_input_as_handled()

func _build_environment() -> void:
	_camera = Camera3D.new()
	_camera.current = true
	_camera.look_at_from_position(Vector3(8.0, 15.0, 12.0), TRAY_OFFSET, Vector3.UP)
	add_child(_camera)
	_roll_camera_position = _camera.global_position
	_roll_camera_basis = _camera.global_basis
	_roll_camera_fov = _camera.fov

	_light = DirectionalLight3D.new()
	_light.rotation_degrees = Vector3(-50, -35, 0)
	_light.light_energy = _roll_light_energy
	_light.shadow_enabled = true
	add_child(_light)
	_roll_light_basis = _light.global_basis

	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CANVAS
	environment.background_canvas_max_layer = -1
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.45, 0.55, 0.68)
	environment.ambient_light_energy = 0.8
	world.environment = environment
	add_child(world)

	var background := CanvasLayer.new()
	background.layer = -1
	add_child(background)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.add_child(black)
	_background_video = VideoStreamPlayer.new()
	_background_video.expand = true
	_background_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_background_video.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background_video.finished.connect(func() -> void: _background_video.play())
	background.add_child(_background_video)

	var credit_layer := CanvasLayer.new()
	credit_layer.layer = 0
	add_child(credit_layer)
	_background_credit = PanelContainer.new()
	_background_credit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_background_credit.anchor_right = 1.0
	credit_layer.add_child(_background_credit)
	var credit_style := StyleBoxFlat.new()
	credit_style.bg_color = Color.BLACK
	_background_credit.add_theme_stylebox_override("panel", credit_style)
	var credit := Label.new()
	credit.text = "NASA, ESA, and F. Summers, G. Bacon, Z. Levay, J. DePasquale,\n" \
		+ "L. Hustak, L. Frattare, M. Robberto (STScI), R. Hurt (Caltech/IPAC)\n" \
		+ "Acknowledgement: R. Gendler\n" \
		+ "CC BY 4.0 | Edited for looping | esahubble.org/videos/hubblecast106b/"
	credit.add_theme_font_size_override("font_size", 12)
	credit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	credit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_background_credit.add_child(credit)
	var font := credit.get_theme_font("font")
	for line in credit.text.split("\n"):
		_background_credit_width = maxf(
			_background_credit_width, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		)
	_background_credit.hide()

func _position_background_credit() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var panel := _ui.get_child(0) as Control
	var panel_right := panel.position.x + panel.size.x
	_background_credit.offset_left = maxf(
		minf(panel_right, viewport_size.x * 0.60), viewport_size.x - _background_credit_width
	)
	# The video has its own credit for standalone playback; the overlay replaces it here.
	_background_video.offset_top = -viewport_size.y * NEBULA_CREDIT_CROP \
		if _background_credit.visible else 0.0

func _set_background_video(id: String) -> void:
	_background_video.stop()
	_background_video.visible = false
	_background_credit.visible = false
	_background_video.offset_top = 0.0
	var path: String = UI_SCRIPT.BACKGROUND_VIDEOS[id]["path"]
	if path.is_empty() or (_showing_results and id == "nebula"):
		_background_video.stream = null
		return
	var stream := load(path) as VideoStream
	if stream == null:
		push_error("Could not load background video: %s" % path)
		return
	_background_video.stream = stream
	_background_video.visible = true
	_background_credit.visible = id == "nebula"
	if _background_credit.visible:
		_position_background_credit()
	_background_video.play()

func _roll(
	counts: Dictionary,
	physics_enabled: bool,
	audio_enabled: bool,
	dice_color: Color = Color(0.74, 0.08, 0.12),
	markings_color: Color = Color.BLACK,
) -> void:
	_roll_request_id += 1
	var request_id := _roll_request_id
	_restore_roll_view()
	_last_counts = counts.duplicate()
	_last_physics = physics_enabled
	_last_audio = audio_enabled
	_current_dice_color = dice_color
	_current_markings_color = markings_color
	_clear_dice()
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_enabled and audio_manager:
		audio_manager.play_dice_roll()
		await audio_manager.shake_finished
		if request_id != _roll_request_id:
			return

	_roll_active = physics_enabled
	_auto_zoom_active = physics_enabled

	var spawn_types: Array[String] = []
	for die_type: String in DIE_TYPES:
		for _index in range(int(counts.get(die_type, 0))):
			spawn_types.append(die_type)
	spawn_types.shuffle()

	var columns := 10
	var rows := maxi(7, ceili(float(spawn_types.size()) / float(columns)))
	var spawn_slots: Array[Vector2i] = []
	for row in range(rows):
		for column in range(columns):
			spawn_slots.append(Vector2i(column, row))
	spawn_slots.shuffle()

	for index in range(spawn_types.size()):
		var die_type := spawn_types[index]
		var spawn_slot := spawn_slots[index]
		var die := DIE_SCRIPT.new()
		die.configure(die_type, physics_enabled, _current_dice_color, _current_markings_color)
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
		if physics_enabled and index >= DROP_BATCH_SIZE:
			die.freeze = true
		add_child(die)
		_dice.append(die)
		if physics_enabled:
			if index < DROP_BATCH_SIZE:
				_apply_drop_impulses(die)
			else:
				_pending_drops.append(die)
		else:
			die.freeze = true
			die.reveal()

	if physics_enabled and not _pending_drops.is_empty():
		_drop_timer.start(DROP_BATCH_INTERVAL)
	_finish_timer.start(_roll_duration(spawn_types.size(), physics_enabled))

func _set_dice_colors(paint_color: Color, ink_color: Color) -> void:
	_current_dice_color = paint_color
	_current_markings_color = ink_color
	for die in _dice:
		die.set_colors(paint_color, ink_color)

func _roll_duration(die_count: int, physics_enabled: bool) -> float:
	if not physics_enabled:
		return 0.2
	var later_batch_count := maxi(0, ceili(float(die_count) / DROP_BATCH_SIZE) - 1)
	return ROLL_DURATION + later_batch_count * DROP_BATCH_INTERVAL

func _apply_drop_impulses(die: Die) -> void:
	die.apply_impulse(Vector3(
		randf_range(-DROP_SPREAD_IMPULSE, DROP_SPREAD_IMPULSE),
		randf_range(-0.8, 0.15),
		randf_range(-DROP_SPREAD_IMPULSE, DROP_SPREAD_IMPULSE),
	), Vector3.ZERO)
	die.apply_torque_impulse(Vector3(randf_range(-7.0, 7.0), randf_range(-7.0, 7.0), randf_range(-7.0, 7.0)))

func _release_drop_batch() -> void:
	for _index in range(mini(DROP_BATCH_SIZE, _pending_drops.size())):
		var die: Die = _pending_drops.pop_front()
		die.freeze = false
		_apply_drop_impulses(die)
	if not _pending_drops.is_empty():
		_drop_timer.start(DROP_BATCH_INTERVAL)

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
	var offset := landing_position - _camera.global_position
	var camera_up := _camera.global_basis.y
	var camera_forward := -_camera.global_basis.z
	var depth := camera_forward.dot(offset)
	var vertical_offset := camera_up.dot(offset)
	var height_per_unit := camera_up.y - screen_top_ratio * camera_forward.y
	return maxf((screen_top_ratio * depth - vertical_offset) / height_per_unit, 0.0)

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
	_auto_zoom_active = false
	_showing_results = true
	if _ui.background_video.get_selected_metadata() == "nebula":
		_set_background_video("nebula")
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
		var spacing := die_width + ROW_SPACING
		var max_row_length := mini(10, maxi(1, floori((17.4 + ROW_SPACING) / spacing)))
		for offset in range(0, group.size(), max_row_length):
			grouped.append(group.slice(offset, mini(offset + max_row_length, group.size())))

	var columns := 1
	var total_depth := 0.0
	for group: Array in grouped:
		columns = maxi(columns, group.size())
		group[0].settle_flat()
		group[0].align_to_grid(TRAY_ROTATION)
		total_depth += group[0].footprint_depth() + ROW_SPACING

	var z_cursor := -total_depth * 0.5
	for row in range(grouped.size()):
		var group: Array = grouped[row]
		var die_width: float = group[0].footprint_width()
		var spacing := die_width + ROW_SPACING
		var start_x := -(group.size() - 1) * spacing * 0.5
		var row_depth: float = group[0].footprint_depth() + ROW_SPACING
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
	var restore_nebula: bool = _showing_results and _ui.background_video.get_selected_metadata() == "nebula"
	_showing_results = false
	_ui.clear_result()
	if restore_nebula:
		_set_background_video("nebula")
	_auto_zoom_active = false
	_camera.global_position = _roll_camera_position
	_camera.global_basis = _roll_camera_basis
	_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	_camera.fov = _roll_camera_fov
	_light.shadow_enabled = true
	_light.light_energy = _roll_light_energy
	_light.global_basis = _roll_light_basis

func _back_to_roll_view() -> void:
	_roll_request_id += 1
	_clear_dice()
	_restore_roll_view()

func _zoom_camera(direction: float) -> void:
	if is_zero_approx(direction):
		return
	_auto_zoom_active = false
	if _camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		var scale := 1.0 / (1.0 + absf(direction) * RESULT_ZOOM_FACTOR)
		_camera.size = clampf(
			_camera.size * (scale if direction > 0.0 else 1.0 / scale),
			MIN_RESULT_SIZE,
			MAX_RESULT_SIZE,
		)
	else:
		_camera.fov = clampf(
			_camera.fov - direction * _roll_camera_fov * ZOOM_STEP,
			MIN_ROLL_FOV,
			MAX_ROLL_FOV,
		)

func _update_auto_zoom(delta: float) -> void:
	if not _auto_zoom_active or _camera.projection != Camera3D.PROJECTION_PERSPECTIVE:
		return
	_camera.fov = move_toward(
		_camera.fov,
		AUTO_ZOOM_TARGET_FOV,
		AUTO_ZOOM_DEGREES_PER_SECOND * delta,
	)
	if is_equal_approx(_camera.fov, AUTO_ZOOM_TARGET_FOV):
		_auto_zoom_active = false

func _clear_dice() -> void:
	_finish_timer.stop()
	_drop_timer.stop()
	_roll_active = false
	_auto_zoom_active = false
	_fall_times.clear()
	_pending_drops.clear()
	for die in _dice:
		die.queue_free()
	_dice.clear()
