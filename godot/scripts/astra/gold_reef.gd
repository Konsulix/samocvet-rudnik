## An upturned quartz vein. A thick, broken seam of gold tapers into
## hairline stringers and grows out of the fracture at the upper end.
extends RefCounted

const Branches := preload("res://scripts/astra/gold_branches.gd")
const Lode := preload("res://scripts/astra/gold_lode.gd")
const Gold := preload("res://scripts/astra/gold_smith.gd")

var bed: Lode
var smith: Gold
var rng := RandomNumberGenerator.new()
var hand: float
var vein := PackedVector2Array()
var thick := PackedFloat32Array()

func _init(seed_v: int, cluster: Branches) -> void:
    rng.seed = seed_v ^ 0x699148ce
    bed = cluster.bed
    smith = cluster.smith
    hand = cluster.hand
    var a := _f(0.77,1.05)
    var length_v := a+_f(0.75,0.97)
    var count := 43
    var phase := _f(0.0,TAU)
    var scale_v := _f(0.112,0.144)
    for i in count:
        var t := i/float(count-1)
        var x := (t*length_v-a)*hand
        var z := bed.fault*x-0.056*sin(5.6*x+bed.phase)+0.069*sin(10.3*x+phase)
        z += 0.051*sin(17.3*x-phase)+_f(-0.027,0.027)
        var bulge := 0.9+0.29*sin(10.0*t+phase)+0.19*sin(33.0*t)
        var r := clampf(scale_v*bulge*_f(0.71,1.19)*(0.43+0.71*smoothstep(0.0,0.45,t)),0.042,0.176)
        vein.append(Vector2(x,z))
        thick.append(r)
    _fill(vein,thick,true)
    for j in rng.randi_range(7,11):
        var index := rng.randi_range(4,count-8)
        var start := vein[index]
        var extent := _f(0.28,0.57)
        var side := -1.0 if j%2==0 else 1.0
        var dir := Vector2(hand*_f(-0.89,0.44),side*_f(0.29,0.81)).normalized()
        var stringer := PackedVector2Array()
        var radii := PackedFloat32Array()
        for i in 12:
            var t := i/11.0
            var q := start+dir*extent*t
            q.y += 0.076*sin(4.0*t)*side+_f(-0.027,0.029)
            stringer.append(q)
            radii.append((1.0-0.76*t)*_f(0.31,0.55)*thick[index])
        _fill(stringer,radii,false)
    var core := vein[26]
    cluster.main = bed.point(core.x,core.y)
    var high := vein[-4]
    var top := bed.point(high.x,high.y)
    var up := (bed.frame.x*hand+bed.frame.y*0.55).normalized()
    cluster.tip = top+up*0.42
    var order := rng.randi_range(2,3)
    for i in order:
        var t := i/float(order-1)
        var f := up.rotated(bed.frame.y,t*1.25-0.61)
        cluster._shaft(top-0.041*up,f,bed.frame.y,_f(0.23,0.56),_f(0.066,0.124),1)

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _fill(pts: PackedVector2Array,radii: PackedFloat32Array,main: bool) -> void:
    var path := PackedVector3Array()
    var plane := bed.frame.rotated(bed.frame.y,_f(-0.29,0.31))
    for i in pts.size():
        var p := pts[i]
        var r := radii[i]
        var site := bed.point(p.x,p.y)
        path.append(site+bed.frame.y*r*_f(-0.46,0.14))
        if i%2==0 and main:
            var basis := plane.rotated(plane.x,_f(-0.64,0.34))
            var size := Vector3(_f(0.91,1.71),_f(0.61,1.27),_f(0.68,1.31))*r
            if i>18 and rng.randf()<0.31:
                smith.bud(site,basis,size,_f(0.23,0.73))
            else:
                smith.clot(site,basis,size,_f(0.39,0.85))
            for j in rng.randi_range(1,3):
                var point := bed.point(p.x+_f(-r,r),p.y+_f(-r,r))
                var q := basis.rotated(basis.z,_f(-0.51,0.61))
                if j==0:
                    smith.bud(point,q,size*_f(0.24,0.65),_f(0.43,0.83))
                else:
                    smith.clot(point,q,size*_f(0.37,0.74),_f(0.35,0.75))
        elif rng.randf()<0.45:
            smith.clot(site,plane,Vector3(_f(0.7,1.81),_f(0.51,1.37),_f(0.77,1.98))*r,0.65)
    smith.sweep(path,radii,bed.frame.y,0.81,_f(-0.55,0.45),0.66,9,0.23)
