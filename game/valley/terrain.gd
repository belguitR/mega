extends RefCounted

const KEEP := Vector2(0, -87)
var noise := FastNoiseLite.new()

func _init(world_seed: int) -> void:
    noise.seed = world_seed
    noise.frequency = 0.012
    noise.fractal_octaves = 4
    noise.fractal_gain = 0.44

static func channel(x: float) -> float:
    return smoothstep(7.0, 62.0, absf(x)) * (sin(x * 0.037) * 13.0 + sin(x * 0.081) * 4.0)

func height(x: float, z: float) -> float:
    var p := Vector2(x, z)
    var d := absf(z - channel(x))
    var shore := -4.0 + 5.2 * smoothstep(9.0, 20.0, d)
    if d < 20.0:
        return shore
    var slope := noise.get_noise_2d(x, z)
    var hills := 8.0 + 11.0 * slope + 7.0 * noise.get_noise_2d(x * 0.47, z * 0.47)
    var ground := lerpf(shore, maxf(2.0, hills), smoothstep(20.0, 54.0, d))
    var road := 5.0 + 5.0 * smoothstep(28.0, 60.0, -z) + 4.0 * smoothstep(27.0, 70.0, z)
    var approach := smoothstep(19.0, 27.0, d) * (1.0 - smoothstep(5.0, 22.0, absf(x)))
    ground = lerpf(ground, road, approach * (1.0 - smoothstep(100.0, 135.0, absf(z))))
    ground = lerpf(10.0, ground, smoothstep(29.0, 46.0, p.distance_to(KEEP)))
    var ridge := smoothstep(128.0, 295.0, p.length())
    var peaks := absf(noise.get_noise_2d(x * 0.61, z * 0.61))
    return ground + ridge * (28.0 + peaks * 115.0 + slope * 25.0) * smoothstep(20.0, 78.0, d)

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
            points[k] = Vector3(grid[i], height(grid[i], grid[j]), grid[j])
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
