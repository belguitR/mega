extends Node3D
## Feet are at the origin and the face looks along local -Z.

var _body := Node3D.new()
var _staff := Node3D.new()
var _wand_tip := Marker3D.new()
var _legs: Array[Node3D] = []
var _tails: Array[Node3D] = []
var _arm := Node3D.new()
var _forearm := Node3D.new()
var _halo := Node3D.new()
var _train: Node3D
var _locks: Node3D
var _portrait: MeshInstance3D
var _casting := false


func build(npc: bool) -> void:
	_casting = not npc
	if npc:
		_halo.free()
	add_child(_body)
	var cloth := _finish(Color("#211f2a") if _casting else Color("#30494c"))
	var trim := _finish(Color("#46414e") if _casting else Color("#8d826c"))
	var lining := _finish(Color("#2e293b") if _casting else Color("#253839"))
	var leather := _finish(Color("#272129"))
	var brass := _finish(Color("#a38c64"), 0.6)
	var skin := _finish(Color("#c68d73") if _casting else Color("#a77460"))

	if _casting:
		cloth.albedo_color = Color("#151322")
		trim.albedo_color = Color("#49396e")
		lining.albedo_color = Color("#292139")
		brass.albedo_color = Color("#d2ae76")

	var dark := _finish(Color("#282230"))

	if _casting:
		var model := preload("res://assets/caster.glb").instantiate()
		_body.add_child(model)
		var bounce := OmniLight3D.new()
		bounce.position = Vector3(.18,1.62,-.54)
		bounce.light_color = Color("ffe6ce")
		bounce.light_energy = .48
		bounce.omni_range = 1.28
		_body.add_child(bounce)
		model.get_node("Sleeve").reparent(_arm,false)
		model.get_node("Bracer").reparent(_forearm,false)
		model.get_node("Crook").reparent(_staff,false)
		_portrait = model.get_node("Portrait")
		_train = model.get_node("Train")
		_locks = model.get_node("Locks")
	else:
		_taper(_body, Vector3(0, .99, 0), .43, .122, .196, .55, cloth)
		_oval(_body, Vector3(0,1.425,0), Vector3(.122,.166,.126), trim)
		_taper(_body, Vector3(0,1.436,0), .036,.127,.127,1.03,dark)
		_taper(_body, Vector3(0,1.363,-.109), .158,.024,.016,1,brass)

	for side in [-1.0, 1.0]:
		var x := float(side)
		var leg := _joint(_body, Vector3(x * 0.087, 0.67, 0))
		_taper(leg, Vector3(0, -0.22, 0), 0.47, 0.064, 0.078, 0.89, lining)
		_taper(leg, Vector3(0, -0.48, 0), 0.22, 0.053, 0.062, 0.9, leather)
		_oval(leg, Vector3(0, -0.613, -0.033), Vector3(0.064, 0.057, 0.106), leather)
		if _casting:
			_taper(leg, Vector3(0,-.339,0),.132,.062,.083,.96,leather)
			_taper(leg, Vector3(0,-.281,0),.023,.082,.086,.96,brass)
			_taper(leg, Vector3(0,-.532,0),.035,.068,.064,1,trim)
			_taper(leg, Vector3(0,-.653,-.036),.032,.065,.067,1.65,dark)
			_oval(leg, Vector3(0,-.594,-.099),Vector3(.051,.031,.045),brass)
		_legs.append(leg)

		var tail := _joint(_body, Vector3(x * 0.085, 0.995, 0))
		tail.rotation.z = x * 0.13
		if not _casting:
			_taper(tail, Vector3(0,-.28,.008),.57,.137,.083,.96,cloth)
			_taper(tail, Vector3(0,-.556,.007),.045,.14,.131,.96,trim)
		_tails.append(tail)
	if not _casting:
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
	if not _casting:
		_taper(_staff, Vector3(0, -0.05, 0), 1.43, 0.016, 0.013, 1, leather)
	for y in [-0.75, -0.103, 0.072, 0.614]:
		_taper(_staff, Vector3(0, y, 0), 0.038, 0.023, 0.023, 1, brass)
	if not _casting:
		_taper(_staff, Vector3(0, 0.69, 0), 0.14, 0.029, 0.054, 1, brass)
	var gem := _finish(Color("#b886ec") if _casting else Color("#a9b5b0"), 0.25)
	gem.emission_enabled = true
	gem.emission = gem.albedo_color
	gem.emission_energy_multiplier = 0.66 if _casting else 0.19
	if _casting:
		gem.albedo_color = Color("#aa70ff")
		gem.emission = gem.albedo_color
		gem.emission_energy_multiplier = 2.4
		_regalia(brass, gem)
	else:
		_taper(_staff, Vector3(0, 0.787, 0), 0.144, 0.038, 0.002, 1, gem, 5)
		_wand_tip.position.y = 0.86
	_staff.add_child(_wand_tip)

	if _casting:
		_oval(_staff,Vector3(0,0,.022),Vector3(.045,.054,.03),leather)
		for i in 4:
			_oval(_staff,Vector3(.012,.029-i*.018,-.015),Vector3(.031,.01,.018),leather)
	else:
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
	if _casting:
		var phase := fposmod(time,4.7)
		var blink := 1.0-smoothstep(.018,.105,absf(phase-2.2))
		_portrait.set_blend_shape_value(0,blink)
		_portrait.rotation.y = .071*sin(time*1.1)*(1-gather)
		_portrait.rotation.x = .023*sin(time*1.7)+gather*.08
		_train.rotation.x = -.035 - (.28 if walking else 0.0) - gather*.32 + .035*sin(time*4)
		_train.rotation.z = .045*sin(time*2.7)
		_locks.rotation.x = -.045 - (.12 if walking else 0.0) - gather*.14
		_locks.rotation.z = .045*sin(time*3.1)
		_halo.rotation.y = time * .67 + gather * PI
		_halo.scale = Vector3.ONE * (1.0 + .07*sin(time*3) + gather*.3)
	_staff.position = Vector3(0.29, 0.886, -0.12).lerp(Vector3(0.323, 1.583, -0.198), gather)
	_staff.position.z += stride * 0.047
	_staff.rotation = Vector3(0.08 + stride * 0.09 - 0.31 * gather, 0, -0.12 - gather * 0.24)
	_reach()


func beam_pose(time: float, walking: bool) -> void:
	pose(time, walking, .68)
	_staff.position = Vector3(.283,1.195,-.397)
	_staff.rotation = Vector3(-PI/2,0,0)
	_reach()


func _reach() -> void:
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


func _regalia(gold: Material, gem: Material) -> void:
	var center := Vector3(0,.886,0)
	_wand_tip.position = center
	_staff.add_child(_halo)
	_halo.position = center
	for side in [-1,1]:
		var x := float(side)
		_taper(_staff,center+Vector3(0,x*.053,0),.106,.054 if x>0 else .001,.001 if x>0 else .054,1,gem,5)
		_taper(_staff,Vector3(x*.038,.745,0),.23,.019,.009,1,gold,6).rotation.z = -x*.512
		_taper(_staff,Vector3(x*.098,.904,0),.138,.013,.001,1,gold,6).rotation.z = x*.24
	for i in range(2):
		var orbit := _joint(_halo,Vector3.ZERO)
		orbit.rotation.z = .56 if i else -.56
		var torus := TorusMesh.new()
		torus.outer_radius = .151 if i else .133
		torus.inner_radius = torus.outer_radius-.011
		torus.rings = 24
		torus.ring_segments = 6
		var ring := MeshInstance3D.new()
		ring.mesh = torus
		ring.material_override = gold
		orbit.add_child(ring)
		_oval(orbit,Vector3(torus.outer_radius,0,0),Vector3.ONE*.016,gem)
	_oval(_body,Vector3(0,1.208,-.12),Vector3(.025,.038,.017),gem)
