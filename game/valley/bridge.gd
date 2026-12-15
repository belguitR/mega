extends "res://valley/masonry.gd"

const PIERS := [-25.5, -8.5, 8.5, 25.5]


func _compose() -> void:
	var colors := [Color("948878"), Color("c1b090"), Color("605b53")]
	for i in colors.size():
		_materials[i].set_shader_parameter("tint", colors[i])
	var lamp := _materials[GOLD] as StandardMaterial3D
	lamp.emission_enabled = true
	lamp.emission = Color("ff9c40")
	lamp.emission_energy_multiplier = 3.2
	_materials[BRONZE].albedo_color = Color("392f25")

	_block(Vector3(0, 4.37, 0), Vector3(9.1, 0.94, 54.0), STONE)
	_block(Vector3(0, 4.85, 0), Vector3(9.4, 0.24, 54.0), SHADOW)
	for side: int in [-1, 1]:
		var x := side * 4.49
		_block(Vector3(x, 5.12, 0), Vector3(0.52, 0.32, 54))
		_block(Vector3(x, 6.09, 0), Vector3(0.56, 0.18, 54), IVORY)
		for index in range(-9, 10):
			if index % 6 == 3 or index % 6 == -3:
				continue
			_block(Vector3(x, 5.61, index * 17.0 / 6), Vector3(0.56, 1.26, 0.5))
		for z: float in PIERS:
			# Carry each shaft down to the river as one foundation.
			_round(Vector3(x, -2, z), 0.65, 10.36, 0.78, SHADOW, 8)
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

	_flush()
	var first_detail := get_child_count()
	_paving()
	for side: int in [-1, 1]:
		var x := side * 4.49
		_parapet(x)
		for z: float in PIERS:
			_pinnacle(Vector3(x, 0, z), side)
	_flush()
	# The existing deck, rail and shaft bodies support the carved details.
	for i in range(first_detail, get_child_count()):
		get_child(i).remove_meta("placements")


func _paving() -> void:
	var stones := StandardMaterial3D.new()
	stones.albedo_texture = preload("res://assets/vale/cobblestone_floor_08_Diffuse.jpg")
	stones.albedo_color = Color("aca694")
	stones.normal_enabled = true
	stones.normal_texture = preload("res://assets/vale/cobblestone_floor_08_nor_gl.jpg")
	stones.roughness_texture = preload("res://assets/vale/cobblestone_floor_08_Rough.jpg")
	stones.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	stones.uv1_scale = Vector3(1.75, 13.5, 1)
	_materials.append(stones)
	_block(Vector3(0, 4.975, 0), Vector3(7, 0.05, 54), _materials.size() - 1)
	for side: int in [-1, 1]:
		for i in 72:
			var finish := STONE if i % 7 != 3 else SHADOW
			_block(Vector3(side * 3.91, 4.98, i * 0.75 - 26.625), Vector3(0.8, 0.07, 0.735), finish)
		_block(Vector3(side * 3.54, 4.99, 0), Vector3(0.09, 0.06, 54), IVORY)


func _parapet(x: float) -> void:
	_block(Vector3(x, 4.62, 0), Vector3(0.68, 0.21, 54), STONE)
	_block(Vector3(x, 5.29, 0), Vector3(0.57, 0.085, 54), IVORY)
	_block(Vector3(x, 5.97, 0), Vector3(0.42, 0.12, 54), SHADOW)
	const STEP := 17.0 / 24
	for i in range(-38, 39):
		var post := Vector3(x, 5.32, i * STEP)
		if i % 4 == 0:
			_round(post + Vector3.UP * 0.88, 0.42, 0.13, 0.75, IVORY, 8)
			_round(post + Vector3.UP * 1.01, 0.24, 0.36, 0.0, STONE, 8)
		else:
			_round(post, 0.099, 0.41, 1, STONE, 8)
			_round(post + Vector3.UP * 0.28, 0.12, 0.1, 1.35, IVORY, 8)
		for direction: int in [-1, 1]:
			var corner := post + Vector3(0, 0.53, direction * 0.125)
			_rib(post + Vector3.UP * 0.31, corner)
			_rib(corner, post + Vector3(0, 0.69, direction * STEP * 0.5))


func _rib(a: Vector3, b: Vector3) -> void:
	_frame = Transform3D(Basis(Vector3.RIGHT, atan2(b.z - a.z, b.y - a.y)), (a + b) / 2)
	_block(Vector3.ZERO, Vector3(0.22, a.distance_to(b) + 0.04, 0.12), STONE)
	_frame = Transform3D.IDENTITY


func _pinnacle(origin: Vector3, side: int) -> void:
	_frame.origin = origin
	_round(Vector3(0, 0.1, 0), 0.96, 4.49, 0.78, STONE, 8)
	_round(Vector3(0, 4.49, 0), 0.81, 0.48, 0.9, IVORY, 8)
	_round(Vector3(0, 4.95, 0), 0.76, 1.43, 0.88, STONE, 8)
	for y: float in [5.15, 6.36, 8.28]:
		_round(Vector3(0, y, 0), 0.76, 0.12, 1, IVORY, 8)
		_round(Vector3(0, y - 0.14, 0), 0.6, 0.14, 1.25, STONE, 8)

	var height := 3.6 if absf(origin.z) > 20 else 2.45
	_round(Vector3(0, 8.39, 0), 0.64, height, 0, STONE, 8)
	for i in 8:
		var radial := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 8)
		var shaft := radial * 0.56 + Vector3.UP * 6.46
		_round(shaft, 0.105, 1.76, 1, IVORY, 8)
		_round(shaft + Vector3.UP * 1.44, 0.12, 0.22, 1.35, STONE, 8)
		if i % 2:
			var turret := radial * 0.59 + Vector3.UP * 8.39
			_round(turret, 0.185, 0.35, 1, IVORY, 8)
			_round(turret + Vector3.UP * 0.35, 0.185, 1.12, 0, STONE, 8)
		for j in range(1, 6):
			var t := j / 6.0
			var leaf := radial * (0.63 * (1 - t)) + Vector3.UP * (8.39 + height * t)
			_round(leaf, 0.089, 0.24, 0, IVORY, 6)
	var tip := Vector3.UP * (8.28 + height)
	_round(tip, 0.125, 0.17, 1, BRONZE, 8)
	_round(tip + Vector3.UP * 0.17, 0.105, 0.68, 0, BRONZE, 8)
	_lantern(-side)
	_frame = Transform3D.IDENTITY


func _lantern(direction: int) -> void:
	_block(Vector3(direction * 0.94, 8.02, 0), Vector3(1.04, 0.075, 0.075), BRONZE)
	var base := Vector3(direction * 1.29, 6.97, 0)
	_round(base, 0.065, 0.19, 4, BRONZE, 8)
	_round(base + Vector3.UP * 0.19, 0.19, 0.46, 1, GOLD, 8)
	for i in 8:
		var offset := Vector3(0.20, 0.18, 0).rotated(Vector3.UP, i * TAU / 8)
		_round(base + offset, 0.018, 0.49, 1, BRONZE, 6)
	_round(base + Vector3.UP * 0.65, 0.30, 0.28, 0, BRONZE, 8)
	_round(base + Vector3.UP * 0.88, 0.035, 0.38, 0, BRONZE, 8)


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
