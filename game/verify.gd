extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var scene = load("res://shrine.tscn").instantiate()
    root.add_child(scene)
    scene.set_process(false)
    scene._process(0.01)
    if "--capture" in OS.get_cmdline_user_args():
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("res://../vault/images/runtime.png")
    scene.cast()
    var valid: bool = scene.hits == 0
    for hit in range(1,4):
        scene._process(0.89 if hit == 1 else 1.8)
        scene.cast()
        scene.cast()
        valid = valid and scene.hits == hit
    scene._process(2.3)
    valid = valid and scene.hits == 0
    scene.queue_free()
    await create_timer(0.35).timeout
    print("Resonance check ", valid)
    quit(0 if valid else 1)
