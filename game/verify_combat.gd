extends SceneTree

func _initialize() -> void:
    create_timer(30).timeout.connect(func(): quit(1))
    run.call_deferred()

func click(scene: Node, pixel: Vector2, down: bool) -> void:
    var event := InputEventMouseButton.new()
    event.button_index = MOUSE_BUTTON_LEFT
    event.position = pixel
    event.pressed = down
    scene._unhandled_input(event)

func run() -> void:
    var scene := preload("res://combat.tscn").instantiate()
    root.add_child(scene)
    scene.set_process(false)
    var checks: Array[bool] = []
    var pixel: Vector2 = scene.camera.unproject_position(scene.rival.position+Vector3.UP)
    if "--capture" in OS.get_cmdline_user_args():
        scene.update_aim(pixel,0,Vector3.ZERO)
        for frame in 8:
            await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("res://../test-results/arrival.png")
    await physics_frame
    await physics_frame
    var sight := PhysicsRayQueryParameters3D.create(Vector3(0,8,42),Vector3(-11,8,42),1)
    var hit := root.world_3d.direct_space_state.intersect_ray(sight)
    checks.append(not hit.is_empty() and hit.collider.get_meta("kind","")=="Foundation")
    var rest: Vector3 = scene.hero.tip()
    click(scene,pixel,true)
    scene._process(.14)
    click(scene,pixel,false)
    await create_timer(.8).timeout
    checks.append(scene.rival.visible)
    scene._process(1.0)
    click(scene,pixel,true)
    scene.update_aim(pixel,1.8,Vector3.ZERO)
    checks.append(scene.valley.lighting.eclipse > .99)
    checks.append(scene.charging and scene.aim.npc and scene.hero.tip().y > rest.y+.4)
    if "--capture" in OS.get_cmdline_user_args():
        for frame in 8:
            await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("res://../test-results/gravity.png")
    click(scene,pixel,false)
    await create_timer(1.0).timeout
    checks.append(not scene.rival.visible)
    scene._process(1.0)
    checks.append(scene.valley.lighting.eclipse < .01)
    var tree = scene.valley.vegetation.oaks[1]
    checks.append(scene.valley.blocks_walk(tree.root))
    var crown: Vector3 = tree.root+Vector3.UP*tree.size*4.0
    var dest: Vector2 = scene.camera.unproject_position(crown)
    click(scene,dest,true)
    scene.update_aim(dest,1.8,Vector3.ZERO)
    click(scene,dest,false)
    checks.append(scene.aim.oak == tree)
    scene._process(1.0)
    if "--capture" in OS.get_cmdline_user_args():
        scene.camera.position = tree.root + Vector3(14,6,6)
        scene.camera.look_at(tree.root + Vector3(2,2.4,-3))
        scene.focus.hide()
        scene.status.hide()
        scene.valley.help.hide()
    await create_timer(1.95).timeout
    if "--capture" in OS.get_cmdline_user_args():
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("res://../test-results/break.png")
    await create_timer(3.55).timeout
    checks.append(tree.landing_point().distance_to(tree.root)>1.0)
    if "--capture" in OS.get_cmdline_user_args():
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("res://../test-results/fallen.png")
        var wood: MultiMesh = tree._meshes[1]
        var trunk := wood.get_instance_transform(tree._slots[1])
        checks.append(trunk.basis.y.length()>1 and absf(trunk.basis.y.normalized().y)<.85)
        scene.follow()
    checks.append(not scene.valley.blocks_walk(tree.root))
    checks.append(tree.destroyed and not scene.valley.vegetation.oaks[0].destroyed)
    scene.target(dest)
    checks.append(scene.aim.oak != tree)
    print("Gravity checks: ",checks)
    scene.queue_free()
    await create_timer(.3).timeout
    quit(1 if checks.has(false) else 0)
