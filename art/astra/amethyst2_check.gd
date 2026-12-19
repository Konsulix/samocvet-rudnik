## Run headless, passing an absolute path to this script. No game code needed.
extends SceneTree

const Point := preload("res://scripts/astra/amethyst2_point.gd")
const Batch := preload("res://scripts/astra/batch.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
    if ok: return
    failures += 1
    if failures<12: printerr("CHECK ",message)

func planes() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 52843
    var worst := 0.0
    var scars := 0
    for i in 200:
        var size := rng.randf_range(0.048,0.44)
        var gem := Point.new(Vector3.ZERO,Vector3.UP,size,size*rng.randf_range(2.42,8.0),
                0,rng.randf(),rng,i%2==1)
        scars += gem.chips.size()
        var batch := Batch.new()
        gem.draw(batch,0)
        var maximum := -INF
        for p in gem.polygons:
            for v in p:
                for k in 6:
                    var side: float = Point.SIDES[k].dot(v)
                    var limit := gem.high+gem.delay*(k%2)
                    maximum = maxf(maximum,maxf(side-Point.A,v.y+Point.K*side-limit))
                    if gem.double_tip:
                        maximum = maxf(maximum,Point.K*side-v.y-gem.delay*(1-k%2))
                for cut in gem.chips:
                    maximum = maxf(maximum,cut.dot(Vector4(v.x,v.y,v.z,-1.0)))
        worst = maxf(worst,maximum)
        check(maximum<0.00002,"point %d escapes its optical hull by %.8f"%[i,maximum])
        check(batch.volume()>0.0, "empty point %d"%i)
        for j in range(0,batch.positions.size(),3):
            var a := batch.positions[j]
            var b := batch.positions[j+1]
            var c := batch.positions[j+2]
            check(batch.normals[j].is_normalized() and (c-a).cross(b-a).dot(batch.normals[j])>0.0,
                    "bad winding point %d, vertex %d"%[i,j])
    print("HULLS 200, cuts ",scars,", worst overshoot ",worst)

func _init() -> void:
    planes()
    print("FAILURES ",failures)
    quit(1 if failures>0 else 0)
