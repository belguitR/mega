extends Node3D
## Reuse the fitted head and garments without loading combat logic or weapons.
const MODEL := preload("res://assets/caster.glb")
const COLORS := ["23605e","8e412a","30465d","694059"]
var heads: Array[MeshInstance3D] = []
var elapsed := 0.0

func build(height: Callable) -> void:
    for index in 4:
        var z := 32.0+index*10
        var resident := Node3D.new()
        add_child(resident)
        resident.position = Vector3(-5.45,height.call(-10,z),z+(2.02 if index%2==0 else -2.02))
        resident.rotation.y = -PI/2
        resident.scale = Vector3.ONE*(1.04+index*.019)
        var model := MODEL.instantiate()
        var coat := StandardMaterial3D.new()
        coat.albedo_color = Color(COLORS[index])
        coat.roughness = .92
        for part in model.get_children():
            if part.name not in ["Portrait","Visage","Locks","Sleeve","Bracer"]:
                continue
            part.owner = null
            model.remove_child(part)
            resident.add_child(part)
            part.visibility_range_end = 42
            for slot in part.mesh.get_surface_count():
                var mat: Material = part.mesh.surface_get_material(slot)
                if mat and mat.resource_name in ["Midnight silk","Aubergine folds"]:
                    part.set_surface_override_material(slot,coat)
            if part.name == "Portrait":
                heads.append(part)
            if part.name in ["Sleeve","Bracer"]:
                var upper: bool = part.name=="Sleeve"
                part.position = Vector3(.176,1.22,0) if upper else Vector3(.176,1.045,-.146)
                part.rotation.x = .69 if upper else 1.49
                var left = part.duplicate()
                left.position.x *= -1
                resident.add_child(left)
        var lantern := OmniLight3D.new()
        lantern.position = Vector3(.35,1.67,-.78)
        lantern.omni_range = 2.45
        lantern.light_color = Color("ffdea3")
        lantern.light_energy = 1.15
        resident.add_child(lantern)
        model.free()

func _process(delta: float) -> void:
    elapsed += delta
    for i in heads.size():
        var phase := elapsed+i*2.7
        heads[i].rotation.y = .36*sin(phase*.83)
        heads[i].rotation.x = -.12+.14*cos(phase*1.3)
        heads[i].set_blend_shape_value(0,1.0-smoothstep(.02,.11,absf(fposmod(phase,4.2)-1.9)))
