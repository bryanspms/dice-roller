class_name TowerBuilder
extends RefCounted

const TRAY_THICKNESS := 0.4
const TRAY_SIZE := Vector2(18.0, 14.0)
const DEFAULT_TRAY_COLOR := Color(0.08, 0.28, 0.14)
const DEFAULT_LIP_COLOR := Color(0.05, 0.18, 0.09)
const TRANSPARENT_ALPHA := 0.12

static func build(parent: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "DiceTower"
	parent.add_child(root)
	_add_box(root, "Tray", Vector3(TRAY_SIZE.x, TRAY_THICKNESS, TRAY_SIZE.y), Vector3(0, -TRAY_THICKNESS / 2.0, 0), DEFAULT_TRAY_COLOR)
	_add_box(root, "BackLip", Vector3(18, 1.25, 0.2), Vector3(0, 0.55, -6.9), DEFAULT_LIP_COLOR)
	_add_box(root, "LeftLip", Vector3(0.2, 1.25, 13.6), Vector3(-8.9, 0.55, 0), DEFAULT_LIP_COLOR)
	_add_box(root, "RightLip", Vector3(0.2, 1.25, 13.6), Vector3(8.9, 0.55, 0), DEFAULT_LIP_COLOR)
	_add_box(root, "FrontLip", Vector3(18, 1.25, 0.2), Vector3(0, 0.55, 6.9), DEFAULT_LIP_COLOR)
	return root

static func set_tray_color(root: Node3D, color: Color) -> void:
	var lip_color := Color(
		color.r * DEFAULT_LIP_COLOR.r / DEFAULT_TRAY_COLOR.r,
		color.g * DEFAULT_LIP_COLOR.g / DEFAULT_TRAY_COLOR.g,
		color.b * DEFAULT_LIP_COLOR.b / DEFAULT_TRAY_COLOR.b,
	)
	for node_name in ["Tray", "BackLip", "LeftLip", "RightLip", "FrontLip"]:
		var body := root.get_node(node_name)
		var mesh := body.get_child(0) as MeshInstance3D
		var material := mesh.material_override as StandardMaterial3D
		var shade := color if node_name == "Tray" else lip_color
		shade.a = material.albedo_color.a
		material.albedo_color = shade

static func set_tray_transparent(root: Node3D, transparent: bool) -> void:
	for node_name in ["Tray", "BackLip", "LeftLip", "RightLip", "FrontLip"]:
		var body := root.get_node(node_name)
		var mesh := body.get_child(0) as MeshInstance3D
		var material := mesh.material_override as StandardMaterial3D
		var color := material.albedo_color
		color.a = TRANSPARENT_ALPHA if transparent else 1.0
		material.albedo_color = color
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if transparent \
			else BaseMaterial3D.TRANSPARENCY_DISABLED
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if transparent \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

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
