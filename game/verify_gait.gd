extends SceneTree

func _initialize() -> void:
    create_timer(55).timeout.connect(func(): quit(1))
    run.call_deferred()

func run() -> void:
    var scene := preload("res://combat.tscn").instantiate()
    root.add_child(scene)
    scene.set_process(false)
    scene.focus.hide()
    scene.status.hide()
    scene.valley.help.hide()
    var hero = scene.hero
    hero.position = scene.on_land(0,51)
    var gait = hero.gait
    var checks: Array[bool] = []
    var capture := "--capture" in OS.get_cmdline_user_args()
    checks.append(gait.skeleton.get_bone_count()==18)
    var dt := 1.0/60
    checks.append(scene.blocked(scene.rival.position))
    checks.append(scene.blocked(scene.valley.merchants.shoppers[0].position))
    var peak := 0.
    var takeoff := 0.
    var rise := 0.
    var first: Basis = gait.chest.basis
    var ground := 0.
    await physics_frame
    for frame in 144:
        if frame==60:
            var jump := InputEventKey.new()
            jump.pressed = true
            jump.keycode = KEY_SPACE
            scene._unhandled_input(jump)
        var move := Vector3.FORWARD if frame>4 and frame<118 else Vector3.ZERO
        scene.elapsed += dt
        scene.advance_motion(move,dt,frame<32)
        scene.update_aim(Vector2(520,260),dt,move)
        ground = scene.on_land(hero.position.x,hero.position.z).y
        if not gait.motion.airborne:
            takeoff = ground
        rise = maxf(rise,hero.position.y-takeoff)
        peak = maxf(peak,hero.position.y-ground)
        if frame==50:
            checks.append(not first.is_equal_approx(gait.chest.basis))
        if frame==82:
            checks.append(gait.motion.airborne and not gait.motion.jump())
            var shin: Vector3 = gait.skeleton.get_bone_global_pose(gait.joints.ShinR).origin
            checks.append(shin.z<-.15)
        if frame==103:
            checks.append(not gait.motion.airborne and gait.motion.compression>0)
        if capture and frame%2==0:
            scene.camera.position = Vector3(3.65,ground+1.32,hero.position.z-1.48)
            scene.camera.look_at(Vector3(0,ground+1.24,hero.position.z))
            await RenderingServer.frame_post_draw
            root.get_texture().get_image().save_png("res://../test-results/stride%03d.png" % frame)
    print("Peak clearance: ",peak)
    checks.append(absf(rise-.765)<.035 and peak>rise and peak<1.15)
    checks.append(is_equal_approx(hero.position.y,ground) and gait.motion.velocity.is_zero_approx())
    checks.append(hero.position.z<44)
    print("Gait checks: ",checks)
    scene.queue_free()
    await create_timer(.25).timeout
    quit(1 if checks.has(false) else 0)
