extends Node3D

const STREAM := preload("res://combat/fire_stream.gdshader")
const FLARE := preload("res://combat/fire_flare.gdshader")
const STREAM_EMBERS := 158
const IMPACT_EMBERS := 114
const LOOP_RATE := 22050
const LOOP_LENGTH := LOOP_RATE * 2

var stream_node := MeshInstance3D.new()
var stream_material := ShaderMaterial.new()
var hand := MeshInstance3D.new()
var impact := MeshInstance3D.new()
var coils := MeshInstance3D.new()
var hand_light := OmniLight3D.new()
var impact_light := OmniLight3D.new()
var embers := MultiMeshInstance3D.new()
var audio := AudioStreamPlayer3D.new()
var seeds := PackedVector3Array()
var volume := 0.0
var wanted_volume := 0.0
var age := 0.0


func _ready() -> void:
    stream_node.mesh = BoxMesh.new()
    var noise := FastNoiseLite.new()
    noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    noise.fractal_type = FastNoiseLite.FRACTAL_NONE
    noise.frequency = 0.17
    var turbulence := NoiseTexture3D.new()
    turbulence.width = 48
    turbulence.height = 48
    turbulence.depth = 48
    turbulence.noise = noise
    turbulence.seamless = true
    stream_material.shader = STREAM
    stream_material.set_shader_parameter("turbulence", turbulence)
    stream_node.material_override = stream_material
    stream_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(stream_node)

    _setup_flare(hand, 0.95)
    _setup_flare(impact, 4.8)
    _setup_flare(coils, 1.0)
    coils.mesh.subdivide_width = 420
    coils.material_override.set_shader_parameter("spiral", true)
    coils.material_override.set_shader_parameter("turbulence", turbulence)
    coils.material_override.render_priority = 1
    for light: OmniLight3D in [hand_light, impact_light]:
        light.light_color = Color("ff8042")
        light.omni_range = 4.5
        add_child(light)

    var mesh := SphereMesh.new()
    mesh.radial_segments = 5
    mesh.rings = 2
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.vertex_color_use_as_albedo = true
    material.emission_enabled = true
    material.emission = Color("ff6c14")
    material.emission_energy_multiplier = 1.4
    mesh.material = material
    embers.multimesh = MultiMesh.new()
    embers.multimesh.transform_format = MultiMesh.TRANSFORM_3D
    embers.multimesh.use_colors = true
    embers.multimesh.mesh = mesh
    embers.multimesh.instance_count = STREAM_EMBERS + IMPACT_EMBERS
    embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(embers)

    var rng := RandomNumberGenerator.new()
    rng.seed = 93257
    for i in embers.multimesh.instance_count:
        seeds.append(Vector3(rng.randf(), rng.randf(), rng.randf()))
    audio.stream = _make_loop(rng)
    audio.volume_db = -60.0
    audio.unit_size = 3.0
    add_child(audio)
    hide()


func _setup_flare(node: MeshInstance3D, size: float) -> void:
    var quad := QuadMesh.new()
    quad.size = Vector2.ONE * size
    node.mesh = quad
    var material := ShaderMaterial.new()
    material.shader = FLARE
    node.material_override = material
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(node)


func _process(delta: float) -> void:
    age += delta
    volume = lerpf(volume, wanted_volume, 1.0 - exp(-delta * 13.0))
    audio.volume_db = linear_to_db(maxf(volume, 0.0001))
    if wanted_volume == 0.0 and volume < 0.001 and audio.playing:
        audio.stop()


func burn(origin: Vector3, end: Vector3, power: float, hits_surface: bool = true) -> void:
    var reach := origin.distance_to(end)
    if power <= 0.0 or reach < 0.01:
        stop()
        return
    show()
    var axis := (end - origin) / reach
    var cross_axis := Vector3.UP if absf(axis.y) < 0.97 else Vector3.RIGHT
    var across := cross_axis.cross(axis).normalized()
    var frame := Basis(across, axis.cross(across), axis)
    var radius := lerpf(0.20, 3.2, pow(power, 1.6))
    stream_node.global_transform = Transform3D(frame, origin)
    stream_node.custom_aabb = AABB(Vector3(-radius, -radius, 0), Vector3(radius * 2, radius * 2, reach))
    stream_material.set_shader_parameter("reach", reach)
    stream_material.set_shader_parameter("radius", radius)
    stream_material.set_shader_parameter("strength", power)
    stream_material.set_shader_parameter("hits_surface", hits_surface)
    coils.global_transform = stream_node.global_transform
    coils.custom_aabb = stream_node.custom_aabb
    coils.material_override.set_shader_parameter("reach", reach)
    coils.material_override.set_shader_parameter("radius", radius)
    coils.material_override.set_shader_parameter("strength", power)

    hand.global_position = origin
    impact.global_position = end - axis * minf(reach * 0.15, 0.3)
    impact.visible = hits_surface
    impact_light.visible = hits_surface
    hand.material_override.set_shader_parameter("strength", power)
    impact.material_override.set_shader_parameter("strength", power * (0.8 + 0.2 * sin(age * 21)))
    hand_light.global_position = origin
    impact_light.global_position = end - axis * 0.42
    hand_light.light_energy = power * (1.45 + 0.22 * sin(age * 29))
    impact_light.light_energy = power * (2.3 + 0.43 * cos(age * 23))
    impact_light.omni_range = 2.0 + power * 5.0

    audio.global_position = origin.lerp(end, 0.21)
    wanted_volume = lerpf(0.09, 0.28, power)
    if not audio.playing:
        audio.play()
    _draw_embers(origin, frame, reach, radius, power, hits_surface)


func stop() -> void:
    hide()
    wanted_volume = 0.0


func _draw_embers(origin: Vector3, frame: Basis, reach: float, radius: float, power: float, hits_surface: bool) -> void:
    var particles := embers.multimesh
    embers.global_transform = Transform3D(frame, origin)
    particles.visible_instance_count = particles.instance_count if hits_surface else STREAM_EMBERS
    var lift_axis := frame.transposed() * Vector3.UP
    for i in particles.visible_instance_count:
        var seed := seeds[i]
        var at_impact := i >= STREAM_EMBERS
        var cycles_per_second := (12.0 + 14.0 * seed.y) / maxf(reach, 3.0)
        if at_impact:
            cycles_per_second = 1.4 + 1.7 * seed.y
        var cycle := fposmod(age * cycles_per_second + seed.x * 13.0, 1.0)
        var angle := TAU * seed.z + cycle * (6.2 if not at_impact else 0.8)
        var radial := Vector3(cos(angle), sin(angle), 0.0)
        var distance := cycle * reach
        var spread := radius * (0.08 + 0.71 * smoothstep(0.0, 9.0, distance))
        var location := radial * spread * (0.4 + seed.y * 0.85) + Vector3.BACK * distance
        if at_impact:
            location = radial * cycle * (0.45 + 2.9 * seed.y) * power
            location.z = reach - cycle * (0.24 + seed.x * 1.6)
            location += lift_axis * cycle * (2.7 + seed.x * 2.8 - cycle * 2.6) * power
        var life := sin(PI * cycle)
        var width := (0.009 + seed.z * 0.034) * life * power
        var streak := (0.035 + seed.x * 0.23) * life * power
        var rotation := Basis(Vector3.FORWARD.cross(radial).normalized(), 0.85) if at_impact else Basis.IDENTITY
        var shape := rotation * Basis.from_scale(Vector3(width, width, streak))
        particles.set_instance_transform(i, Transform3D(shape, location))
        particles.set_instance_color(i, Color(1.0, 0.14 + 0.58 * life, 0.012 + 0.16 * life))


func _make_loop(rng: RandomNumberGenerator) -> AudioStreamWAV:
    var sample_noise := PackedFloat32Array()
    sample_noise.resize(LOOP_LENGTH)
    for i in LOOP_LENGTH:
        sample_noise[i] = rng.randf_range(-1.0, 1.0)
    var data := PackedByteArray()
    data.resize(LOOP_LENGTH * 2)
    var low := 0.0
    var hiss := 0.0
    # Warm the filters for one full cycle so the repeated sample has no discontinuity.
    for i in (2 * LOOP_LENGTH):
        var sample := i % LOOP_LENGTH
        low = lerpf(low, sample_noise[sample], 0.021)
        hiss = lerpf(hiss, sample_noise[sample], 0.23)
        if i >= LOOP_LENGTH:
            var phase := TAU * sample / LOOP_LENGTH
            var rumble := sin(phase * 91 + sin(phase * 3) * 0.45) * 0.07
            var sample_value := (low * 1.52 + hiss * 0.33 + rumble) * (0.77 + 0.23 * sin(phase * 7))
            data.encode_s16(sample * 2, int(clampf(sample_value, -1.0, 1.0) * 32767))
    var wav := AudioStreamWAV.new()
    wav.format = AudioStreamWAV.FORMAT_16_BITS
    wav.mix_rate = LOOP_RATE
    wav.data = data
    wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
    wav.loop_end = LOOP_LENGTH
    return wav
