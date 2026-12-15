extends Node3D
## A half-timbered mill above the shallow bend with an undershot wheel.

const WOOD := Color("#4b3024")
const EDGE := Color("#805333")
const PLASTER := Color("#d6bd90")
const STONE := Color("#8d826c")
const DARK := Color("#282824")
const AMBER := Color("#d79849")
const RUST := Color("#9e4931")
const WHEEL_Z := -2.35

var _wheel := Node3D.new()
var _box := BoxMesh.new()
var _cylinder := CylinderMesh.new()
var _batches: Dictionary = {}
var _finish := StandardMaterial3D.new()
var _rng := RandomNumberGenerator.new()


func build(height: Callable) -> void:
	position = Vector3(17, 0, 16)
	_rng.seed = 419
	_box.size = Vector3.ONE
	_cylinder.height = 1.0
	_cylinder.top_radius = 1.0
	_cylinder.bottom_radius = 1.0
	_cylinder.radial_segments = 12
	_finish.vertex_color_use_as_albedo = true
	_finish.vertex_color_is_srgb = true
	_finish.roughness = 0.9
	_finish.albedo_texture = preload("res://assets/vale/rough_plaster_03.jpg")
	_finish.albedo_color = Color.WHITE
	_finish.uv1_triplanar = true
	_finish.uv1_world_triplanar = true
	_finish.uv1_scale = Vector3.ONE*.30
	_finish.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_build_foundation(height)
	_build_house()
	_build_wheel_support()
	_flush(self)
	_wheel.name = "Waterwheel"
	_wheel.position = Vector3(-5.4, 2.8, WHEEL_Z)
	add_child(_wheel)
	_build_wheel()
	_flush(_wheel)
	_add_spray()


func _build_foundation(height: Callable) -> void:
	_block(Vector3(0, -0.85, 0.65), Vector3(8.15, 5.3, 7.6), STONE.darkened(0.25))
	for row in 8:
		var y := row * 0.39 - 1.18
		for i in 11:
			var x := (i - 5) * 0.74 + (row % 2 - 0.5) * 0.23
			for z: float in [-3.15, 4.45]:
				_block(Vector3(x, y, z), Vector3(0.69, 0.35, 0.22), _weathered(STONE))
		for i in 10:
			var z := (i - 4.5) * 0.74 + 0.65 + (row % 2 - 0.5) * 0.23
			for x: float in [-4.07, 4.07]:
				_block(Vector3(x, y, z), Vector3(0.23, 0.35, 0.69), _weathered(STONE))
	_block(Vector3(0, 1.9, 0.65), Vector3(8.6, 0.22, 7.9), STONE)
	for i in 6:
		var z := 4.7 + i * 0.52
		var ground: float = height.call(position.x + 2.2, position.z + z)
		var top := maxf(1.91 - i * 0.24, ground + 0.12)
		_block(Vector3(2.2, top - 0.32, z), Vector3(1.65, 0.64, 0.54), _weathered(STONE))


func _build_house() -> void:
	_block(Vector3(0, 4.11, 0.65), Vector3(7.85, 4.24, 7.05), PLASTER)
	for z in [-2.94, 4.24]:
		for y in [2.12, 4.02, 6.24]:
			_block(Vector3(0, y, z), Vector3(8.05, 0.2, 0.24), WOOD)
		for x in [-3.91, -1.32, 1.32, 3.91]:
			_block(Vector3(x, 4.13, z), Vector3(0.22, 4.3, 0.23), WOOD)
		for side: int in [-1, 1]:
			_beam(Vector3(side * 3.78, 4.1, z), Vector3(side * 2.32, 6.2, z), 0.18, EDGE)
			_beam(Vector3(side * 3.78, 2.16, z), Vector3(side * 2.28, 4.0, z), 0.17, WOOD)
		_window(Vector3(0, 5.16, z + signf(z) * 0.16))
		# Thin overlapping boards fill the gable up to the underside of the roof.
		for row in 14:
			_block(Vector3(0, 6.36 + row * 0.22, z), Vector3(7.79 - row * 0.54, 0.25, 0.24), _weathered(EDGE))
		_window(Vector3(0, 7.58, z + signf(z) * 0.18))
	for x in [-3.96, 3.96]:
		for z in [-2.9, -0.55, 1.8, 4.18]:
			_block(Vector3(x, 4.14, z), Vector3(0.24, 4.35, 0.22), WOOD)
		for y in [2.08, 4.05, 6.25]:
			_block(Vector3(x, y, 0.65), Vector3(0.24, 0.2, 7.45), WOOD)
		_beam(Vector3(x, 4.14, -2.76), Vector3(x, 6.17, -0.66), 0.19, EDGE)
		_beam(Vector3(x, 4.14, 4.06), Vector3(x, 6.17, 1.9), 0.19, EDGE)
	_window(Vector3(-4.07, 4.88, 0.65), -PI / 2.0)
	_window(Vector3(4.07, 4.88, 0.65), PI / 2.0)
	_block(Vector3(2.35, 3.12, 4.32), Vector3(1.3, 2.18, 0.18), WOOD)
	for i in 6:
		_block(Vector3(1.83 + i * 0.208, 3.13, 4.43), Vector3(0.198, 2.02, 0.075), _weathered(EDGE))
	_block(Vector3(2.7, 3.09, 4.5), Vector3(0.14, 0.13, 0.07), AMBER)
	_build_roof()


func _build_roof() -> void:
	var pitch := atan2(3.43, 4.55)
	for side: int in [-1, 1]:
		var slant := Basis(Vector3.BACK, -side * pitch)
		_block(Vector3(side * 2.27, 7.74, 0.65), Vector3(5.72, 0.2, 8.15), RUST.darkened(0.45), slant)
		for course in 14:
			var x := 4.46 - course * 0.329
			for tile in 18:
				var z := -3.2 + tile * 0.448 + (course % 2 - 0.5) * 0.17
				var crown := slant.rotated(Vector3.RIGHT, (tile % 3 - 1) * 0.056)
				_block(Vector3(side * x, 9.55 - x * tan(pitch), z), Vector3(0.52, 0.14, 0.438), _weathered(RUST), crown)
		for z in [-3.47, 4.77]:
			_beam(Vector3(0, 9.57, z), Vector3(side * 4.64, 6.11, z), 0.23, WOOD)
	for i in 18:
		_block(Vector3(0, 9.61, -3.3 + i * 0.46), Vector3(0.33, 0.21, 0.44), _weathered(RUST))
	for course in 9:
		_block(Vector3(2.9, 7.0 + course * 0.37, 1.8), Vector3(0.88, 0.35, 0.8), _weathered(STONE))
	_block(Vector3(2.9, 10.36, 1.8), Vector3(1.12, 0.2, 1.03), STONE)
	_block(Vector3(2.9, 10.48, 1.8), Vector3(0.67, 0.08, 0.59), DARK)


func _window(center: Vector3, yaw: float = 0.0) -> void:
	var facing := Basis(Vector3.UP, yaw)
	_block(center, Vector3(1.27, 1.31, 0.18), WOOD, facing)
	_block(center, Vector3(0.98, 1.0, 0.21), AMBER.darkened(0.25), facing)
	_block(center, Vector3(0.075, 1.11, 0.28), WOOD, facing)
	_block(center, Vector3(1.05, 0.072, 0.28), WOOD, facing)
	_block(center + Vector3.DOWN * 0.64, Vector3(1.42, 0.15, 0.37), EDGE, facing)


func _build_wheel() -> void:
	var axle := Basis(Vector3.RIGHT, PI / 2)
	_batch(_cylinder, Vector3.ZERO, Vector3(0.49, 1.92, 0.49), EDGE, axle)
	_batch(_cylinder, Vector3(0, 0, 0.98), Vector3(0.23, 0.14, 0.23), DARK, axle)
	for step in 24:
		var a := TAU * step / 24.0
		var b := TAU * (step + 1) / 24.0
		var edge := Vector3(cos(a), sin(a), 0) * 2.96
		var end := Vector3(cos(b), sin(b), 0) * 2.96
		var radial := Basis(Vector3.BACK, a)
		_block(edge * 0.958, Vector3(0.48, 0.21, 1.6), _weathered(EDGE), radial)
		for z: float in [-0.73, 0.73]:
			var offset := Vector3(0, 0, z)
			_beam(edge + offset, end + offset, 0.25, WOOD)
			if step % 3 == 0:
				_beam(edge * 0.12 + offset, edge + offset, 0.21, _weathered(EDGE))
				_block(edge * 0.94 + offset * 1.21, Vector3(0.1, 0.1, 0.07), DARK)


func _build_wheel_support() -> void:
	for offset: float in [-1.17, 1.17]:
		var z := WHEEL_Z + offset
		_block(Vector3(-5.4, -0.75, z), Vector3(0.86, 2.45, 0.63), STONE)
		_block(Vector3(-5.4, 1.51, z), Vector3(0.34, 2.71, 0.36), WOOD)
		_block(Vector3(-5.4, 2.77, z), Vector3(0.74, 0.47, 0.49), EDGE)
		_beam(Vector3(-5.4, 1.8, z), Vector3(-3.85, 0.59, z), 0.22, WOOD)


func _add_spray() -> void:
	var spray := GPUParticles3D.new()
	spray.name = "WheelSplash"
	spray.position = Vector3(-4.85, 0.08, WHEEL_Z)
	spray.amount = 90
	spray.lifetime = 0.66
	spray.visibility_aabb = AABB(Vector3(-3, -1, -2), Vector3(7, 4, 4))
	var flow := ParticleProcessMaterial.new()
	flow.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	flow.emission_box_extents = Vector3(0.46, 0.03, 0.72)
	flow.direction = Vector3(0.59, 0.81, 0)
	flow.spread = 37
	flow.initial_velocity_min = 0.95
	flow.initial_velocity_max = 3.4
	flow.gravity = Vector3(0, -7, 0)
	flow.scale_min = 0.24
	flow.scale_max = 1.1
	spray.process_material = flow
	var droplet := SphereMesh.new()
	droplet.radius = 0.066
	droplet.height = 0.132
	droplet.radial_segments = 6
	droplet.rings = 3
	var foam := StandardMaterial3D.new()
	foam.albedo_color = Color("#d4f7f5")
	foam.roughness = 0.36
	droplet.material = foam
	spray.draw_pass_1 = droplet
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(spray)


func _process(delta: float) -> void:
	_wheel.rotate_z(delta * 0.65)


func _weathered(color: Color) -> Color:
	return color.lerp(Color.WHITE, _rng.randf_range(-0.15, 0.07))


func _beam(start: Vector3, end: Vector3, width: float, color: Color) -> void:
	var difference := end - start
	var along := difference.normalized()
	var reference := Vector3.UP if absf(along.y) < 0.96 else Vector3.BACK
	var across := along.cross(reference).normalized()
	var frame := Basis(along, across.cross(along), across)
	_block((start + end) / 2.0, Vector3(difference.length(), width, width), color, frame)


func _block(center: Vector3, size: Vector3, color: Color, frame := Basis.IDENTITY) -> void:
	_batch(_box, center, size, color, frame)


func _batch(mesh: Mesh, center: Vector3, size: Vector3, color: Color, frame: Basis) -> void:
	if not _batches.has(mesh):
		_batches[mesh] = []
	_batches[mesh].append([Transform3D(frame.scaled_local(size), center), color])


func _flush(parent: Node3D) -> void:
	for mesh: Mesh in _batches:
		var parts: Array = _batches[mesh]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.mesh = mesh
		multi.instance_count = parts.size()
		for i in parts.size():
			multi.set_instance_transform(i, parts[i][0])
			multi.set_instance_color(i, parts[i][1])
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.material_override = _finish
		parent.add_child(node)
	_batches.clear()
