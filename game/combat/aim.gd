extends RefCounted
## Intersect the cursor ray with the NPC, oak trunks and crowns, stopping at ground.
const RANGE := 62.0
const Oak := preload("res://combat/oak.gd")
var point: Vector3
var oak: Oak
var npc := false

func pick(origin: Vector3, ray: Vector3, height: Callable, trees: Array, target: Node3D) -> void:
    point = origin + ray*RANGE
    oak = null
    npc = false
    if target.visible:
        for lift in [.47,1.04,1.55]:
            _probe(origin,ray,target.position+Vector3.UP*lift,.53,null)
    for tree: Oak in trees:
        if tree.destroyed or origin.distance_squared_to(tree.root) > 4900:
            continue
        for lift in [.4,1.3,2.2,3.1,4.0]:
            _probe(origin,ray,tree.root+Vector3.UP*lift*tree.size,.72*tree.size,tree)
        _probe(origin,ray,tree.root+Vector3.UP*6.6*tree.size,3.8*tree.size,tree)
    for step in range(1,int(point.distance_to(origin)*3.0)):
        var p := origin + ray * (step/3.0)
        if p.y < height.call(p.x,p.z):
            oak = null
            npc = false
            point = p
            break

func _probe(origin: Vector3, ray: Vector3, center: Vector3, radius: float, tree: Oak) -> void:
    var hit = Geometry3D.segment_intersects_sphere(origin,origin+ray*RANGE,center,radius)
    if not hit.is_empty() and hit[0].distance_squared_to(origin)<point.distance_squared_to(origin):
        point = hit[0]
        oak = tree
        npc = tree == null
