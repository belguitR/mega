extends Node3D

const GRASS_SHADER := preload("res://valley/flora_grass.gdshader")

const Oak := preload("res://combat/oak.gd")
var oaks: Array[Oak] = []
var _branch_owners: Array[Oak] = []
var _leaf_owners: Array[Oak] = []
var _rng := RandomNumberGenerator.new()
var _height: Callable
var _trunks: Array[Transform3D] = []
var _crowns: Array[Transform3D] = []
var _crown_variation: Array[Color] = []


func build(height: Callable, seed_value: int) -> void:
	_height = height
	_rng.seed = seed_value
	_oaks()
	_stones()
	_ivy()
	_meadow()
	_verges()


func _oaks() -> void:
	# These two old oaks frame the castle from the initial overlook.
	var landmarks := [Vector2(-28, 29), Vector2(11.25, 29), Vector2(-40, -26), Vector2(57, -38), Vector2(12,40), Vector2(-8,24), Vector2(-12,-34), Vector2(14,-38)]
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

	var bark := CylinderMesh.new()
	bark.top_radius = 0.53
	bark.bottom_radius = 1.0
	bark.height = 1.0
	bark.radial_segments = 10
	bark.rings = 4
	var bark_material := ShaderMaterial.new()
	bark_material.shader = preload("res://valley/flora_bark.gdshader")
	bark_material.set_shader_parameter("bark_color",preload("res://assets/vale/bark_Diffuse.jpg"))
	bark_material.set_shader_parameter("bark_normal",preload("res://assets/vale/bark_nor_gl.jpg"))
	var wood := _batch("Oak bark", bark, bark_material, _trunks)
	for i in _trunks.size():
		_branch_owners[i].register(wood, i, _trunks[i])

	var leaf_material := ShaderMaterial.new()
	leaf_material.shader = preload("res://valley/flora_leaf.gdshader")
	leaf_material.set_shader_parameter("sprig",preload("res://assets/vale/spray.svg"))
	# One shared mesh, spatial batches so a close view can cull distant groves.
	var spray := _leaf_cluster()
	var cells: Dictionary[Vector2i, Array] = {}
	for i in _crowns.size():
		var origin := _crowns[i].origin
		var cell := Vector2i((Vector2(origin.x, origin.z) / 80.0).floor())
		if not cells.has(cell):
			cells[cell] = []
		cells[cell].append(i)
	for cell in cells:
		var transforms: Array[Transform3D] = []
		var tints: Array[Color] = []
		for i: int in cells[cell]:
			transforms.append(_crowns[i])
			tints.append(_crown_variation[i])
		var batch := _batch("Oak foliage", spray, leaf_material, transforms, [], tints)
		for j in transforms.size():
			_leaf_owners[cells[cell][j]].register(batch, j, transforms[j])


func _oak(root: Vector3, size: float) -> void:
	oaks.append(Oak.new(root, size))
	var turn := _rng.randf_range(0.0, TAU)
	var lean := Vector3(cos(turn), 0.0, sin(turn)) * size
	var bend := root + lean * 0.16 + Vector3.UP * 1.6 * size
	var fork := bend + lean * 0.58 + Vector3.UP * 1.82 * size
	_branch(root - Vector3.UP * 0.32 * size, bend, 0.78 * size)
	_branch(bend - Vector3.UP * 0.29 * size, fork, 0.49 * size)
	for index in 4:
		var outward := lean.rotated(Vector3.UP, float(index) * TAU / 4.0)
		var foot := root + outward * _rng.randf_range(0.95, 1.4)
		foot.y = _ground(Vector2(foot.x, foot.z)) - 0.16 * size
		_branch(root + Vector3.UP * 0.62 * size, foot, 0.36 * size)

	var warmth := _rng.randf()
	if absf(root.x)<18 or warmth>.76:
		warmth = 1.0
	var top := fork + (lean * 0.7 + Vector3.UP * 3.3 * size)
	_branch(fork, top, 0.32 * size)
	_crown(top + Vector3.UP * size, Vector3(6.7, 4.8, 6.1) * size, warmth, 0.74)
	for index in 5:
		var angle := turn + TAU * float(index) / 5.0 + _rng.randf_range(-0.2, 0.2)
		var outward := Vector3(cos(angle), 0.0, sin(angle))
		var reach := _rng.randf_range(0.79, 1.18)
		var start := bend.lerp(fork, _rng.randf_range(0.48, 0.92))
		var elbow := fork + (outward * 2.0 * reach + Vector3.UP * _rng.randf_range(0.65, 1.55)) * size
		var end := elbow + (outward * 2.0 * reach + Vector3.UP * _rng.randf_range(0.85, 2.35)) * size
		_branch(start, elbow, 0.37 * size)
		_branch(elbow, end, 0.22 * size)
		var side := outward.rotated(Vector3.UP, _rng.randf_range(0.75, 1.4))
		var prong := elbow + (side * 1.7 + outward * 0.67 + Vector3.UP * 2.16) * size
		_branch(elbow.lerp(end, 0.25), prong, 0.17 * size)
		_crown(end + Vector3.UP * 0.88 * size, Vector3(5.5, 3.8, 5.0) * size * reach, warmth, 0.52)
		_crown(prong + Vector3.UP * 0.9 * size, Vector3(4.0, 3.8, 4.1) * size, warmth, 0.69)
		_crown(end + (outward * 1.48 - side * 0.55) * size, Vector3(3.1, 2.46, 3.55) * size, warmth, 0.30)


func _branch(start: Vector3, end: Vector3, radius: float) -> void:
	var length := end.distance_to(start)
	var vertical := (end - start) / length
	var horizontal := Vector3.FORWARD.cross(vertical).normalized()
	var basis := Basis(horizontal, vertical, horizontal.cross(vertical))
	_branch_owners.append(oaks.back())
	_trunks.append(Transform3D(basis.scaled_local(Vector3(radius, length, radius)), start.lerp(end, 0.5)))


func _crown(at: Vector3, size: Vector3, warmth: float, light: float) -> void:
	var basis := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).rotated(Vector3.RIGHT, _rng.randf_range(-0.25, 0.25))
	_leaf_owners.append(oaks.back())
	_crowns.append(Transform3D(basis.scaled_local(size), at))
	_crown_variation.append(Color(warmth, light, _rng.randf(), 1.0))


func _leaf_cluster() -> ArrayMesh:
	# Several sprays facing outwards build the lacy silhouette and leave gaps between twigs.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for spray in 11:
		var y := 1.0 - 2.0 * (spray + 0.5) / 11.0
		var angle := spray * 2.39996
		var radius := sqrt(1.0 - y * y)
		var direction := Vector3(cos(angle) * radius, y, sin(angle) * radius)
		var center := direction * _rng.randf_range(0.25, 0.44)
		for leaf in 7:
			var offset := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1))
			var origin := center + offset * 0.167
			var axis := (direction * 0.54 + offset + Vector3.UP * 0.17).normalized()
			var cross_axis := axis.cross(Vector3.UP).normalized()
			var lateral := cross_axis.rotated(axis, _rng.randf_range(-1.25, 1.25))
			var length := _rng.randf_range(.16,.24)
			var shade := _rng.randf_range(.61,.95)
			var normal := (origin.normalized()*.58 + Vector3.UP*.74).normalized()
			for uv: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				surface.set_normal(normal)
				surface.set_uv(uv)
				surface.set_color(Color(shade,.7,0))
				surface.add_vertex(origin+axis*length*(.92-uv.y)+lateral*length*(uv.x-.5))
	return surface.commit()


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
			if absf(x)<7 or (x>8 and x<23 and bank>0):
				continue
		elif not _allowed(point):
			continue
		var scale_value := _rng.randf_range(0.28, 2.6)
		var scale_vector := Vector3(1.5, _rng.randf_range(0.55, 1.07), _rng.randf_range(0.8, 1.25)) * scale_value
		var basis := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).rotated(Vector3.FORWARD, _rng.randf_range(-0.3, 0.3))
		transforms.append(Transform3D(basis.scaled_local(scale_vector), Vector3(point.x, _ground(point), point.y)))
		colors.append(Color("#8c826a").lerp(Color("#a69d81"), _rng.randf()))
	var rock := _specimen(preload("res://assets/vale/boulder_01.glb"))
	_batch("Field stones",rock,rock.surface_get_material(0),transforms)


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
			var attempts := 8100 if close else 750
			var patch := corner + Vector2(_rng.randf_range(5.0, 37.0), _rng.randf_range(5.0, 37.0))
			for index in range(attempts):
				var point := corner + Vector2(_rng.randf_range(0.0, 42.0), _rng.randf_range(0.0, 42.0))
				if not _allowed(point):
					continue
				if sin(point.x * 0.35 + point.y * 0.17) + cos(point.y * 0.47) < -1.05:
					continue
				var size := _rng.randf_range(0.67, 1.35)
				blades.append(_plant(point, size))
				warmth.append(Color(_rng.randf(), 0.0, 0.0))
				if point.distance_squared_to(Vector2(-16,47)) < 22 or (point.distance_squared_to(patch) < 68.0 and _rng.randf() < 0.39) or (close and index % 24 == 0):
					blooms.append(_plant(point, size*1.42))
			_batch("Meadow grass", grass, grass_material, blades, [], warmth, false)
			_batch("Wildflower clusters", flowers, flower_material, blooms, [], [], false)


func _plant(point: Vector2, size: float) -> Transform3D:
	var basis := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled_local(Vector3.ONE * size)
	return Transform3D(basis, Vector3(point.x, _ground(point) - 0.035, point.y))


func _grass_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade in range(6):
		var angle := float(blade) * TAU / 6.0
		var radial := Vector3(cos(angle), 0.0, sin(angle))
		var side := radial.cross(Vector3.UP) * _rng.randf_range(0.023, 0.046)
		var root := radial * _rng.randf_range(0.04, 0.11)
		var tip := root + Vector3.UP * _rng.randf_range(0.29, 0.77) + radial * _rng.randf_range(0.14, 0.35)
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
		var petal_color := Color("#fff4d2") if stem < 2 else Color("#e7a752") if stem == 2 else Color("#a3a7df")
		for petal in range(6):
			var spread := angle + float(petal) * TAU / 6.0
			var radial := Vector3(cos(spread), 0.0, sin(spread))
			var side := radial.cross(Vector3.UP) * 0.025
			var outer := top + radial * 0.10 + Vector3.UP * 0.018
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
	if Rect2(16,-32,45,19).has_point(point) or Rect2(-16,26,13,42).has_point(point) or Rect2(10,9,15,14).has_point(point):
		return false
	return not (absf(point.x) < 6.0 and point.y > -70.0) and point.distance_squared_to(Vector2(0.0, -87.0)) > 900.0 and _ground(point) > 1.0 and _ground(point)<18.0


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	return material


func _batch(label: String, mesh: Mesh, material: Material, transforms: Array[Transform3D], colors: Array[Color] = [], custom: Array[Color] = [], shadows := true) -> MultiMesh:
	if transforms.is_empty():
		return null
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
	if label == "Field stones":
		instance.set_meta("placements", transforms)
	instance.material_override = material
	if not shadows:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	return multimesh

func _specimen(asset: PackedScene) -> Mesh:
	var source := asset.instantiate()
	var model: MeshInstance3D = source.find_children("*","MeshInstance3D")[0]
	var mesh := model.mesh
	source.free()
	return mesh


func _verges() -> void:
	var beds := [Vector2(4.4,29),Vector2(4.8,35),Vector2(4.9,42),Vector2(5.1,50),
		Vector2(-4.5,27),Vector2(-4.4,37),Vector2(-4.5,47),Vector2(-4.4,57),
		Vector2(6,-32),Vector2(-5.4,-33),Vector2(6,-41),Vector2(-5.5,-47)]
	var plants := [preload("res://assets/vale/fern_02.glb"),preload("res://assets/vale/flower_gazania.glb"),
		preload("res://assets/vale/flower_heliophila.glb")]
	for species in 3:
		var mesh := _specimen(plants[species])
		var transforms: Array[Transform3D] = []
		for center: Vector2 in beds:
			for i in (9 if species==0 else 14):
				var point := center + Vector2(signf(center.x)*_rng.randf_range(-.65,2.4),_rng.randf_range(-2.2,2.2))
				if point.x<0 and point.y>26 and absf(point.y-center.y)>1.3:
					continue
				var scale_factor := _rng.randf_range(.72,1.52)
				var axes := Basis(Vector3.UP,_rng.randf()*TAU).scaled(Vector3.ONE*scale_factor)
				transforms.append(Transform3D(axes,Vector3(point.x,_ground(point)-.025,point.y)))
		_batch("Verge%d"%species,mesh,mesh.surface_get_material(0),transforms,[],[],false)
		get_child(-1).visibility_range_end = 48
