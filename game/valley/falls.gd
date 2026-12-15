extends Node3D
## Streams leave the surveyed cliff lip and fan out as they meet the channel.
func build(height: Callable) -> void:
    var water := SurfaceTool.new()
    water.begin(Mesh.PRIMITIVE_TRIANGLES)
    for stream: Vector2 in [Vector2(24,1.3),Vector2(28,4.8),Vector2(32,1.7),Vector2(42,3.8),Vector2(45,1.3)]:
        var start := stream.x
        var width := stream.y
        for row in 24:
            for col in 12:
                for corner: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]:
                    var uv := (Vector2(col,row)+corner)/Vector2(12,24)
                    var x := start + width*(uv.x-.5)
                    var lip := -26.0 + 1.8*sin(x*.32)
                    var top: float = height.call(x,lip-1)
                    var foot := preload("res://valley/terrain.gd").channel(x)-10
                    var t := uv.y
                    var z := lerpf(lip-1,foot,t)+sin(x*4)*.26
                    var y := maxf(lerpf(top,-1,t*t),height.call(x,z))+.14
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
