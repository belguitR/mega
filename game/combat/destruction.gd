extends Node3D
## Static scenery uses inexpensive bounds. Broken pieces become independent bodies.
var objects: Array[StaticBody3D] = []
var rubble: Array[RigidBody3D] = []
var terrain_body := StaticBody3D.new()
const MAX_DEBRIS := 90

func setup(valley: Node) -> void:
    add_child(terrain_body)
    var terrain_shape := CollisionShape3D.new()
    terrain_body.add_child(terrain_shape)
    terrain_shape.shape = valley.terrain.mesh.create_trimesh_shape()
    for bounds in valley.fixed_bounds():
        var fixed := _solid(bounds)
        fixed.set_meta("kind","Foundation")
    for building in [valley.buildings.bridge, valley.buildings.palace, valley.vegetation]:
        for node in building.get_children():
            if node is MultiMeshInstance3D and node.has_meta("placements"):
                var placements: Array = node.get_meta("placements")
                var box: AABB = node.multimesh.mesh.get_aabb()
                for i in placements.size():
                    node.multimesh.set_instance_transform(i,placements[i])
                    var bounds: AABB = placements[i] * box
                    var span := bounds.size
                    if span.length() < .65:
                        continue
                    var stone: bool = building == valley.vegetation
                    var solid := span[span.max_axis_index()] > 7.5
                    if not stone and span[span.min_axis_index()] < .16 and not solid:
                        continue
                    var part := _solid(bounds)
                    part.set_meta("kind","Rock" if stone else ("Foundation" if solid else "Masonry"))
                    if not solid:
                        part.set_meta("batch",node.multimesh)
                        part.set_meta("index",i)
            elif node is MeshInstance3D and building == valley.buildings.bridge:
                var arch := CollisionShape3D.new()
                arch.shape = node.mesh.create_trimesh_shape()
                terrain_body.add_child(arch)
    for column in valley.ruins.get_children():
        var piece := _solid(column.transform * column.mesh.get_aabb())
        piece.set_meta("kind","Pillar")
        piece.set_meta("column",column)

func _solid(bounds: AABB) -> StaticBody3D:
    var body := StaticBody3D.new()
    var collision := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = bounds.size.max(Vector3.ONE*.06)
    collision.shape = box
    body.position = bounds.get_center()
    body.collision_mask = 2
    body.add_child(collision)
    add_child(body)
    objects.append(body)
    return body

# Break nearby loose stone at the end of the flame without scanning the whole valley.
func blast(at: Vector3, direction: Vector3, heat: float) -> void:
    var sphere := SphereShape3D.new()
    sphere.radius = heat*1.85
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = sphere
    query.transform = Transform3D(Basis.IDENTITY,at)
    query.collision_mask = 1
    for result in get_world_3d().direct_space_state.intersect_shape(query,12):
        var part: StaticBody3D = result.collider
        if part.get_meta("kind","") in ["Rock","Masonry","Pillar"]:
            hit(part,at,direction)

func hit(body: StaticBody3D, at: Vector3, direction: Vector3) -> void:
    if not is_instance_valid(body) or body.is_queued_for_deletion():
        return
    var kind: String = body.get_meta("kind","Ground")
    if kind == "Foundation" or kind == "Ground":
        scar(at)
        return
    var bounds: Vector3 = body.get_child(0).shape.size
    var center := body.position
    if body.has_meta("batch"):
        var batch: MultiMesh = body.get_meta("batch")
        batch.set_instance_transform(body.get_meta("index"), Transform3D(Basis.IDENTITY,Vector3(0,-500,0)))
    else:
        var column: Node = body.get_meta("column")
        column.hide()
        for other in objects.duplicate():
            if other.has_meta("column") and other.position.y > center.y and other.position.x == center.x and other.position.z == center.z:
                hit(other,at,direction)
    objects.erase(body)
    body.queue_free()
    var count := clampi(ceili(bounds.length()*1.7),4,12)
    var tint := Color("958374") if kind=="Rock" else Color("d7bd92")
    var seeds: Array[Vector3] = []
    var rng := RandomNumberGenerator.new()
    rng.seed = int(center.x * 1009.0 + center.y * 917.0 + center.z * 1013.0)
    for i in count:
        seeds.append(Vector3(rng.randf_range(-.42,.42),rng.randf_range(-.42,.42),rng.randf_range(-.42,.42)))
    for i in count:
        var cell := _fracture_cell(seeds,i)
        if cell.size() < 4:
            continue
        var points := PackedVector3Array()
        for face in cell:
            for point in face:
                points.append(point*bounds)
        _chunk_poly(center,cell,points,bounds,seeds[i]*3.2 + direction*2.2 + Vector3.UP*2.4,tint)

func _fracture_cell(seeds: Array[Vector3], index: int) -> Array:
    # Clip in a unit cube so even thin wall sections contain every seed.
    var faces: Array = []
    for axis: Vector3 in [Vector3.RIGHT,Vector3.UP,Vector3.BACK]:
        var tangent := Vector3.UP if axis != Vector3.UP else Vector3.RIGHT
        var across := axis.cross(tangent)
        for side in [-1,1]:
            var face: Array[Vector3] = []
            for uv in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
                face.append((axis*side+tangent*uv.x+across*uv.y)*.5)
            faces.append(face)
    for j in seeds.size():
        if j == index: continue
        var normal: Vector3 = seeds[j]-seeds[index]
        var limit := (seeds[j].length_squared()-seeds[index].length_squared())*.5
        var next: Array = []
        var cap: Array[Vector3] = []
        for face in faces:
            var clipped: Array[Vector3] = []
            for k in face.size():
                var a: Vector3 = face[k]; var b: Vector3 = face[(k+1)%face.size()]
                var da := normal.dot(a)-limit; var db := normal.dot(b)-limit
                if da <= 0: clipped.append(a)
                if (da < 0 and db > 0) or (da > 0 and db < 0):
                    var p := a.lerp(b,da/(da-db)); clipped.append(p); cap.append(p)
            if clipped.size() >= 3: next.append(clipped)
        if cap.size() >= 3:
            var mid := Vector3.ZERO
            for p in cap: mid += p
            mid /= cap.size()
            var axis := normal.normalized(); var u := axis.cross(Vector3.UP).normalized()
            if u.length_squared() < .01: u = axis.cross(Vector3.RIGHT).normalized()
            cap.sort_custom(func(a: Vector3,b: Vector3): return atan2((a-mid).dot(u.cross(axis)),(a-mid).dot(u)) < atan2((b-mid).dot(u.cross(axis)),(b-mid).dot(u)))
            next.append(cap)
        faces = next
    return faces

func _chunk_poly(center: Vector3, faces: Array, points: PackedVector3Array,
        bounds: Vector3, velocity: Vector3, color: Color) -> void:
    if rubble.size() >= MAX_DEBRIS:
        rubble.pop_front().queue_free()
    var pivot := Vector3.ZERO
    for p in points:
        pivot += p
    pivot /= points.size()
    for i in points.size():
        points[i] = (points[i]-pivot)*.96
    var body := RigidBody3D.new()
    body.collision_layer = 2
    body.collision_mask = 3
    var shape := ConvexPolygonShape3D.new()
    shape.points = points
    var collision := CollisionShape3D.new()
    collision.shape = shape
    body.add_child(collision)
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    for face in faces:
        var a: Vector3 = (face[0]*bounds-pivot)*.96
        for i in range(1,face.size()-1):
            var b: Vector3 = (face[i]*bounds-pivot)*.96
            var c: Vector3 = (face[i+1]*bounds-pivot)*.96
            var normal := (c-a).cross(b-a).normalized()
            if normal.is_zero_approx():
                continue
            var reverse := normal.dot(a)<0
            surface.set_normal(-normal if reverse else normal)
            surface.add_vertex(a)
            surface.add_vertex(c if reverse else b)
            surface.add_vertex(b if reverse else c)
    var mesh := MeshInstance3D.new()
    mesh.mesh = surface.commit()
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    mesh.material_override = material
    body.add_child(mesh)
    body.position = center+pivot
    add_child(body)
    body.linear_velocity = velocity
    body.angular_velocity = velocity.cross(Vector3.UP)*2
    rubble.append(body)

func knock_down(actor: Node3D, direction: Vector3) -> void:
    var body := RigidBody3D.new()
    var shape := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.height = 1.8
    capsule.radius = .34
    shape.shape = capsule
    body.add_child(shape)
    body.collision_layer = 2
    body.collision_mask = 3
    add_child(body)
    body.global_position = actor.global_position + Vector3.UP*.94
    for part in actor.get_children():
        part.reparent(body,true)
    actor.hide()
    body.linear_velocity = direction*5 + Vector3.UP*3
    body.angular_velocity = Vector3.UP.cross(direction)*6

func scar(at: Vector3) -> void:
    var mark := Decal.new()
    var gradient := Gradient.new()
    gradient.colors = PackedColorArray([Color("341a19da"),Color("62361b00")])
    var pattern := GradientTexture2D.new()
    pattern.gradient = gradient
    pattern.fill = GradientTexture2D.FILL_RADIAL
    pattern.fill_from = Vector2(.5,.5)
    pattern.fill_to = Vector2(.99,.5)
    mark.texture_albedo = pattern
    mark.position = at
    mark.size = Vector3(2.4,2,2.4)
    add_child(mark)
    var fade := create_tween()
    fade.tween_interval(8)
    fade.tween_property(mark,"modulate:a",0.0,2)
    fade.tween_callback(mark.queue_free)
