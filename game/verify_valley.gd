extends SceneTree

const Terrain := preload("res://valley/terrain.gd")

func _initialize() -> void:
    # A broken dependency can abort run() before it reaches quit().
    create_timer(45.0).timeout.connect(func(): quit(1))
    run.call_deferred()

# A leaked local rotation once placed entire floors beyond the east bank.
func palace_fits(bounds: AABB) -> bool:
    var plot := AABB(Vector3(-23, 0, -112), Vector3(46, 70, 85))
    if not bounds.has_volume() or not plot.encloses(bounds):
        push_error("Palace outside grounds: %s" % bounds)
        return false
    return true

func run() -> void:
    if "--benchmark" in OS.get_cmdline_user_args():
        root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
        root.content_scale_size = Vector2i(1920,1080)
        root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
    var start := Time.get_ticks_msec()
    var scene := preload("res://valley.tscn").instantiate()
    root.add_child(scene)
    scene.set_process(false)
    scene.help.hide()
    var repeat := Terrain.new()
    var checks: Array[bool] = []
    for field in [scene.land,repeat]:
        checks.append(field.height(0,-87) == 10.0)
        checks.append(field.height(0,27) == 5.0 and field.height(0,-27) == 5.0)
        for x in range(-120,121,5):
            checks.append(field.height(x,Terrain.channel(x)) < 0.0)
    checks.append(scene.land.height(28,-29)>16 and scene.land.height(28,-8)<0)
    checks.append(scene.land.height(0,0)<0 and scene.land.height(500,500)==scene.land.height(384,384))
    checks.append(scene.hamlet.get_child_count()>0 and scene.falls.get_child_count()>0)
    checks.append(scene.blocks_walk(Vector3(-7,0,42)) and not scene.blocks_walk(Vector3(0,0,42)))
    checks.append(scene.blocks_walk(Vector3(4,0,0)) and not scene.blocks_walk(Vector3(3,0,0)))
    checks.append(scene.merchants.heads.size()==4 and scene.fixed_bounds().size()==9)
    checks.append(scene.blocks_walk(Vector3(17,0,16)) and not scene.blocks_walk(Vector3(0,5,0)))
    checks.append(scene.falls.get_node("Escarpment").multimesh.instance_count==128)
    checks.append(scene.blocks_walk(Vector3(29,2,-18)) and not scene.blocks_walk(Vector3(6,1,-18)))
    var wheel = scene.mill.get_node("Waterwheel")
    var before: Basis = wheel.basis
    scene.mill._process(.25)
    checks.append(wheel.basis != before)
    checks.append(scene.land.height(43,72) == repeat.height(43,72))
    checks.append(scene.terrain.mesh.get_surface_count() == 1)
    checks.append(scene.vegetation.get_child_count() > 0)
    var lighting = scene.lighting
    checks.append(lighting.sky_mat.get_shader_parameter("panorama") is Texture2D)
    var daylight: float = lighting.sun.light_energy
    lighting.set_eclipse(1.5)
    checks.append(lighting.eclipse == 1. and lighting.sun.light_energy < daylight)
    lighting.set_eclipse(-.5)
    checks.append(lighting.eclipse == 0. and is_equal_approx(lighting.sun.light_energy,daylight))
    print("World build ms: ", Time.get_ticks_msec()-start)
    if "--capture" in OS.get_cmdline_user_args():
        for i in scene.camera.VIEWS.size():
            scene.camera.viewpoint(i)
            for frame in 6:
                await RenderingServer.frame_post_draw
            var image := root.get_texture().get_image()
            if i == 0:
                await create_timer(0.38).timeout
                await RenderingServer.frame_post_draw
                checks.append(image.get_data() != root.get_texture().get_image().get_data())
            checks.append(image.save_png("res://../test-results/vale%d.png" % i) == OK)
            print("View ",i," draw calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
    if "--benchmark" in OS.get_cmdline_user_args():
        scene.camera.viewpoint(0)
        scene.set_process(true)
        await create_timer(1.0).timeout
        print("Viewport: ",root.get_texture().get_size())
        var begin := Time.get_ticks_msec()
        for frame in 120:
            await RenderingServer.frame_post_draw
        print("120 frames, average FPS: ",120000.0/(Time.get_ticks_msec()-begin))
    checks.append(palace_fits(scene.buildings.palace.placement_bounds))
    var bridge_id: int = scene.buildings.bridge.get_instance_id()
    var landmark_id: int = scene.buildings.palace.get_instance_id()
    var old_flora: Node3D = scene.vegetation
    var event := InputEventKey.new()
    event.keycode = KEY_N
    event.pressed = true
    scene._unhandled_input(event)
    checks.append(scene.buildings.palace.get_instance_id() == landmark_id)
    checks.append(scene.buildings.bridge.get_instance_id() == bridge_id)
    checks.append(old_flora == scene.vegetation and scene.vegetation.is_inside_tree())
    checks.append(scene.camera.ground_height.call(43,72) == scene.land.height(43,72))
    scene.queue_free()
    await process_frame
    print("Valley checks: ",checks.count(true),"/",checks.size())
    quit(1 if checks.has(false) else 0)
