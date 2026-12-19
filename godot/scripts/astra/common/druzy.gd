## Late sugar on a few of the old growth faces. Grains start below the
## plane they grew on. Tilt, spacing and termination vary within a patch.
extends RefCounted

const Facets := preload("res://scripts/astra/common/facets.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const KIND := 6
const VIEW := Vector3(0,0.215,1)

var rng := RandomNumberGenerator.new()
var field := FastNoiseLite.new()
var style: Dictionary
var grains: Batch
var occupied: Callable
var visible: Callable
var pin := []
var best := -INF
var protected := PackedVector3Array()
var coverage := 0
var durable := 0

func _init(seed_v: int, output: Batch, gems: Array[Facets], windows: Dictionary,
        settings: Dictionary, reserved: Callable, front: Callable) -> void:
    style = settings
    grains = output
    occupied = reserved
    visible = front
    rng.seed = seed_v ^ 0x75d368c6
    field.seed = rng.randi_range(-10000000,10000000)
    field.frequency = _f(2.4,4.0)
    field.fractal_octaves = 3
    for key in windows:
        var anchor: Vector3 = windows[key]
        protected.append(anchor)
        if key=="enhydro":
            var span := 0.26*gems[0].radius
            for j in range(-2,3):
                var p := anchor+Vector3.RIGHT*(0.5*span*j)
                protected.append(p+Vector3.UP*span*0.39)
                protected.append(p-Vector3.UP*span*0.34)
    for i in gems.size():
        var gem := gems[i]
        if i>0 and coverage>=85 and durable>=35 and (gem.radius<0.24 or rng.randf()<0.45):
            continue
        _coat(gem,3 if i==0 else 1)
        if coverage>550 and durable>=35:
            break

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func _coat(gem: Facets, count: int) -> void:
    var faces: Array[Vector2] = []
    for i in gem.intact:
        var poly := gem.growth_faces[i]
        if poly.size()<3:
            continue
        var n := gem.frame*gem.planes[i].normal
        if n.y<style.slope or VIEW.dot(n)<style.front:
            continue
        var area := 0.0
        for j in range(2,poly.size()):
            area += (poly[j-1]-poly[0]).cross(poly[j]-poly[0]).length()*0.5
        var view := maxf(0.0,n.dot(VIEW))
        var weight := area*(0.12+maxf(0.0,style.front)+0.88*n.y)*(0.27+view)*_f(0.89,1.22)
        faces.append(Vector2(weight,i))
    faces.sort()
    var start := coverage
    for j in faces.size():
        if j>=count and coverage>start+12 and durable>=35:
            break
        _patch(gem,int(faces[-1-j].y),mini(2,j))
        if coverage>=1250 and durable>=35: break

func _patch(gem: Facets, index: int, rank: int) -> void:
    var poly := gem.growth_faces[index]
    var n := gem.frame*gem.planes[index].normal
    var u := n.cross(Vector3.RIGHT if absf(n.x)<0.88 else Vector3.UP).normalized()
    u = u.rotated(n,_f(-1.6,1.6))
    var v := n.cross(u)
    var mid := Vector3.ZERO
    for p in poly:
        mid += p
    mid /= float(poly.size())
    var outline := PackedVector2Array()
    var bounds := Rect2()
    for p in poly:
        var d := gem.frame*((p-mid)*gem.radius*0.924)
        var xy := Vector2(u.dot(d),v.dot(d))
        outline.append(xy)
        bounds = bounds.expand(xy)
    var base := gem.center+gem.frame*mid*gem.radius
    var gap := clampf(0.034*gem.radius,0.015,0.029)
    var rows := ceili(bounds.size.y/gap)
    var columns := ceili(bounds.size.x/gap)
    var offset := Vector2.from_angle(_f(-PI,PI))*0.15
    for j in rows:
        for i in columns:
            var q := bounds.position+gap*Vector2(i+0.25+0.5*(j%2)+_f(-0.31,0.31),j+_f(0.14,0.84))
            if not Geometry2D.is_point_in_polygon(q,outline):
                continue
            var point := base+q.x*u+q.y*v
            var rim := (q/bounds.size-offset).length()
            var growth: float = field.get_noise_3dv(point)+style.density+0.31-0.49*rim-0.105*rank
            if rng.randf()>smoothstep(-0.42,0.29,growth):
                continue
            var r: float = style.scale*gap*_f(0.21,0.67)*(1.0+0.41*growth)
            if occupied.call(point,2.7*r):
                continue
            var clear := true
            for tag in protected:
                if (point-tag).cross(VIEW).length()<0.036+2.35*r:
                    clear = false
                    break
            if not clear or not visible.call(point+n*r):
                continue
            var along := u.rotated(n,_f(-PI,PI))
            var axis := n.rotated(along,_f(-0.62,0.62))
            var local := gem.frame.transposed()*(point-gem.center)/gem.radius
            var margin := -0.38*r/gem.radius
            var safe := true
            for plane in gem.deepest:
                if plane.distance_to(local)>margin:
                    safe = false
                    break
            if safe:
                durable += 1
            var attached := true
            for cut in range(gem.aged,gem.planes.size()):
                if gem.planes[cut].distance_to(local)>margin:
                    attached = false
                    break
            _grain(point,axis,along,r,attached)
            if coverage>=1250 and durable>=35: return

func _grain(p: Vector3, n: Vector3, u: Vector3, r: float, attached: bool) -> void:
    var batch := grains
    var value := _f(0.19,1.0)
    var tone := Color(value,rng.randf(),rng.randf())
    var top := p+n*(r*_f(0.33,1.28))
    var tip := top+n*r*_f(0.56,1.22)+u*r*_f(-0.31,0.31)
    var bottom := p-n*r*0.94
    var upper := PackedVector3Array()
    var lower := PackedVector3Array()
    for i in 6:
        var rad := u.rotated(n,(i+_f(-0.087,0.087))*TAU/6.0)*r*_f(0.81,1.12)
        upper.append(top+rad+n*r*_f(-0.15,0.15))
        lower.append(bottom+rad*0.87)
    # Consume the same random draws whether or not this grain survived.
    coverage += 1
    if not attached:
        return
    var prism := Vector2(KIND,0.58)
    var cap := Vector2(KIND,1.0)
    var foot := Vector2(KIND,0.22)
    for i in 6:
        var a := upper[i-1]
        var b := upper[i]
        var side := (b-a).cross(n)
        batch.triangle(a,b,lower[i],side,tone,prism)
        batch.triangle(a,lower[i],lower[i-1],side,tone,prism)
        batch.triangle(bottom,lower[i],lower[i-1],-n,tone,foot)
        batch.triangle(a,b,tip,n,tone,cap)
        var outward := batch.normals[-1]
        var anchor := (a+b+tip)/3.0
        var facing := outward.dot(VIEW)
        var score := anchor.dot(VIEW)+0.37*anchor.y+r*3.0+0.12*facing
        if facing>0.29 and score>best:
            best = score
            pin = [anchor,outward]
