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
            for tier in 3:
                var radius := w * (1.0 - tier * 0.21)
                var size := Vector3(radius, h * 0.62, radius)
                var branch_center := Vector3(p.x, y + h * (0.13 + tier * 0.19), p.y)
                trees.append(Transform3D(Basis.from_scale(size), branch_center))
    var pine := CylinderMesh.new()
    pine.radial_segments = 7
    pine.rings = 0
    pine.top_radius = 0
    pine.bottom_radius = 1
    pine.height = 1
    var batch := MultiMesh.new()
    batch.transform_format = MultiMesh.TRANSFORM_3D
    batch.mesh = pine
    batch.use_colors = true
    batch.instance_count = trees.size()
    for i in trees.size():
        batch.set_instance_transform(i, trees[i])
        batch.set_instance_color(i,Color("214d45").lerp(Color("61854e"),rng.randf()).srgb_to_linear())
    var needles := StandardMaterial3D.new()
    needles.vertex_color_use_as_albedo = true
    needles.roughness = 1.0
    material_override = needles
    multimesh = batch
