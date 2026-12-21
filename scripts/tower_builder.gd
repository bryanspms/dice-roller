class_name TowerBuilder
extends RefCounted

const TRAY_THICKNESS := 0.4
const TRAY_SIZE := Vector2(18.0, 14.0)

static func build(parent: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "DiceTower"
	parent.add_child(root)
	_add_box(root, "Tray", Vector3(TRAY_SIZE.x, TRAY_THICKNESS, TRAY_SIZE.y), Vector3(0, -TRAY_THICKNESS / 2.0, 0), Color(0.08, 0.28, 0.14))
	_add_box(root, "BackLip", Vector3(18, 1.25, 0.2), Vector3(0, 0.55, -6.9), Color(0.05, 0.18, 0.09))
	_add_box(root, "LeftLip", Vector3(0.2, 1.25, 13.6), Vector3(-8.9, 0.55, 0), Color(0.05, 0.18, 0.09))
	_add_box(root, "RightLip", Vector3(0.2, 1.25, 13.6), Vector3(8.9, 0.55, 0), Color(0.05, 0.18, 0.09))
	_add_box(root, "FrontLip", Vector3(18, 1.25, 0.2), Vector3(0, 0.55, 6.9), Color(0.05, 0.18, 0.09))
	return root

static func _add_box(
	parent: Node3D, node_name: String, size: Vector3, position: Vector3, color: Color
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
	if node_name == "Tray":
		mesh_instance.position.y = -0.025
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if color.a < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
	material.roughness = 0.25
	mesh_instance.material_override = material
	body.add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
