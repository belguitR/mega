extends Node3D
const MODEL := preload("res://assets/caster.glb")
const BODY := preload("res://assets/townsfolk.glb")
# Coat, mantle, hair, complexion and stature.
const OUTFITS := [
    ["285854","996735","733818","ffe6d7",1.07],
    ["923827","563846","37241d","bd8467",1.12],
    ["444263","8d5151","ac8760","efcabd",1.04],
    ["663854","38545a","382422","e0af99",1.10],
    ["805434","456347","5a2917","b48065",1.03],
    ["30526b","bc7233","903519","ffdfc8",1.09],
    ["772d3f","483445","30201d","daa686",.99],
    ["496458","623430","937260","ffdaba",1.06]
]
var gait := preload("res://combat/gait.gd").new()
var neck := Node3D.new()
var hand := Node3D.new()
var head: MeshInstance3D
var road: Vector2
var counter: Vector2
var returning := false
var browsing := false
var pause := 0.
var pace := 0.
var stride := 0.
var gaze := 0.
var greeting := 0.

# Share the face and its blink shape, leaving the caster's hood and gilt rim behind.
static func bare_head() -> ArrayMesh:
    var model := MODEL.instantiate()
    var source: ArrayMesh = model.get_node("Portrait").mesh
    var face := ArrayMesh.new()
    face.blend_shape_mode = source.blend_shape_mode
    for i in source.get_blend_shape_count():
        face.add_blend_shape(source.get_blend_shape_name(i))
    for slot in source.get_surface_count():
        var mat := source.surface_get_material(slot)
        if mat.resource_name in ["Midnight silk","Cordovan","Old gold","Amethyst"]:
            continue
        face.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,source.surface_get_arrays(slot),
            source.surface_get_blend_shape_arrays(slot))
        face.surface_set_material(face.get_surface_count()-1,mat)
    model.free()
    return face

func dress(index: int, face: ArrayMesh) -> void:
    var outfit: Array = OUTFITS[index]
    scale = Vector3.ONE*outfit[4]
    pace = 1.46+.085*(index%4)
    var body := BODY.instantiate()
    add_child(body)
    gait.bind(body)
    add_child(neck)
    add_child(hand)
    head = MeshInstance3D.new()
    head.mesh = face
    head.position.y = 1.39
    head.scale.x = .96+.04*(index%4)
    neck.add_child(head)
    var coat: MeshInstance3D = gait.skeleton.get_node("TravelCoat")
    var dyes := {
        "Midnight silk":Color(outfit[0]),"Aubergine folds":Color(outfit[1]),
        "Old gold":Color("95724c"),"Amethyst":Color("dbc190"),"Warm skin":Color(outfit[3])
    }
    for piece: MeshInstance3D in [coat,head]:
        for slot in piece.mesh.get_surface_count():
            var mat := piece.mesh.surface_get_material(slot)
            var key := mat.resource_name
            if key.begins_with("Chestnut"):
                dyes[key] = Color(outfit[2]).lightened(.055*key.get_extension().to_int())
            if dyes.has(key):
                var fabric: StandardMaterial3D = mat.duplicate()
                fabric.albedo_color = dyes[key]
                piece.set_surface_override_material(slot,fabric)
    var cap := Color(outfit[1])
    if index in [0,3,5]:
        _oval(head,Vector3(0,.189,0),Vector3(.228,.014,.248),cap.darkened(.22))
        _oval(head,Vector3(0,.216,0),Vector3(.124,.109,.137),cap)
        _oval(head,Vector3(0,.21,0),Vector3(.128,.022,.14),Color("583624"))
    elif index%2==1:
        _oval(head,Vector3(.025,.219,.035),Vector3(.147,.078,.147),cap).rotation.z = -.21
        _oval(head,Vector3(0,.188,0),Vector3(.116,.033,.131),cap.darkened(.3))
    else:
        _oval(head,Vector3(0,.175,.133),Vector3(.083,.082,.08),Color(outfit[2]))
    _oval(hand,Vector3(0,-.038,0),Vector3(.037,.068,.042),Color("4b342a"))
    _oval(hand,Vector3(-.018,-.042,-.028),Vector3(.019,.032,.024),Color("4b342a"))
    if index in [5,6]:
        _basket()
    for mesh in find_children("*","MeshInstance3D",true,false):
        mesh.visibility_range_end = 42

func _oval(parent: Node3D, at: Vector3, radii: Vector3, color: Color) -> MeshInstance3D:
    var piece := MeshInstance3D.new()
    var shape := SphereMesh.new()
    shape.rings = 8
    shape.radial_segments = 24
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = .9
    piece.material_override = mat
    piece.mesh = shape
    parent.add_child(piece)
    piece.position = at
    piece.scale = radii*2.
    return piece

func _basket() -> void:
    var handle := MeshInstance3D.new()
    var ring := TorusMesh.new()
    ring.outer_radius = .14
    ring.inner_radius = .122
    var wicker := Color("9b6031")
    var bowl := _oval(hand,Vector3(0,-.23,0),Vector3(.13,.11,.159),wicker)
    ring.material = bowl.material_override
    handle.mesh = ring
    handle.rotation.z = PI/2
    handle.position.y = -.18
    hand.add_child(handle)
    _oval(hand,Vector3(0,-.183,0),Vector3(.138,.024,.166),wicker.lightened(.14))
    for i in 4:
        _oval(hand,Vector3(.05*(1 if i%2 else -1),-.159,.064*(1 if i<2 else -1)),
            Vector3.ONE*.052,Color("d99738") if i==1 else Color("ad402b"))

func visit(delta: float, ground: Callable, visitor: Vector3) -> void:
    var here := Vector2(position.x,position.z)
    var destination := road if returning else counter
    var heading := here.direction_to(destination)
    var distance := here.distance_to(destination)
    var waiting := distance<.025
    if waiting:
        browsing = not returning
        heading = Vector2.UP if returning else Vector2.LEFT
        pause += delta
        if pause>(1.8 if returning else pace*3.2):
            returning = not returning
            browsing = false
            pause = 0.
    var offset := Vector2(visitor.x,visitor.z)-here
    var yield_way := offset.length()<1.45 and heading.dot(offset)>0.
    var facing := heading.angle_to(Vector2.UP)
    rotation.y = rotate_toward(rotation.y,facing,delta*3.1)
    var turning := absf(angle_difference(rotation.y,facing))>.48
    var goal := 0. if waiting or turning or yield_way else minf(pace,sqrt(7.*distance))
    stride = move_toward(stride,goal,delta*3.5)
    var advance := 0. if waiting else minf(distance,stride*delta)
    here += heading*advance
    position = ground.call(here.x,here.y)
    gait.motion.velocity = Vector3.FORWARD*stride/scale.y
    gait.motion.phase = fposmod(gait.motion.phase+TAU*advance/(gait.motion.WALK_STRIDE*scale.y),TAU)
    gait.sample_ground(transform,ground,delta)

func pose(time: float, delta: float, visitor: Vector3, gesture: float) -> void:
    greeting = move_toward(greeting,gesture,delta*.85)
    gait.animate(time,greeting,false,hand)
    neck.transform = gait.chest
    var toward := transform.affine_inverse()*visitor
    var target := .2*sin(.83*time)
    if toward.length()<3.35 and toward.z<.3:
        target = clampf(atan2(-toward.x,-toward.z),-.88,.88)
    gaze = rotate_toward(gaze,target,delta*2.65)
    head.rotation.y = gaze-.68*gait.chest.basis.get_euler().y
    head.rotation.x = (.04*sin(time*1.6)-.21 if browsing else .044*sin(time*2.1))
    head.set_blend_shape_value(0,1.-smoothstep(.02,.11,absf(fposmod(time,4.2)-1.9)))
