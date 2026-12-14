extends "res://valley/masonry.gd"


func _compose() -> void:
	_block(Vector3(0, 4.37, 0), Vector3(9.1, 0.94, 54.0), STONE)
	_block(Vector3(0, 4.85, 0), Vector3(9.4, 0.24, 54.0), SHADOW)
	for row in 54:
		for col in 6:
			var finish := IVORY if (col == 0 or col == 5) else STONE
			_block(Vector3(col * 1.4 - 3.5, 4.974, row - 26.5), Vector3(1.37, 0.052, 0.976), finish)
	for edge in [-1, 1]:
		for pier in [-25.5, -8.5, 8.5, 25.5]:
			var post := Vector3(edge*4.48,6.0,pier)
			_round(post,0.39,1.3,0.69,IVORY,8)
			_round(post + Vector3.UP*1.3,0.42,0.2,1.0,GOLD,8)
			_round(post + Vector3.UP*1.5,0.42,0.95,0.0,TEAL,8)
	for z: float in [-25.55, -8.55, 8.55, 25.55]:
		_block(Vector3(0, 0.54, z), Vector3(8.7, 7.1, 3.82))
		_block(Vector3(0, -0.75, z), Vector3(9.4, 2.52, 4.7), SHADOW)
		_block(Vector3(0, 1.13, z), Vector3(9.7, 0.28, 4.02), IVORY)

	var masonry := SurfaceTool.new()
	var voussoirs := SurfaceTool.new()
	masonry.begin(Mesh.PRIMITIVE_TRIANGLES)
	voussoirs.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z: float in [-17.0, 0.0, 17.0]:
		_arch(z, masonry, voussoirs)
	_place_mesh(masonry, STONE)
	_place_mesh(voussoirs, IVORY)

	for side: int in [-1, 1]:
		var x := side * 4.49
		_block(Vector3(x, 5.43, 0), Vector3(0.43, 0.89, 54.0))
		_block(Vector3(x, 5.91, 0), Vector3(0.61, 0.17, 54.0), IVORY)
		for index: int in range(-8, 9):
			var z := index * 3.23
			_block(Vector3(x, 5.62, z), Vector3(0.63, 1.27, 0.67))
			_block(Vector3(x, 6.26, z), Vector3(0.83, 0.19, 0.87), IVORY)


func _arch(z: float, masonry: SurfaceTool, voussoirs: SurfaceTool) -> void:
	const PIECES := 19
	const SPRING := -1.05
	const HORIZONTAL := 6.77
	const VERTICAL := 4.61
	for index: int in PIECES:
		var a := PI * index / PIECES
		var b := PI * (index + 1) / PIECES
		var inner_a := Vector2(SPRING + VERTICAL * sin(a), z + HORIZONTAL * cos(a))
		var inner_b := Vector2(SPRING + VERTICAL * sin(b), z + HORIZONTAL * cos(b))
		var outer_a := Vector2(SPRING + (VERTICAL + 0.82) * sin(a), z + (HORIZONTAL + 0.79) * cos(a))
		var outer_b := Vector2(SPRING + (VERTICAL + 0.82) * sin(b), z + (HORIZONTAL + 0.79) * cos(b))
		_fascia(masonry, 4.33, [inner_a, inner_b, Vector2(4.44, inner_b.y), Vector2(4.44, inner_a.y)])
		var wedge := masonry if index % 4 == 0 else voussoirs
		_fascia(wedge, 4.52, [
			inner_a.lerp(inner_b, 0.016), inner_b.lerp(inner_a, 0.016),
			outer_b.lerp(outer_a, 0.016), outer_a.lerp(outer_b, 0.016),
		])
		_quad(masonry, [
			Vector3(-4.52, inner_a.x, inner_a.y), Vector3(4.52, inner_a.x, inner_a.y),
			Vector3(4.52, inner_b.x, inner_b.y), Vector3(-4.52, inner_b.x, inner_b.y),
		])


func _fascia(surface: SurfaceTool, x: float, points: Array[Vector2]) -> void:
	for side: int in [-1, 1]:
		var vertices: Array[Vector3] = []
		for point: Vector2 in points:
			vertices.append(Vector3(side * x, point.x, point.y))
		if side == 1:
			vertices.reverse()
		_quad(surface, vertices)


func _quad(surface: SurfaceTool, vertices: Array[Vector3]) -> void:
	for index: int in [0, 1, 2, 0, 2, 3]:
		surface.add_vertex(vertices[index])


func _place_mesh(surface: SurfaceTool, material: int) -> void:
	surface.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = surface.commit()
	node.material_override = _materials[material]
	add_child(node)
