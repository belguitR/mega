extends MultiMeshInstance3D
## Loose stones spiral up from the caster's feet, pulled toward the overhead core.
const COUNT := 33

func _ready() -> void:
    var rock := SphereMesh.new()
    rock.radial_segments = 5
    rock.rings = 2
    var material := StandardMaterial3D.new()
    material.albedo_color = Color("564367")
    material.roughness = .86
    material.rim_enabled = true
    material.rim = .8
    rock.material = material
    multimesh = MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.mesh = rock
    multimesh.instance_count = COUNT
    hide()

func draw_pull(base: Vector3, center: Vector3, power: float, clock: float) -> void:
    visible = power > .12
    if not visible:
        return
    for i in COUNT:
        var t := fmod(i*.618 + clock*.45,1.0)
        var a := i*2.39 - t*t*3.4
        var distance_out := (1.45 + .6*sin(i*8.0))*(1.0-pow(t,3.0))
        var drift := Vector3(sin(a),0,cos(a))*distance_out
        var pos := base.lerp(center,t*t) + drift
        var radius := (.08+.13*absf(sin(i*47.0)))*sin(PI*t)*power
        var rotation := Basis(Vector3(1,.4,.7).normalized(),i + clock*2)
        multimesh.set_instance_transform(i,Transform3D(rotation.scaled_local(Vector3(1,.63,.89)*radius),pos))
