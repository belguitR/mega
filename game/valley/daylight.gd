extends Node3D
## Single owner for sky, reflection direction, atmospheric perspective and sun motion.
var eclipse := 0.0
var env := Environment.new()
var clock := 0.0
var sun := DirectionalLight3D.new()
var sky_mat := ShaderMaterial.new()
var river := ShaderMaterial.new()

const DAY_AMBIENT := Color("bdd1ed")
const DAY_FOG := Color("adbcc7")
const DAY_AMBIENT_ENERGY := 0.56

func setup(camera: Camera3D) -> void:
    # The combat scene modulates this environment through set_eclipse().
    sky_mat.shader = preload("res://valley/sky.gdshader")
    sky_mat.set_shader_parameter("panorama",preload("res://assets/vale/qwantani.hdr"))
    env.glow_enabled = true
    env.glow_intensity = .55
    env.sky = Sky.new()
    env.sky.sky_material = sky_mat
    env.sky.radiance_size = Sky.RADIANCE_SIZE_64
    env.background_mode = Environment.BG_SKY
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = DAY_AMBIENT
    env.ambient_light_energy = DAY_AMBIENT_ENERGY
    env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
    env.tonemap_mode = Environment.TONE_MAPPER_ACES
    env.tonemap_exposure = 0.78
    env.adjustment_enabled = true
    env.adjustment_saturation = 0.88
    env.adjustment_contrast = 1.02
    env.ssao_enabled = true
    env.fog_enabled = true
    env.fog_light_color = DAY_FOG
    env.fog_density = 0.00185
    env.fog_sky_affect = 0.08
    env.volumetric_fog_enabled = true
    env.volumetric_fog_density = 0.00105
    env.volumetric_fog_length = 110
    env.volumetric_fog_albedo = Color("ffe2be")
    env.volumetric_fog_sky_affect = 0.05
    camera.environment = env
    sun.shadow_enabled = true
    sun.directional_shadow_split_1 = .06
    sun.shadow_normal_bias = .55
    sun.shadow_bias = .035
    sun.directional_shadow_max_distance = 145
    sun.light_angular_distance = 0.45
    add_child(sun)
    var water := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(768, 82)
    water.mesh = plane
    river.shader = preload("res://valley/water.gdshader")
    water.material_override = river
    water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(water)
    update_light()

func set_eclipse(amount: float) -> void:
    if is_equal_approx(eclipse, amount):
        return
    eclipse = clampf(amount,0,1)
    sky_mat.set_shader_parameter("eclipse",eclipse)
    env.ambient_light_color = DAY_AMBIENT.lerp(Color("ac7afc"),eclipse)
    env.ambient_light_energy = lerpf(DAY_AMBIENT_ENERGY, 0.40, eclipse)
    env.fog_light_color = DAY_FOG.lerp(Color("7645b2"),eclipse)
    env.fog_density = lerpf(0.00185, 0.00132, eclipse)
    env.volumetric_fog_albedo = Color("ffe2be").lerp(Color("9a66ed"),eclipse)
    env.glow_intensity = lerpf(.55,1.15,eclipse)
    env.glow_bloom = eclipse * .065
    river.set_shader_parameter("eclipse",eclipse)
    update_light()

func advance(delta: float) -> void:
    clock = fmod(clock + delta, TAU * 2.0)
    update_light()

func update_light() -> void:
    var phase := sin(clock)
    sun.rotation_degrees = Vector3(-19 + phase*9, -145 + sin(clock*0.5)*32, 0)
    sun.light_color = Color("ffd699").lerp(Color("ffc591"),maxf(0,phase))
    sun.light_color = sun.light_color.lerp(Color("bd91ff"),eclipse)
    sun.light_energy = (2.2 - phase * 0.12) * (1.0 - .78*eclipse)
    sky_mat.set_shader_parameter("sun_direction", sun.basis.z)
    river.set_shader_parameter("sun_direction",sun.basis.z)
