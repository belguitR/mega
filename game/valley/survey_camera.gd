extends Camera3D
## Editor-style navigation, with a minimum altitude supplied by the active terrain.
const VIEWS := [
    [Vector3(-17, 9.5, 51), Vector3(3, 10, -15)],
    [Vector3(0, 7, 29), Vector3(0, 14, -74)],
    [Vector3(42, 8, 24), Vector3(0, 4, -5)],
    [Vector3(-64, 69, 92), Vector3(0, 4, -30)],
    [Vector3(19, 17, -26), Vector3(0, 25, -87)]
]

var ground_height: Callable

func _init() -> void:
    far = 600
    fov = 54

func viewpoint(index: int) -> void:
    position = VIEWS[index][0]
    position.y = maxf(position.y,ground_height.call(position.x,position.z)+1.85)
    look_at(VIEWS[index][1])


func drag(relative: Vector2) -> void:
    rotation.y -= relative.x * 0.004
    rotation.x = clampf(rotation.x - relative.y * 0.004, -1.5, 1.5)

func fly(delta: float) -> void:
    var axis := Vector3(
        float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),
        0,
        float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
    var motion := basis * axis
    motion.y += float(Input.is_key_pressed(KEY_E))-float(Input.is_key_pressed(KEY_Q))
    position += motion.normalized() * delta * (38 if Input.is_key_pressed(KEY_SHIFT) else 11)
    var p := position
    p.x = clampf(p.x,-145,145)
    p.z = clampf(p.z,-145,145)
    var floor_y := maxf(0,ground_height.call(p.x,p.z))
    if absf(p.x)<4.5 and absf(p.z)<27:
        floor_y = 5
    p.y = clampf(p.y,floor_y+1.65,120)
    position = p
