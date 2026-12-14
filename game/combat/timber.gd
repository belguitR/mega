extends Node3D
## Short positional crack, followed by a low thud when the crown lands.
const RATE := 24000
var split := _sound(false)
var landing := _sound(true)

func _sound(heavy: bool) -> AudioStreamWAV:
    var stream := AudioStreamWAV.new()
    stream.mix_rate = RATE
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    var samples := PackedByteArray()
    samples.resize(RATE*2)
    var rng := RandomNumberGenerator.new()
    rng.seed = 3412
    var filtered := 0.0
    var phase := 0.0
    for i in RATE:
        var t := float(i)/RATE
        var noise := rng.randf_range(-1,1)
        filtered = lerpf(filtered,noise,.08)
        phase += TAU*(47+60*exp(-19*t))/RATE
        var value := (filtered*1.6+sin(phase)*.55)*exp(-6*t)+noise*.12*exp(-4*t)
        if not heavy:
            var snap := exp(-90*fmod(t,.071)) + .48*exp(-145*fmod(t,.039))
            value = (noise*.49+sin(t*1530)*.24+filtered)*snap*exp(-5*t)
        samples.encode_s16(i*2,int(clampf(value,-1,1)*29000))
    stream.data = samples
    return stream

func burst(at: Vector3, heavy: bool) -> void:
    var sound := AudioStreamPlayer3D.new()
    sound.stream = landing if heavy else split
    sound.unit_size = 16
    sound.volume_db = -4
    add_child(sound)
    sound.global_position = at
    sound.finished.connect(sound.queue_free)
    sound.play()
    var debris := CPUParticles3D.new()
    debris.one_shot = true
    debris.amount = 76 if heavy else 42
    debris.lifetime = 1.28
    debris.explosiveness = .96
    debris.direction = Vector3.UP
    debris.spread = 78
    debris.initial_velocity_min = 2
    debris.initial_velocity_max = 7
    debris.gravity = Vector3.DOWN*10
    debris.angular_velocity_max = 480
    debris.angular_velocity_min = -480
    var chip := BoxMesh.new()
    chip.size = Vector3(.16,.035,.086) if heavy else Vector3(.06,.3,.04)
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color("949037") if heavy else Color("e4b66e")
    chip.material = mat
    debris.mesh = chip
    add_child(debris)
    debris.global_position = at
    debris.finished.connect(debris.queue_free)
    debris.restart()
