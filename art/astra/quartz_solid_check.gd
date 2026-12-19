## Headless unit test for the common mesh / optics half-spaces.
extends SceneTree

const Point := preload("res://scripts/astra/quartz_point.gd")
const Batch := preload("res://scripts/astra/batch.gd")
var failures := 0
var worst := 0.0
var index := 0

func check(ok: bool, message: String) -> void:
    if not ok:
        if failures < 10: print("FAIL ",index," ",message)
        failures += 1

func solid(p: Point) -> void:
    var edges := {}
    for poly in p.faces:
        for i in poly.size():
            var a := poly[i-1]
            var b := poly[i]
            var key := [b,a] if a<b else [a,b]
            edges[key] = edges.get(key,0)+1
            for plane in p.bounds:
                var d := a.dot(Vector3(plane.x,plane.y,plane.z))-plane.w
                if d>worst and d>0.00002: print("OUT ",index," ",d," ",a," ",plane," ",p.widths," ",p.crown," ", p.height)
                worst = maxf(worst,d)
    for count: int in edges.values(): check(count==2,"raw boundary")
    var batch := Batch.new()
    p.emit(batch,0)
    var vertices := batch.positions
    var ids := {}
    check(batch.volume()>0.0,"no volume")
    edges.clear()
    for i in range(0,vertices.size(),3):
        var a := vertices[i+2]
        for j in 3:
            var b := vertices[i+j]
            check(b.is_finite() and batch.normals[i+j].is_normalized(),"normal")
            if not ids.has(a): ids[a] = ids.size()
            if not ids.has(b): ids[b] = ids.size()
            var edge := Vector2i(ids[b],ids[a])
            if edges.has(edge): edges.erase(edge)
            else: edges[Vector2i(edge.y,edge.x)] = true
            a = b
    if not edges.is_empty() and failures<3:
        print("SEAM ",edges.keys(),p.widths,p.crown)
    check(edges.is_empty(),"mesh seam "+str(edges.size()))
    var marker := p.anchor(0.65)
    check(marker[0].is_finite() and marker[1].is_normalized(),"pin")
    var root: Vector3 = p.frame.transposed()*(marker[0]-p.origin)/p.radius
    var best := -INF
    for plane in p.bounds:
        var n := Vector3(plane.x,plane.y,plane.z)
        best = maxf(best,(root.dot(n)-plane.w)/n.length())
    check(best>=-0.0001 and best<0.015,"anchor off boundary")

func _init() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 790112
    var samples := 1024
    for i in samples:
        index = i
        var axis := Vector3(rng.randf_range(-1,1),rng.randf(),rng.randf_range(-1,1))
        var size := rng.randf_range(0.06,0.6)
        var p := Point.new(rng,axis,axis,rng.randf()*TAU,rng.randf_range(3.0,9.0)*size,
            size,rng.randf(),i%3==0,rng.randf_range(0.63,1.08))
        solid(p)
    check(worst<0.00002,"clipped geometry escapes")
    print("SOLIDS ",samples,"  max plane error ",worst,"  failures ",failures)
    quit(1 if failures>0 else 0)
