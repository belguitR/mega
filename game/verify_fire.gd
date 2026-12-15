extends SceneTree

func _initialize() -> void:
    create_timer(25).timeout.connect(func(): quit(1))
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
    var scene := preload("res://combat.tscn").instantiate()
    root.add_child(scene)
    scene.set_process(false)
    await physics_frame
    await physics_frame
    var checks: Array[bool] = []
    var flock = scene.valley.get_node("Swifts")
    var start: Transform3D = flock.multimesh.get_instance_transform(0)
    flock._process(.5)
    checks.append(flock.multimesh.instance_count == 22 and (DisplayServer.get_name()=="headless" or flock.multimesh.get_instance_transform(0) != start))
    select_spell(scene,KEY_2)
    scene.yaw = .54
    scene.follow()
    var pixel: Vector2 = scene.camera.unproject_position(scene.rival.position+Vector3.UP)
    cast(scene,true)
    scene.update_aim(pixel,.2,Vector3.ZERO)
    checks.append(scene.fire.visible and scene.heat > 0 and scene.rival.visible)
    cast(scene,false)
    scene.update_aim(pixel,.06,Vector3.ZERO)
    checks.append(not scene.fire.visible and scene.heat > 0)
    cast(scene,true)
    scene.update_aim(Vector2(640,5),2,Vector3.ZERO)
    scene.update_aim(pixel,.12,Vector3.ZERO)
    checks.append(scene.heat == 1 and scene.aim.npc)
    if "--capture" in OS.get_cmdline_user_args():
        for frame in 12:
            await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("res://../test-results/fire.png")
    scene.update_aim(pixel,.5,Vector3.ZERO)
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
            break
    checks.append(not physics.rubble.is_empty())
    print("Sunfire checks: ",checks)
    scene.queue_free()
    await process_frame
    quit(1 if checks.has(false) else 0)
