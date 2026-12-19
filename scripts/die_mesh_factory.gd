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

const SIZE_RATIOS := {
	"d4": 17.0 / 16.0,
	"d6": 1.0,
	"d8": 15.5 / 16.0,
	"d10": 1.0,
	"d12": 18.0 / 16.0,
	"d20": 21.0 / 16.0,
	"d100": 2.0,
}

static func sides_for(die_type: String) -> int:
	return DIE_SIDES.get(die_type, 6)

static func standard_radius(die_type: String) -> float:
	return 0.42 * SIZE_RATIOS.get(die_type, 1.0)

static func create_mesh(die_type: String, radius: float = 0.42) -> ArrayMesh:
	var geometry := _normalized_geometry(die_type, radius)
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
	var geometry := _normalized_geometry(die_type, radius)
	var shape := ConvexPolygonShape3D.new()
	shape.points = PackedVector3Array(geometry["vertices"])
	return shape

static func face_markings(die_type: String, radius: float = 0.42) -> Array[Dictionary]:
	var geometry := _normalized_geometry(die_type, radius)
	var vertices: Array = geometry["vertices"]
	var faces: Array = geometry.get("mark_faces", geometry["faces"])
	var markings: Array[Dictionary] = []
	for face_index in range(faces.size()):
		var face = faces[face_index]
		var center := Vector3.ZERO
		for index in face:
			center += vertices[index]
		center /= float(face.size())
		var normal := center.normalized()
		if die_type == "d10":
			var a: Vector3 = vertices[face[0]]
			var b: Vector3 = vertices[face[1]]
			var c: Vector3 = vertices[face[2]]
			normal = (b - a).cross(c - a).normalized()
			if normal.dot(center) < 0.0:
				normal = -normal
		markings.append({
			"center": center,
			"normal": normal,
			"value": face_value(die_type, face_index),
		})
	return markings

static func face_value(die_type: String, face_index: int) -> int:
	if die_type == "d100":
		return face_index + 1
	return face_index + 1

static func display_value(_die_type: String, value: int) -> String:
	return str(value)

static func _geometry_for(die_type: String, radius: float) -> Dictionary:
	match die_type:
		"d4":
			return _tetrahedron(radius)
		"d6":
			return _cube(radius)
		"d8":
			return _octahedron(radius)
		"d10":
			return _trapezohedron(5, radius)
		"d12":
			return _dodecahedron(radius)
		"d20":
			return _icosahedron(radius)
		"d100":
			return _hundred_face_die(radius)
		_:
			return _cube(radius)

static func _normalized_geometry(die_type: String, radius: float) -> Dictionary:
	var geometry := _geometry_for(die_type, radius)
	var vertices: Array = geometry["vertices"]
	var minimum: Vector3 = vertices[0]
	var maximum: Vector3 = vertices[0]
	for vertex: Vector3 in vertices:
		minimum = minimum.min(vertex)
		maximum = maximum.max(vertex)
	var extent: Vector3 = maximum - minimum
	var scale := radius * 2.0 / maxf(extent.x, maxf(extent.y, extent.z))
	for index in range(vertices.size()):
		vertices[index] *= scale
	geometry["vertices"] = vertices
	return geometry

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
		"mark_faces": [
			[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4],
			[3, 2, 6, 7], [0, 4, 7, 3], [1, 2, 6, 5],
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

static func _trapezohedron(segments: int, radius: float) -> Dictionary:
	var vertices: Array[Vector3] = []
	var faces: Array = []
	var top := 0
	var bottom := 1
	vertices.append(Vector3.UP * radius)
	vertices.append(Vector3.DOWN * radius)

	# This ring height makes each four-vertex face planar.
	var ring_height := radius * (1.0 - cos(PI / segments)) / (1.0 + cos(PI / segments))
	for i in range(segments):
		var angle := TAU * float(i) / float(segments)
		vertices.append(Vector3(cos(angle) * radius * 0.78, ring_height, sin(angle) * radius * 0.78))
		vertices.append(Vector3(
			cos(angle + PI / float(segments)) * radius * 0.78,
			-ring_height,
			sin(angle + PI / float(segments)) * radius * 0.78,
		))

	for i in range(segments):
		var upper := 2 + i * 2
		var lower := 3 + i * 2
		var next_upper := 2 + ((i + 1) % segments) * 2
		var next_lower := 3 + ((i + 1) % segments) * 2
		faces.append([top, upper, lower, next_upper])
		faces.append([bottom, lower, next_upper, next_lower])
	return {"vertices": vertices, "faces": faces, "mark_faces": faces}

static func _dodecahedron(radius: float) -> Dictionary:
	var ico := _icosahedron(1.0)
	var ico_vertices: Array = ico["vertices"]
	var ico_faces: Array = ico["faces"]
	var vertices: Array = []

	for face in ico_faces:
		var center: Vector3 = (
			ico_vertices[face[0]] + ico_vertices[face[1]] + ico_vertices[face[2]]
		) / 3.0
		vertices.append(center.normalized() * radius)

	var faces: Array = []
	for vertex_index in range(ico_vertices.size()):
		var adjacent: Array[int] = []
		for face_index in range(ico_faces.size()):
			if vertex_index in ico_faces[face_index]:
				adjacent.append(face_index)
		var normal: Vector3 = ico_vertices[vertex_index].normalized()
		var axis_reference := Vector3.UP
		if absf(normal.dot(axis_reference)) > 0.9:
			axis_reference = Vector3.RIGHT
		var tangent := axis_reference.cross(normal).normalized()
		var bitangent := normal.cross(tangent)
		adjacent.sort_custom(func(a: int, b: int) -> bool:
			var a_vector: Vector3 = vertices[a] - vertices[a].dot(normal) * normal
			var b_vector: Vector3 = vertices[b] - vertices[b].dot(normal) * normal
			return atan2(a_vector.dot(bitangent), a_vector.dot(tangent)) < atan2(b_vector.dot(bitangent), b_vector.dot(tangent))
		)
		faces.append(adjacent)
	return {"vertices": vertices, "faces": faces}

static func _hundred_face_die(radius: float) -> Dictionary:
	const SEGMENTS := 10
	const BANDS := 10
	var vertices: Array[Vector3] = [Vector3.UP * radius]
	var faces: Array = []
	for band in range(1, BANDS):
		var latitude := -PI * 0.5 + PI * float(band) / float(BANDS)
		var ring_radius := cos(latitude) * radius
		var y := sin(latitude) * radius
		for i in range(SEGMENTS):
			var angle := TAU * float(i) / float(SEGMENTS)
			vertices.append(Vector3(cos(angle) * ring_radius, y, sin(angle) * ring_radius))
	vertices.append(Vector3.DOWN * radius)

	var bottom := vertices.size() - 1
	for i in range(SEGMENTS):
		var next := (i + 1) % SEGMENTS
		faces.append([0, 1 + (BANDS - 2) * SEGMENTS + next, 1 + (BANDS - 2) * SEGMENTS + i])
		faces.append([bottom, 1 + i, 1 + next])

	for band in range(BANDS - 2):
		for i in range(SEGMENTS):
			var next := (i + 1) % SEGMENTS
			var lower := 1 + band * SEGMENTS + i
			var next_lower := 1 + band * SEGMENTS + next
			var upper := 1 + (band + 1) * SEGMENTS + i
			var next_upper := 1 + (band + 1) * SEGMENTS + next
			faces.append([lower, next_lower, next_upper, upper])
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
		var a := points[0]
		var b := points[i]
		var c := points[i + 1]
		var center := (a + b + c) / 3.0
		if (b - a).cross(c - a).dot(center) < 0.0:
			var swap := b
			b = c
			c = swap
		surface.add_vertex(a)
		surface.add_vertex(b)
		surface.add_vertex(c)
