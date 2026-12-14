extends Node3D
## Charge and flight share the same singularity. World-space trails show the pull.

const CORE_SHADER = preload("res://combat/magic_core.gdshader")
const DISK_SHADER = preload("res://combat/magic_disk.gdshader")
const SAMPLE_RATE := 24000
const MAX_RADIUS := 1.15
const VIOLET := Color(0.73, 0.22, 1.0)
const ICE := Color(0.81, 0.68, 1.0)

var _orb_mesh := SphereMesh.new()
var _quad := QuadMesh.new()
var _halo_mesh := QuadMesh.new()
var _core_material := ShaderMaterial.new()
var _disk_material := ShaderMaterial.new()
var _ribbon_material := StandardMaterial3D.new()
var _halo := StandardMaterial3D.new()
var _charge: Node3D
var _streams := ImmediateMesh.new()
var _light := OmniLight3D.new()
var _hum: AudioStreamPlayer3D
var _launch_sound: AudioStreamWAV
var _impact_sound: AudioStreamWAV


func _ready() -> void:
	_orb_mesh.radius = 1.0
	_orb_mesh.height = 2.0
	_orb_mesh.radial_segments = 72
	_orb_mesh.rings = 36
	_quad.size = Vector2.ONE * 2.0
	_halo_mesh.size = Vector2.ONE * 6.2
	_core_material.shader = CORE_SHADER
	_disk_material.shader = DISK_SHADER
	_ribbon_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ribbon_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ribbon_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ribbon_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ribbon_material.vertex_color_use_as_albedo = true
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.18, 0.38, 0.69, 1.0])
	gradient.colors = PackedColorArray([
		Color(0.65, 0.29, 1.0, 0.12), Color(0.59, 0.26, 1.0, 0.21),
		Color(0.46, 0.11, 0.96, 0.14), Color(0.33, 0.04, 0.79, 0.04),
		Color(0.25, 0.01, 0.62, 0.0),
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
	var stream_instance := _mesh(self, _streams, _ribbon_material)
	stream_instance.top_level = true
	stream_instance.global_transform = Transform3D.IDENTITY
	add_child(_light)
	_light.light_color = VIOLET
	_light.hide()
	_hum = AudioStreamPlayer3D.new()
	_hum.stream = _synthesize(0)
	_hum.max_distance = 22.0
	add_child(_hum)
	_launch_sound = _synthesize(1)
	_impact_sound = _synthesize(2)


func _radius(charge: float) -> float:
	return lerpf(0.055, MAX_RADIUS, pow(clampf(charge, 0.0, 1.0), 1.55))


func charge_center(tip: Vector3, charge: float) -> Vector3:
	return tip + Vector3.UP * _radius(charge)


func gather(tip: Vector3, charge: float) -> void:
	var amount := clampf(charge, 0.0, 1.0)
	if amount == 0.0 and _charge.visible:
		_hum.stop()
		_streams.clear_surfaces()
	_charge.visible = amount > 0.0
	_light.visible = _charge.visible
	if amount == 0.0:
		return
	var radius := _radius(amount)
	var center := charge_center(tip, amount)
	var clock := Time.get_ticks_msec() * 0.001
	_charge.global_position = center
	_charge.scale = Vector3.ONE * radius
	_charge.rotation = Vector3(0.14 + sin(clock * 1.2) * 0.13, clock * 0.7, -0.23)
	_light.global_position = center
	_light.omni_range = lerpf(1.8, 8.5, amount)
	_light.light_energy = amount * (4.4 + 0.7 * sin(clock * 13.0))
	_draw_inflow(center, radius, amount, clock)
	_hum.global_position = center
	_hum.volume_db = lerpf(-30.0, -4.0, amount)
	_hum.pitch_scale = lerpf(0.52, 1.5, amount)
	if not _hum.playing:
		_hum.play()


func _draw_inflow(center: Vector3, radius: float, amount: float, clock: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := camera.global_position
	_streams.clear_surfaces()
	_streams.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for arm in range(10):
		var last := Vector3.ZERO
		for index in range(61):
			var t := index / 60.0
			var distance := radius * 1.18 + t * t * lerpf(1.6, 8.0, amount)
			var angle := arm * 2.39996 + t * 7.7 - clock * 3.2
			var elevation := sin(arm * 4.812) + 0.32 * sin(angle * 0.8 - clock * 2.0)
			var point := center + distance * Vector3(cos(angle), elevation * 0.64, sin(angle))
			if index > 0:
				var flow := pow(0.5 + 0.5 * sin(t * 21.0 + clock * 15.0 + arm * 3.7), 3.0)
				var tint := VIOLET.lerp(ICE, flow)
				tint.a = amount * sin(t * PI) * (0.24 + flow * 0.69) * smoothstep(1.8, 4.7, point.distance_to(eye))
				_streak(_streams, last, point, eye, 0.003 + radius * (0.005 + flow * 0.011), tint)
			last = point
	_draw_arcs(_streams, center, eye, radius, clock, amount)
	_streams.surface_end()


func _draw_arcs(geometry: ImmediateMesh, center: Vector3, eye: Vector3, radius: float, clock: float, power: float) -> void:
	for arc in range(5):
		var pulse := pow(0.5 + 0.5 * sin(clock * (13.0 + arc * 1.8) + arc * 3.8), 3.0)
		var heading := arc * TAU / 5.0 + clock * 4.5
		var last := Vector3.ZERO
		for step in range(10):
			var t := step / 9.0
			var angle := heading + t * 1.29
			var jagged := sin(step * 11.31 + floorf(clock * 23.0) * 2.7 + arc)
			var reach := 1.05 + sin(t * PI) * (0.27 + jagged * 0.16)
			var point := center + Vector3(cos(angle) * reach, sin(angle * 2.4) * 0.52 + jagged * 0.13, sin(angle) * reach) * radius
			if step > 0:
				var tint := ICE
				tint.a = pulse * power
				_streak(geometry, last, point, eye, radius * 0.009, tint)
			last = point


func _streak(geometry: ImmediateMesh, start: Vector3, end: Vector3, eye: Vector3, width: float, tint: Color) -> void:
	var side := (end - start).cross(eye - start).normalized() * width
	for vertex in [start - side, start + side, end - side, end - side, start + side, end + side]:
		geometry.surface_set_color(tint)
		geometry.surface_add_vertex(vertex)


func shoot(origin: Vector3, end: Vector3, duration: float, charge: float = 1.0) -> void:
	gather(origin, 0.0)
	var power := clampf(charge, 0.0, 1.0)
	_play_sound(_launch_sound, origin, power)
	var bolt := _make_orb(origin)
	var radius := maxf(_radius(power), 0.16)
	bolt.scale = Vector3.ONE * radius
	var wake := ImmediateMesh.new()
	var wake_instance := _mesh(self, wake, _ribbon_material)
	wake_instance.top_level = true
	wake_instance.global_transform = Transform3D.IDENTITY
	var direction := origin.direction_to(end)
	var axis := Vector3.RIGHT if absf(direction.y) > 0.95 else Vector3.UP
	var tangent := direction.cross(axis).normalized()
	var bitangent := direction.cross(tangent)
	var wake_span := minf(radius * 5.4 / maxf(origin.distance_to(end), 0.01), 0.62)
	var flight := create_tween()
	flight.tween_method(func(progress: float) -> void:
		var point := origin.lerp(end, progress)
		bolt.global_position = point
		bolt.rotation = Vector3(-0.15 + progress * 0.9, progress * 6.0, 0.32)
		var camera := get_viewport().get_camera_3d()
		if camera == null:
			return
		var eye := camera.global_position
		wake.clear_surfaces()
		wake.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		_draw_arcs(wake, point, eye, radius, Time.get_ticks_msec() * 0.001, 1.0)
		for arm in range(5):
			var last := point
			for index in range(1, 21):
				var t := index / 20.0
				var angle := t * 8.1 + arm * TAU / 5.0 - progress * 34.0
				var history := maxf(0.0, progress - t * wake_span)
				var offset := tangent * cos(angle) + bitangent * sin(angle)
				var trail_point := origin.lerp(end, history) + offset * radius * (1.0 - t) * 0.78
				var tint := ICE.lerp(VIOLET, t)
				tint.a = (1.0 - t) * 0.82
				_streak(wake, last, trail_point, eye, radius * (1.0 - t) * 0.047, tint)
				last = trail_point
		wake.surface_end()
	, 0.0, 1.0, maxf(0.02, duration))
	flight.tween_callback(func() -> void:
		bolt.queue_free()
		wake_instance.queue_free()
		_impact(end, direction, power)
	)


func _impact(point: Vector3, direction: Vector3, power: float) -> void:
	_play_sound(_impact_sound, point, power)
	var size := lerpf(0.42, 1.0, power)
	var remnant := _make_orb(point)
	remnant.scale = Vector3.ONE * size
	var flash := OmniLight3D.new()
	flash.light_color = Color("c48aff")
	flash.omni_range = size * 19.0
	remnant.add_child(flash)
	var burst := create_tween().set_parallel()
	burst.tween_method(func(t: float) -> void:
		var compression := (1.0 + 1.85 * sin(t * PI) * exp(-t * 6.0)) * pow(1.0 - t, 2.4)
		remnant.scale = Vector3.ONE * maxf(0.015, size * compression)
		remnant.rotate_y(0.19)
		flash.light_energy = size * 20.0 * exp(-t * 7.0)
	, 0.0, 1.0, 0.64)
	burst.chain().tween_callback(remnant.queue_free)
	for index in range(3):
		var material := _disk_material.duplicate() as ShaderMaterial
		material.set_shader_parameter("shockwave", true)
		material.set_shader_parameter("wave_seed", float(index) * 2.31)
		var wave := _mesh(self, _quad, material)
		wave.top_level = true
		wave.global_position = point + Vector3.UP * 0.15
		var axis := direction if index == 0 and not direction.is_zero_approx() else Vector3(0.04 * index, 1.0, 0.09 * index).normalized()
		wave.quaternion = Quaternion(Vector3.BACK, axis)
		wave.hide()
		var expansion := create_tween()
		expansion.tween_method(func(t: float) -> void:
			wave.show()
			wave.scale = Vector3.ONE * size * lerpf(1.05, 14.0 - index * 2.0, 1.0 - pow(1.0 - t, 2.4))
			material.set_shader_parameter("fade", pow(1.0 - t, 1.5))
		, 0.0, 1.0, 0.72 + index * 0.09).set_delay(index * 0.075)
		expansion.tween_callback(wave.queue_free)


func _make_orb(point: Vector3) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.top_level = true
	root.global_position = point
	_mesh(root, _orb_mesh, _core_material)
	_mesh(root, _halo_mesh, _halo)
	var disk := _mesh(root, _quad, _disk_material)
	disk.rotation.x = deg_to_rad(-64.0)
	disk.scale = Vector3.ONE * 2.52
	return root


func _mesh(parent: Node3D, geometry: Mesh, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = geometry
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance


func _play_sound(stream: AudioStreamWAV, point: Vector3, power: float) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.max_distance = 50.0
	player.unit_size = 6.0
	player.volume_db = lerpf(-15.0, -2.0, power)
	player.pitch_scale = lerpf(1.32, 0.93, power)
	add_child(player)
	player.global_position = point
	player.finished.connect(player.queue_free)
	player.play()


func _synthesize(voice: int) -> AudioStreamWAV:
	var length: float = [1.0, 0.54, 1.32][voice]
	var frames := roundi(length * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 93249 + voice
	var air := 0.0
	for index in range(frames):
		var t := index / float(SAMPLE_RATE)
		var sample := 0.0
		var noise := rng.randf_range(-1.0, 1.0)
		air = lerpf(air, noise, 0.085)
		match voice:
			0:
				var beating := 0.65 + 0.35 * cos(TAU * 7.0 * t)
				sample = 0.34 * sin(TAU * 57.0 * t) + 0.16 * beating * sin(TAU * 115.0 * t)
				sample += 0.08 * sin(TAU * 198.0 * t + sin(TAU * 4.0 * t)) + 0.22 * air * pow(sin(PI * t), 2)
			1:
				var attack := minf(t * 340.0, 1.0) * exp(-t * 8.0)
				var chirp := 74.0 * t + 8.0 * (1.0 - exp(-t * 26.0))
				sample = attack * (0.53 * sin(TAU * chirp) + 0.16 * sin(TAU * chirp * 2.47) + 0.59 * air)
			2:
				var attack := minf(t * 650.0, 1.0) * exp(-t * 5.2)
				var drop := 34.0 * t + 4.0 * (1.0 - exp(-t * 18.0))
				var crack := minf(t * 2200.0, 1.0) * exp(-t * 36.0)
				sample = attack * (0.66 * sin(TAU * drop) + 0.25 * sin(TAU * 2.0 * drop) + 0.55 * air)
				sample += crack * noise * 0.38 + 0.22 * air * exp(-t * 2.8)
		data.encode_s16(index * 2, roundi(clampf(sample, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.data = data
	if voice == 0:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = frames
	return stream
