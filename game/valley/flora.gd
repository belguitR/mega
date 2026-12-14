extends Node3D

const GRASS_SHADER := preload("res://valley/flora_grass.gdshader")

var _rng := RandomNumberGenerator.new()
var _height: Callable
var _trunks: Array[Transform3D] = []
var _crowns: Array[Transform3D] = []
var _crown_colors: Array[Color] = []


func build(height: Callable, seed_value: int) -> void:
	_height = height
	_rng.seed = seed_value
	_oaks()
	_stones()
	_ivy()
	_meadow()


func _oaks() -> void:
	# These two old oaks frame the castle from the initial overlook.
	var landmarks := [Vector2(-28, 29), Vector2(9, 29), Vector2(-40, -26), Vector2(33, -29)]
	for point: Vector2 in landmarks:
		var ground := _ground(point)
		if ground > 1.0:
			_oak(Vector3(point.x, ground, point.y), _rng.randf_range(0.95, 1.16))

	for attempt in range(220):
		var point := Vector2(_rng.randf_range(-169.0, 169.0), _rng.randf_range(-169.0, 169.0))
		if attempt % 3 != 0:
			var grove_center := Vector2(-72.0, -46.0) if attempt % 3 == 1 else Vector2(73.0, -69.0)
			point = grove_center + point * 0.32
		if absf(point.x) < 22.0 or not _allowed(point):
			continue
		if point.y > 8.0 and absf(point.x) < 47.0:
			continue
		var separated := true
		for placed: Vector2 in landmarks:
			if placed.distance_squared_to(point) < 96.0:
				separated = false
				break
		if not separated:
			continue
		landmarks.append(point)
		_oak(Vector3(point.x, _ground(point), point.y), _rng.randf_range(0.45, 1.0))

	var branch := CylinderMesh.new()
	branch.top_radius = 0.58
	branch.bottom_radius = 1.0
	branch.height = 1.0
	branch.radial_segments = 8
	branch.rings = 0
	_batch("Oak bark", branch, _material(Color("#60442e")), _trunks)
	var leaves := SphereMesh.new()
	leaves.rings = 5
	leaves.radial_segments = 10
	var leaf_mat := ShaderMaterial.new()
	leaf_mat.shader = preload("res://valley/flora_leaf.gdshader")
	_batch("Oak crowns", leaves, leaf_mat, _crowns, _crown_colors)


func _oak(root: Vector3, size: float) -> void:
	var fork := root + Vector3(_rng.randf_range(-0.5, 0.5), 3.2, _rng.randf_range(-0.5, 0.5)) * size
	_branch(root - Vector3.UP * 0.3, fork, 0.64 * size)
	var rotation := _rng.randf_range(0.0, TAU)
	var green := Color("#688931").lerp(Color("#91aa46"), _rng.randf())
	var darkest := green.darkened(0.2)
	_crown(fork + Vector3.UP * 3.9 * size, Vector3(8.7, 5.3, 8.1) * size, green)
	for index in range(5):
		var angle := rotation + TAU * float(index) / 5.0 + _rng.randf_range(-0.2, 0.2)
		var outward := Vector3(cos(angle), 0.0, sin(angle))
		var elbow := fork + (outward * 2.1 + Vector3.UP * 1.3) * size
		var end := elbow + (outward * 2.3 + Vector3.UP * _rng.randf_range(0.7, 2.1)) * size
		_branch(fork - Vector3.UP * 0.38 * size, elbow, 0.31 * size)
		_branch(elbow, end, 0.2 * size)
		_crown(end + Vector3.UP * size, Vector3(6.7, 4.4, 6.6) * size, darkest.lerp(green, _rng.randf()))
		var fan := outward.rotated(Vector3.UP, 0.63)
		_crown(end + (fan * 1.15 + Vector3.UP * 2.25) * size, Vector3(4.5, 3.4, 4.3) * size, green.lightened(_rng.randf_range(0.0, 0.13)))
		_crown(end + (outward * 1.4 + Vector3.UP * 0.3) * size, Vector3(3.9, 2.6, 4.1) * size, darkest)


func _branch(start: Vector3, end: Vector3, radius: float) -> void:
	var length := end.distance_to(start)
	var vertical := (end - start) / length
	var horizontal := Vector3.FORWARD.cross(vertical).normalized()
	var basis := Basis(horizontal, vertical, horizontal.cross(vertical))
	_trunks.append(Transform3D(basis.scaled_local(Vector3(radius, length, radius)), start.lerp(end, 0.5)))


func _crown(at: Vector3, size: Vector3, tint: Color) -> void:
	var basis := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).rotated(Vector3.RIGHT, _rng.randf_range(-0.25, 0.25))
	_crowns.append(Transform3D(basis.scaled_local(size), at))
	_crown_colors.append(tint)


func _stones() -> void:
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	for index in range(620):
		var point := Vector2(_rng.randf_range(-170.0, 170.0), _rng.randf_range(-170.0, 170.0))
		if index < 85:
			point = point * Vector2(0.4, 0.1) + Vector2(0.0, 23.0)
		if index >= 340:
			var x := _rng.randf_range(-120,120)
			var bank := 1 if index % 2 == 0 else -1
			point = Vector2(x,preload("res://valley/terrain.gd").channel(x) + bank*_rng.randf_range(15.7,18.3))
			if absf(x)<7:
				continue
		elif not _allowed(point):
			continue
		var scale_value := _rng.randf_range(0.28, 2.6)
		var scale_vector := Vector3(1.5, _rng.randf_range(0.55, 1.07), _rng.randf_range(0.8, 1.25)) * scale_value
		var basis := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).rotated(Vector3.FORWARD, _rng.randf_range(-0.3, 0.3))
		transforms.append(Transform3D(basis.scaled_local(scale_vector), Vector3(point.x, _ground(point), point.y)))
		colors.append(Color("#8c826a").lerp(Color("#a69d81"), _rng.randf()))
	var rock := SphereMesh.new()
	rock.rings = 3
	rock.radial_segments = 7
	_batch("Field stones", rock, _material(Color.WHITE), transforms, colors)


func _ivy() -> void:
	var leaf := SphereMesh.new()
	leaf.radial_segments = 5
	leaf.rings = 2
	var vines: Array[Transform3D] = []
	var colors: Array[Color] = []
	for side in [-1,1]:
		for z in [-22,-10,-6,7,10,22]:
			for strand in 13:
				var pos := Vector3(side*4.77,5.94,z + _rng.randf_range(-1.6,1.6))
				for step in _rng.randi_range(3,14):
					var size := _rng.randf_range(.17,.43)
					pos += Vector3(0,-.17,_rng.randf_range(-.12,.12))
					vines.append(Transform3D(Basis.from_scale(Vector3(size*1.1,size*1.35,size*1.25)),pos))
					colors.append(Color("#466a2c").lerp(Color("#b3bc47"),_rng.randf()))
	_batch("Trailing ivy",leaf,_material(Color.WHITE),vines,colors)

func _meadow() -> void:
	var grass := _grass_mesh()
	var grass_material := ShaderMaterial.new()
	grass_material.shader = GRASS_SHADER
	var flowers := _flower_mesh()
	var flower_material := _material(Color.WHITE)
	flower_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	for row in range(-4, 4):
		for column in range(-4, 4):
			var blades: Array[Transform3D] = []
			var warmth: Array[Color] = []
			var blooms: Array[Transform3D] = []
			var corner := Vector2(column, row) * 42.0
			var close := row >= 0 and row < 2 and column >= -2 and column < 1
			var attempts := 7400 if close else 440
			var patch := corner + Vector2(_rng.randf_range(5.0, 37.0), _rng.randf_range(5.0, 37.0))
			for index in range(attempts):
				var point := corner + Vector2(_rng.randf_range(0.0, 42.0), _rng.randf_range(0.0, 42.0))
				if not _allowed(point):
					continue
				if sin(point.x * 0.35 + point.y * 0.17) + cos(point.y * 0.47) < -1.05:
					continue
				var size := _rng.randf_range(0.67, 1.27)
				blades.append(_plant(point, size))
				warmth.append(Color(_rng.randf(), 0.0, 0.0))
				if point.distance_squared_to(Vector2(-16,47)) < 22 or (point.distance_squared_to(patch) < 68.0 and _rng.randf() < 0.27) or (close and index % 34 == 0):
					blooms.append(_plant(point, size*1.42))
			_batch("Meadow grass", grass, grass_material, blades, [], warmth, false)
			_batch("Wildflower clusters", flowers, flower_material, blooms, [], [], false)


func _plant(point: Vector2, size: float) -> Transform3D:
	var basis := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled_local(Vector3.ONE * size)
	return Transform3D(basis, Vector3(point.x, _ground(point) - 0.035, point.y))


func _grass_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade in range(5):
		var angle := float(blade) * TAU / 5.0
		var radial := Vector3(cos(angle), 0.0, sin(angle))
		var side := radial.cross(Vector3.UP) * _rng.randf_range(0.038, 0.062)
		var root := radial * _rng.randf_range(0.04, 0.11)
		var tip := root + Vector3.UP * _rng.randf_range(0.25, 0.65) + radial * _rng.randf_range(0.14, 0.35)
		var mid := root.lerp(tip, 0.52) - radial * 0.045
		for vertex: Vector3 in [root - side, root + side, mid + side, root - side, mid + side, mid - side, mid - side, mid + side, tip]:
			surface.set_normal(Vector3.UP)
			surface.add_vertex(vertex)
	return surface.commit()


func _flower_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for stem in range(4):
		var angle := float(stem) * TAU / 4.0
		var stem_root := Vector3(cos(angle), 0.0, sin(angle)) * 0.11
		var top := stem_root * 2.0 + Vector3.UP * _rng.randf_range(0.43, 0.69)
		var width := Vector3(cos(angle + PI / 2.0), 0.0, sin(angle + PI / 2.0)) * 0.012
		_triangle(surface, stem_root - width, stem_root + width, top, Color("#6a853a"))
		var petal_color := Color("#fff4d2") if stem % 3 != 0 else Color("#f4ca59")
		for petal in range(6):
			var spread := angle + float(petal) * TAU / 6.0
			var radial := Vector3(cos(spread), 0.0, sin(spread))
			var side := radial.cross(Vector3.UP) * 0.025
			var outer := top + radial * 0.082 + Vector3.UP * 0.018
			_triangle(surface, top + side, outer, top - side, petal_color)
			_triangle(surface, top + Vector3.UP * 0.019, top + radial * 0.029, top + radial.rotated(Vector3.UP, -TAU / 6.0) * 0.029, Color("#e4a734"))
	return surface.commit()


func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	for vertex: Vector3 in [a, b, c]:
		surface.set_color(color)
		surface.set_normal(Vector3.UP)
		surface.add_vertex(vertex)


func _ground(point: Vector2) -> float:
	return float(_height.call(point.x, point.y))


func _allowed(point: Vector2) -> bool:
	return not (absf(point.x) < 6.0 and point.y > -70.0) and point.distance_squared_to(Vector2(0.0, -87.0)) > 900.0 and _ground(point) > 1.0 and _ground(point)<18.0


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	return material


func _batch(label: String, mesh: Mesh, material: Material, transforms: Array[Transform3D], colors: Array[Color] = [], custom: Array[Color] = [], shadows := true) -> void:
	if transforms.is_empty():
		return
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = not colors.is_empty()
	multimesh.use_custom_data = not custom.is_empty()
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for index in transforms.size():
		multimesh.set_instance_transform(index, transforms[index])
		if multimesh.use_colors:
			multimesh.set_instance_color(index, colors[index])
		if multimesh.use_custom_data:
			multimesh.set_instance_custom_data(index, custom[index])
	var instance := MultiMeshInstance3D.new()
	instance.name = label
	instance.multimesh = multimesh
	instance.material_override = material
	if not shadows:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
