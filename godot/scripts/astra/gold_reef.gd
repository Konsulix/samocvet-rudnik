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
        var extent := _f(0.31,0.63)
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
        if j%2==0:
            # Fracture relay. An oblique crack changes direction when
            # it meets a second cleavage and pinches into fine gold.
            var v := Vector2(dir.x+hand*0.71,0.24*dir.y).normalized()
            var tail := PackedVector2Array()
            var widths := PackedFloat32Array()
            for k in 9:
                var q := stringer[5]+v*(k*0.034)+dir*_f(-0.013,0.011)
                tail.append(q)
                widths.append(radii[5]*(1.0-k*0.1)*_f(0.43,0.96))
            _fill(tail,widths,false)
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

    _reverse_face()

# This fracture runs right through the host. Locate the exit iteratively
# because the heel is stepped and the vein is inclined inside the slab.
# Small isolated flakes here keep the reverse different from the lode face.
func _reverse_face() -> void:
    var n_marks := bed.footmarks.size()
    var axis := bed.frame.y*(3.0*Lode.SCALE)
    var strike := bed.frame.x+bed.frame.z*bed.fault
    var clusters := rng.randi_range(3,6)
    for i in clusters:
        var anchor := ((i+_f(0.23,0.78))/clusters-0.5)*1.62*bed.width
        var shear := _f(-0.15,0.13)
        var bearing := _f(-0.61,0.58)
        var radius := _f(0.047,0.11)
        for j in rng.randi_range(5,11):
            var x := anchor+_f(-0.144,0.141)
            var z := bed.fault*x-0.056*sin(5.6*x+bed.phase)+shear
            z += bearing*(x-anchor)+_f(-0.057,0.059)
            var h := -bed.height
            var hit := {}
            for k in 3:
                var ray := bed.frame*Vector3(x,0,z-0.46*h)*Lode.SCALE
                hit = bed.skin.intersect_segment(ray-axis,ray+axis)
                if hit.is_empty(): break
                h = bed.frame.y.dot(hit.position)/Lode.SCALE
            if hit.is_empty() or h>-0.15: continue
            var p: Vector3 = hit.position/Lode.SCALE
            var n: Vector3 = hit.normal
            if n.dot(bed.frame.y)>0: n = -n
            var tangent := strike.slide(n).normalized()
            if tangent.length_squared()<0.9: continue
            var basis := Basis(tangent,n,tangent.cross(n)).rotated(n,bearing+_f(-0.29,0.27))
            var r := radius*_f(0.27,1.14)
            var size := Vector3(_f(0.95,1.68),_f(0.27,0.64),_f(0.51,0.93))*r
            if j%3==0:
                smith.bud(p,basis,size,0.61)
            else:
                smith.clot(p,basis,size,0.74)
    # This map belongs to the front alone. The 3D field handles the back.
    bed.footmarks.resize(n_marks)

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
            var basis := plane.rotated(plane.x,_f(-0.42,0.41))
            var size := Vector3(_f(0.91,1.71),_f(0.61,1.27),_f(0.68,1.31))*r
            var lift := smoothstep(0.53,0.94,i/float(pts.size()))
            size *= Vector3(0.93,0.41+0.44*lift,0.63+0.24*lift)
            site -= bed.frame.y*r*0.15*(1.0-lift)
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
            var s := Vector3(_f(0.7,1.81),_f(0.51,1.37),_f(0.77,1.98))*r
            if main:
                var crystal := plane.rotated(plane.y,0.57*sin(1.6*i+bed.phase))
                smith.bud(site,crystal,s*Vector3(1.07,0.46,0.68),0.43)
            else:
                smith.clot(site,plane,s*Vector3(0.95,0.76,1.01),0.65)
    if main:
        _inlay(pts,radii)
    else:
        smith.sweep(path,radii,bed.frame.y,0.65,_f(-0.55,0.45),0.66,9,0.23)

# Gold fills a broken, pinching fissure. Follow the actual quartz surface
# across its width, letting one edge vanish under the wall while the other
# breaks through. Each row is a closed cross-section with a buried keel.
func _inlay(pts: PackedVector2Array,radii: PackedFloat32Array) -> void:
    var noise := RandomNumberGenerator.new()
    noise.seed = rng.state
    var prev := PackedVector3Array()
    var normals := PackedVector3Array()
    var strike := bed.frame.x*hand
    var up := bed.frame.y
    var side := bed.frame.z
    var ends := PackedFloat32Array([-1.0,-0.89,-0.62,-0.27,0.0,0.31,0.63,0.91,1.0])
    for i in pts.size():
        var t := i/float(pts.size()-1)
        var r := radii[i]
        var p := pts[i]
        var cross_section := PackedVector3Array()
        var ns := PackedVector3Array()
        var swell := sin(21.3*t+bed.phase)+0.48*sin(33.54*t)
        var rise := 0.33+0.23*swell+0.18*t
        var dip := 0.37*sin(13.71*t+bed.phase)
        var left := 1.04+0.34*sin(17.5*t)+noise.randf_range(-0.28,0.29)
        var right := 0.88+0.45*cos(27.5*t)+noise.randf_range(-0.26,0.25)
        var heel := bed.point(p.x,p.y)
        var depth := 0.104+0.36*r
        var middle := heel-up*depth
        for u in ends:
            var z := (left if u<0.0 else right)*u*r
            var point := bed.point(p.x,p.y+z)
            var flat := 1.0-0.65*pow(absf(u),4.0)
            var h := r*(flat*rise+dip*u+noise.randf_range(-0.073,0.088))
            var lip := pow(absf(u),7.0)
            cross_section.append(point+up*(h-0.43*r*lip))
            var tangent := noise.randf_range(-0.21,0.19)
            ns.append((up+strike*tangent+side*(u*0.42-dip+3.1*u*lip)).normalized())
        for u: float in [1.0,0.0,-1.0]:
            var z := (left if u<0.0 else right)*u*r
            cross_section.append(middle+side*z*0.82)
            ns.append((-up+side*u).normalized())
        var shade := Color(noise.randf_range(0.39,0.68),0.94,0.0)
        if i>0:
            smith.bridge(prev,cross_section,normals,ns,shade,0.42)
        if i==0 or i==pts.size()-1:
            var end_normal := strike*(-1.0 if i==0 else 1.0)
            for j in cross_section.size():
                smith.facet(cross_section[j-1],cross_section[j],heel-up*(0.37*depth),
                        end_normal,end_normal,end_normal,shade)
        bed.shade(heel,r*0.57)
        prev = cross_section
        normals = ns
