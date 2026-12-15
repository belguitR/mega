extends Node3D
## Compose stable landmarks once. Only regenerate the seed-dependent landscape.
const Terrain := preload("res://valley/terrain.gd")
const DEFAULT_SEED := 427
signal rebuilt

var world_seed := DEFAULT_SEED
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
    terrain.material_override = ground
    add_child(terrain)
    add_child(buildings)
    buildings.build()
    var flock := preload("res://valley/swifts.gd").new()
    flock.name = "Swifts"
    add_child(flock)
    regenerate()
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
    help.text = "1–5  Views     WASD  Fly     Drag  Look     Q/E  Height     Shift  Fast     N  New seed     T  Sun     H  Hide"


func regenerate() -> void:
    land = Terrain.new(world_seed)
    camera.ground_height = land.height
    terrain.mesh = land.mesh()
    if landscape:
        remove_child(landscape)
        landscape.queue_free()
    landscape = Node3D.new()
    add_child(landscape)
    var plants := preload("res://valley/flora.gd").new()
    vegetation = plants
    landscape.add_child(plants)
    plants.build(land.height, world_seed)
    var columns := preload("res://valley/ruins.gd").new()
    ruins = columns
    landscape.add_child(ruins)
    columns.build(land.height)
    var grove := preload("res://valley/foothills.gd").new()
    landscape.add_child(grove)
    grove.build(land.height, world_seed)
    rebuilt.emit()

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
            KEY_N:
                world_seed += 1
                regenerate()
            KEY_R:
                world_seed = DEFAULT_SEED
                regenerate()
                camera.viewpoint(0)


func _process(delta: float) -> void:
    lighting.advance(delta * 0.009)
    camera.fly(delta)
