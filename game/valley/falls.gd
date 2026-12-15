extends Node3D
## Streams leave the surveyed cliff lip and fan out as they meet the channel.
func build(height: Callable) -> void:
    _outcrops(height)
    var water := SurfaceTool.new()
    water.begin(Mesh.PRIMITIVE_TRIANGLES)
    for stream: Vector2 in [Vector2(24,1.9),Vector2(28,7.2),Vector2(32,2.4),Vector2(42,6.6),Vector2(45,1.9)]:
        var start := stream.x
        var width := stream.y
        var river := preload("res://valley/terrain.gd").channel(start)-12.
        _mist(Vector3(start,.16,river),width)
        for row in 24:
            for col in 12:
                for corner: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]:
                    var uv := (Vector2(col,row)+corner)/Vector2(12,24)
                    var x := start + width*(uv.x-.5)
                    var lip := -26.0 + 1.8*sin(x*.32)
                    var top: float = height.call(x,lip-1)
                    var foot := preload("res://valley/terrain.gd").channel(x)-12
                    var t := uv.y
                    var z := lerpf(lip-1,foot,.54*t+.46*t*t)+sin(x*4)*.42
                    x += (uv.x-.5)*t*t*width*.58+.31*sin(x*2.7+t*6.)
                    var y := maxf(lerpf(top,-1,t*t*.73+t*.27),height.call(x,z))+.14
                    water.set_uv(uv)
                    water.set_color(Color(start/50.,width*.2,0))
                    water.add_vertex(Vector3(x,y,z))
    var sheet := MeshInstance3D.new()
    sheet.mesh = water.commit()
    var mat := ShaderMaterial.new()
    mat.shader = preload("res://valley/falls.gdshader")
    sheet.material_override = mat
    sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(sheet)

func _outcrops(height: Callable) -> void:
    var source := preload("res://assets/vale/boulder_01.glb").instantiate()
    var mesh: Mesh = source.find_children("*","MeshInstance3D")[0].mesh
    source.free()
    var stones: Array[Transform3D] = []
    # Exposed strata project progressively farther towards the river at the base.
    for i in 17:
        var x := 16. + i*2.7
        var lip := -26. + 1.8*sin(x*.32)
        var high: float = height.call(x,lip-1)
        for row in 6:
            var t := row/5.
            var z := lip+2.+9.*pow(1.-t,1.3)+sin(i*4.2+row)
            var y := lerpf(1.,high-2.2,t)
            var size := Vector3(6.+cos(i*13.),6.+2.*sin(row*4.7+i),7.+cos(row*2.8))
            var axis := Basis(Vector3.UP,i*1.35+row*.43).rotated(Vector3.BACK,.2*sin(i))
            stones.append(Transform3D(axis.scaled_local(size),Vector3(x,y,z)))
    for i in 26:
        var x := 16.+1.9*i
        var z := preload("res://valley/terrain.gd").channel(x)-15.-2.*sin(i*8.)
        var size := Vector3(4.,2.,3.)*(1.+.39*sin(i*3.25))
        stones.append(Transform3D(Basis(Vector3.UP,i*1.61).scaled_local(size),Vector3(x,.26,z)))
    var wall := MultiMeshInstance3D.new()
    wall.name = "Escarpment"
    wall.multimesh = MultiMesh.new()
    wall.multimesh.transform_format = MultiMesh.TRANSFORM_3D
    wall.multimesh.mesh = mesh
    wall.multimesh.instance_count = stones.size()
    for i in stones.size():
        wall.multimesh.set_instance_transform(i,stones[i])
    add_child(wall)
    var bedrock := StaticBody3D.new()
    add_child(bedrock)
    var hull := mesh.create_convex_shape(true,true)
    for transform in stones:
        var shape := CollisionShape3D.new()
        shape.shape = hull
        shape.transform = transform
        bedrock.add_child(shape)

func _mist(at: Vector3, width: float) -> void:
    var plume := GPUParticles3D.new()
    plume.position = at
    plume.amount = 32
    plume.lifetime = 2.
    plume.preprocess = 2.
    plume.visibility_aabb = AABB(Vector3(-7,-3,-7),Vector3(14,11,14))
    var flow := ParticleProcessMaterial.new()
    flow.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
    flow.emission_box_extents = Vector3(width*.54,.12,1.4)
    flow.direction = Vector3.UP
    flow.spread = 62.
    flow.initial_velocity_min = 1.6
    flow.initial_velocity_max = 4.
    flow.gravity = Vector3(.35,-2.,0)
    flow.scale_min = .7
    flow.scale_max = 1.7
    var colors := Gradient.new()
    colors.offsets = PackedFloat32Array([0.,.26,1.])
    colors.colors = PackedColorArray([Color("efffffad"),Color("dcf6ff42"),Color("c3eeff00")])
    flow.color_ramp = GradientTexture1D.new()
    flow.color_ramp.gradient = colors
    plume.process_material = flow
    var mat := StandardMaterial3D.new()
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.vertex_color_use_as_albedo = true
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
    var puff := GradientTexture2D.new()
    puff.fill = GradientTexture2D.FILL_RADIAL
    puff.fill_from = Vector2(.5,.5)
    puff.fill_to = Vector2(1,.5)
    puff.gradient = Gradient.new()
    puff.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
    mat.albedo_texture = puff
    var quad := QuadMesh.new()
    quad.size = Vector2(3.2,2.4)
    quad.material = mat
    plume.draw_pass_1 = quad
    plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(plume)
