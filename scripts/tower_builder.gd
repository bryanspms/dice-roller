class_name TowerBuilder
extends RefCounted

static func build(parent: Node3D) -> void:
	var root := Node3D.new()
	root.name = "DiceTower"
	parent.add_child(root)
	_add_box(root, "Tray", Vector3(12, 0.4, 9), Vector3(0, -0.2, 0), Color(0.08, 0.28, 0.14), true)
	_add_box(root, "BackWall", Vector3(12, 3.0, 0.25), Vector3(0, 1.3, -4.4), Color(0.35, 0.7, 0.78, 0.22), true)
	_add_box(root, "LeftWall", Vector3(0.25, 3.0, 9), Vector3(-5.9, 1.3, 0), Color(0.35, 0.7, 0.78, 0.22), true)
	_add_box(root, "RightWall", Vector3(0.25, 3.0, 9), Vector3(5.9, 1.3, 0), Color(0.35, 0.7, 0.78, 0.22), true)
	_add_box(root, "FrontWall", Vector3(12, 1.1, 0.25), Vector3(0, 0.35, 4.4), Color(0.35, 0.7, 0.78, 0.22), true)

	for index in range(3):
		_add_box(
			root,
			"Baffle%d" % index,
			Vector3(2.8, 0.16, 0.5),
			Vector3(-2.0 + index * 2.0, 5.0 - index * 1.2, -0.7 if index % 2 == 0 else 0.7),
			Color(0.45, 0.78, 0.84, 0.3),
			true,
		)

static func _add_box(
	parent: Node3D, node_name: String, size: Vector3, position: Vector3, color: Color, is_solid: bool
) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = position
	body.add_to_group("impact_surface")
	parent.add_child(body)

	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if color.a < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
	material.roughness = 0.25
	mesh_instance.material_override = material
	body.add_child(mesh_instance)

	if is_solid:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		body.add_child(collision)
