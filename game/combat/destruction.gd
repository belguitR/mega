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
    for i in count:
        var offset := Vector3(sin(i*3.71), cos(i*1.5), sin(i*2.7+.3))
        _chunk(center + offset*bounds*.32, offset+direction*2.2+Vector3.UP*2.4,
            clampf(bounds.length()*.11,.12,.52),tint)

func _chunk(pos: Vector3, velocity: Vector3, scale_factor: float, color: Color) -> void:
    if rubble.size() >= MAX_DEBRIS:
        rubble.pop_front().queue_free()
    var body := RigidBody3D.new()
    body.collision_layer = 2
    body.collision_mask = 3
    var mesh := MeshInstance3D.new()
    var brick := BoxMesh.new()
    brick.size = Vector3(1,.67,.86)*scale_factor
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    brick.material = material
    mesh.mesh = brick
    var shape := CollisionShape3D.new()
    shape.shape = brick.create_convex_shape()
    body.add_child(shape)
    body.add_child(mesh)
    body.position = pos
    add_child(body)
    body.linear_velocity = velocity
    body.angular_velocity = velocity.rotated(Vector3.UP,1.3)*2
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
