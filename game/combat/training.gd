extends Node3D

const Actor := preload("res://combat/actor.gd")
const Oak := preload("res://combat/oak.gd")
const CHARGE_TIME := 1.65
const HELP := "1  Gravity     2  Fire     Hold left  Cast     WASD  Move     Right drag  Orbit     R  Reset     V  Survey"
const Destruction := preload("res://combat/destruction.gd")
var destruction: Destruction
var fire := preload("res://combat/fire.gd").new()
var use_fire := false
var burning := false
var heat := 0.0
var exposure := 0.0
var contact_id := 0
var surface: StaticBody3D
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
var stones := preload("res://combat/lift.gd").new()
var timber := preload("res://combat/timber.gd").new()
var pullback := 0.0
var shake := 0.0
var anchor := Vector2.INF
var notice := 0.0
var recovery := 0.0

func _ready() -> void:
    get_window().title = "Fourfall - Sunfire"
    valley.set_process(false)
    valley.set_process_unhandled_input(false)
    valley.help.text = HELP
    add_child(hero)
    hero.build(false)
    add_child(rival)
    rival.build(true)
    add_child(magic)
    add_child(fire)
    valley.rebuilt.connect(_build_physics)
    _build_physics()
    add_child(timber)
    add_child(stones)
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

func _build_physics() -> void:
    destruction = Destruction.new()
    valley.landscape.add_child(destruction)
    destruction.setup(valley)

func cancel() -> void:
    fire.stop()
    burning = false
    charging = false
    charge = 0
    heat = 0
    exposure = 0
    anchor = Vector2.INF
    magic.gather(hero.tip(),0)
    stones.hide()

func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
        cancel()

func on_land(x: float,z: float) -> Vector3:
    var h: float = valley.land.height(x,z)
    if absf(x)<4.4 and absf(z)<=27:
        h = 5
    return Vector3(x,h,z)

func follow() -> void:
    var back := Vector3(sin(yaw),0,cos(yaw))
    var center := hero.position+Vector3.UP*(1.35+.96*pullback)+Vector3(back.z,0,-back.x)*(.55+.55*pullback)
    camera.position = center + (back*cos(pitch-.15*pullback)+Vector3.UP*sin(pitch-.15*pullback))*(4.3+1.65*pullback)
    camera.position.y = maxf(camera.position.y,on_land(camera.position.x,camera.position.z).y+.45)
    camera.look_at(center)
    camera.h_offset = shake*sin(elapsed*87)
    camera.v_offset = shake*cos(elapsed*73)

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        cancel()
    if event is InputEventKey and event.pressed and not event.echo:
        if not survey and event.keycode in [KEY_1,KEY_2]:
            cancel()
            use_fire = event.keycode == KEY_2
            notice = 0
        if event.keycode == KEY_R:
            get_tree().reload_current_scene()
            return
        if event.keycode == KEY_V and not charging and not burning and flight<=0:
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
        anchor = Vector2.INF
        yaw -= event.relative.x*.006
        pitch = clampf(pitch+event.relative.y*.004,-.18,.88)
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if use_fire:
            burning = event.pressed and flight<=0
            if not burning:
                fire.stop()
            return
        if event.pressed and flight<=0:
            anchor = Vector2.INF
            target(event.position)
            anchor = event.position if aim.oak or aim.npc or surface else Vector2.INF
            charging = true
            charge = 0
        elif not event.pressed and charging:
            target(event.position)
            release_spell()

func target(pixel: Vector2) -> void:
    # Keep a selected target under the reticle during the cinematic camera pullback.
    if charging and pixel.distance_to(anchor) < 4.0:
        return
    anchor = Vector2.INF
    aim.pick(camera.project_ray_origin(pixel),camera.project_ray_normal(pixel),valley.land.height,valley.vegetation.oaks,rival)

    surface = null
    var ray := PhysicsRayQueryParameters3D.create(camera.global_position, aim.point, 1)
    var hit := camera.get_world_3d().direct_space_state.intersect_ray(ray)
    if not hit.is_empty():
        surface = hit.collider
        aim.point = hit.position
        aim.oak = null
        aim.npc = false

func release_spell() -> void:
    charging = false
    recovery = charge
    var source := magic.charge_center(hero.tip(), charge)
    shake = .047*charge
    var end := aim.point
    flight = clampf(source.distance_to(end)/34.0,.22,1.3)
    magic.gather(source,0)
    stones.hide()
    magic.shoot(source,end,flight,charge)
    get_tree().create_timer(flight).timeout.connect(impact.bind(aim.oak,aim.npc,end,charge,surface))
    charge = 0

func impact(tree: Oak, npc: bool, point: Vector3, strength: float, body: StaticBody3D = null) -> void:
    notice = 1.1
    shake = .09*strength
    if not npc and not tree:
        if strength >= .8 and is_instance_valid(body):
            destruction.hit(body,point,hero.position.direction_to(point))
        status.text = "Gravity" if not use_fire else "Sunfire"
        return
    if strength < .8:
        status.text = "Glancing hit   ·   Hold until charged"
        if npc:
            var flash := create_tween()
            flash.tween_property(rival,"rotation:x",-.24,.08)
            flash.tween_property(rival,"rotation:x",0.0,.25)
        return
    if tree:
        var push := hero.position.direction_to(point)
        push.y = .12
        tree.fell(valley.vegetation, point, push.normalized()*34.0*pow(tree.size,3), _land)
        timber.burst(tree.root+Vector3.UP*tree.size,false)
        status.text = "Oak felled"
    else:
        status.text = "Sentinel defeated   ·   R to restore"
        destruction.knock_down(rival,hero.position.direction_to(point))

func _land(point: Vector3) -> void:
    timber.burst(point,true)
    shake = .074*clampf(24.0/maxf(1,hero.position.distance_to(point)),.2,1.0)

func _process(delta: float) -> void:
    if not charging:
        pullback = maxf(0,pullback-delta*1.28)
        valley.lighting.set_eclipse(pullback)
    shake = move_toward(shake,0,delta*.32)
    valley.lighting.advance(delta*.009)
    if survey:
        camera.fly(delta)
        return
    elapsed += delta
    flight = maxf(0,flight-delta)
    notice -= delta
    var move := Vector3(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),0,
        float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W))).normalized().rotated(Vector3.UP,yaw)
    if not move.is_zero_approx():
        anchor = Vector2.INF
    var next := hero.position+move*delta*(2.0 if charging or burning else 6.0)
    var ground := on_land(next.x,next.z)
    if ground.y>.3 and absf(ground.y-hero.position.y)<.8 and absf(next.x)<125 and absf(next.z)<125 and not (absf(next.x)<21 and next.z< -65 and next.z> -108):
        hero.position = ground
    follow()
    update_aim(get_viewport().get_mouse_position(),delta,move)

func update_aim(cursor: Vector2, delta: float, move: Vector3) -> void:
    target(cursor)
    var direction := aim.point-hero.position if charging or burning else (Vector3.FORWARD.rotated(Vector3.UP,yaw) if move.is_zero_approx() else move)
    hero.rotation.y = lerp_angle(hero.rotation.y,atan2(-direction.x,-direction.z),minf(delta*14,1))
    if charging:
        charge = minf(1,charge+delta/CHARGE_TIME)
        pullback = smoothstep(0.0,1.0,charge)
        valley.lighting.set_eclipse(pullback)
        follow()
    recovery = move_toward(recovery,0.0,delta*4.8)
    if not burning:
        heat = move_toward(heat,0,delta*.38)
        exposure = move_toward(exposure,0,delta*.65)
    if burning:
        hero.beam_pose(elapsed,not move.is_zero_approx())
        channel(delta)
    else:
        hero.pose(elapsed,not move.is_zero_approx(),maxf(recovery,charge))
    magic.gather(hero.tip(),charge)
    stones.draw_pull(hero.position,magic.charge_center(hero.tip(),charge),charge,elapsed)
    var mark := camera.unproject_position(aim.point) if charging and anchor.is_finite() else cursor
    focus.position = mark-Vector2(18,19)
    focus.modulate = Color("e5b3ff") if aim.npc or aim.oak else Color.WHITE
    if use_fire:
        focus.modulate = Color("ffc060")
        status.text = "Sunfire   ·   %d%%" % int(100*heat) if burning else "Sunfire   ·   Hold to channel"
    elif charging or notice<=0:
        var nameplate := "Sentinel" if aim.npc else ("Oak" if aim.oak else "Gravity")
        status.text = nameplate + ("   ·   Ready" if charge>=.8 else "   ·   %d%%" % int(charge*125) if charging else "")

func channel(delta: float) -> void:
    heat = minf(1,heat+delta*.52)
    var contact: Object = aim.oak if aim.oak else (rival if aim.npc else surface)
    var id := contact.get_instance_id() if is_instance_valid(contact) else 0
    if contact_id != id:
        exposure = 0
        contact_id = id
    fire.burn(hero.tip(),aim.point,.12+.88*heat,id!=0)
    if id == 0:
        return
    exposure += delta*(.12+heat*heat*2.88)
    if exposure >= (2.55 if aim.oak or aim.npc else 1.15):
        exposure = 0
        impact(aim.oak,aim.npc,aim.point,1.0,surface)
        if heat >= .8:
            destruction.blast(aim.point,hero.tip().direction_to(aim.point),heat)
