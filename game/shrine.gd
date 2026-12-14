extends Node3D

const CENTER := Vector3(0, 1.95, 0)
const WINDOW := 0.17
var beat := 0.0
var hits := 0
var recovery := 0.0
var angle := 0.32
var camera := Camera3D.new()
var aura := MeshInstance3D.new()
var shader := ShaderMaterial.new()
var light := OmniLight3D.new()
var hint := Label.new()
var sounds: Dictionary[String, AudioStreamPlayer] = {}

func _ready() -> void:
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("122735")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("a6c8e8")
    env.ambient_light_energy = 0.37
    camera.environment = env
    env.tonemap_mode = Environment.TONE_MAPPER_ACES
    env.tonemap_exposure = 0.78
    env.glow_enabled = true
    env.ssao_enabled = true
    camera.fov = 40
    add_child(camera)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-38,-54,0)
    sun.light_color = Color("ffe6bb")
    sun.light_energy = 0.78
    sun.shadow_enabled = true
    add_child(sun)
    var floor_mesh := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(2000,2000)
    floor_mesh.mesh = plane
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color("132932")
    floor_mesh.material_override = mat
    floor_mesh.position.y = -0.02
    add_child(floor_mesh)
    aura.mesh = SphereMesh.new()
    shader.shader = preload("res://pulse.gdshader")
    aura.material_override = shader
    aura.position = CENTER
    add_child(aura)
    light.position = CENTER + Vector3(0,0,0.48)
    light.light_color = Color("37eefa")
    add_child(light)
    for cue in ["music","cast","impact","restore"]:
        var player := AudioStreamPlayer.new()
        player.stream = load("res://audio/%s.wav" % cue)
        player.volume_db = -12 if cue == "music" else -5
        add_child(player)
        sounds[cue] = player
    var music := sounds["music"].stream as AudioStreamWAV
    music.loop_mode = AudioStreamWAV.LOOP_FORWARD
    music.loop_end = roundi(music.get_length() * music.mix_rate)
    sounds["music"].play()
    var overlay := CanvasLayer.new()
    add_child(overlay)
    overlay.add_child(hint)
    hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    hint.position = Vector2(76,650)
    hint.size = Vector2(1000,40)
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint.add_theme_font_size_override("font_size",19)
    hint.add_theme_color_override("font_color",Color("fff0cc"))
    prompt()

func prompt() -> void:
    hint.text = "SPACE at the smallest pulse    ·    %d / 3    ·    ←  →  Orbit    ·    M  Music" % hits

func _unhandled_key_input(event: InputEvent) -> void:
    if not event.is_pressed() or event.is_echo():
        return
    if event.is_action_pressed("ui_accept"):
        cast()
    elif event is InputEventKey and event.keycode == KEY_M:
        sounds["music"].stream_paused = not sounds["music"].stream_paused

func cast() -> void:
    if recovery > 0:
        return
    sounds["cast"].play()
    if absf(beat - 0.9) > WINDOW:
        hint.text = "Wait for the sphere to close around the crystal"
        recovery = 0.4
        return
    hits += 1
    sounds["impact"].play()
    recovery = 0.6
    hint.text = "Resonance   %d / 3" % hits
    if hits == 3:
        sounds["restore"].play()
        recovery = 2.2
        hint.text = "Sanctuary restored"

func _process(delta: float) -> void:
    angle += Input.get_axis("ui_left","ui_right") * delta
    camera.position = Vector3(sin(angle)*8,3.8,cos(angle)*8)
    camera.look_at(Vector3(0,1.4,0))
    beat = fmod(beat + delta, 1.8)
    if recovery > 0:
        recovery -= delta
        if recovery <= 0:
            if hits == 3:
                hits = 0
                beat = 0
            prompt()
    var on_time := absf(beat - 0.9) <= WINDOW
    var size := 1.23 + 1.6 * absf(beat - 0.9)
    if hits == 3:
        size = 1.2 + (2.2 - recovery)*3
    aura.scale = Vector3.ONE * size
    shader.set_shader_parameter("charge",1.0 if on_time or hits == 3 else 0.0)
    light.light_energy = 0.16 + hits * 0.16 + maxf(recovery,0.0) * 2.0

func _exit_tree() -> void:
    for player in sounds.values():
        player.stop()
        player.stream = null
