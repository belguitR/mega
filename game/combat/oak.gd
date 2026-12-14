extends RefCounted
## Keep instancing intact. A hit only changes the slots owned by this oak.
const IMPACT := 0.72
# Flora registers the basal trunk and roots separately, followed by the crown wood.
const STUMP_SLOTS := [0, 2, 3, 4, 5]
const LOOSE_BRANCHES := [9, 15, 21]

var root: Vector3
var size: float
var destroyed := false
var _meshes: Array[MultiMesh] = []
var _slots: Array[int] = []
var _rest: Array[Transform3D] = []
var _pivot: Vector3
var _break_offset: Vector3
var _axis: Vector3
var _angle := 0.0
var _landing_lift := 0.0
var _contact: Vector3
var _landed_branches: Dictionary[int, Transform3D] = {}
var _prepared := false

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

func fall(progress: float, away: Vector3, height: Callable) -> void:
    if _rest.is_empty():
        return
    if not _prepared:
        _prepare(away, height)

    var drop := clampf((progress - 0.07) / (IMPACT - 0.07), 0.0, 1.0)
    var settling := clampf((progress - IMPACT) / (1.0 - IMPACT), 0.0, 1.0)
    var recoil := sin(clampf(progress / 0.07, 0.0, 1.0) * PI) * 0.035
    var bounce := absf(sin(settling * TAU)) * pow(1.0 - settling, 2.0) * 0.11
    var rotation := Basis(_axis, _angle * pow(drop, 2.35) - recoil - bounce)

    for i in _slots.size():
        if i in STUMP_SLOTS:
            continue
        var transform := _tip(_rest[i], rotation, _landing_lift * pow(drop, 3.0))
        transform.origin += _break_offset * smoothstep(.44,1.0,drop)
        if settling > 0.0 and _landed_branches.has(i):
            var scatter := 1.0 - pow(1.0 - settling, 2.0)
            var landed: Transform3D = _landed_branches[i]
            var at_impact := _tip(_rest[i], Basis(_axis, _angle), _landing_lift)
            at_impact.origin += _break_offset
            transform = at_impact.interpolate_with(landed, scatter)
            transform.origin.y += sin(scatter * PI) * size * 0.95
        _meshes[i].set_instance_transform(_slots[i], transform)

func _prepare(away: Vector3, height: Callable) -> void:
    _prepared = true
    var direction := Vector3(away.x, 0.0, away.z).normalized()
    if direction.is_zero_approx():
        direction = Vector3.FORWARD
    _axis = Vector3.UP.cross(direction)
    _pivot = _rest[0].origin + _rest[0].basis.y * 0.5

    # Let the cut end slip off the stump as the weight of the crown takes over.
    _break_offset = direction * (1.55 * size)
    var butt := _pivot + _break_offset
    _break_offset.y = float(height.call(butt.x,butt.z)) + .52 * size - _pivot.y

    # Step through the fall until a woody limb or the yielding foliage meets the ground.
    var step := 0.035
    _angle = 1.0
    while _angle < 2.15:
        var support := _support(_angle, height)
        if support.w <= 0.0:
            var low := maxf(1.0, _angle - step)
            for refinement in 5:
                var middle := (low + _angle) * 0.5
                if _support(middle, height).w <= 0.0:
                    _angle = middle
                else:
                    low = middle
            break
        _angle += step
    var contact := _support(_angle, height)
    _contact = Vector3(contact.x, contact.y, contact.z)
    # On a steep uphill fall, the severed trunk rides onto the slope as it tips.
    _landing_lift = maxf(0.0, -contact.w)

    for i in LOOSE_BRANCHES:
        if i >= _rest.size():
            continue
        var branch := _tip(_rest[i], Basis(_axis, _angle), _landing_lift)
        branch.origin += _break_offset
        var outward := direction.rotated(Vector3.UP, float(i - 15) * 0.23)
        var at := branch.origin + outward * size * (1.4 + float(i % 5) * 0.24)
        var heading := (outward + _axis * 0.65).normalized()
        var align := Basis(Quaternion(branch.basis.y.normalized(), heading))
        var half_length := heading * branch.basis.y.length() * 0.5
        var start := at - half_length
        var end := at + half_length
        var grade := float(height.call(end.x, end.z)) - float(height.call(start.x, start.z))
        var slope := Basis(Quaternion(heading, (end - start + Vector3.UP * grade).normalized()))
        at.y = (float(height.call(end.x, end.z)) + float(height.call(start.x, start.z))) * 0.5
        at.y += branch.basis.x.length() * 0.82
        _landed_branches[i] = Transform3D(slope * align * branch.basis, at)

func _support(angle: float, height: Callable) -> Vector4:
    var rotation := Basis(_axis, angle)
    var best := Vector4(_pivot.x, _pivot.y, _pivot.z, INF)
    # Sample the low side of each attached limb and allow the foliage to compress at contact.
    for i in _rest.size():
        if i in STUMP_SLOTS or i in LOOSE_BRANCHES or i == 1:
            continue
        var limb := _tip(_rest[i], rotation)
        limb.origin += _break_offset
        if not (_meshes[i].mesh is CylinderMesh):
            var floor_y := float(height.call(limb.origin.x, limb.origin.z))
            var clearance := limb.origin.y + size * 0.24 - floor_y
            if clearance < best.w:
                best = Vector4(limb.origin.x, floor_y, limb.origin.z, clearance)
            continue
        var radial := Vector2(limb.basis.x.y, limb.basis.z.y).normalized()
        var bottom := -limb.basis.x * radial.x - limb.basis.z * radial.y
        for sign_y in [-0.5, 0.5]:
            var foot := limb.origin + limb.basis.y * float(sign_y)
            foot += bottom * (1.0 if sign_y < 0.0 else 0.53)
            var floor_y := float(height.call(foot.x, foot.z))
            var clearance := foot.y - floor_y
            if clearance < best.w:
                best = Vector4(foot.x, floor_y, foot.z, clearance)
    return best

func _tip(transform: Transform3D, rotation: Basis, lift: float = 0.0) -> Transform3D:
    var at := _pivot + rotation * (transform.origin - _pivot) + Vector3.UP * lift
    return Transform3D(rotation * transform.basis, at)

func show_fracture(parent: Node3D) -> void:
    if not _prepared:
        return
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
    break_mesh.position = _pivot
    parent.add_child(break_mesh)
