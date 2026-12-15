extends MultiMeshInstance3D
## A small flock banks over the water. Each pair of wings shares a shoulder.
const COUNT := 11
var elapsed := 0.0

func _ready() -> void:
    var wing := SurfaceTool.new()
    wing.begin(Mesh.PRIMITIVE_TRIANGLES)
    for vertex in [Vector3(0,0,-.17),Vector3(.32,.08,-.09),Vector3(.69,0,.26),
            Vector3(0,0,-.17),Vector3(.69,0,.26),Vector3(0,0,.17)]:
        wing.add_vertex(vertex)
    wing.generate_normals()
    var feathers := StandardMaterial3D.new()
    feathers.cull_mode = BaseMaterial3D.CULL_DISABLED
    feathers.albedo_color = Color("373146")
    material_override = feathers
    multimesh = MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.mesh = wing.commit()
    multimesh.instance_count = COUNT*2
    _process(0)

func _process(delta: float) -> void:
    elapsed += delta
    for i in COUNT:
        var phase := elapsed*.19 - i*.054 + .27
        var center := Vector3(39*sin(phase),13 + i*.27 + sin(phase*3+i),14*cos(phase)+sin(i*4.1)*4)
        var frame := Basis.looking_at(Vector3(39*cos(phase),0,-14*sin(phase)).normalized())
        var flap := sin(elapsed*18+i*2.7)*smoothstep(-.4,.6,sin(elapsed*2+i))*.64
        for side in 2:
            var sign_x := float(side*2-1)
            var wing := Basis(Vector3.BACK,.2+sign_x*(flap+.17)).scaled_local(Vector3(sign_x,1,1))
            multimesh.set_instance_transform(i*2+side,Transform3D(frame*wing,center))
