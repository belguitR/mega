extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var market := preload("res://valley/merchants.gd").new()
    root.add_child(market)
    var terrain := preload("res://valley/terrain.gd").new()
    market.build(terrain.height)
    var visitor := Node3D.new()
    root.add_child(visitor)
    market.player = visitor
    var checks: Array[bool] = [market.heads.size()==4,market.shoppers.size()==4]
    var walker := market.shoppers[1]
    var start := walker.position
    visitor.position = walker.transform*Vector3(.65,0,-.8)
    for frame in 20:
        market._process(.05)
    checks.append(walker.position.is_equal_approx(start) and walker.gaze<-.4)
    visitor.free()
    var browsed := {}
    var departed := {}
    var safe := true
    for frame in 360:
        market._process(.05)
        for shopper in market.shoppers:
            var pos := shopper.position
            safe = safe and pos.x>=-3.5 and pos.x<=-1.49 and is_equal_approx(pos.y,terrain.height(pos.x,pos.z))
            if shopper.browsing:
                browsed[shopper] = true
            if shopper.returning and shopper.stride>1.:
                departed[shopper] = true
    checks.append(safe)
    checks.append(browsed.size()==4 and departed.size()==4)
    checks.append(walker.gait.motion.phase>0 and walker.head.mesh.get_blend_shape_count()>0)
    print("Crowd checks ",checks)
    market.free()
    quit(1 if checks.has(false) else 0)
