extends RefCounted
## Keep instancing intact. A hit only changes the slots owned by this oak.
var root: Vector3
var size: float
var destroyed := false
var _meshes: Array[MultiMesh] = []
var _slots: Array[int] = []
var _rest: Array[Transform3D] = []

func _init(base: Vector3, scale_factor: float) -> void:
    root = base
    size = scale_factor

func register(batch: MultiMesh, index: int, transform: Transform3D) -> void:
    _meshes.append(batch)
    _slots.append(index)
    _rest.append(transform)

func collapse(center: Vector3, progress: float) -> void:
    for i in _slots.size():
        var t := _rest[i]
        var phase := clampf(progress * 1.35 - float(i % 7) * .05, 0, 1)
        var spin := Basis(Vector3.UP, phase * (1.4 + (i % 5) * .5))
        t.origin = center + spin * (t.origin-center) * (1.0-phase)
        t.origin.y += sin(phase*PI)*size*1.6
        t.basis = (spin*t.basis).scaled(Vector3.ONE * maxf(.0001,1.0-phase))
        _meshes[i].set_instance_transform(_slots[i], t)
