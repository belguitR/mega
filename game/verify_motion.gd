extends SceneTree

const Motion := preload("res://combat/motion.gd")
const FRAME := 1.0 / 60.0
const START := Vector3(0,2,0)
var failures: Array[String] = []

func _initialize() -> void:
    check_gait()
    check_jump()
    check_obstacles()
    if failures.is_empty():
        print("Motion checks passed")
    else:
        for failure in failures:
            push_error(failure)
    quit(0 if failures.is_empty() else 1)

func verify(condition: bool, description: String) -> void:
    if not condition:
        failures.append(description)

func flat(x: float, z: float) -> Vector3:
    return Vector3(x,START.y,z)

func clear(_point: Vector3) -> bool:
    return false

func check_gait() -> void:
    var motion := Motion.new()
    var pos := motion.step(START,Vector3.RIGHT,6.0,FRAME,flat,clear)
    verify(pos.x > 0.0 and pos.x < 6.0 * FRAME,"Run eases in from rest")
    pos = motion.step(pos,Vector3(1,0,1),6.0,0.5,flat,clear)
    verify(is_equal_approx(motion.velocity.length(),6.0),"Diagonal run reaches normal speed")
    pos = motion.step(pos,Vector3.RIGHT,2.0,0.5,flat,clear)
    verify(is_equal_approx(motion.velocity.length(),2.0),"Walk reaches its speed cap")
    var phase := motion.phase
    pos = motion.step(pos,Vector3.RIGHT,2.0,FRAME,flat,clear)
    verify(is_equal_approx(fposmod(motion.phase-phase,TAU),TAU * 2.0 * FRAME / Motion.WALK_STRIDE),
        "Walk phase advances with distance")
    pos = motion.step(pos,Vector3.ZERO,2.0,FRAME,flat,clear)
    verify(motion.velocity.length() > 0.0,"Release eases out")
    pos = motion.step(pos,Vector3.ZERO,2.0,0.25,flat,clear)
    verify(motion.velocity.is_zero_approx(),"Release settles at rest")

func check_jump() -> void:
    var motion := Motion.new()
    verify(motion.jump() and not motion.jump(),"A pending jump rejects extra presses")
    var pos := motion.step(START,Vector3.ZERO,6.0,0.06,flat,clear)
    verify(pos == START and motion.compression > 0.4 and not motion.airborne,"Jump winds up on the ground")
    pos = motion.step(pos,Vector3.RIGHT,6.0,0.3,flat,clear)
    verify(motion.airborne and not motion.jump() and pos.y > START.y + 0.65 and motion.air > 0.9,
        "Jump travels laterally and rises under gravity with an airborne pose")
    var phase := motion.phase
    var landed := false
    for frame in 30:
        pos = motion.step(pos,Vector3.RIGHT,6.0,FRAME,flat,clear)
        if not motion.airborne:
            landed = true
            break
    verify(landed and is_equal_approx(pos.y,START.y) and motion.velocity.y == 0.0,
        "Jump lands on the sampled terrain")
    verify(motion.compression > 0.5 and is_equal_approx(motion.phase,phase),
        "Landing compresses while gait pauses in the air")
    pos = motion.step(pos,Vector3.ZERO,6.0,0.3,flat,clear)
    verify(motion.compression == 0.0 and motion.air == 0.0 and motion.jump(),"Landing pose settles and jump re-arms")

func check_obstacles() -> void:
    var wall := func(point: Vector3) -> bool: return point.x >= 0.3
    var motion := Motion.new()
    var pos := motion.step(START,Vector3.RIGHT,6.0,0.5,flat,wall)
    verify(pos.x < 0.3 and motion.velocity.is_zero_approx(),"Large intervals cannot step through a wall")
    var slide := Motion.new().step(START,Vector3(1,0,1),6.0,.5,flat,wall)
    verify(slide.x<.3 and slide.z>1.,"Diagonal movement slides along the wall")
    motion.jump()
    pos = motion.step(pos,Vector3.RIGHT,6.0,0.35,flat,wall)
    verify(pos.x < 0.3 and motion.airborne,"Jump respects the same wall")
    for obstacle_height in [0.2,3.0]:
        var ledge := func(x: float, z: float) -> Vector3:
            return Vector3(x,obstacle_height,z) if x >= 0.3 else flat(x,z)
        pos = Motion.new().step(START,Vector3.RIGHT,6.0,0.5,ledge,clear)
        verify(pos.x < 0.3,"Water and steep ledges block travel")
    pos = Motion.new().step(Vector3(124.8,2,0),Vector3.RIGHT,6.0,0.5,flat,clear)
    verify(pos.x < 125.0,"Valley bounds block travel")
    pos = Motion.new().step(Vector3(0,2,-64.8),Vector3.FORWARD,6.0,0.5,flat,clear)
    verify(pos.z >= -65.0,"Excluded valley region blocks travel")
    var slope := func(x: float, z: float) -> Vector3: return Vector3(x,START.y + x * 0.1,z)
    pos = Motion.new().step(START,Vector3.RIGHT,6.0,0.5,slope,clear)
    verify(pos.x > 2.0 and is_equal_approx(pos.y,slope.call(pos.x,pos.z).y),"Grounded travel follows gentle slopes")
