extends Node3D

const Terrain := preload("res://valley/terrain.gd")
const VIEWS := [
    [Vector3(-17, 9.5, 51), Vector3(3, 10, -15)],
    [Vector3(0, 7, 29), Vector3(0, 14, -74)],
    [Vector3(42, 8, 24), Vector3(0, 4, -5)],
    [Vector3(-64, 69, 92), Vector3(0, 4, -30)],
    [Vector3(15, 17, -33), Vector3(0, 24, -87)]
]
var world_seed := 427
var land := Terrain.new(world_seed)
var camera := Camera3D.new()
var sun := DirectionalLight3D.new()
var terrain := MeshInstance3D.new()
var vegetation: Node3D
var clock := 0.0
var sky_mat := ShaderMaterial.new()
var river := ShaderMaterial.new()
var help := Label.new()
var ruins := Node3D.new()

func _ready() -> void:
    var env := Environment.new()
    sky_mat.shader = preload("res://valley/sky.gdshader")
    env.sky = Sky.new()
    env.sky.sky_material = sky_mat
    env.sky.radiance_size = Sky.RADIANCE_SIZE_64
    env.background_mode = Environment.BG_SKY
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("c2dfff")
    env.ambient_light_energy = 0.44
    env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
    env.tonemap_mode = Environment.TONE_MAPPER_ACES
    env.tonemap_exposure = 0.79
    env.adjustment_enabled = true
    env.adjustment_saturation = 1.22
    env.adjustment_contrast = 1.07
    env.ssao_enabled = true
    env.fog_enabled = true
    env.fog_light_color = Color("add5f2")
    env.fog_density = 0.0019
    env.fog_sky_affect = 0.08
    env.volumetric_fog_enabled = true
    env.volumetric_fog_density = 0.00042
    env.volumetric_fog_length = 110
    env.volumetric_fog_albedo = Color("cee6fc")
    env.volumetric_fog_sky_affect = 0.05
    camera.environment = env
    camera.far = 600
    camera.fov = 58
    add_child(camera)
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 145
    sun.light_angular_distance = 0.45
    add_child(sun)
    update_light()
    var ground := ShaderMaterial.new()
    ground.shader = preload("res://valley/ground.gdshader")
    terrain.material_override = ground
    add_child(terrain)
    var water := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(768, 82)
    water.mesh = plane
    river.shader = preload("res://valley/water.gdshader")
    water.material_override = river
    water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(water)
    var buildings := preload("res://valley/architecture.gd").new()
    add_child(buildings)
    buildings.build()
    add_child(ruins)
    regenerate()
    viewpoint(0)
    var ui := CanvasLayer.new()
    add_child(ui)
    ui.add_child(help)
    help.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    help.offset_left = 22
    help.offset_top = -43
    help.add_theme_font_size_override("font_size", 15)
    help.add_theme_color_override("font_outline_color", Color("27322acc"))
    help.add_theme_constant_override("outline_size", 5)
    help.text = "1–5  Views     WASD  Fly     Drag  Look     Q/E  Height     Shift  Fast     N  New seed     T  Sun     H  Hide"

func regenerate() -> void:
    land = Terrain.new(world_seed)
    terrain.mesh = land.mesh()
    if vegetation:
        vegetation.queue_free()
    var plants := preload("res://valley/flora.gd").new()
    vegetation = plants
    add_child(plants)
    plants.build(land.height, world_seed)
    for child in ruins.get_children():
        child.queue_free()
    # Broken sanctuary colonnade above the south bend.
    var stone := StandardMaterial3D.new()
    stone.albedo_color = Color("cfc4a5")
    for i in 9:
        var a := float(i) * 0.47
        var x := 38.0 + 8.0 * cos(a)
        var z := 51.0 + 8.0 * sin(a)
        var y := land.height(x,z)
        var top: float = y + [2.4,5.6,6.0,1.9,3.8,5.2,6.4,3.0,1.3][i]
        for tier in 3:
            var piece := MeshInstance3D.new()
            var column := CylinderMesh.new()
            column.radial_segments = 10
            column.top_radius = 0.44 if tier == 1 else 0.92
            column.bottom_radius = column.top_radius + 0.08
            column.height = top-y if tier == 1 else 0.42
            piece.mesh = column
            piece.material_override = stone
            piece.position = Vector3(x, [y,(y+top)/2.0,top][tier],z)
            ruins.add_child(piece)

func viewpoint(index: int) -> void:
    camera.position = VIEWS[index][0]
    camera.position.y = maxf(camera.position.y,land.height(camera.position.x,camera.position.z)+1.85)
    camera.look_at(VIEWS[index][1])

func update_light() -> void:
    var phase := sin(clock)
    sun.rotation_degrees = Vector3(-42 + phase*21, -47 + sin(clock*0.5)*35, 0)
    sun.light_color = Color("fff3dc").lerp(Color("ffb976"),maxf(0,phase))
    sun.light_energy = 0.95 - phase * 0.18
    sky_mat.set_shader_parameter("sun_direction", sun.basis.z)
    if river.shader:
        river.set_shader_parameter("sun_direction",sun.basis.z)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
        camera.rotation.y -= event.relative.x * 0.004
        camera.rotation.x = clampf(camera.rotation.x - event.relative.y*0.004,-1.5,1.5)
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode >= KEY_1 and event.keycode <= KEY_5:
            viewpoint(event.keycode-KEY_1)
        match event.keycode:
            KEY_H: help.visible = not help.visible
            KEY_T:
                clock += PI/2.0
                update_light()
            KEY_N:
                world_seed += 1
                regenerate()
            KEY_R:
                world_seed = 427
                regenerate()
                viewpoint(0)

func _process(delta: float) -> void:
    clock += delta * 0.009
    update_light()
    var axis := Vector3(
        float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),
        0,
        float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
    var motion := camera.basis * axis
    motion.y += float(Input.is_key_pressed(KEY_E))-float(Input.is_key_pressed(KEY_Q))
    camera.position += motion.normalized() * delta * (38 if Input.is_key_pressed(KEY_SHIFT) else 11)
    var p := camera.position
    p.x = clampf(p.x,-145,145)
    p.z = clampf(p.z,-145,145)
    var floor_y := maxf(0,land.height(p.x,p.z))
    if absf(p.x)<4.5 and absf(p.z)<27:
        floor_y = 5
    p.y = clampf(p.y,floor_y+1.65,120)
    camera.position = p
