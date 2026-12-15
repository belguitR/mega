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
var _halo := Node3D.new()
var _capes: Array[Node3D] = []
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
	var brown := _finish(Color("#4b302a") if _casting else Color("#433938"))
	var hair_light := _finish(Color("#654436") if _casting else Color("#605552"))
	if _casting:
		cloth.albedo_color = Color("#151322")
		trim.albedo_color = Color("#49396e")
		lining.albedo_color = Color("#292139")
		brass.albedo_color = Color("#d2ae76")
		brown.albedo_color = Color("#41232a")
		hair_light.albedo_color = Color("#774234")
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
		_oval(_body, Vector3(x * 0.049, 1.465, -0.102), Vector3(0.022, 0.016, 0.011), dark)
		_oval(_body, Vector3(x * 0.056, 1.485, -0.100), Vector3(0.023, 0.006, 0.008), brown).rotation.z = x * 0.16
		_oval(_body, Vector3(x * 0.107, 1.431, 0.002), Vector3(0.019, 0.035, 0.023), skin)
		_oval(_body, Vector3(x * 0.108, 1.407, -0.013), Vector3(0.009, 0.015, 0.009), brass)
		var fringe := _oval(_body, Vector3(x * 0.072, 1.551, -0.069), Vector3(0.061, 0.069, 0.048), hair_light)
		fringe.rotation.z = x * 0.57

		if _casting:
			_oval(_body, Vector3(x*.047,1.469,-.112), Vector3(.005,.005,.004), brass)
			_taper(_body, Vector3(x*.113,1.382,-.014), .051,.001,.012,1,brass,5)
			_taper(_body, Vector3(x*.097,1.406,-.069), .258,.002,.033,.82,brown,6).rotation.z = -x*.108
			_oval(_body,Vector3(x*.109,1.51,-.029),Vector3(.034,.076,.056),brown)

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
		_taper(tail, Vector3(0, -0.28, 0.008), 0.57, 0.137, 0.083, 0.96, cloth)
		_taper(tail, Vector3(0, -0.556, 0.007), 0.045, 0.140, 0.131, 0.96, trim)
		_tails.append(tail)
		var sash := _oval(_body, Vector3(x * 0.11, 1.126, -0.094), Vector3(0.025, 0.122, 0.014), trim)
		sash.rotation.z = x * -0.27

	if _casting:
		_mantle(trim, brass, brown, hair_light)
	else:
		_short_hair(brown, hair_light)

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
	if _casting:
		gem.albedo_color = Color("#aa70ff")
		gem.emission = gem.albedo_color
		gem.emission_energy_multiplier = 2.4
		_regalia(brass, gem)
	else:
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
	for i in range(_capes.size()):
		_capes[i].rotation.x = -.24 - (.44 if walking else 0.0) - gather*.56 + .09*sin(time*4+i)
		_capes[i].rotation.z = (-1 if i == 0 else 1)*(.13 + gather*.15)
	for i in range(_hair.size()):
		_hair[i].rotation.x = -0.21 - (.4 if walking else 0.0) - gather * 0.2
		_hair[i].rotation.z = sin(time * 2.8 + i * 0.56) * (0.06 + gather * 0.12)
	if _casting:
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


func _short_hair(brown: Material, hair_light: Material) -> void:
	for i in range(5):
		var x := (i - 2) * 0.044
		var lock := _joint(_body, Vector3(x, 1.548 - absf(x) * 0.35, 0.073))
		var length := (0.20 - absf(x) * 0.66)
		var strand := _oval(lock, Vector3(x * 0.15, -length * 0.48, 0.026), Vector3(0.035, length * 0.56, 0.042), brown if i % 2 == 0 else hair_light)
		strand.rotation.z = x * 1.2
		_hair.append(lock)


func _mantle(velvet: Material, gold: Material, brown: Material, chestnut: Material) -> void:
	var shadow := _finish(Color("#100f1c"))
	var silk := _finish(Color("#7861a8"))
	for side in [-1.0,1.0]:
		var x := float(side)
		var cape := _joint(_body,Vector3(x*.102,1.245,.114))
		_capes.append(cape)
		# Overlapping pleats with gold piping down the outer edges.
		for i in range(4):
			var fold := _joint(cape,Vector3(x*(i-1.5)*.045,0,0))
			fold.rotation.z = x*(i-1.5)*.074
			var drop := 1.012 - .056*i
			var tint := shadow if i%2 == 0 else velvet
			_ribbon(fold,drop,.084,.013,tint, i*.7)
			if i == 3:
				_ribbon(fold,drop,.008,.003,gold,i*.7,.056)
			if i == 1:
				_ribbon(fold,drop,.014,.003,silk,i*.7,.068)
		for j in range(3):
			var plate := _joint(_body, Vector3(x*(.164+.024*j),1.248-j*.043,.012))
			plate.rotation.z = x*.3
			_taper(plate,Vector3.ZERO,.058,.103,.071,1.19,shadow,8)
			_taper(plate,Vector3(0,-.029,0),.012,.107,.101,1.19,gold,8)
		_oval(_body, Vector3(.131*x,1.203,-.106),Vector3(.028,.03,.019),gold)
	# Cascading locks, darker and longer in the underlayer.
	for i in range(11):
		var x := (i%6-2.5)*.036
		if i >= 6:
			x += .018
		var lock := _joint(_body, Vector3(x,1.569-absf(x)*.52,.075 if i < 6 else .103))
		_hair.append(lock)
		var drop := (.93 if i < 6 else .68)-absf(x)*1.57+.046*sin(i*7)
		_ribbon(lock,drop,.039,.037,brown if i%3 else chestnut,i*.48)
		if i >= 6:
			_ribbon(lock,drop,.007,.004,chestnut,i*.48,.035)
	_taper(_body,Vector3(0,1.553,.014),.018,.126,.124,1.04,gold)
	_taper(_body,Vector3(0,1.51,-.115),.086,.001,.025,.5,gold,5)


# Sweep a flattened, twisting cross section down a curved centerline.
func _ribbon(parent: Node3D, length: float, width: float, depth: float, mat: Material, phase: float, offset := 0.0) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hair := parent in _hair
	for row in range(11):
		var t := row*.1
		var w := (1.0-pow(t,3.0)*.985) if hair else (.53+t*.72)*minf(1,(1.01-t)*6)
		var center := Vector3(.027*sin(6*t+phase)*t,-length*t,.038*sin(PI*t)+.024*sin(7*t+phase)*t+offset*w)
		for i in range(8):
			var angle := TAU*i/8
			mesh.add_vertex(center + Vector3(width*cos(angle),0,depth*sin(angle))*w)
			if row:
				var a := (row-1)*8+i
				var b := (row-1)*8+(i+1)%8
				for index in [a,a+8,b,b,a+8,b+8]:
					mesh.add_index(index)
	mesh.generate_normals()
	var piece := MeshInstance3D.new()
	piece.mesh = mesh.commit()
	piece.material_override = mat
	parent.add_child(piece)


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
