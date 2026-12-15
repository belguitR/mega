extends Node3D
## Market row facing the riverside road. Batch shared geometry across all four houses.

const OAK := "47372e"
const WOOD := "805940"
const GOLD := "ba8849"
const LEAF := "43482a"
const WALLS := ["8b7763", "a49a80", "877c6d", "ac937a"]
const GLASS := "ffc36c"
const TEAL := "324346"
const ROOF := ["373639", "494440", "494a48", "524f4d", "403d39"]
const BOX := 0
const ROUND := 1
const CASK := 2
const GABLE := 3
const IVY := 4
const AMBER := "b36f39"

var _origin := Vector3.ZERO
var _meshes: Array[Mesh] = []
var _batches := {}
var _linen := SurfaceTool.new()


func build(height: Callable) -> void:
	var ball := SphereMesh.new()
	ball.radial_segments = 8
	ball.rings = 4
	var cask := CylinderMesh.new()
	cask.radial_segments = 12
	cask.height = 1.0
	_meshes = [BoxMesh.new(), ball, cask, _gable_mesh(), _leaf_mesh()]
	_linen.begin(Mesh.PRIMITIVE_TRIANGLES)
	for house in range(4):
		var z := 32.0 + 10.0 * house
		_origin = Vector3(-10.0, height.call(-10.0, z), z)
		_cottage(house)
		_market(house)
	_linen.generate_normals()
	var canopies := MeshInstance3D.new()
	canopies.mesh = _linen.commit()
	var cloth := ShaderMaterial.new()
	cloth.shader = preload("res://valley/market_linen.gdshader")
	cloth.set_shader_parameter("wear", preload("res://assets/vale/rough_plaster_03.jpg"))
	canopies.material_override = cloth
	add_child(canopies)
	for batch: Dictionary in _batches.values():
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = _meshes[batch.shape]
		instances.use_colors = true
		instances.instance_count = batch.transforms.size()
		for i: int in instances.instance_count:
			instances.set_instance_color(i, batch.colors[i])
			instances.set_instance_transform(i, batch.transforms[i])
		var group := MultiMeshInstance3D.new()
		group.multimesh = instances
		group.material_override = _finish(batch.finish)
		add_child(group)
	_batches.clear()


func _finish(kind: String) -> Material:
	if kind in ["wood", "lime", "pane"]:
		var surface := ShaderMaterial.new()
		surface.shader = preload("res://valley/market.gdshader")
		surface.set_shader_parameter("grain", preload("res://assets/vale/wood_table_001.jpg"))
		surface.set_shader_parameter("lime", preload("res://assets/vale/rough_plaster_03.jpg"))
		surface.set_shader_parameter("timber", kind == "wood")
		surface.set_shader_parameter("pane", kind == "pane")
		return surface
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.8
	if kind == "ivy":
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if kind == "glass":
		material.emission_enabled = true
		material.emission = Color(GLASS)
		material.emission_energy_multiplier = 1.65
	return material


func _part(at: Vector3, size: Vector3, color: String, shape := BOX,
		rotation := Basis.IDENTITY) -> void:
	var finish := "plain"
	if shape == IVY:
		finish = "ivy"
	elif color == AMBER:
		finish = "pane"
	elif color in [OAK, WOOD, "a97848", "714b32", "694935"]:
		finish = "wood"
	elif color in WALLS or color in ROOF:
		finish = "lime"
	elif color == GLASS:
		finish = "glass"
	var key := "%s%s" % [shape, finish]
	if not _batches.has(key):
		_batches[key] = {"shape": shape, "finish": finish, "transforms": [], "colors": []}
	_batches[key].colors.append(Color(color).srgb_to_linear())
	_batches[key].transforms.append(Transform3D(rotation.scaled_local(size), _origin + at))


func _beam(from: Vector3, to: Vector3, width: float, depth: float, color: String) -> void:
	var axis := to - from
	var rotation := Basis(Quaternion(Vector3.UP, axis.normalized()))
	_part((from + to) * 0.5, Vector3(width, axis.length(), depth), color, BOX, rotation)


func _gable_mesh() -> Mesh:
	# Front and rear infill triangles. Both sloping edges meet the roof boards.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face in [-1.0, 1.0]:
		surface.set_normal(Vector3(face, 0, 0))
		surface.add_vertex(Vector3(face * 0.5, 0, face * 0.5))
		surface.add_vertex(Vector3(face * 0.5, 1, 0))
		surface.add_vertex(Vector3(face * 0.5, 0, -face * 0.5))
	return surface.commit()


func _cottage(house: int) -> void:
	var plaster: String = WALLS[house]
	var eaves := 4.92 + float(house % 2) * 0.67
	var rise := 4.85 + 0.85 * cos(house * 2.4)
	_part(Vector3(0, 0.18, 0), Vector3(7.7, 0.64, 7.07), "8d8073")
	_part(Vector3(-0.02, 1.34, 0), Vector3(7.64, 2.34, 6.84), plaster)
	_part(Vector3(0.03, (2.5 + eaves) * 0.5, 0), Vector3(7.87, eaves - 2.5, 7.04), plaster)
	_part(Vector3(0.03, eaves, 0), Vector3(7.87, rise, 7.04), plaster, GABLE)
	for course in 2:
		for stone in 12:
			var z := -3.25 + float(stone) * 0.59 + float(course) * 0.11
			var tint: String = ["a39982", "938776", "b3a58b"][(stone + course * 2 + house) % 3]
			_part(Vector3(3.84, 0.075 + float(course) * 0.24, z),
				Vector3(0.11, 0.22, 0.55), tint)
	for face in [-1.0, 1.0]:
		var x: float = face * 3.98
		for level: float in [0.46, 2.48, 2.7, eaves]:
			_part(Vector3(x, level, 0), Vector3(0.22, 0.18, 7.15), OAK)
		for z in [-3.45, -1.05, 0.0, 1.05, 3.45]:
			_beam(Vector3(x, 2.6, z), Vector3(x, eaves, z), 0.20, 0.15, OAK)
		for side in [-1.0, 1.0]:
			_beam(Vector3(x, 0.42, side * 3.45), Vector3(x, 2.53, side * 3.45),
				0.2, 0.19, OAK)
			_beam(Vector3(x, 2.68, side * 2.62), Vector3(x, 3.72, side * 3.45),
				0.18, 0.16, OAK)
			_beam(Vector3(x, eaves, side * 3.57), Vector3(x, eaves + rise, 0),
				0.18, 0.19, OAK)
			_beam(Vector3(x, eaves, side * 1.7), Vector3(x, eaves + rise * 0.54, side * 1.7),
				0.18, 0.14, OAK)
			_window(x, 3.88, side * 2.06, face > 0.0)
		_beam(Vector3(x, eaves, 0), Vector3(x, eaves + rise, 0), 0.18, 0.17, OAK)
	for side in [-1.0, 1.0]:
		var edge := Vector3(0, eaves - rise * 0.15, side * 4.05)
		var ridge := Vector3(0, eaves + rise, 0)
		var roof_axis := edge - ridge
		var rotation := Basis(Quaternion(Vector3.UP, roof_axis.normalized()))
		_beam(ridge, edge, 8.67, 0.17, OAK)
		_part(edge, Vector3(8.7, 0.2, 0.2), WOOD)
		for rafter in 13:
			var support := edge + Vector3(-4.05 + rafter * 0.675, -0.14, 0)
			_part(support, Vector3(0.13, 0.15, 0.62), OAK, BOX,
				Basis(Vector3.RIGHT, side * 0.54))
		var courses := ceili(roof_axis.length() / 0.32)
		for row in courses:
			var point := ridge.lerp(edge, (row + 0.5) / courses) + Vector3.UP * 0.18
			for column in 29:
				var x := -4.25 + 0.30 * column + 0.13 * (row % 2)
				var phase := sin(7.5 * column + 3.2 * row + house + column * row)
				var tint: String = ROOF[roundi(2.0 + phase * 2.0)]
				_part(point + Vector3(x, phase * 0.016, 0), Vector3(0.295, 0.43, 0.07),
					tint, BOX, Basis(Vector3.RIGHT, -side * (0.14 + phase * 0.04)) * rotation)
		_beam(ridge + Vector3.RIGHT * 4.42, edge + Vector3.RIGHT * 4.42, 0.15, 0.30, OAK)
		for x in [-3.76, -1.3, 1.3, 3.76]:
			_beam(Vector3(x, 2.53, side * 3.52), Vector3(x, eaves, side * 3.52),
				0.16, 0.17, OAK)
	_part(Vector3(0, eaves + rise + 0.10, 0), Vector3(8.68, 0.19, 0.34), ROOF[2])
	_window(4.0, eaves + 1.16, 0, false)
	for side in [-1.0, 1.0]:
		_beam(Vector3(4, eaves, side * 0.88), Vector3(4, eaves + 2.1, side * 0.88),
			0.2, 0.15, OAK)
		_beam(Vector3(4, eaves + 2.1, side * 0.88), Vector3(4, eaves + 2.98, 0),
			0.2, 0.15, OAK)
	var stack := Vector3(-2.2 + house, eaves + rise - 0.7, 1.35)
	_part(stack, Vector3(0.88, 3.85, 0.84), WALLS[2])
	for course in 13:
		var y := 0.22 * course - 1.45
		for brick in 3:
			var block := stack + Vector3(-0.31 + brick * 0.31, y, 0.425)
			_part(block, Vector3(0.30, 0.21, 0.06), WALLS[(brick + course) % 4])
	_part(stack + Vector3.UP * 1.86, Vector3(1.05, 0.18, 1.0), ROOF[0])
	for pot in [-0.24, 0.24]:
		var flue := stack + Vector3(pot, 2.1 + pot * 0.32, 0)
		_part(flue, Vector3(0.34, 0.54, 0.34), "714b32", CASK)
		_part(flue + Vector3.UP * 0.27, Vector3(0.43, 0.12, 0.43), ROOF[0], CASK)
	_part(Vector3(3.91, 1.21, 0), Vector3(0.23, 2.05, 1.41), OAK)
	for board in 6:
		_part(Vector3(4.05, 1.15, -0.5 + 0.20 * board), Vector3(0.08, 1.79, 0.193),
			WOOD if board % 2 == 0 else "714b32")
	_part(Vector3(4.13, 1.06, 0.39), Vector3(0.11, 0.09, 0.09), GOLD, ROUND)
	_part(Vector3(4.25, 0.14, 0), Vector3(0.72, 0.28, 1.65), "9e9282")
	_heraldry(eaves)


func _window(x: float, y: float, z: float, flowers: bool) -> void:
	var face := signf(x)
	_part(Vector3(x, y, z), Vector3(0.22, 1.16, 1.2), OAK)
	for pane in [-0.245, 0.245]:
		for row in [-0.245, 0.245]:
			_part(Vector3(x + face * 0.12, y + row, z + pane),
				Vector3(0.025, 0.42, 0.41), AMBER)
	for side in [-1.0, 1.0]:
		_part(Vector3(x, y, z + side * 0.76), Vector3(0.19, 1.08, 0.24), "694935")
		for latch in [-0.38, 0.38]:
			_part(Vector3(x + face * 0.10, y + latch, z + side * 0.76),
				Vector3(0.035, 0.08, 0.23), WOOD)
	_part(Vector3(x, y - 0.61, z), Vector3(0.39, 0.16, 1.62), WOOD)
	if flowers:
		_part(Vector3(x + 0.20, y - 0.55, z), Vector3(0.43, 0.23, 1.22), WOOD)
		for trail in 7:
			_trailing_leaves(Vector3(x + 0.44, y - 0.46, z - 0.51 + trail * 0.17),
				3 + (trail * 3) % 5)


func _heraldry(eaves: float) -> void:
	var center := Vector3(4.25, eaves - 0.88, 0)
	_beam(center + Vector3(0, 0.77, -0.66), center + Vector3(0, 0.77, 0.66),
		0.10, 0.10, WOOD)
	_part(center, Vector3(0.053, 1.46, 1.03), TEAL)
	var hem := center - Vector3.UP * 0.73
	_part(hem, Vector3(0.053, 0.38, 1.03), TEAL, GABLE, Basis(Vector3.RIGHT, PI))
	for side in [-1.0, 1.0]:
		_beam(hem + Vector3(0.025, 0.73, side * 0.51),
			hem + Vector3(0.025, 0, side * 0.51), 0.018, 0.035, GOLD)
		_beam(hem + Vector3(0.025, 0, side * 0.51),
			hem + Vector3(0.025, -0.38, 0), 0.018, 0.035, GOLD)
	var crest := center + Vector3(0.04, -0.32, 0)
	_beam(crest, crest + Vector3.UP * 0.74, 0.03, 0.036, GOLD)
	for side in [-1.0, 1.0]:
		for tier in 3:
			var fork := crest + Vector3.UP * (0.18 + tier * 0.16)
			var tip := fork + Vector3(0, 0.22, side * (0.32 - 0.06 * tier))
			_beam(fork, tip, 0.028, 0.026, GOLD)
			_part(tip, Vector3(0.039, 0.071, 0.066), GOLD, ROUND)


func _market(house: int) -> void:
	var side := 1.0 if house % 2 == 0 else -1.0
	var z := side * 2.02
	var cloth: String = ["823d32", "524e37", "93663e", "46464e"][house]
	for vine in 24:
		var offset := 0.075 * vine
		var point := Vector3(4.16, 4.52 + offset + 0.58 * (house % 2), side * (3.53 - offset))
		_trailing_leaves(point, int(13 + 28 * absf(cos(vine * 1.94)) - offset * 6))
	for pole in [-1.31, 1.31]:
		for y in [0.20, 1.79, 1.87]:
			_part(Vector3(5.83, y, z + pole), Vector3(0.16, 0.055, 0.16), GOLD)
		_beam(Vector3(5.83, 2.04, z + pole), Vector3(5.83, 1.63, z + pole * 0.68),
			0.09, 0.09, WOOD)
		_beam(Vector3(5.83, 0, z + pole), Vector3(5.83, 2.09, z + pole), 0.13, 0.13, WOOD)
		_beam(Vector3(5.52, 2.02, z + pole), Vector3(5.83, 1.71, z + pole), 0.09, 0.09, OAK)
	_beam(Vector3(5.88, 2.04, z - 1.41), Vector3(5.88, 2.04, z + 1.41), 0.10, 0.10, OAK)
	_canopy(house, z, cloth)
	for rail in [0.19, 0.76]:
		_part(Vector3(5.80, rail, z), Vector3(0.08, 0.11, 2.46), OAK)
		for stud in 5:
			_part(Vector3(5.85, rail, z - 1.09 + stud * 0.54), Vector3.ONE * 0.05, GOLD, ROUND)
	_part(Vector3(5.36, 0.48, z), Vector3(0.70, 0.85, 2.46), OAK)
	for plank in 10:
		_part(Vector3(5.72, 0.52, z - 1.10 + 0.245 * plank),
			Vector3(0.13, 0.78, 0.23), WOOD)
	_part(Vector3(5.36, 0.95, z), Vector3(1.0, 0.13, 2.58), "a97848")
	for crate in 3:
		var tray := Vector3(5.40, 1.04, z - 0.77 + 0.77 * crate)
		_part(tray, Vector3(0.65, 0.11, 0.65), WOOD)
		for edge in [-0.33, 0.33]:
			_part(tray + Vector3(edge, 0.06, 0), Vector3(0.04, 0.18, 0.67), WOOD)
			_part(tray + Vector3(0, 0.06, edge), Vector3(0.62, 0.16, 0.04), WOOD)
		_produce(tray, (house + crate) % 4)
	var barrel := Vector3(5.37, 0.38, side * -1.12)
	_part(barrel, Vector3(0.79, 0.75, 0.79), WOOD, CASK)
	for band in [-0.27, 0.26]:
		_part(barrel + Vector3.UP * band, Vector3(0.83, 0.075, 0.83), OAK, CASK)
	_part(barrel + Vector3.UP * 0.38, Vector3(0.71, 0.04, 0.71), "a97746", CASK)
	_produce(barrel + Vector3.UP * 0.34, house)
	_lantern(Vector3(4.45, 1.89, -side * 1.05))
	_lantern(Vector3(5.83, 1.56, z - side * 1.03))


func _lantern(at: Vector3) -> void:
	_part(at, Vector3(0.175, 0.26, 0.175), GLASS)
	for cap in [-0.15, 0.15]:
		_part(at + Vector3.UP * cap, Vector3(0.25, 0.06, 0.25), OAK)
		_part(at + Vector3.UP * cap * 1.32, Vector3(0.15, 0.05, 0.15), GOLD, CASK)
	for x in [-0.09, 0.09]:
		for z in [-0.09, 0.09]:
			_part(at + Vector3(x, 0, z), Vector3(0.02, 0.29, 0.02), OAK)
	_part(at + Vector3.UP * 0.35, Vector3(0.03, 0.31, 0.03), OAK)
	_part(at + Vector3(-0.2, 0.50, 0), Vector3(0.56, 0.08, 0.07), OAK)


func _produce(tray: Vector3, variety: int) -> void:
	var tint := Color(["922f20", "bd7e32", "737634", "672c37"][variety])
	for layer in 3:
		var count := 6 - layer
		for row in count:
			for column in count:
				var phase := float(row * 2 + column * 7 + layer + variety)
				var p := tray + Vector3((row - count * 0.5 + 0.5) * 0.095 + 0.01 * cos(phase),
					0.10 + layer * 0.077 + sin(phase) * 0.015, (column - count * 0.5 + 0.5) * 0.095 + 0.01 * cos(phase))
				var shade := tint.lightened(0.06 * cos(phase))
				_part(p, Vector3(0.098, 0.088 + 0.012 * sin(phase), 0.098), shade.to_html(false), ROUND)
				if layer > 0 and sin(phase) > 0.3:
					_part(p + Vector3.UP * 0.05, Vector3(0.008, 0.025, 0.008), OAK)
					_part(p + Vector3(0.02, 0.05, 0), Vector3(0.076, 0.021, 0.04),
						LEAF, IVY, Basis(Vector3.BACK, 0.44))


func _leaf_mesh() -> Mesh:
	var leaf := SurfaceTool.new()
	leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline := [Vector2(0, -0.65), Vector2(-0.49, 0), Vector2(-0.32, 0.4),
		Vector2(0, 0.26), Vector2(0.32, 0.4), Vector2(0.49, 0)]
	for i in outline.size():
		leaf.add_vertex(Vector3(0.16, 0, 0))
		for p: Vector2 in [outline[i], outline[(i + 1) % outline.size()]]:
			leaf.add_vertex(Vector3(0, p.y, p.x))
	leaf.generate_normals()
	return leaf.commit()


func _trailing_leaves(start: Vector3, length: int) -> void:
	var stem := start
	for i in length:
		var phase := i * 2.41 + start.z * 6.7
		var tip := stem + Vector3(0.013 * sin(phase), -0.065, 0.026 * cos(phase * 0.11))
		_beam(stem, tip, 0.008, 0.008, LEAF)
		stem = tip
		var size := 1.0 - 0.48 * i / length
		var turn := Basis(Vector3.UP, sin(phase)) * Basis(Vector3.RIGHT, cos(phase))
		_part(tip - turn.y * 0.046, Vector3(0.14, 0.17, 0.14) * size,
			"616636" if i % 3 else LEAF, IVY, turn)


func _canopy(house: int, z: float, cloth: String) -> void:
	# Continuous sag over the two supports, with scallops hanging from the front rail.
	for panel in 5:
		var dye := Color(cloth).darkened(0.07 * (panel % 2)).srgb_to_linear()
		var base := (house * 5 + panel) * 13 * 9
		for row in 13:
			var t := minf(1.0, row / 9.0)
			var fall := maxf(0.0, (row - 9) / 3.0)
			for column in 9:
				var u := column / 8.0
				var across := (panel + u) / 5.0
				var fold := sin(PI * u)
				var x := 4.02 + 1.94 * t + fall * (0.03 + fold * 0.05)
				var y := 2.85 - 0.72 * t - 0.15 * sin(PI * t)
				y -= 0.06 * sin(PI * across) + fold * 0.035 + fall * (0.18 + 0.08 * fold + 0.049 * sin(across * 38.0))
				_linen.set_uv(Vector2(t, fall))
				_linen.set_color(dye)
				_linen.add_vertex(_origin + Vector3(x, y, z - 1.45 + across * 2.90))
				if row and column:
					var end := base + row * 9 + column
					for index in [end - 10, end - 1, end, end - 10, end, end - 9]:
						_linen.add_index(index)
