extends RefCounted
## Each broken oak updates only its own instance slots.

# Flora registers the basal trunk and roots separately, followed by the crown wood.
const STUMP_SLOTS := [0, 2, 3, 4, 5]
const LOOSE_BRANCHES := [9, 15, 21]

class TimberBody extends RigidBody3D:
    var meshes: Array[MultiMesh] = []
    var slots: Array[int] = []
    var offsets: Array[Transform3D] = []
    var impact_height := 0.0
    var land: Callable
    var opening_impulse: Vector3
    var impulse_offset: Vector3
    var opening_torque: Vector3

    func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
        # The solver has the compound shape's mass and inertia on its first step.
        if not opening_impulse.is_zero_approx():
            state.apply_impulse(opening_impulse, impulse_offset)
            state.apply_torque_impulse(opening_torque)
            opening_impulse = Vector3.ZERO
        var parent := get_parent() as Node3D
        var transform := parent.global_transform.affine_inverse() * state.transform
        for i in slots.size():
            meshes[i].set_instance_transform(slots[i], transform * offsets[i])

        if not land.is_valid():
            return
        for i in state.get_contact_count():
            var ground := state.get_contact_collider_object(i) as StaticBody3D
            if ground == null or not ground.get_collision_layer_value(1):
                continue
            var point := state.get_contact_collider_position(i)
            # Ignore the cut end touching down while the crown is still in the air.
            var local_point := state.transform.affine_inverse() * point
            if local_point.y > impact_height and state.get_contact_impulse(i).length() > mass * 0.15:
                land.call_deferred(point)
                land = Callable()
                break

var root: Vector3
var size: float
var destroyed := false
var _meshes: Array[MultiMesh] = []
var _slots: Array[int] = []
var _rest: Array[Transform3D] = []
var _contact: Vector3

func _init(base: Vector3, scale_factor: float) -> void:
    root = base
    size = scale_factor
    _contact = base

func register(batch: MultiMesh, index: int, transform: Transform3D) -> void:
    _meshes.append(batch)
    _slots.append(index)
    _rest.append(transform)

func landing_point() -> Vector3:
    return _contact

func fell(parent: Node3D, impact: Vector3, impulse: Vector3, contact: Callable) -> void:
    if destroyed or _rest.is_empty():
        return
    destroyed = true
    var cut := _rest[0].origin + _rest[0].basis.y * 0.5
    _show_fracture(parent, cut)

    var trunk := _make_body("Fallen oak", 10.0 * size ** 3)
    trunk.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
    trunk.center_of_mass = Vector3.UP * 2.6 * size
    trunk.max_contacts_reported = 32
    trunk.impact_height = 1.2 * size
    trunk.land = _landed.bind(contact)

    for i in _rest.size():
        if i not in STUMP_SLOTS and i not in LOOSE_BRANCHES:
            _attach(trunk, i, cut)
    trunk.position = cut
    trunk.opening_impulse = impulse
    trunk.impulse_offset = impact - parent.to_global(cut)
    parent.add_child(trunk)

    var branches: Array[TimberBody] = []
    for i in LOOSE_BRANCHES:
        if i >= _rest.size():
            continue
        var branch := _make_body("Broken branch", 0.65 * size ** 3)
        _attach(branch, i, _rest[i].origin)
        branch.position = _rest[i].origin
        parent.add_child(branch)
        # The pieces start overlapped at their joints. Keep those shapes from
        # launching each other apart before gravity can take over.
        branch.add_collision_exception_with(trunk)
        for sibling in branches:
            branch.add_collision_exception_with(sibling)
        branches.append(branch)
        var outward := parent.global_basis * (_rest[i].origin - cut)
        outward.y = 0.0
        branch.opening_impulse = impulse * 0.055 + outward.normalized() * branch.mass * 1.3
        branch.opening_torque = (parent.global_basis * _rest[i].basis.y).normalized().cross(impulse) * 0.04

func _landed(point: Vector3, contact: Callable) -> void:
    _contact = point
    if contact.is_valid():
        contact.call(point)

func _make_body(label: String, weight: float) -> TimberBody:
    var body := TimberBody.new()
    body.name = label
    body.mass = weight
    body.collision_layer = 2
    body.collision_mask = 3
    body.continuous_cd = true
    body.linear_damp = 0.22
    body.angular_damp = 0.55
    body.physics_material_override = PhysicsMaterial.new()
    body.physics_material_override.friction = 0.85
    return body

func _attach(body: TimberBody, i: int, origin: Vector3) -> void:
    var transform := _rest[i]
    transform.origin -= origin
    body.meshes.append(_meshes[i])
    body.slots.append(_slots[i])
    body.offsets.append(transform)

    var collision := CollisionShape3D.new()
    collision.position = transform.origin
    var wood := _meshes[i].mesh as CylinderMesh
    if wood:
        var points := PackedVector3Array()
        for side in wood.radial_segments:
            var angle := TAU * float(side) / wood.radial_segments
            var ring := Vector3(cos(angle), 0.0, sin(angle))
            points.append(transform.basis * (ring * wood.bottom_radius + Vector3.DOWN * wood.height * 0.5))
            points.append(transform.basis * (ring * wood.top_radius + Vector3.UP * wood.height * 0.5))
        var hull := ConvexPolygonShape3D.new()
        hull.points = points
        collision.shape = hull
    else:
        # The loose outer leaves compress around the denser center of the crown.
        var crown := SphereShape3D.new()
        crown.radius = transform.basis.get_scale().length() * 0.10
        collision.shape = crown
    body.add_child(collision)

func _show_fracture(parent: Node3D, pivot: Vector3) -> void:
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in 10:
        var angle := TAU * float(i) / 10.0
        var next_angle := TAU * float(i + 1) / 10.0
        var a := Vector3(cos(angle) * 0.41, 0.025 + 0.34 * float(i % 3) / 2.0, sin(angle) * 0.41)
        var b := Vector3(cos(next_angle) * 0.41, 0.025 + 0.34 * float(((i + 1) % 10) % 3) / 2.0, sin(next_angle) * 0.41)
        surface.set_color(Color("#b88049").lerp(Color("#eed4a0"), float((i * 7) % 10) / 9.0))
        surface.add_vertex(a * size)
        surface.add_vertex(b * size)
        surface.add_vertex(Vector3.UP * 0.10 * size)
        surface.add_vertex(Vector3(a.x, -0.02, a.z) * size)
        surface.add_vertex(b * size)
        surface.add_vertex(a * size)
        surface.add_vertex(Vector3(a.x, -0.02, a.z) * size)
        surface.add_vertex(Vector3(b.x, -0.02, b.z) * size)
        surface.add_vertex(b * size)
    surface.generate_normals()
    var material := StandardMaterial3D.new()
    material.vertex_color_use_as_albedo = true
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    var break_mesh := MeshInstance3D.new()
    break_mesh.mesh = surface.commit()
    break_mesh.material_override = material
    break_mesh.position = pivot
    parent.add_child(break_mesh)
