## Pyroclasts left where the enclosing lava pulled away from the grains.
## Take sites from welded vertices. Even at an overhang the anchor is
## always inside both the fragment and the main body.
extends RefCounted

const Group := preload("res://scripts/astra/hauyne_group.gd")
const Hull := preload("res://scripts/astra/alex_poly.gd")
const Batch := preload("res://scripts/astra/hauyne_mesh.gd")
const Host := preload("res://scripts/astra/hauyne_host.gd")

var rng := RandomNumberGenerator.new()
var body: Batch

func _init(sd: int, group: Group) -> void:
    rng.seed = sd ^ 0xf2253f
    var bed := group.bed
    body = bed.rock
    var covered := {}
    var budget := rng.randi_range(27,48)
    var limit := rng.randf_range(0.043,0.068)
    var scatter := rng.randf_range(0.062,0.17)
    for attempt in 2100:
        var k := rng.randi_range(0,bed.ranges.size()-1)
        if covered.has(k): continue
        var v := bed.ranges[k]
        var p := body.positions[v]
        var shade := body.traits[v]
        var upper := p.dot(bed.frame.y)/bed.extent.y
        if upper< -0.5 or (upper<0.28 and rng.randf()<0.56): continue
        var rim := shade.x<0.83
        if not rim and (rng.randf()>scatter or body.coords[v].x>0.32): continue
        var gap := INF
        for gem in group.stones:
            if p.distance_squared_to(gem.center)<2.6*gem.size*gem.size:
                gap = minf(gap,gem.clearance(p))
        if gap< -0.025 or (rim and gap>0.12 and rng.randf()<0.55): continue
        var side := body.normals[v]
        var size := rng.randf_range(0.44,1.0)*limit
        var count := rng.randi_range(2,6)
        var bearing := rng.randf_range(0,TAU)
        for j in count:
            var x := 0 if j==0 else rng.randi_range(-3,3)
            var y := 0 if j==0 else rng.randi_range(-2,2)
            var index := k+x+Host.WIDTH*y
            if index<0 or index>=bed.ranges.size() or covered.has(index): continue
            var point := bed.ranges[index]
            if p.distance_squared_to(body.positions[point])>0.016: continue
            covered[index] = true
            var radius := size if j==0 else size*rng.randf_range(0.28,0.75)
            _piece(point,side,radius,bearing)
        budget -= 1
        if budget==0: break

func _piece(i: int, normal: Vector3, r: float, bearing: float) -> void:
    var axis := (normal+body.normals[i]*0.64).normalized()
    var plane := Vector3.RIGHT if absf(axis.z)>0.88 else Vector3.BACK
    var x := axis.cross(plane).normalized()
    var frame := Basis(x,axis,x.cross(axis)).rotated(axis,bearing+rng.randf_range(-0.74,0.74))
    var size := r*Vector3(rng.randf_range(0.76,1.47),rng.randf_range(0.46,0.97),rng.randf_range(0.45,0.99))
    var base := body.positions[i]+axis*size.y*rng.randf_range(-0.28,0.29)
    var hull := Hull.new()
    var color := body.tint[i]
    var shade := body.traits[i]
    var u := rng.randf()
    var front := Vector2(1.0+u,body.coords[i].y)
    var offset := rng.randf_range(-0.38,0.38)
    for k in 5:
        var a := k*1.257+offset
        var n := Vector3(cos(a),rng.randf_range(0.12,1.24),sin(a))
        hull.cut(n,rng.randf_range(0.77,1.18))
    for j in hull.faces.size():
        var poly := hull.faces[j]
        if poly.is_empty(): continue
        var first := body.positions.size()
        var n := frame*(hull.planes[j].normal/size).normalized()
        for v in poly:
            var h := 0.5+0.5*v.y
            var paint := Color(clampf(color.r*(0.39+0.86*h),0.18,1.0),0.28*color.g+0.36*u,color.b,color.a)
            var exposure := shade.lerp(Vector2.ONE,h*0.65)
            body.point(base+frame*(size*v),n,front,exposure,paint)
        for k in range(2,poly.size()):
            body.tri(first,first+k-1,first+k)
