## A single surface for the streak, including the saddles where the
## menisci meet and all the way around the openings between them.
extends RefCounted

const Cut := preload("res://scripts/astra/hematite_cut.gd")
## The thin forks need the finer vertical sampling. The longer, smooth
## menisci tolerate a wider grid spacing along the draw and in depth.
const X := 39
const Y := 67
const Z := 39
const ROW := X
const SLAB := X*Y
const SIZE := X*Y*Z
const MID := Vector3((X-1)*0.5,(Y-1)*0.5,(Z-1)*0.5)
var density := PackedFloat32Array()
var corners := PackedInt32Array()
var mean := PackedVector3Array()
var weight := PackedByteArray()
var active := PackedInt32Array()
var faces := PackedVector3Array()
var uv := PackedVector2Array()
var gauge := PackedFloat32Array()

func grow(cut: Cut, rng: RandomNumberGenerator, plane: Basis, size: Vector3) -> Vector3:
    density.resize(SIZE)
    density.fill(-0.25)
    var count := rng.randi_range(3,4)
    var slip := rng.randf_range(-0.17,0.17)
    var focus := Vector3.ZERO
    for i in count:
        var k := i/float(count-1)
        var y := (k-0.5)*1.31+rng.randf_range(-0.052,0.052)
        var z := rng.randf_range(0.13,0.48)
        var r := rng.randf_range(0.09,0.175)
        if i==(count>>1):
            r *= 1.18
            focus = plane*(Vector3(0,y,z+r)*size)
        var slope := slip+rng.randf_range(-0.13,0.14)
        _fillet(y,z,slope,r,rng.randf_range(0.13,0.23),rng.randf_range(-0.18,0.18))
        if i%2==0:
            var turn := -1.0 if i>0 else 1.0
            _fillet(y+turn*0.205,z*0.91,slope+turn*0.38,maxf(r*0.47,0.071),0.127,0.19)
    for i in 3:
        var y := (i-1)*0.43+rng.randf_range(-0.13,0.13)
        _fillet(y,rng.randf_range(-0.51,-0.23),slip+rng.randf_range(-0.23,0.23),
                rng.randf_range(0.081,0.166),0.17,rng.randf_range(-0.19,0.19))
    _net()
    _surface(cut,plane,size,rng)
    return focus

# Compact density kernels. At a cut bank the bands widen and pool
# together, while at the narrowest point the free surfaces draw apart.
func _fillet(y: float, z: float, slope: float, width: float, depth: float, bend: float) -> void:
    for i in range(2,X-2):
        var t := (i-MID.x)/MID.x
        var root := smoothstep(0.26,0.86,absf(t))
        var squeeze := 1.0-root*0.31
        var cy := MID.y*(1.0+(y+slope*t+0.036*sin(5.1*t+z*8.0))*squeeze)
        var cz := MID.z*(1.0+(z+bend*t+0.068*cos(4.0*t+7.0*y))*squeeze)
        var ry := MID.y*width*(1.0+root*2.15+0.18*sin(5.1*t+3.0*y))
        var rz := MID.z*depth*(1.0+root*1.63+0.14*sin(4.1*t+3.0*z))
        for k in range(maxi(2,floori(cz-rz)),mini(Z-2,ceili(cz+rz)+1)):
            var dz := (k-cz)/rz
            for j in range(maxi(2,floori(cy-ry)),mini(Y-2,ceili(cy+ry)+1)):
                var dy := (j-cy)/ry
                var w := 1.0-dy*dy-dz*dz
                if w>0.0: density[i+ROW*j+SLAB*k] += w*w

func _net() -> void:
    mean.resize(SIZE)
    weight.resize(SIZE)
    for k in range(1,Z-1):
        for j in range(1,Y-1):
            var start := ROW*j+SLAB*k
            for i in range(1,X-1):
                var a := start+i
                var v := density[a]
                var inside := v>0
                if inside!=(density[a+1]>0):
                    _cut(a,1,ROW,SLAB,Vector3(i,j,k),Vector3.RIGHT)
                if inside!=(density[a+ROW]>0):
                    _cut(a,ROW,SLAB,1,Vector3(i,j,k),Vector3.UP)
                if inside!=(density[a+SLAB]>0):
                    _cut(a,SLAB,1,ROW,Vector3(i,j,k),Vector3.BACK)

# One quad around every sign-changing edge. Each incident cell takes
# the mean of its crossings, including cells with a fork in the field.
func _cut(a: int, step: int, u: int, v: int, p: Vector3, along: Vector3) -> void:
    var hit := p+along*(density[a]/(density[a]-density[a+step]))
    var b := a-u
    var c := a-u-v
    var d := a-v
    if density[a]>0:
        b = a-v
        d = a-u
    for id: int in [a,b,c,d]:
        if weight[id]==0: active.append(id)
        weight[id] += 1
        mean[id] += hit
    corners.append(a)
    corners.append(b)
    corners.append(c)
    corners.append(a)
    corners.append(c)
    corners.append(d)

func _surface(cut: Cut, plane: Basis, size: Vector3, rng: RandomNumberGenerator) -> void:
    var unit := size/MID
    faces.resize(SIZE)
    uv.resize(SIZE)
    gauge.resize(SIZE)
    for a in active:
        var b := a+ROW
        var c := a+SLAB
        var d := c+ROW
        var grad := Vector3(
            density[a]+density[b]+density[c]+density[d]-density[a+1]-density[b+1]-density[c+1]-density[d+1],
            density[a]+density[a+1]+density[c]+density[c+1]-density[b]-density[b+1]-density[d]-density[d+1],
            density[a]+density[a+1]+density[b]+density[b+1]-density[c]-density[c+1]-density[d]-density[d+1])
        faces[a] = (plane*(grad/unit)).normalized()
        mean[a] = (mean[a]/weight[a]-MID)*unit
    # Relax once in the surface graph. The thinnest forks otherwise
    # reflect each cell as a separate bright bead at grazing angles.
    var homes := mean.duplicate()
    var grad_sum := faces.duplicate()
    weight.fill(1)
    for i in range(0,corners.size(),6):
        var a := corners[i]
        var b := corners[i+1]
        var c := corners[i+2]
        var d := corners[i+5]
        var mid := 0.25*(mean[a]+mean[b]+mean[c]+mean[d])
        var normal := 0.25*(faces[a]+faces[b]+faces[c]+faces[d])
        for id: int in [a,b,c,d]:
            homes[id] += mid
            grad_sum[id] += normal
            weight[id] += 1
    for a in active:
        var p := homes[a]/weight[a]
        faces[a] = grad_sum[a].normalized()
        mean[a] = plane*p
        uv[a] = Vector2(p.x*0.68,p.y*1.49+p.z*0.63)
        gauge[a] = 1.0-smoothstep(0.01,size.x*0.77,absf(p.x))
    cut.finish = Color(rng.randf(),0.34,rng.randf(),1.0)
    cut.iris = 0.0
    cut.mica = 1.0
    for id in corners:
        cut.put(mean[id],faces[id],plane.x,Cut.Face.TABLE,uv[id],gauge[id],1.0)
