extends SceneTree
## Offline terrain source. Rebuild only when the sanctuary layout changes.
var noise := FastNoiseLite.new()

func _initialize() -> void:
    noise.seed = 427
    noise.frequency = .012
    noise.fractal_octaves = 4
    noise.fractal_gain = .44
    var image := Image.create(385,385,false,Image.FORMAT_RF)
    for i in 385:
        for j in 385:
            var x := axis(i)
            var z := axis(j)
            image.set_pixel(i,j,Color(height(x,z),0,0))
    quit(ResourceSaver.save(image,"res://assets/vale/relief.res"))

func axis(i: int) -> int:
    var n := absi(i-192)
    return signi(i-192)*(n if n<128 else 128+(n-128)*4)

const KEEP := Vector2(0,-87)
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
    # Market terrace, gently graded into the existing bridge deck.
    var plot := smoothstep(-21,-14,x)*(1.-smoothstep(-5,0,x))*smoothstep(24,28,z)*(1.-smoothstep(66,75,z))
    ground = lerpf(ground,5.25+.064*(z-32),plot)
    # A cliff spur curls around the east side of the abbey above the falls.
    var cliff := smoothstep(13,25,x)*(1.-smoothstep(52,69,x))*smoothstep(-92,-60,z)
    var lip := -22.0 + 1.8*sin(x*.32)
    ground = lerpf(ground,22.0+slope*5.0+sin(x*.48),cliff*(1.-smoothstep(lip-4,lip,z)))
    var ridge := smoothstep(128.0, 295.0, p.length())
    if ridge == 0.0:
        return ground
    # Lower the skyline behind the palace and put the highest peaks out on its flanks.
    var saddle := smoothstep(25.0, 190.0, absf(x - z*0.12))
    var crest := 1.0 - absf(noise.get_noise_2d(x*0.48 + 110.0, z*0.47))
    var scree := noise.get_noise_2d(x*1.6,z*1.6)
    var relief := 12.0 + crest*crest*(35.0+saddle*61.0) + slope*29.0 + scree*10.0
    return ground + ridge * relief * smoothstep(20.0, 78.0, d)
