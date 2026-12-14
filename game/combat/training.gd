extends Node3D

const Actor := preload("res://combat/actor.gd")
const Oak := preload("res://combat/oak.gd")
const CHARGE_TIME := 1.15
const HELP := "WASD  Move     Right drag  Orbit     Hold left  Gather     Release  Cast     R  Reset     V  Survey"
@onready var valley := $Valley
@onready var camera: Camera3D = valley.camera
var hero := Actor.new()
var rival := Actor.new()
var magic := preload("res://combat/magic.gd").new()
var aim := preload("res://combat/aim.gd").new()
var focus := Label.new()
var status := Label.new()
var yaw := 0.0
var pitch := .14
var elapsed := 0.0
var charge := 0.0
var charging := false
var flight := 0.0
var survey := false
var notice := 0.0
var recovery := 0.0

func _ready() -> void:
    valley.set_process(false)
    valley.set_process_unhandled_input(false)
    valley.help.text = HELP
    add_child(hero)
    hero.build(false)
    add_child(rival)
    rival.build(true)
    add_child(magic)
    hero.position = on_land(0,44)
    rival.position = on_land(2.55,36)
    rival.rotation.y = PI
    for label in [focus,status]:
        valley.help.get_parent().add_child(label)
        label.mouse_filter = Control.MOUSE_FILTER_IGNORE
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        label.add_theme_color_override("font_outline_color", Color("160f29"))
        label.add_theme_constant_override("outline_size",5)
    status.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    status.offset_left = -300
    status.offset_top = -95
    status.size = Vector2(600,32)
    status.add_theme_font_size_override("font_size",20)
    focus.add_theme_font_size_override("font_size",26)
    focus.text = "◇"
    focus.size = Vector2(36,38)
    follow()
    hero.pose(0,false,0)
    rival.pose(0,false,0)

func on_land(x: float,z: float) -> Vector3:
    var h: float = valley.land.height(x,z)
    if absf(x)<4.4 and absf(z)<=27:
        h = 5
    return Vector3(x,h,z)

func follow() -> void:
    var back := Vector3(sin(yaw),0,cos(yaw))
    var center := hero.position+Vector3.UP*1.35 + Vector3(back.z,0,-back.x)*.55
    camera.position = center + (back*cos(pitch)+Vector3.UP*sin(pitch))*4.3
    camera.position.y = maxf(camera.position.y,on_land(camera.position.x,camera.position.z).y+.45)
    camera.look_at(center)

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        charging = false
        charge = 0
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_R:
            get_tree().reload_current_scene()
            return
        if event.keycode == KEY_V and not charging and flight<=0:
            survey = not survey
            valley.set_process_unhandled_input(survey)
            if survey:
                camera.viewpoint(0)
            else:
                follow()
            valley.help.text = "V  Return to caster     1–5  Views     WASD  Fly     Q/E  Height     T  Light" if survey else HELP
            focus.visible = not survey
            status.visible = not survey
    if survey:
        return
    if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
        yaw -= event.relative.x*.006
        pitch = clampf(pitch+event.relative.y*.004,-.18,.88)
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed and flight<=0:
            charging = true
            charge = 0
        elif not event.pressed and charging:
            target(event.position)
            release_spell()

func target(pixel: Vector2) -> void:
    aim.pick(camera.project_ray_origin(pixel),camera.project_ray_normal(pixel),valley.land.height,valley.vegetation.oaks,rival)

func release_spell() -> void:
    charging = false
    recovery = charge
    var source := hero.tip()
    var end := aim.point
    flight = clampf(source.distance_to(end)/34.0,.22,1.3)
    magic.gather(source,0)
    magic.shoot(source,end,flight)
    get_tree().create_timer(flight).timeout.connect(impact.bind(aim.oak,aim.npc,end,charge))
    charge = 0

func impact(tree: Oak, npc: bool, point: Vector3, strength: float) -> void:
    notice = 1.1
    if not npc and not tree:
        status.text = "Aim at the sentinel or an oak"
        return
    if strength < .8:
        status.text = "Glancing hit   ·   Hold until charged"
        if npc:
            var flash := create_tween()
            flash.tween_property(rival,"rotation:x",-.24,.08)
            flash.tween_property(rival,"rotation:x",0.0,.25)
        return
    if tree:
        tree.destroyed = true
        create_tween().tween_method(func(t: float): tree.collapse(point,t),0.0,1.0,.83)
        status.text = "Oak consumed"
    else:
        status.text = "Sentinel defeated   ·   R to restore"
        var vanish := create_tween()
        vanish.tween_property(rival,"scale",Vector3.ONE*.001,.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
        vanish.tween_callback(rival.hide)

func _process(delta: float) -> void:
    valley.lighting.advance(delta*.009)
    if survey:
        camera.fly(delta)
        return
    elapsed += delta
    flight = maxf(0,flight-delta)
    notice -= delta
    var move := Vector3(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),0,
        float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W))).normalized().rotated(Vector3.UP,yaw)
    var next := hero.position+move*delta*(2.0 if charging else 6.0)
    var ground := on_land(next.x,next.z)
    if ground.y>.3 and absf(ground.y-hero.position.y)<.8 and absf(next.x)<125 and absf(next.z)<125 and not (absf(next.x)<21 and next.z< -65 and next.z> -108):
        hero.position = ground
    follow()
    update_aim(get_viewport().get_mouse_position(),delta,move)

func update_aim(cursor: Vector2, delta: float, move: Vector3) -> void:
    target(cursor)
    var direction := aim.point-hero.position if charging else (Vector3.FORWARD.rotated(Vector3.UP,yaw) if move.is_zero_approx() else move)
    hero.rotation.y = lerp_angle(hero.rotation.y,atan2(-direction.x,-direction.z),minf(delta*14,1))
    if charging:
        charge = minf(1,charge+delta/CHARGE_TIME)
    recovery = move_toward(recovery,0.0,delta*4.8)
    hero.pose(elapsed,not move.is_zero_approx(),maxf(recovery,charge))
    magic.gather(hero.tip(),charge)
    focus.position = cursor-Vector2(18,19)
    focus.modulate = Color("e5b3ff") if aim.npc or aim.oak else Color.WHITE
    if charging or notice<=0:
        var nameplate := "Sentinel" if aim.npc else ("Oak" if aim.oak else "Gravity")
        status.text = nameplate + ("   ·   Ready" if charge>=.8 else "   ·   %d%%" % int(charge*125) if charging else "")
