extends RefCounted
## Model-space joint transforms drive the Blender skin and rigid attachments together.
const Motion := preload("res://combat/motion.gd")
var skeleton: Skeleton3D
var motion := Motion.new()
var joints := {}
var rest := {}
var chest := Transform3D.IDENTITY
var local_travel := Vector3.FORWARD
var ground_height: Callable
var feet_frame := Transform3D.IDENTITY
var air_pose := 0.0

func sample_ground(frame: Transform3D, height: Callable, delta: float) -> void:
    feet_frame = frame
    ground_height = height
    var base: Vector3 = height.call(frame.origin.x,frame.origin.z)
    var clearance := frame.origin.y-base.y
    # Extend the legs before touchdown instead of holding the tucked pose into the ground.
    var target := smoothstep(.015,.39,clearance) if motion.airborne else 0.
    air_pose = move_toward(air_pose,target,delta*10.)

func _floor_offset(ankle: Vector3) -> float:
    if not ground_height.is_valid() or motion.airborne:
        return 0.
    var point := feet_frame*ankle
    var floor_point: Vector3 = ground_height.call(point.x,point.z)
    return clampf(floor_point.y-feet_frame.origin.y,-.11,.11)

func bind(model: Node3D) -> void:
    skeleton = model.get_node("Wayfarer/Skeleton3D")
    for i in skeleton.get_bone_count():
        var key := skeleton.get_bone_name(i)
        joints[key] = i
        rest[key] = skeleton.get_bone_global_rest(i)

func _joint(key: String, origin: Vector3, basis: Basis) -> Transform3D:
    var bind_pose: Transform3D = rest[key]
    var deformation := Transform3D(basis,origin-basis*bind_pose.origin)
    skeleton.set_bone_global_pose(joints[key],deformation*bind_pose)
    return deformation

func _child(key: String, parent: Transform3D, angles: Vector3) -> Transform3D:
    var pivot: Vector3 = parent * rest[key].origin
    return _joint(key,pivot,parent.basis*Basis.from_euler(angles))

# Solve a two-link chain from the desired contact point and the preferred bend plane.
func _limb(start: Vector3, target: Vector3, pole: Vector3, a: float, b: float,
        upper: String, lower: String, tip: String, end_basis: Basis) -> Vector3:
    var axis := start.direction_to(target)
    var length := clampf(start.distance_to(target),absf(a-b)+.01,a+b-.0001)
    var along := (a*a-b*b+length*length)/(2*length)
    var hinge := start+axis*along+pole.slide(axis).normalized()*sqrt(maxf(0,a*a-along*along))
    var end := start+axis*length
    _joint(upper,start,Basis(Quaternion(Vector3.DOWN,start.direction_to(hinge))))
    _joint(lower,hinge,Basis(Quaternion(Vector3.DOWN,hinge.direction_to(end))))
    _joint(tip,end,end_basis)
    return end

func _leg(side: String, sign_x: float, pelvis: Transform3D, weight: float, run: float) -> void:
    var cycle := fposmod(motion.phase/TAU + (.5 if sign_x<0 else 0.),1.)
    var support := lerpf(.5,.31,run)
    var reach := .5*support*lerpf(Motion.WALK_STRIDE,Motion.RUN_STRIDE,run)
    var swing := clampf((cycle-support)/(1.-support),0.,1.)
    var advance := reach*(1.-2.*cycle/support) if cycle<support else reach*(2.*smoothstep(0,1,swing)-1.)
    var lift := sin(PI*swing)
    var ankle := Vector3(.09*sign_x,.08,0) + local_travel*advance*weight
    ankle.y += weight*lift*(.10+run*(.16+.14*cos(PI*swing)))
    ankle.y += _floor_offset(ankle)
    var pitch := -lift*weight*(.33+.65*run)*cos(swing*PI)
    var leap := Vector3(sign_x*.136,.37,-.31) if sign_x>0 else Vector3(-.14,.28,.39)
    ankle = ankle.lerp(leap,air_pose)
    pitch = lerpf(pitch,-.25 if sign_x>0 else -.95,air_pose)
    var hip: Vector3 = pelvis*rest["Thigh"+side].origin
    _limb(hip,ankle,Vector3(sign_x*.13,0,-1),.37,.36,"Thigh"+side,"Shin"+side,
        "Foot"+side,Basis(Vector3.RIGHT,pitch))

func animate(time: float, charge: float, beam: bool, staff: Node3D) -> void:
    var speed := Vector2(motion.velocity.x,motion.velocity.z).length()
    var weight := smoothstep(0,1.8,speed)
    var run := clampf((speed-2.)/4.,0,1)
    var air := air_pose
    var sink := motion.compression
    var wave := cos(motion.phase)*weight*(1.-air)
    var breath := sin(time*2.7)
    var contact := absf(cos(motion.phase-.5*PI*lerpf(1.,.62,run)))
    var drop := .018+weight*(.062+.044*run-.075*contact*contact)+sink*.145
    var hips := Vector3(.026*wave,.81-drop,.052*sink)
    var pelvis := _joint("Pelvis",hips,Basis.from_euler(Vector3(0,.15*wave,.056*wave)))
    var spine := _child("Spine",pelvis,Vector3(-.18*run-.32*sink-.14*air,-.19*wave,.012*breath))
    chest = _child("Chest",spine,Vector3(.021*breath-.09*run+.07*charge,-.18*wave+.19*charge,-.095*wave))
    _leg("L",-1,pelvis,weight,run)
    _leg("R",1,pelvis,weight,run)
    var flutter := sin(time*4.3)*.035
    var cape := _child("Mantle",chest,Vector3(-.06-.34*weight-.22*charge-.26*air,0,flutter))
    var hem := _child("Hem",cape,Vector3(-.17*weight+.075*sin(time*5.-1.),.07*wave,.055*sin(time*3.1)))
    _child("Trail",hem,Vector3(.15*sin(time*5.-2.)-.13*air,.12*wave,.09*sin(time*3.1-1.)))
    var shoulder: Vector3 = chest*rest.ArmL.origin
    var wrist := shoulder+Vector3(-.087-.31*air-.135*charge,-.41+.14*absf(wave)+.25*air+.13*charge,-.085-.24*wave-.13*charge)
    _limb(shoulder,wrist,Vector3(-.55,0,1),.22,.22,"ArmL","ElbowL","HandL",
        Basis.from_euler(Vector3(.11+.58*wave,0,-.16-air)))
    shoulder = chest*rest.ArmR.origin
    wrist = shoulder+Vector3(.12+.14*air,-.325+.12*weight+.18*air,-.16+.145*wave)
    wrist = wrist.lerp(shoulder+Vector3(.145,.345,-.197),charge)
    var angles := Vector3(.08+.45*run+.25*wave-.31*charge,-.09,-.12-charge*.24-.32*air)
    if beam:
        wrist = shoulder+Vector3(.106,-.035,-.421)
        angles = Vector3(-PI/2,0,0)
    staff.position = _limb(shoulder,wrist,Vector3(1,0,.4),.22,.22,"ArmR","ElbowR","HandR",Basis.from_euler(angles))
    staff.rotation = angles
