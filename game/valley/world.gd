extends Node3D
## One permanent sanctuary. Only fine vegetation uses deterministic scatter.
const Terrain := preload("res://valley/terrain.gd")
const SCATTER_SEED := 427
var merchants := preload("res://valley/merchants.gd").new()
var hamlet := preload("res://valley/hamlet.gd").new()
var mill := preload("res://valley/mill.gd").new()
var falls := preload("res://valley/falls.gd").new()
var land: Terrain
var camera := preload("res://valley/survey_camera.gd").new()
var lighting := preload("res://valley/daylight.gd").new()
var buildings := preload("res://valley/architecture.gd").new()
var terrain := MeshInstance3D.new()
var vegetation: Node3D
var landscape: Node3D
var ruins: Node3D
var help := Label.new()

func _ready() -> void:
    add_child(camera)
    add_child(lighting)
    lighting.setup(camera)
    var ground := ShaderMaterial.new()
    ground.shader = preload("res://valley/ground.gdshader")
    ground.set_shader_parameter("street_color",preload("res://assets/vale/cobblestone_floor_08_Diffuse.jpg"))
    ground.set_shader_parameter("street_normal",preload("res://assets/vale/cobblestone_floor_08_nor_gl.jpg"))
    ground.set_shader_parameter("street_rough",preload("res://assets/vale/cobblestone_floor_08_Rough.jpg"))
    ground.set_shader_parameter("field_color",preload("res://assets/vale/grass_path_2_Diffuse.jpg"))
    ground.set_shader_parameter("field_normal",preload("res://assets/vale/grass_path_2_nor_gl.jpg"))
    ground.set_shader_parameter("field_rough",preload("res://assets/vale/grass_path_2_Rough.jpg"))
    ground.set_shader_parameter("cliff_color",preload("res://assets/vale/rock_face_03_Diffuse.jpg"))
    ground.set_shader_parameter("cliff_normal",preload("res://assets/vale/rock_face_03_nor_gl.jpg"))
    ground.set_shader_parameter("cliff_rough",preload("res://assets/vale/rock_face_03_Rough.jpg"))
    terrain.material_override = ground
    add_child(terrain)
    add_child(buildings)
    buildings.build()
    var flock := preload("res://valley/swifts.gd").new()
    flock.name = "Swifts"
    add_child(flock)
    _build_landscape()
    for feature in [hamlet,mill,falls,merchants]:
        add_child(feature)
        feature.build(land.height)
    camera.viewpoint(0)
    _setup_controls()

func _setup_controls() -> void:
    var ui := CanvasLayer.new()
    add_child(ui)
    ui.add_child(help)
    help.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    help.offset_left = 22
    help.offset_top = -43
    help.add_theme_font_size_override("font_size", 15)
    help.add_theme_color_override("font_outline_color", Color("27322acc"))
    help.add_theme_constant_override("outline_size", 5)
    help.text = "1–5  Views     WASD  Fly     Drag  Look     Q/E  Height     Shift  Fast     T  Sun     H  Hide"


func _build_landscape() -> void:
    land = Terrain.new()
    camera.ground_height = land.height
    terrain.mesh = land.mesh()
    landscape = Node3D.new()
    add_child(landscape)
    var plants := preload("res://valley/flora.gd").new()
    vegetation = plants
    landscape.add_child(plants)
    plants.build(land.height, SCATTER_SEED)
    var drift := preload("res://valley/drift.gd").new()
    landscape.add_child(drift)
    drift.build(plants.oaks)
    var columns := preload("res://valley/ruins.gd").new()
    ruins = columns
    landscape.add_child(ruins)
    columns.build(land.height)
    var grove := preload("res://valley/foothills.gd").new()
    landscape.add_child(grove)
    grove.build(land.height, SCATTER_SEED)


func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
        camera.drag(event.relative)
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode >= KEY_1 and event.keycode <= KEY_5:
            camera.viewpoint(event.keycode-KEY_1)
        match event.keycode:
            KEY_H: help.visible = not help.visible
            KEY_T:
                lighting.advance(PI / 2.0)
            KEY_R: camera.viewpoint(0)


func _process(delta: float) -> void:
    lighting.advance(delta * 0.009)
    camera.fly(delta)

func fixed_bounds() -> Array[AABB]:
    var bounds: Array[AABB] = [AABB(Vector3(12.9,-3,13),Vector3(8.2,10.6,7.5))]
    for i in 4:
        var z := 32.0+10*i
        var y := land.height(-10,z)
        var stall := z+(2.02 if i%2==0 else -2.02)
        bounds.append(AABB(Vector3(-13.85,y-.5,z-3.52),Vector3(7.85,7.5,7.04)))
        bounds.append(AABB(Vector3(-5.1,y-.2,stall-1.29),Vector3(1.,1.24,2.58)))
    return bounds

func blocks_walk(p: Vector3) -> bool:
    for oak in vegetation.oaks:
        if not oak.destroyed and Vector2(p.x-oak.root.x,p.z-oak.root.z).length() < .3+.57*oak.size:
            return true
    if absf(p.z)<27 and absf(p.x)>3.92 and absf(p.x)<5.1:
        return true
    if Rect2(14,-28,49,15).has_point(Vector2(p.x,p.z)):
        return true
    if Rect2(12.6,12.7,8.8,8.1).has_point(Vector2(p.x,p.z)):
        return true
    if p.x < -3.82 and p.x > -14.3:
        for center in [32,42,52,62]:
            if absf(p.z-center)<3.88:
                return true
    return false
