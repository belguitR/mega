extends Node3D
## Short, disjoint trips from the riverside road to each fruit stand.
const Resident := preload("res://valley/resident.gd")
const DEPARTURES := [Vector2(-1.6,28),Vector2(-1.75,45.9),Vector2(-1.5,47.5),Vector2(-1.95,66)]
const STARTS := [.71,.28,.05,.97]
var heads: Array[MeshInstance3D] = []
var vendors: Array[Resident] = []
var shoppers: Array[Resident] = []
var player: Node3D
var elapsed := 0.0
var height: Callable

func build(terrain: Callable) -> void:
    height = terrain
    var face := Resident.bare_head()
    for i in 4:
        var z := 32.0+10*i
        var stall := z+(2.02 if i%2==0 else -2.02)
        var vendor := Resident.new()
        add_child(vendor)
        vendor.dress(i,face)
        vendor.position = Vector3(-5.53,height.call(-10,z),stall)
        vendor.rotation.y = -PI/2
        heads.append(vendor.head)
        vendors.append(vendor)
        var lantern := OmniLight3D.new()
        lantern.position = Vector3(.35,1.67,-.78)
        lantern.omni_range = 2.45
        lantern.light_color = Color("ffdea3")
        lantern.light_energy = 1.15
        vendor.add_child(lantern)

        var shopper := Resident.new()
        shoppers.append(shopper)
        add_child(shopper)
        shopper.dress(i+4,face)
        shopper.road = DEPARTURES[i]
        shopper.counter = Vector2(-3.48,stall)
        var point := shopper.road.lerp(shopper.counter,STARTS[i])
        shopper.position = _ground(point.x,point.y)
        shopper.rotation.y = point.direction_to(shopper.counter).angle_to(Vector2.UP)
    _process(0.)

func _ground(x: float, z: float) -> Vector3:
    return Vector3(x,height.call(x,z),z)

func _process(delta: float) -> void:
    elapsed += delta
    var visitor := player.position if is_instance_valid(player) else Vector3(0,0,-100)
    for i in shoppers.size():
        var shopper := shoppers[i]
        var vendor := vendors[i]
        var time := elapsed+i*2.7
        shopper.visit(delta,_ground,visitor)
        shopper.pose(time,delta,visitor,0.)
        var customer := shopper.position if shopper.position.distance_to(vendor.position)<3.1 else visitor
        var gesture := .24+.13*sin(time*3.1) if shopper.browsing else 0.
        vendor.pose(time+1.3,delta,customer,gesture)
