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
    var rest: Vector3 = scene.hero.tip()
    click(scene,pixel,true)
    scene._process(.14)
    click(scene,pixel,false)
    await create_timer(.8).timeout
    checks.append(scene.rival.visible)
    scene._process(1.0)
    click(scene,pixel,true)
    scene.update_aim(pixel,1.3,Vector3.ZERO)
    checks.append(scene.charging and scene.aim.npc and scene.hero.tip().y > rest.y+.4)
    if "--capture" in OS.get_cmdline_user_args():
        for frame in 8:
            await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("res://../test-results/gravity.png")
    click(scene,pixel,false)
    await create_timer(1.0).timeout
    checks.append(not scene.rival.visible)
    scene._process(1.0)
    var tree = scene.valley.vegetation.oaks[1]
    var crown: Vector3 = tree.root+Vector3.UP*tree.size*4.0
    var dest: Vector2 = scene.camera.unproject_position(crown)
    click(scene,dest,true)
    scene.update_aim(dest,1.4,Vector3.ZERO)
    click(scene,dest,false)
    checks.append(scene.aim.oak == tree)
    await create_timer(1.65).timeout
    checks.append(tree.destroyed and not scene.valley.vegetation.oaks[0].destroyed)
    scene.target(dest)
    checks.append(scene.aim.oak != tree)
    print("Gravity checks: ",checks)
    scene.queue_free()
    await create_timer(.3).timeout
    quit(1 if checks.has(false) else 0)
