extends SceneTree

func _initialize() -> void:
    create_timer(55).timeout.connect(func(): quit(1))
    run.call_deferred()

func select_spell(scene: Node, key: Key) -> void:
    var event := InputEventKey.new()
    event.keycode = key
    event.pressed = true
    scene._unhandled_input(event)

func cast(scene: Node, pressed: bool) -> void:
    var event := InputEventMouseButton.new()
    event.button_index = MOUSE_BUTTON_LEFT
    event.pressed = pressed
    scene._unhandled_input(event)

func run() -> void:
    if "--benchmark" in OS.get_cmdline_user_args():
        root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
        root.content_scale_size = Vector2i(1920,1080)
    var scene := preload("res://combat.tscn").instantiate()
    root.add_child(scene)
    scene.set_process(false)
    await physics_frame
    await physics_frame
    var checks: Array[bool] = []
    scene.hero.pose(2.2,false,0)
    checks.append(scene.hero._portrait.get_blend_shape_value(0)>.95)
    scene.hero.pose(0,false,0)
    checks.append(scene.hero._portrait.get_blend_shape_value(0)<.01)
    var flock = scene.valley.get_node("Swifts")
    var start: Transform3D = flock.multimesh.get_instance_transform(0)
    flock._process(.5)
    checks.append(flock.multimesh.instance_count == 22 and (DisplayServer.get_name()=="headless" or flock.multimesh.get_instance_transform(0) != start))
    # Let the render target reach its final size before projecting a world point.
    if "--capture" in OS.get_cmdline_user_args() or "--benchmark" in OS.get_cmdline_user_args():
        for frame in 8:
            await RenderingServer.frame_post_draw
    select_spell(scene,KEY_2)
    scene.yaw = .54
    scene.follow()
    var pixel: Vector2 = scene.camera.unproject_position(scene.rival.position+Vector3.UP)
    cast(scene,true)
    scene.update_aim(pixel,.2,Vector3.ZERO)
    checks.append(scene.fire.visible and scene.heat > 0 and scene.rival.visible)
    var thin: float = scene.fire.stream_material.get_shader_parameter("radius")
    if "--capture" in OS.get_cmdline_user_args():
        for frame in 6:
            await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("res://../test-results/spark.png")
    cast(scene,false)
    scene.update_aim(pixel,.06,Vector3.ZERO)
    checks.append(not scene.fire.visible and scene.heat > 0)
    cast(scene,true)
    for step in 112:
        scene.update_aim(pixel,1.0/60,Vector3.ZERO)
    checks.append(scene.rival.visible and scene.fire.stream_material.get_shader_parameter("radius") > 6*thin)
    checks.append(scene.heat == 1 and scene.aim.npc)
    if "--capture" in OS.get_cmdline_user_args():
        for frame in 12:
            await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("res://../test-results/fire.png")
    if "--benchmark" in OS.get_cmdline_user_args():
        for frame in 20:
            await RenderingServer.frame_post_draw
        var start_time := Time.get_ticks_msec()
        for frame in 120:
            scene.update_aim(pixel,0,Vector3.ZERO)
            await RenderingServer.frame_post_draw
        checks.append(scene.burning and scene.heat==1. and scene.fire.visible and scene.aim.npc)
        print("Full beam ",root.get_texture().get_size()," FPS ",120000.0/(Time.get_ticks_msec()-start_time))
    scene.update_aim(pixel,.35,Vector3.ZERO)
    checks.append(not scene.rival.visible)
    select_spell(scene,KEY_1)
    checks.append(not scene.fire.visible and not scene.burning and scene.heat == 0)
    var physics = scene.destruction
    for part in physics.objects:
        if part.get_meta("kind") == "Rock":
            physics.hit(part,part.position,Vector3.FORWARD)
            var count: int = physics.rubble.size()
            physics.hit(part,part.position,Vector3.FORWARD)
            checks.append(count >= 4 and physics.rubble.size() == count)
            for chunk in physics.rubble:
                var hull: ConvexPolygonShape3D = chunk.get_child(0).shape
                var shard: ArrayMesh = chunk.get_child(1).mesh
                checks.append(hull.points.size() >= 4 and shard.get_faces().size() >= 12)
            break
    checks.append(not physics.rubble.is_empty())
    if "--capture" in OS.get_cmdline_user_args():
        scene.hero.rotation.y = 0
        scene.hero.pose(0,false,0)
        scene.camera.position = scene.hero.position + Vector3(.35,1.51,-.85)
        scene.camera.look_at(scene.hero.position + Vector3.UP*1.39)
        scene.focus.hide()
        scene.status.hide()
        scene.valley.help.hide()
        for frame in 5:
            await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("res://../test-results/portrait.png")
    var nearby = physics._solid(AABB(Vector3(-2,100,0),Vector3.ONE))
    var distant = physics._solid(AABB(Vector3(4,100,0),Vector3.ONE))
    for part in [nearby,distant]:
        part.set_meta("kind","Pillar")
        part.set_meta("column",Node3D.new())
        scene.add_child(part.get_meta("column"))
    await physics_frame
    await physics_frame
    physics.blast(Vector3(0,100,0),Vector3.FORWARD,1)
    checks.append(nearby.is_queued_for_deletion() and not distant.is_queued_for_deletion())
    print("Sunfire checks: ",checks)
    scene.queue_free()
    # Let the audio mixer release the looping beam playback before teardown.
    await create_timer(.3).timeout
    quit(1 if checks.has(false) else 0)
