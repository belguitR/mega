extends RefCounted

const RELIEF := preload("res://assets/vale/relief.res")

static func channel(x: float) -> float:
    return smoothstep(7.0, 62.0, absf(x)) * (sin(x * 0.037) * 13.0 + sin(x * 0.081) * 4.0)

# Map the 1 m playable grid and 4 m skyline to the same baked height field.
func sample_axis(value: float) -> float:
    return clampf(192 + signf(value)*(minf(absf(value),128)+maxf(0,absf(value)-128)*.25),0,384)

func height(x: float, z: float) -> float:
    var u := sample_axis(x)
    var v := sample_axis(z)
    var i := mini(383,int(u))
    var j := mini(383,int(v))
    var a := RELIEF.get_pixel(i,j).r
    var b := RELIEF.get_pixel(i+1,j+1).r
    u -= i
    v -= j
    if u>v:
        return (1-u)*a + (u-v)*RELIEF.get_pixel(i+1,j).r + v*b
    return (1-v)*a + (v-u)*RELIEF.get_pixel(i,j+1).r + u*b

# Nested spacing preserves one shared vertex at every boundary.
func mesh() -> ArrayMesh:
    var grid := PackedFloat32Array()
    for i in range(-192, 193):
        var n := absi(i)
        grid.append(signi(i) * (n if n < 128 else 128 + (n - 128) * 4))
    var width := grid.size()
    var points := PackedVector3Array()
    var normals := PackedVector3Array()
    var indices := PackedInt32Array()
    points.resize(width * width)
    normals.resize(points.size())
    for j in width:
        for i in width:
            var k := i + j * width
            points[k] = Vector3(grid[i], RELIEF.get_pixel(i,j).r, grid[j])
            if i > 0 and j > 0:
                indices.append_array(PackedInt32Array([k-width-1,k-width,k,k-width-1,k,k-1]))
    for j in width:
        for i in width:
            var k := i + j * width
            var across := points[mini(k+1, j*width+width-1)] - points[maxi(k-1, j*width)]
            var along := points[mini(k+width, points.size()-1)] - points[maxi(k-width, 0)]
            normals[k] = along.cross(across).normalized()
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = points
    arrays[Mesh.ARRAY_NORMAL] = normals
    arrays[Mesh.ARRAY_INDEX] = indices
    var result := ArrayMesh.new()
    result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    return result
