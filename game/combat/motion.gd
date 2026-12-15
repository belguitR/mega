extends RefCounted

const ANTICIPATION := 0.11
const GRAVITY := 22.0
const JUMP_SPEED := 5.8
const WALK_STRIDE := 1.65
const RUN_STRIDE := 2.7
const MAX_INTERVAL := 1.0 / 60.0

var velocity := Vector3.ZERO
var airborne := false
var compression := 0.0
var air := 0.0
var phase := 0.0
var _windup := 0.0

func jump() -> bool:
    if airborne or _windup > 0.0:
        return false
    _windup = ANTICIPATION
    return true

func step(pos: Vector3, input: Vector3, max_speed: float, delta: float, on_land: Callable, blocks_walk: Callable) -> Vector3:
    if delta <= 0.0:
        return pos
    var steps := ceili(delta / MAX_INTERVAL)
    var interval := delta / float(steps)
    var target := Vector3(input.x,0,input.z).limit_length() * max_speed
    for index in steps:
        pos = _advance(pos,target,interval,on_land,blocks_walk)
    return pos

func _advance(pos: Vector3, target: Vector3, delta: float, on_land: Callable, blocks_walk: Callable) -> Vector3:
    var ground: Vector3 = on_land.call(pos.x,pos.z)
    var planar := Vector3(velocity.x,0,velocity.z)
    var acceleration := 27.0 if target.length_squared() >= planar.length_squared() else 32.0
    planar = planar.move_toward(target,(10.0 if airborne else acceleration) * delta)
    if not planar.is_zero_approx():
        var next := pos + planar * delta
        var floor_sample: Vector3 = on_land.call(next.x,next.z)
        if _can_cross(ground,floor_sample,blocks_walk):
            ground = floor_sample
        else:
            # Slide along a building or tree on diagonal input.
            var slide_x: Vector3 = on_land.call(next.x,pos.z)
            var slide_z: Vector3 = on_land.call(pos.x,next.z)
            if absf(planar.x)>.001 and _can_cross(ground,slide_x,blocks_walk):
                ground = slide_x
                planar.z = 0.
            elif absf(planar.z)>.001 and _can_cross(ground,slide_z,blocks_walk):
                ground = slide_z
                planar.x = 0.
            else:
                planar = Vector3.ZERO
    velocity.x = planar.x
    velocity.z = planar.z
    compression = move_toward(compression,0.0,delta * 5.0)
    var flight_delta := delta
    if _windup > 0.0:
        flight_delta = maxf(0.0,delta - _windup)
        _windup = maxf(0.0,_windup - delta)
        compression = 1.0 - _windup / ANTICIPATION
        if _windup == 0.0:
            airborne = true
            velocity.y = JUMP_SPEED
            compression = 0.0
    var height := ground.y
    if airborne:
        height = pos.y + velocity.y * flight_delta - 0.5 * GRAVITY * flight_delta * flight_delta
        velocity.y -= GRAVITY * flight_delta
        if velocity.y <= 0.0 and height <= ground.y:
            height = ground.y
            compression = clampf(-velocity.y / 8.0,0.0,1.0)
            velocity.y = 0.0
            airborne = false
    else:
        var speed := planar.length()
        var stride := lerpf(WALK_STRIDE,RUN_STRIDE,clampf((speed - 2.0) / 4.0,0.0,1.0))
        phase = fposmod(phase + TAU * speed * delta / stride,TAU)
    air = move_toward(air,1.0 if airborne else 0.0,delta * 8.0)
    return Vector3(ground.x,maxf(ground.y,height),ground.z)

func _can_cross(origin: Vector3, destination: Vector3, blocks_walk: Callable) -> bool:
    return (destination.y > 0.3 and absf(destination.y - origin.y) < 0.8
        and absf(destination.x) < 125.0 and absf(destination.z) < 125.0
        and not (absf(destination.x) < 21.0 and destination.z < -65.0 and destination.z > -108.0)
        and not blocks_walk.call(destination))
