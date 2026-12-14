extends SceneTree

const Terrain := preload("res://valley/terrain.gd")

func _initialize() -> void:
    run.call_deferred()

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
    var other := Terrain.new(scene.world_seed+1)
    var repeat := Terrain.new(scene.world_seed)
    var checks: Array[bool] = []
    for field in [scene.land,other]:
        checks.append(field.height(0,-87) == 10.0)
        checks.append(field.height(0,27) == 5.0 and field.height(0,-27) == 5.0)
        for x in range(-120,121,5):
            checks.append(field.height(x,Terrain.channel(x)) < 0.0)
    checks.append(scene.land.height(43,72) != other.height(43,72))
    checks.append(scene.land.height(43,72) == repeat.height(43,72))
    checks.append(scene.terrain.mesh.get_surface_count() == 1)
    checks.append(scene.vegetation.get_child_count() > 0)
    print("World build ms: ", Time.get_ticks_msec()-start)
    if "--capture" in OS.get_cmdline_user_args():
        for i in scene.VIEWS.size():
            scene.viewpoint(i)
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
        scene.viewpoint(0)
        scene.set_process(true)
        await create_timer(1.0).timeout
        print("Viewport: ",root.get_texture().get_size())
        var begin := Time.get_ticks_msec()
        for frame in 120:
            await RenderingServer.frame_post_draw
        print("120 frames, average FPS: ",120000.0/(Time.get_ticks_msec()-begin))
    scene.world_seed += 1
    scene.regenerate()
    checks.append(scene.land.height(43,72) == other.height(43,72))
    scene.queue_free()
    await process_frame
    print("Valley checks: ",checks.count(true),"/",checks.size())
    quit(1 if checks.has(false) else 0)
