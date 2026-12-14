extends Node3D
## Feet are at the origin and the face looks along local -Z.

var _body := Node3D.new()
var _staff := Node3D.new()
var _wand_tip := Marker3D.new()
var _legs: Array[Node3D] = []
var _tails: Array[Node3D] = []
var _hair: Array[Node3D] = []
var _arm := Node3D.new()
var _forearm := Node3D.new()
var _casting := false


func build(npc: bool) -> void:
	_casting = not npc
	add_child(_body)
	var cloth := _finish(Color("#211f2a") if _casting else Color("#30494c"))
	var trim := _finish(Color("#46414e") if _casting else Color("#8d826c"))
	var lining := _finish(Color("#2e293b") if _casting else Color("#253839"))
	var leather := _finish(Color("#272129"))
	var brass := _finish(Color("#a38c64"), 0.6)
	var skin := _finish(Color("#c68d73") if _casting else Color("#a77460"))
	var brown := _finish(Color("#4b302a") if _casting else Color("#433938"))
	var hair_light := _finish(Color("#654436") if _casting else Color("#605552"))
	var dark := _finish(Color("#282230"))

	_taper(_body, Vector3(0, 0.99, 0), 0.43, 0.122, 0.196, 0.55, cloth)
	_taper(_body, Vector3(0, 1.02, 0), 0.07, 0.134, 0.142, 0.68, leather)
	_taper(_body, Vector3(0, 1.22, 0), 0.065, 0.105, 0.187, 0.60, trim)
	_taper(_body, Vector3(0, 1.29, 0), 0.115, 0.056, 0.065, 0.88, skin)
	_oval(_body, Vector3(0, 1.445, 0), Vector3(0.113, 0.156, 0.113), skin)
	_oval(_body, Vector3(0, 1.431, -0.105), Vector3(0.023, 0.034, 0.023), skin)
	_oval(_body, Vector3(0, 1.394, -0.103), Vector3(0.031, 0.007, 0.009), hair_light)
	_oval(_body, Vector3(0, 1.523, 0.024), Vector3(0.121, 0.108, 0.115), brown)
	_oval(_body, Vector3(0, 1.022, -0.091), Vector3(0.038, 0.026, 0.01), brass)

	for side in [-1.0, 1.0]:
		var x := float(side)
		_oval(_body, Vector3(x * 0.049, 1.465, -0.102), Vector3(0.021, 0.009, 0.01), dark)
		_oval(_body, Vector3(x * 0.056, 1.485, -0.100), Vector3(0.023, 0.006, 0.008), brown)
		_oval(_body, Vector3(x * 0.107, 1.431, 0.002), Vector3(0.019, 0.035, 0.023), skin)
		_oval(_body, Vector3(x * 0.108, 1.407, -0.013), Vector3(0.009, 0.015, 0.009), brass)
		var fringe := _oval(_body, Vector3(x * 0.072, 1.551, -0.069), Vector3(0.061, 0.069, 0.048), hair_light)
		fringe.rotation.z = x * 0.57

		var leg := _joint(_body, Vector3(x * 0.087, 0.67, 0))
		_taper(leg, Vector3(0, -0.22, 0), 0.47, 0.064, 0.078, 0.89, lining)
		_taper(leg, Vector3(0, -0.48, 0), 0.22, 0.053, 0.062, 0.9, leather)
		_oval(leg, Vector3(0, -0.613, -0.033), Vector3(0.064, 0.057, 0.106), leather)
		_legs.append(leg)

		var tail := _joint(_body, Vector3(x * 0.085, 0.995, 0))
		tail.rotation.z = x * 0.13
		_taper(tail, Vector3(0, -0.28, 0.008), 0.57, 0.137, 0.083, 0.96, cloth)
		_taper(tail, Vector3(0, -0.556, 0.007), 0.045, 0.140, 0.131, 0.96, trim)
		_tails.append(tail)
		var sash := _oval(_body, Vector3(x * 0.11, 1.126, -0.094), Vector3(0.025, 0.122, 0.014), trim)
		sash.rotation.z = x * -0.27

	for i in range(5):
		var x := (i - 2) * 0.044
		var lock := _joint(_body, Vector3(x, 1.548 - absf(x) * 0.35, 0.073))
		var length := (0.92 - absf(x) * 0.83) if _casting else (0.20 - absf(x) * 0.66)
		var strand := _oval(lock, Vector3(x * 0.15, -length * 0.48, 0.026), Vector3(0.035, length * 0.56, 0.042), brown if i % 2 == 0 else hair_light)
		strand.rotation.z = x * 1.2
		_hair.append(lock)

	if _casting:
		_taper(_body, Vector3(0,1.27,0), .13, .22, .138, .78, cloth)
		_taper(_body, Vector3(0,1.32,0), .022, .156, .15, .81, brass)
		_taper(_body, Vector3(0,.91,0), .10, .171, .18, .77, trim)
		for side in [-1,1]:
			_oval(_body, Vector3(side*.176,1.22,0), Vector3(.105,.077,.113), trim)
			_oval(_body, Vector3(side*.18,1.19,0), Vector3(.099,.026,.117), brass)
	else:
		_taper(_body,Vector3(0,1.20,0),.19,.31,.17,.72,trim)
		_taper(_body,Vector3(0,1.13,0),.05,.315,.30,.72,brass)
		_taper(_body,Vector3(0,1.57,0),.19,.15,.07,1,trim)
		_taper(_body,Vector3(0,1.49,0),.042,.157,.15,1,brass)
	_body.add_child(_arm)
	_body.add_child(_forearm)
	_arm.position = Vector3(0.154, 1.245, 0)
	var other := _joint(_body, Vector3(-0.15, 1.234, 0))
	other.rotation.z = -0.15
	_taper(other, Vector3(0, -0.17, 0), 0.34, 0.065, 0.088, 0.91, cloth)
	_taper(other, Vector3(0, -0.336, 0), 0.05, 0.067, 0.062, 0.92, trim)
	_oval(other, Vector3(0, -0.381, 0), Vector3(0.048, 0.059, 0.042), skin)

	_body.add_child(_staff)
	_taper(_staff, Vector3(0, -0.05, 0), 1.43, 0.016, 0.013, 1, leather)
	for y in [-0.75, -0.103, 0.072, 0.614]:
		_taper(_staff, Vector3(0, y, 0), 0.038, 0.023, 0.023, 1, brass)
	_taper(_staff, Vector3(0, 0.69, 0), 0.14, 0.029, 0.054, 1, brass)
	var gem := _finish(Color("#b886ec") if _casting else Color("#a9b5b0"), 0.25)
	gem.emission_enabled = true
	gem.emission = gem.albedo_color
	gem.emission_energy_multiplier = 0.66 if _casting else 0.19
	_taper(_staff, Vector3(0, 0.787, 0), 0.144, 0.038, 0.002, 1, gem, 5)
	_wand_tip.position.y = 0.86
	_staff.add_child(_wand_tip)

	_taper(_arm, Vector3(0, -0.109, 0), 0.24, 0.065, 0.093, 0.87, cloth)
	_taper(_forearm, Vector3(0, -0.109, 0), 0.24, 0.065, 0.066, 0.87, cloth)
	_taper(_forearm, Vector3(0, -0.196, 0), 0.052, 0.067, 0.068, 0.92, trim)
	_oval(_staff, Vector3(0, 0, 0.014), Vector3(0.047, 0.051, 0.042), skin)
	pose(0.0, false, 0.0)


func pose(time: float, walking: bool, charge: float) -> void:
	var stride := sin(time * 10.0) if walking else 0.0
	var gather := smoothstep(0.0, 1.0, charge)
	_body.position.y = absf(stride) * 0.036 + (1.0 + sin(time * 2.4)) * 0.006
	for i in range(_legs.size()):
		_legs[i].rotation.x = stride * (0.67 if i == 0 else -0.67)
		_tails[i].rotation.x = _legs[i].rotation.x * 0.42 + sin(time * 2.1 + i) * 0.037
	for i in range(_hair.size()):
		_hair[i].rotation.x = -0.12 - absf(stride) * 0.33 - gather * 0.2
		_hair[i].rotation.z = sin(time * 2.8 + i * 0.56) * (0.06 + gather * 0.12)
	_staff.position = Vector3(0.29, 0.886, -0.12).lerp(Vector3(0.323, 1.583, -0.198), gather)
	_staff.position.z += stride * 0.047
	_staff.rotation = Vector3(0.08 + stride * 0.09 - 0.31 * gather, 0, -0.12 - gather * 0.24)
	var reach := _staff.position - _arm.position
	var direction := reach.normalized()
	var outward := (Vector3.RIGHT - direction * direction.x).normalized()
	var bend := sqrt(maxf(0.0, 0.22 * 0.22 - reach.length_squared() * 0.25))
	_forearm.position = _arm.position + reach * 0.5 + outward * bend
	_arm.basis = Basis(Quaternion(Vector3.DOWN, (_forearm.position - _arm.position).normalized()))
	_forearm.basis = Basis(Quaternion(Vector3.DOWN, (_staff.position - _forearm.position).normalized()))


func tip() -> Vector3:
	return _wand_tip.global_position


func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var joint := Node3D.new()
	joint.position = at
	parent.add_child(joint)
	return joint


func _finish(color: Color, metal: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85 - metal * 0.5
	material.metallic = metal
	return material


func _oval(parent: Node3D, at: Vector3, radii: Vector3, material: Material) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 12
	sphere.rings = 7
	var instance := MeshInstance3D.new()
	instance.mesh = sphere
	instance.material_override = material
	instance.position = at
	instance.scale = radii
	parent.add_child(instance)
	return instance


func _taper(parent: Node3D, at: Vector3, height: float, base: float, top: float, depth: float, material: Material, sides: int = 12) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = top
	shape.bottom_radius = base
	shape.height = height
	shape.radial_segments = sides
	shape.rings = 0
	var instance := MeshInstance3D.new()
	instance.mesh = shape
	instance.material_override = material
	instance.position = at
	instance.scale.z = depth
	parent.add_child(instance)
	return instance
