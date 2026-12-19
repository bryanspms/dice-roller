class_name DieMeshFactory
extends RefCounted

const DIE_SIDES := {
	"d4": 4,
	"d6": 6,
	"d8": 8,
	"d10": 10,
	"d12": 12,
	"d20": 20,
	"d100": 100,
}

static func sides_for(die_type: String) -> int:
	return DIE_SIDES.get(die_type, 6)

static func create_mesh(die_type: String, radius: float = 0.42) -> ArrayMesh:
	var geometry := _geometry_for(die_type, radius)
	var vertices: Array = geometry["vertices"]
	var faces: Array = geometry["faces"]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

	for face in faces:
		var points := _face_vertices(vertices, face)
		_add_face(surface, points)

	surface.index()
	surface.generate_normals()
	return surface.commit()

static func create_collision(die_type: String, radius: float = 0.42) -> ConvexPolygonShape3D:
	var geometry := _geometry_for(die_type, radius)
	var shape := ConvexPolygonShape3D.new()
	shape.points = PackedVector3Array(geometry["vertices"])
	return shape

static func _geometry_for(die_type: String, radius: float) -> Dictionary:
	match die_type:
		"d4":
			return _tetrahedron(radius)
		"d6":
			return _cube(radius)
		"d8":
			return _octahedron(radius)
		"d10":
			return _ring_solid(5, radius, radius * 0.9)
		"d12":
			return _ring_solid(6, radius, radius * 0.95)
		"d20":
			return _icosahedron(radius)
		"d100":
			return _ring_solid(10, radius, radius)
		_:
			return _cube(radius)

static func _tetrahedron(radius: float) -> Dictionary:
	var scale := radius * 1.25
	return {
		"vertices": [
			Vector3(scale, scale, scale),
			Vector3(-scale, -scale, scale),
			Vector3(-scale, scale, -scale),
			Vector3(scale, -scale, -scale),
		],
		"faces": [[0, 1, 2], [0, 3, 1], [0, 2, 3], [1, 3, 2]],
	}

static func _cube(radius: float) -> Dictionary:
	return {
		"vertices": [
			Vector3(-radius, -radius, -radius),
			Vector3(radius, -radius, -radius),
			Vector3(radius, radius, -radius),
			Vector3(-radius, radius, -radius),
			Vector3(-radius, -radius, radius),
			Vector3(radius, -radius, radius),
			Vector3(radius, radius, radius),
			Vector3(-radius, radius, radius),
		],
		"faces": [
			[0, 2, 1], [0, 3, 2], [4, 5, 6], [4, 6, 7],
			[0, 1, 5], [0, 5, 4], [3, 7, 6], [3, 6, 2],
			[0, 4, 7], [0, 7, 3], [1, 2, 6], [1, 6, 5],
		],
	}

static func _octahedron(radius: float) -> Dictionary:
	return {
		"vertices": [
			Vector3(0, radius, 0), Vector3(0, -radius, 0),
			Vector3(radius, 0, 0), Vector3(-radius, 0, 0),
			Vector3(0, 0, radius), Vector3(0, 0, -radius),
		],
		"faces": [
			[0, 2, 4], [0, 4, 3], [0, 3, 5], [0, 5, 2],
			[1, 4, 2], [1, 3, 4], [1, 5, 3], [1, 2, 5],
		],
	}

static func _ring_solid(segments: int, radius: float, height: float) -> Dictionary:
	var vertices: Array[Vector3] = []
	var faces: Array = []
	for ring in range(2):
		for i in range(segments):
			var angle := TAU * float(i) / float(segments)
			vertices.append(Vector3(cos(angle) * radius, (height if ring == 1 else -height), sin(angle) * radius))

	for i in range(segments):
		var next := (i + 1) % segments
		faces.append([i, next, next + segments])
		faces.append([i, next + segments, i + segments])

	return {"vertices": vertices, "faces": faces}

static func _icosahedron(radius: float) -> Dictionary:
	var phi := (1.0 + sqrt(5.0)) * 0.5
	var vertices: Array = [
		Vector3(-1, phi, 0), Vector3(1, phi, 0), Vector3(-1, -phi, 0), Vector3(1, -phi, 0),
		Vector3(0, -1, phi), Vector3(0, 1, phi), Vector3(0, -1, -phi), Vector3(0, 1, -phi),
		Vector3(phi, 0, -1), Vector3(phi, 0, 1), Vector3(-phi, 0, -1), Vector3(-phi, 0, 1),
	]
	for i in range(vertices.size()):
		vertices[i] = vertices[i].normalized() * radius

	return {
		"vertices": vertices,
		"faces": [
			[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11],
			[1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
			[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9],
			[4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1],
		],
	}

static func _face_vertices(vertices: Array, face: Array) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for index in face:
		points.append(vertices[index])
	return points

static func _add_face(surface: SurfaceTool, points: Array[Vector3]) -> void:
	for i in range(1, points.size() - 1):
		surface.add_vertex(points[0])
		surface.add_vertex(points[i])
		surface.add_vertex(points[i + 1])
