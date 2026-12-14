extends Node3D
## Staff-scale charge, traveling gravity bolt and localized impact.

const CORE_SHADER = preload("res://combat/magic_core.gdshader")
const SAMPLE_RATE := 24000

var _orb_mesh := SphereMesh.new()
var _orbit_mesh := TorusMesh.new()
var _mote_mesh := SphereMesh.new()
var _core_material := ShaderMaterial.new()
var _glint := StandardMaterial3D.new()
var _halo := StandardMaterial3D.new()
var _halo_mesh := QuadMesh.new()
var _charge: Node3D
var _streams: Array[MeshInstance3D] = []
var _light := OmniLight3D.new()
var _hum: AudioStreamPlayer3D
var _launch_sound: AudioStreamWAV
var _impact_sound: AudioStreamWAV


func _ready() -> void:
	_orb_mesh.radius = 1.0
	_orb_mesh.height = 2.0
	_orb_mesh.radial_segments = 24
	_orb_mesh.rings = 12
	_orbit_mesh.inner_radius = 1.31
	_orbit_mesh.outer_radius = 1.36
	_orbit_mesh.rings = 48
	_orbit_mesh.ring_segments = 6
	_mote_mesh.radius = 1.0
	_mote_mesh.height = 2.0
	_mote_mesh.radial_segments = 8
	_mote_mesh.rings = 4
	_core_material.shader = CORE_SHADER
	_glint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glint.albedo_color = Color(1.45, 0.48, 2.3)
	_halo_mesh.size = Vector2(6.6, 6.6)
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.29, 0.61, 1.0])
	gradient.colors = PackedColorArray([
		Color(0.56, 0.16, 1.0, 0.68), Color(0.41, 0.07, 0.91, 0.4),
		Color(0.33, 0.04, 0.77, 0.08), Color(0.28, 0.01, 0.62, 0.0),
	])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	_halo.albedo_texture = texture
	_halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_halo.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_halo.billboard_keep_scale = true
	_charge = _make_orb(global_position)
	_charge.hide()
	add_child(_light)
	_light.light_color = Color("ac54ff")
	_light.omni_range = 4
	for i in 52:
		_streams.append(_mesh(self,_mote_mesh,_glint))
	_hum = AudioStreamPlayer3D.new()
	_hum.stream = _synthesize(0)
	_hum.max_distance = 13.0
	add_child(_hum)
	_launch_sound = _synthesize(1)
	_impact_sound = _synthesize(2)


func gather(tip: Vector3, charge: float) -> void:
	var amount := clampf(charge, 0.0, 1.0)
	_charge.visible = amount > 0.0
	_light.visible = _charge.visible
	for mote in _streams:
		mote.visible = _charge.visible
	if amount == 0.0:
		_hum.stop()
		return
	var angle := Time.get_ticks_msec() * 0.001
	_light.global_position = tip
	_light.light_energy = amount * 2.8
	for i in _streams.size():
		var t := fmod(angle * .9 + i * .618, 1.0)
		var a := i * 2.4 + t * 1.65
		var offset := Vector3(cos(a),sin(i*4.17)*.72,sin(a))
		var mote := _streams[i]
		mote.global_position = tip + offset * (2.9-t*2.7)
		mote.look_at(tip)
		mote.scale = Vector3(.016,.016,.09) * (.2+sin(t*PI)) * amount
	_charge.global_position = tip
	_charge.scale = Vector3.ONE * lerpf(0.055, 0.32, amount)
	_charge.rotation = Vector3(angle * 2.5, -angle * 3.8, 0.28)
	_hum.global_position = tip
	_hum.volume_db = lerpf(-35.0, -13.0, amount)
	_hum.pitch_scale = lerpf(0.75, 1.25, amount)
	if not _hum.playing:
		_hum.play()


func shoot(origin: Vector3, end: Vector3, duration: float) -> void:
	gather(origin, 0.0)
	_play_sound(_launch_sound, origin)
	var bolt := _make_orb(origin)
	bolt.scale = Vector3.ONE * 0.30
	var trail: Array[MeshInstance3D] = []
	for index in range(10):
		var mote := _mesh(self, _mote_mesh, _glint)
		mote.top_level = true
		mote.global_position = origin
		mote.scale = Vector3.ONE * lerpf(0.04, 0.009, index / 9.0)
		trail.append(mote)
	var direction := origin.direction_to(end)
	var axis := Vector3.RIGHT if absf(direction.y) > 0.95 else Vector3.UP
	var tangent := direction.cross(axis).normalized()
	var bitangent := direction.cross(tangent)
	var flight := create_tween()
	flight.tween_method(func(progress: float) -> void:
		bolt.global_position = origin.lerp(end, progress)
		bolt.rotation = Vector3(progress * 16.0, progress * 24.0, 0.28)
		for index in range(trail.size()):
			var history := maxf(progress - (index + 1) * 0.018, 0.0)
			var angle := index * 1.7 - progress * 32.0
			var offset := tangent * cos(angle) + bitangent * sin(angle)
			trail[index].global_position = origin.lerp(end, history) + offset * 0.13
	, 0.0, 1.0, maxf(0.02, duration))
	flight.tween_callback(func() -> void:
		bolt.queue_free()
		for mote in trail:
			mote.queue_free()
		_impact(end, direction)
	)


func _impact(point: Vector3, direction: Vector3) -> void:
	_play_sound(_impact_sound, point)
	var center := _make_orb(point)
	center.scale = Vector3.ONE * 0.01
	var wave := _mesh(self, _orbit_mesh, _glint)
	wave.top_level = true
	wave.global_position = point
	wave.scale = Vector3.ONE * 0.01
	if direction.length_squared() > 0.0:
		wave.quaternion = Quaternion(Vector3.UP, direction)
	var collapse := create_tween().set_parallel()
	collapse.tween_method(func(progress: float) -> void:
		center.scale = Vector3.ONE * maxf(0.01, 0.40 * pow(1.0 - progress, 1.6))
		center.rotation = Vector3(progress * 7.0, progress * 10.0, 0.35)
		wave.scale = Vector3(1.0, 0.08, 1.0) * lerpf(1.12, 0.015, progress * progress)
	, 0.0, 1.0, 0.39)
	collapse.chain().tween_callback(center.queue_free)
	collapse.tween_callback(wave.queue_free)


func _make_orb(point: Vector3) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.top_level = true
	root.global_position = point
	_mesh(root, _orb_mesh, _core_material)
	_mesh(root, _halo_mesh, _halo)
	_mesh(root, _orbit_mesh, _glint).rotation = Vector3(0.48, 0.0, 0.14)
	_mesh(root, _orbit_mesh, _glint).rotation = Vector3(-0.74, 0.45, 0.77)
	return root


func _mesh(parent: Node3D, geometry: Mesh, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = geometry
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance


func _play_sound(stream: AudioStreamWAV, point: Vector3) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.max_distance = 28.0
	player.volume_db = -6.0
	add_child(player)
	player.global_position = point
	player.finished.connect(player.queue_free)
	player.play()


func _synthesize(voice: int) -> AudioStreamWAV:
	var length: float = [1.0, 0.29, 0.56][voice]
	var frames := roundi(length * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 93249 + voice
	var air := 0.0
	for index in range(frames):
		var t := index / float(SAMPLE_RATE)
		var sample := 0.0
		air = lerpf(air, rng.randf_range(-1.0, 1.0), 0.13)
		match voice:
			0:
				sample = 0.34 * sin(TAU * 82.0 * t) + 0.12 * sin(TAU * 164.0 * t) * sin(TAU * 3.0 * t)
			1:
				var attack := minf(t * 500.0, 1.0) * exp(-t * 13.0)
				sample = attack * (0.53 * sin(TAU * (243.0 * t - 290.0 * t * t)) + 0.26 * air)
			2:
				var attack := minf(t * 650.0, 1.0) * exp(-t * 8.5)
				var drop := 43.0 * t + 3.8 * (1.0 - exp(-t * 20.0))
				sample = attack * (0.63 * sin(TAU * drop) + 0.24 * sin(TAU * 2.0 * drop) + 0.35 * air)
		data.encode_s16(index * 2, roundi(clampf(sample, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.data = data
	if voice == 0:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = frames
	return stream
