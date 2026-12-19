extends SceneTree

const FACTORY := preload("res://scripts/die_mesh_factory.gd")
const DIE := preload("res://scripts/die.gd")
const EPSILON := 0.0001

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	if not _test_d10_geometry() or not _test_d10_alignment():
		quit(1)
		return
	print("D10 geometry checks passed.")
	quit()

func _test_d10_geometry() -> bool:
	var geometry: Dictionary = FACTORY._normalized_geometry("d10", 0.42)
	var vertices: Array = geometry["vertices"]
	var faces: Array = geometry["faces"]
	var markings := FACTORY.face_markings("d10")
	if faces.size() != 10 or markings.size() != 10:
		return _fail("Expected ten faces and ten markings.")

	for index in range(faces.size()):
		var face: Array = faces[index]
		if face.size() != 4:
			return _fail("Face %d is not a quadrilateral." % index)
		var a: Vector3 = vertices[face[0]]
		var b: Vector3 = vertices[face[1]]
		var c: Vector3 = vertices[face[2]]
		var d: Vector3 = vertices[face[3]]
		var normal := (b - a).cross(c - a).normalized()
		if normal.dot(a) < 0:
			normal = -normal
		if absf(normal.dot(d - a)) > EPSILON:
			return _fail("Face %d is not planar." % index)
		for vertex: Vector3 in vertices:
			if normal.dot(vertex - a) > EPSILON:
				return _fail("Face %d does not bound a convex die." % index)
		if normal.dot(markings[index]["normal"]) < 1.0 - EPSILON:
			return _fail("Face %d has a misaligned marking normal." % index)
		if markings[index]["value"] != index + 1:
			return _fail("Face %d has an incorrect value." % index)

	var triangles := FACTORY.create_mesh("d10").get_faces()
	if triangles.size() != 60:
		return _fail("Expected twenty rendered triangles.")
	var edges := {}
	var edge_directions := {}
	for index in range(0, triangles.size(), 3):
		for corner in range(3):
			var start := _vertex_index(vertices, triangles[index + corner])
			var end := _vertex_index(vertices, triangles[index + (corner + 1) % 3])
			if start < 0 or end < 0:
				return _fail("Rendered triangle uses an unexpected vertex.")
			var edge := Vector2i(mini(start, end), maxi(start, end))
			edges[edge] = edges.get(edge, 0) + 1
			edge_directions[edge] = edge_directions.get(edge, 0) + (1 if start < end else -1)
	for edge: Vector2i in edges:
		if edges[edge] != 2 or edge_directions[edge] != 0:
			return _fail("Rendered edge %s is not shared by two consistently wound triangles." % edge)

	var collision := FACTORY.create_collision("d10")
	if collision.points.size() != vertices.size():
		return _fail("Collision geometry does not match the rendered vertices.")
	for point: Vector3 in collision.points:
		if _vertex_index(vertices, point) < 0:
			return _fail("Collision geometry uses an unexpected vertex.")
	return true

func _test_d10_alignment() -> bool:
	var die := DIE.new()
	die.configure("d10", false)
	root.add_child(die)
	var markings := FACTORY.face_markings("d10", die.size_radius())
	for index in range(markings.size()):
		die.face_index = index
		die.settle_flat()
		var up: Vector3 = die.global_basis * markings[index]["normal"]
		if up.dot(Vector3.UP) < 1.0 - EPSILON:
			die.free()
			return _fail("Face %d does not settle facing up." % index)
	die.free()
	return true

func _vertex_index(vertices: Array, target: Vector3) -> int:
	for index in range(vertices.size()):
		if target.distance_squared_to(vertices[index]) < EPSILON * EPSILON:
			return index
	return -1

func _fail(message: String) -> bool:
	printerr(message)
	return false
