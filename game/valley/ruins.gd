extends Node3D

func build(height: Callable) -> void:
    # Broken sanctuary colonnade above the south bend.
    var stone := StandardMaterial3D.new()
    stone.albedo_color = Color("cfc4a5")
    for i in 9:
        var a := float(i) * 0.47
        var x := 38.0 + 8.0 * cos(a)
        var z := 51.0 + 8.0 * sin(a)
        var y: float = height.call(x,z)
        var top: float = y + [2.4,5.6,6.0,1.9,3.8,5.2,6.4,3.0,1.3][i]
        for tier in 3:
            var piece := MeshInstance3D.new()
            var column := CylinderMesh.new()
            column.radial_segments = 10
            column.top_radius = 0.44 if tier == 1 else 0.92
            column.bottom_radius = column.top_radius + 0.08
            column.height = top-y if tier == 1 else 0.42
            piece.mesh = column
            piece.material_override = stone
            piece.position = Vector3(x, [y,(y+top)/2.0,top][tier],z)
            add_child(piece)
