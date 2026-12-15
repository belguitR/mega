extends MultiMeshInstance3D
## A small, fixed pool. Leaves detach only from standing foreground trees.
var sources: Array = []
var clock := 0.0
const PER_TREE := 14

func build(oaks: Array) -> void:
    for oak in oaks:
        if oak.root.distance_to(Vector3(0,6,36)) < 28:
            sources.append(oak)
    var leaf := SurfaceTool.new()
    leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
    for vertex: Vector3 in [Vector3(-.4,0,0),Vector3(0,.15,-.82),Vector3(.34,0,0),
            Vector3(-.4,0,0),Vector3(.34,0,0),Vector3(0,.15,.65)]:
        leaf.add_vertex(vertex)
    leaf.generate_normals()
    var mat := StandardMaterial3D.new()
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    mat.vertex_color_use_as_albedo = true
    mat.roughness = .86
    material_override = mat
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    multimesh = MultiMesh.new()
    multimesh.mesh = leaf.commit()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.use_colors = true
    multimesh.instance_count = sources.size()*PER_TREE
    for i in multimesh.instance_count:
        multimesh.set_instance_color(i,Color("d36b1b").lerp(Color("ffce58"),fposmod(i*.618,1.)).srgb_to_linear())
    _process(0.)

func _process(delta: float) -> void:
    clock += delta
    for i in multimesh.instance_count:
        var oak = sources[floori(float(i)/PER_TREE)]
        var t := fposmod(clock*(.09+.02*sin(i))+i*.618,1.)
        var p: Vector3 = oak.root+Vector3(3.*sin(i*7.)-4.*t,(1.-t)*7.*oak.size,3.*cos(i*13.))
        p += Vector3(.65*sin(clock*1.6+i),.14*cos(clock*2.+i),.35*sin(clock+i))
        var size := .095*smoothstep(0,.14,minf(t,1.-t))
        var turn := Basis.from_euler(Vector3(i+clock*3,clock*2,i+sin(clock*3)))
        if oak.destroyed:
            p.y = -10
        multimesh.set_instance_transform(i,Transform3D(turn.scaled(Vector3.ONE*size),p))
