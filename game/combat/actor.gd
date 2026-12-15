extends Node3D
## Feet are at the origin and the face looks along local -Z.

var _body := Node3D.new()
var _staff := Node3D.new()
var _wand_tip := Marker3D.new()
var gait := preload("res://combat/gait.gd").new()
var _head_mount: Node3D
var _halo := Node3D.new()
var _locks: Node3D
var _portrait: MeshInstance3D
var _casting := false


func build(npc: bool) -> void:
	_casting = not npc
	if npc:
		_halo.free()
	add_child(_body)
	var leather := _finish(Color("#272129"))
	var brass := _finish(Color("#d2ae76"),.6)
	var skin_model := preload("res://assets/wayfarer.glb").instantiate()
	_body.add_child(skin_model)
	gait.bind(skin_model)
	_head_mount = Node3D.new()
	_body.add_child(_head_mount)
	if _casting:
		var model := preload("res://assets/caster.glb").instantiate()
		var bounce := OmniLight3D.new()
		bounce.position = Vector3(.18,1.62,-.54)
		bounce.light_color = Color("ffe6ce")
		bounce.light_energy = .48
		bounce.omni_range = 1.28
		_head_mount.add_child(bounce)
		# Cool skylight catches the embroidery even under the market eaves.
		var rim := OmniLight3D.new()
		rim.position = Vector3(-.92,1.63,.88)
		rim.light_color = Color("bedcff")
		rim.light_energy = 1.65
		rim.omni_range = 2.15
		_body.add_child(rim)
		_portrait = model.get_node("Portrait")
		_locks = model.get_node("Locks")
		for part in [_portrait,_locks,model.get_node("Crook")]:
			part.owner = null
		_portrait.reparent(_head_mount,false)
		_locks.reparent(_head_mount,false)
		model.get_node("Crook").reparent(_staff,false)
		model.free()
	else:
		_sentinel(brass)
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

	_oval(_staff,Vector3(0,0,.022),Vector3(.045,.054,.03),leather)
	for i in 4:
		_oval(_staff,Vector3(.012,.029-i*.018,-.015),Vector3(.031,.01,.018),leather)
	pose(0.0, false, 0.0)


func pose(time: float, _walking: bool, charge: float, beam := false) -> void:
	var gather := smoothstep(0.0,1.0,charge)
	gait.animate(time,gather,beam,_staff)
	_head_mount.transform = gait.chest
	if not _casting:
		return
	var phase := fposmod(time,4.7)
	_portrait.set_blend_shape_value(0,1.-smoothstep(.018,.105,absf(phase-2.2)))
	_portrait.rotation.y = .071*sin(time*1.1)*(1-gather)-gait.chest.basis.get_euler().y*.67
	_portrait.rotation.x = .023*sin(time*1.7)+gather*.08-gait.chest.basis.get_euler().x*.7
	_locks.rotation.x = -.035-.012*gait.motion.velocity.length()-gather*.07
	_locks.rotation.z = .045*sin(time*3.1)
	_halo.rotation.y = time*.67+gather*PI
	_halo.scale = Vector3.ONE*(1.+.07*sin(time*3)+gather*.3)


func beam_pose(time: float, walking: bool) -> void:
	pose(time,walking,.68,true)


func _sentinel(brass: Material) -> void:
	var coat: MeshInstance3D = gait.skeleton.get_node("TravelCoat")
	var steel := _finish(Color("#536475"),.55)
	var shadow := _finish(Color("#181721"))
	var dyes := {"Midnight silk":"1d4955","Aubergine folds":"814136","Old gold":"c49147"}
	for slot in coat.mesh.get_surface_count():
		var base := coat.mesh.surface_get_material(slot)
		if dyes.has(base.resource_name):
			var dyed := base.duplicate() as StandardMaterial3D
			dyed.albedo_color = Color(dyes[base.resource_name])
			coat.set_surface_override_material(slot,dyed)
	_oval(_head_mount,Vector3(0,1.496,0),Vector3(.115,.157,.128),steel)
	_taper(_head_mount,Vector3(0,1.46,0),.146,.10,.118,1.22,steel,20)
	_taper(_head_mount,Vector3(0,1.524,0),.024,.119,.119,1.24,shadow,20)
	_taper(_head_mount,Vector3(0,1.553,0),.028,.137,.115,1.18,brass,20)
	for i in range(-3,4):
		_taper(_head_mount,Vector3(i*.019,1.461,-.137+i*i*.002),.072,.004,.004,1,shadow,6)
	for i in 8:
		var plume := _oval(_head_mount,Vector3(0,1.66+.066*sin(i*.46),i*.027),
			Vector3(.026,.082,.043),_finish(Color("a53722")))
		plume.rotation.x = i*.18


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
	_oval(_head_mount,Vector3(0,1.208,-.12),Vector3(.025,.038,.017),gem)
