class_name Die
extends RigidBody3D

signal settled

const MeshFactory := preload("res://scripts/die_mesh_factory.gd")
var die_type := "d6"
var result := 1
var audio_enabled := true
var physics_enabled := true
var _settle_started := 0.0
var _age := 0.0
var _mesh: ArrayMesh
var _face_markings: Array[Dictionary] = []
var face_index := 0
var _presented := false
var _hover_callout: Label3D
var _body_material: StandardMaterial3D
var _marking_materials: Array[StandardMaterial3D] = []
var _number_labels: Array[Label3D] = []
var dice_color := Color(0.74, 0.08, 0.12)
var markings_color := Color.BLACK

func size_radius() -> float:
	return MeshFactory.standard_radius(die_type)

func footprint_width() -> float:
	return size_radius() * (2.35 if die_type == "d4" else 2.0)

func footprint_depth() -> float:
	var minimum := Vector3.ZERO
	var maximum := Vector3.ZERO
	var initialized := false
	for vertex in _mesh.get_faces():
		var world_offset: Vector3 = basis * vertex
		if not initialized:
			minimum = world_offset
			maximum = world_offset
			initialized = true
		else:
			minimum = minimum.min(world_offset)
			maximum = maximum.max(world_offset)
	var extent: Vector3 = maximum - minimum
	return extent.z

func get_mesh_bounds() -> PackedVector3Array:
	return _mesh.get_faces()

func _ready() -> void:
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	input_ray_pickable = true
	mass = maxf(1.0, pow(size_radius() / 0.42, 3) * 2.0)
	gravity_scale = 1.8
	angular_damp = 0.45
	linear_damp = 0.18

	var physics_material := PhysicsMaterial.new()
	physics_material.bounce = 0.02
	physics_material.friction = 0.95
	physics_material_override = physics_material

	var mesh_instance := MeshInstance3D.new()
	_mesh = MeshFactory.create_mesh(die_type, size_radius())
	mesh_instance.mesh = _mesh
	_body_material = StandardMaterial3D.new()
	_body_material.albedo_color = dice_color
	_body_material.roughness = 0.42
	mesh_instance.material_override = _body_material
	add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	collision.shape = MeshFactory.create_collision(die_type, size_radius())
	add_child(collision)

	_face_markings = MeshFactory.face_markings(die_type, size_radius())
	_add_face_markings()

	_hover_callout = Label3D.new()
	_hover_callout.text = "%s: %s" % [die_type.to_upper(), MeshFactory.display_value(die_type, result)]
	_hover_callout.font_size = 28
	_hover_callout.pixel_size = 0.005
	_hover_callout.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_hover_callout.fixed_size = true
	_hover_callout.modulate = Color(0.04, 0.11, 0.22)
	_hover_callout.outline_size = 10
	_hover_callout.outline_modulate = Color.WHITE
	_hover_callout.position = Vector3(0, 0.95, 0)
	_hover_callout.visible = false
	_hover_callout.no_depth_test = true
	add_child(_hover_callout)

	if not physics_enabled:
		freeze = true
	body_entered.connect(_on_body_entered)
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)

func configure(
	type_name: String,
	can_move: bool,
	paint_color: Color = Color(0.74, 0.08, 0.12),
	ink_color: Color = Color.BLACK,
) -> void:
	die_type = type_name
	physics_enabled = can_move
	dice_color = paint_color
	markings_color = ink_color
	face_index = randi_range(0, MeshFactory.sides_for(type_name) - 1)
	result = MeshFactory.face_value(type_name, face_index)
	_face_markings.clear()

func set_colors(paint_color: Color, ink_color: Color) -> void:
	dice_color = paint_color
	markings_color = ink_color
	if _body_material:
		_body_material.albedo_color = paint_color
	for material in _marking_materials:
		material.albedo_color = ink_color
	for label in _number_labels:
		label.modulate = ink_color
		label.outline_modulate = ink_color.darkened(0.65)

func reset_for_drop(spawn_position: Vector3) -> void:
	freeze = true
	global_position = spawn_position
	rotation = Vector3(randf(), randf(), randf()) * TAU
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_age = 0.0
	_settle_started = 0.0
	_presented = false
	_hover_callout.visible = false
	freeze = false

func _physics_process(delta: float) -> void:
	_age += delta
	if freeze:
		return
	_repulse_neighbors(delta)
	if linear_velocity.length() < 0.12 \
			and angular_velocity.length() < 0.2 \
			and _age > 0.75 \
			and not _is_touching_other_die():
		_settle_started += delta
		if _settle_started >= 1.0:
			_settle()
	else:
		_settle_started = 0.0

func _repulse_neighbors(delta: float) -> void:
	if _age < 0.25:
		return
	for body in get_colliding_bodies():
		if not body is Die:
			continue
		var away: Vector3 = global_position - body.global_position
		away.y = 0.0
		if away.length_squared() < 0.0001:
			away = Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0))
		apply_central_impulse(away.normalized() * (48.0 * delta))
		apply_torque_impulse(Vector3(
			randf_range(-2.0, 2.0),
			randf_range(-3.5, 3.5),
			randf_range(-2.0, 2.0),
		) * delta * 10.0)

func _is_touching_other_die() -> bool:
	for body in get_colliding_bodies():
		if body is Die:
			return true
	return false

func force_settle() -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_face_result_up()
	_raise_above_tray()
	freeze = true
	_presented = true

func align_to_grid(grid_rotation: float) -> void:
	_face_result_up()
	var face: Dictionary = _get_face_markings()[face_index]
	var face_up: Vector3 = global_basis * _face_basis(face.normal).y
	face_up.y = 0.0
	if face_up.length_squared() < 0.0001:
		_raise_above_tray()
		return
	face_up = face_up.normalized()
	var target := Vector3.FORWARD.rotated(Vector3.UP, grid_rotation)
	var yaw_rotation := _safe_rotation_between(face_up, target, Vector3.UP)
	global_basis = Basis(yaw_rotation) * global_basis
	_raise_above_tray()

func settle_flat() -> void:
	_face_result_up()
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_raise_above_tray()
	freeze = true
	_presented = true

func _settle() -> void:
	if freeze:
		return
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_face_result_up()
	_raise_above_tray()
	freeze = true
	_presented = true
	settled.emit()

func _face_result_up() -> void:
	var result_normal: Vector3 = (global_basis * _get_face_markings()[face_index].normal).normalized()
	var world_rotation := _safe_rotation_between(result_normal, Vector3.UP, Vector3.RIGHT)
	global_basis = Basis(world_rotation) * global_basis

func _safe_rotation_between(from: Vector3, to: Vector3, fallback_axis: Vector3) -> Quaternion:
	var a := from.normalized()
	var b := to.normalized()
	var dot := a.dot(b)
	if dot > 0.9999:
		return Quaternion.IDENTITY
	if dot < -0.9999:
		return Quaternion(fallback_axis.normalized(), PI)
	return Quaternion(a, b)

func _get_face_markings() -> Array[Dictionary]:
	if _face_markings.is_empty():
		_face_markings = MeshFactory.face_markings(die_type, size_radius())
	return _face_markings

func _raise_above_tray() -> void:
	const TRAY_TOP := 0.0
	const CLEARANCE := 0.015
	var lowest_y := INF
	for vertex in _mesh.get_faces():
		lowest_y = minf(lowest_y, to_global(vertex).y)
	if is_finite(lowest_y) and lowest_y < TRAY_TOP + CLEARANCE:
		global_position.y += TRAY_TOP + CLEARANCE - lowest_y

func reveal() -> void:
	_face_result_up()
	_raise_above_tray()
	_presented = true

func _add_face_markings() -> void:
	var faces := _get_face_markings()
	for index in range(faces.size()):
		var face: Dictionary = faces[index]
		if die_type == "d6":
			_add_pips(face.value, face.center, face.normal)
		else:
			_add_number(face.value, face.center, face.normal)
		if die_type == "d100" and index == face_index:
			_add_value_ring(face.center, face.normal)

func _add_value_ring(center: Vector3, normal: Vector3) -> void:
	const SEGMENTS := 32
	const RING_RADIUS := 0.15
	var face_basis := _face_basis(normal)
	var points: Array[Vector3] = []
	for index in range(SEGMENTS + 1):
		var angle := TAU * float(index) / float(SEGMENTS)
		points.append(
			center + normal * 0.022
			+ face_basis.x * cos(angle) * RING_RADIUS
			+ face_basis.y * sin(angle) * RING_RADIUS
		)
	var line := MeshInstance3D.new()
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for point in points:
		mesh.surface_add_vertex(point)
	mesh.surface_end()
	line.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = markings_color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line.material_override = material
	_marking_materials.append(material)
	add_child(line)

func _add_number(value: int, center: Vector3, normal: Vector3) -> void:
	var label := Label3D.new()
	label.text = MeshFactory.display_value(die_type, value)
	label.font_size = 32
	label.pixel_size = 0.0042
	label.modulate = markings_color
	label.outline_size = 2
	label.outline_modulate = markings_color.darkened(0.65)
	label.no_depth_test = false
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.position = center + normal * 0.012
	label.basis = _face_basis(normal)
	_number_labels.append(label)
	add_child(label)

func _add_pips(value: int, center: Vector3, normal: Vector3) -> void:
	const PIP_LAYOUTS := {
		1: [Vector2.ZERO],
		2: [Vector2(-1, -1), Vector2(1, 1)],
		3: [Vector2(-1, -1), Vector2.ZERO, Vector2(1, 1)],
		4: [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)],
		5: [Vector2(-1, -1), Vector2(1, -1), Vector2.ZERO, Vector2(-1, 1), Vector2(1, 1)],
		6: [
			Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0),
			Vector2(-1, 1), Vector2(1, 1),
		],
	}
	var face_basis := _face_basis(normal)
	var pip_material := StandardMaterial3D.new()
	pip_material.albedo_color = markings_color
	pip_material.roughness = 0.6
	_marking_materials.append(pip_material)
	for offset: Vector2 in PIP_LAYOUTS[value]:
		var pip := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.042
		sphere.height = 0.084
		sphere.radial_segments = 12
		sphere.rings = 6
		pip.mesh = sphere
		pip.material_override = pip_material
		pip.position = center + normal * 0.018 + face_basis.x * offset.x * 0.13 + face_basis.y * offset.y * 0.13
		pip.basis = face_basis
		pip.scale.z = 0.22
		add_child(pip)

func _face_basis(normal: Vector3) -> Basis:
	var forward := normal.normalized()
	var reference := Vector3.UP if absf(forward.dot(Vector3.UP)) < 0.9 else Vector3.FORWARD
	var right := reference.cross(forward).normalized()
	var up := forward.cross(right).normalized()
	return Basis(right, up, forward)

func _on_body_entered(body: Node) -> void:
	if audio_enabled and body.is_in_group("impact_surface") and linear_velocity.length() > 0.7:
		var audio_manager := get_node_or_null("/root/AudioManager")
		if audio_manager:
			audio_manager.play_collision(linear_velocity.length())

func _on_mouse_entered() -> void:
	_hover_callout.visible = _presented

func _on_mouse_exited() -> void:
	_hover_callout.visible = false
