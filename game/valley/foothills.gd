extends MultiMeshInstance3D
## A single distant tree batch breaks up the bare transition to rock faces.
func build(height: Callable, world_seed: int) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = world_seed + 2301
    var trees: Array[Transform3D] = []
    for cluster in 95:
        var center := Vector2.RIGHT.rotated(rng.randf()*TAU) * rng.randf_range(126,205)
        for i in 36:
            var p := center + Vector2(rng.randfn()*13,rng.randfn()*9)
            var y: float = height.call(p.x,p.y)
            if y < 5 or y > 37 or p.length() < 116:
                continue
            var h := rng.randf_range(4,13)
            var w := h * rng.randf_range(.12,.22)
            var scale_tree := Vector3(w,h,w)
            var twist := Basis(Vector3.UP,p.x*7.).scaled_local(scale_tree)
            trees.append(Transform3D(twist,Vector3(p.x,y-h*.09,p.y)))
    var batch := MultiMesh.new()
    batch.transform_format = MultiMesh.TRANSFORM_3D
    batch.mesh = _fir()
    batch.use_colors = true
    batch.instance_count = trees.size()
    for i in trees.size():
        batch.set_instance_transform(i, trees[i])
        batch.set_instance_color(i,Color("102329").lerp(Color("33493c"),rng.randf()).srgb_to_linear())
    var needles := StandardMaterial3D.new()
    needles.vertex_color_use_as_albedo = true
    needles.cull_mode = BaseMaterial3D.CULL_DISABLED
    needles.roughness = 1.0
    material_override = needles
    multimesh = batch
# A shared crown with a dense core and irregular, drooping branch tips.
func _fir() -> ArrayMesh:
    var mesh := SurfaceTool.new()
    mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in 48:
        var t := i/48.
        var radial := Vector3.RIGHT.rotated(Vector3.UP,i*2.39996)
        var side := radial.cross(Vector3.UP)
        var reach: float = pow(1.-t,.75)*(.84+.19*sin(i*7.))
        var base := Vector3.UP*(.1+.89*t)
        var tip := base + radial*reach
        var joint := base + Vector3.UP*(.05+.14*reach)
        var left := base - side*.46*reach
        var right := base + side*.46*reach
        for v: Vector3 in [left,joint,tip,tip,joint,right,left,right,joint]:
            mesh.add_vertex(v)
    mesh.generate_normals()
    return mesh.commit()
