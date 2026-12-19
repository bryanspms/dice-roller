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
var _label: Label3D

func _ready() -> void:
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	angular_damp = 0.25
	linear_damp = 0.1

	var physics_material := PhysicsMaterial.new()
	physics_material.bounce = 0.08
	physics_material.friction = 0.85
	physics_material_override = physics_material

	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = MeshFactory.create_mesh(die_type)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.74, 0.08, 0.12)
	material.roughness = 0.42
	mesh_instance.material_override = material
	add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	collision.shape = MeshFactory.create_collision(die_type)
	add_child(collision)

	_label = Label3D.new()
	_label.text = str(result)
	_label.pixel_size = 0.008
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position.y = 0.65
	_label.visible = false
	add_child(_label)

	if not physics_enabled:
		freeze = true
	body_entered.connect(_on_body_entered)

func configure(type_name: String, can_move: bool) -> void:
	die_type = type_name
	physics_enabled = can_move
	result = randi_range(1, MeshFactory.sides_for(type_name))

func _physics_process(delta: float) -> void:
	_age += delta
	if freeze:
		return
	if linear_velocity.length() < 0.12 and angular_velocity.length() < 0.2 and _age > 0.75:
		_settle_started += delta
		if _settle_started >= 1.0:
			_settle()
	else:
		_settle_started = 0.0

func force_settle() -> void:
	_settle()

func _settle() -> void:
	if freeze:
		return
	freeze = true
	_label.visible = true
	settled.emit()

func reveal() -> void:
	_label.visible = true

func _on_body_entered(body: Node) -> void:
	if audio_enabled and body.is_in_group("impact_surface") and linear_velocity.length() > 0.7:
		var audio_manager := get_node_or_null("/root/AudioManager")
		if audio_manager:
			audio_manager.play_collision(linear_velocity.length())
