## Native silver deposited where two thin, folded seams outcrop.
## Each segment is the intersection of a layer with a real rock triangle.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const KIND := 7
const VIEW := Vector3(0,0.215,1)
const SIDES := 8

var style: Dictionary
var grains: Batch
var occupied: Callable
var visible: Callable
var rng := RandomNumberGenerator.new()
var field := FastNoiseLite.new()
var pin := []
var best := -INF
var starts: Array[Vector3] = []
var roots := PackedVector3Array()
var normals := PackedVector3Array()
var tangents := PackedVector3Array()
var wires := 0

func _init(seed_v: int, output: Batch, settings: Dictionary, rock: Batch, frame: Basis, thickness: float,
        strike: float, phase: float, reserved: Callable, front: Callable) -> void:
    style = settings
    grains = output
    occupied = reserved
    visible = front
    rng.seed = seed_v ^ 0x735696c
    field.seed = rng.randi_range(-10000000,10000000)
    field.frequency = _f(2.4,4.4)
    field.fractal_octaves = 3
    var inv := frame.transposed()
    var vs := rock.positions
    var ns := rock.normals
    var level := thickness*_f(0.23,0.42)
    var tilt := _f(-0.15,0.15)
    var layers := {}
    for p in vs:
        if layers.has(p):
            continue
        var q := inv*p
        var base := q.y+q.x*strike-0.08*q.z+0.051*sin(5.2*q.x+2.6*q.z+phase)
        base += 0.034*sin(8.5*q.z-3.1*q.x+phase)+0.051*field.get_noise_3dv(p)
        layers[p] = Vector2(base+level,base+level*0.49+q.x*tilt-0.16*q.z)
    for k in 2:
        for i in range(0,vs.size(),3):
            var x: float = layers[vs[i]][k]
            var y: float = layers[vs[i+1]][k]
            var z: float = layers[vs[i+2]][k]
            if (x>0)==(y>0) and (y>0)==(z>0):
                continue
            var a := vs[i]
            var b := vs[i+1]
            var c := vs[i+2]
            if (x>0)==(y>0):
                _outcrop(c.lerp(a,z/(z-x)),c.lerp(b,z/(z-y)),ns[i],k)
            elif (x>0)==(z>0):
                _outcrop(b.lerp(a,y/(y-x)),b.lerp(c,y/(y-z)),ns[i],k)
            else:
                _outcrop(a.lerp(b,x/(x-y)),a.lerp(c,x/(x-z)),ns[i],k)
    _clusters()

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func _outcrop(a: Vector3, b: Vector3, n: Vector3, k: int) -> void:
    var p := (a+b)*0.5
    var d := a.distance_to(b)
    if d<0.0007 or wires>=1000:
        return
    var richness := field.get_noise_3dv(p+Vector3(0.15,0.47,1.08))
    var size := smoothstep(-0.42+0.16*k,0.51,richness)
    if size<0.064:
        return
    var r: float = style.scale*(0.0079+0.035*size)*(1.0-0.40*k)
    if occupied.call(p,d*0.5+2.03*r):
        return
    var u := (b-a).normalized()
    var v := u.cross(n)
    var front := n.dot(VIEW)
    if front>0.15 and d>0.011 and visible.call(p+n*0.025):
        starts.append(Vector3(0.69*p.dot(VIEW)+0.29*front+0.31*size+_f(-0.19,0.19),roots.size(),r))
        roots.append(p)
        normals.append(n)
        tangents.append(u)
    # A lenticular plate pinches out into the schist. Even on a flat
    # triangle its edge wanders and its thickness varies independently.
    var shade := Color(_f(0.48,1.0),rng.randf(),size)
    var centers := PackedVector3Array([a-u*r*0.69-n*r*0.24])
    var sizes := PackedFloat32Array([0])
    var spans := clampi(ceili(d/0.039),1,4)
    for j in spans+1:
        var t := float(j)/spans
        var mid := sin(PI*t)
        var warp := v*_f(-0.28,0.28)+n*_f(-0.07,0.14)
        centers.append(a.lerp(b,t)+r*warp*(0.39+0.61*mid))
        sizes.append(r*_f(0.63,1.12)*(1.0+0.19*mid))
    centers.append(b+u*r*0.69-n*r*0.24)
    sizes.append(0)
    _strand(centers,sizes,n,shade,false)

# Small bundles of ductile silver curl out from the richest folds. A
# shared bend and handedness keeps the strands together at the root.
func _clusters() -> void:
    starts.sort()
    var chosen := PackedVector3Array()
    for j in starts.size():
        var entry := starts[-1-j]
        var i := int(entry.y)
        var p := roots[i]
        var clear := true
        for anchor in chosen:
            if anchor.distance_squared_to(p)<0.093:
                clear = false
                break
        if not clear:
            continue
        var n := normals[i]
        var u := tangents[i].rotated(n,_f(-1.41,1.41))
        var v := n.cross(u)
        var r := clampf(entry.z*0.86,0.016*style.scale,0.027*style.scale)
        var stride: float = style.scale*_f(0.014,0.022)
        var wind := _f(0.27,0.44)*(-1 if rng.randf()<0.5 else 1)
        _ore(p,n,u,r)
        var strands := rng.randi_range(4,7)
        for k in strands:
            var size := r*(1.0 if k==0 else _f(0.39,0.76))
            var origin := p + u*_f(-0.49,0.49)*r+v*_f(-0.51,0.51)*r
            var dir := (n*_f(0.78,1.29)+u*_f(-0.47,1.0)+v*_f(-0.93,0.63)).normalized()
            var bend := (v+n*_f(-0.48,0.49)+u*_f(-0.42,0.44)).slide(dir).normalized()
            var turn := wind*_f(0.69,1.27)*(-1 if k==2 else 1)
            var cursor := origin
            var shade := Color(_f(0.69,1.0),rng.randf(),_f(0.66,1.0))
            var steps := rng.randi_range(16,23) if k==0 else rng.randi_range(8,18)
            var path := PackedVector3Array([origin-n*size*0.63,origin])
            var radii := PackedFloat32Array([0,size])
            for step in steps:
                var t := float(step+1)/steps
                var point := cursor+dir*stride*_f(0.84,1.14)
                var end := size*(1.0-0.46*t)*_f(0.84,1.08)
                if occupied.call(point,end*1.32+0.58*stride):
                    break
                path.append(point)
                radii.append(end)
                cursor = point
                dir = dir.rotated(bend,turn+_f(-0.11,0.11)).rotated(u,_f(-0.12,0.12))
            if path.size()>=5:
                radii[-1] = 0.0
                _strand(path,radii,u,shade,true)
        chosen.append(p)
        if chosen.size()>=style.clusters:
            break

# Flattened lumps of metal where several strands share a root.
func _ore(p: Vector3, n: Vector3, u: Vector3, r: float) -> void:
    for j in rng.randi_range(4,7):
        var axis := u.rotated(n,_f(-1.43,1.43))
        var side := n.cross(axis)
        var width := r*_f(0.65,1.39)
        var half := width*_f(1.11,2.1)
        var center := p+side*_f(-0.96,0.96)*r+n*r*_f(0.05,0.67)
        if occupied.call(center,half+width*0.64):
            continue
        var points := PackedVector3Array()
        var radii := PackedFloat32Array()
        for i in 6:
            var x := 0.4*i-1.0
            points.append(center+axis*x*half+(n*_f(-0.31,0.31)+side*_f(-0.39,0.39))*width)
            radii.append(sqrt(maxf(0,1.0-x*x))*width*_f(0.68,1.16))
        _strand(points,radii,n,Color(_f(0.62,1.0),_f(0.12,0.78),0.93),false)

# Sweep a continuous oval along the path. Collapse the end rings into
# points so there are no open ends or flat caps between bends.
func _strand(path: PackedVector3Array, sizes: PackedFloat32Array, n: Vector3,
        shade: Color, wire: bool) -> void:
    var along := (path[-1]-path[0]).normalized()
    var uv := Vector2(KIND,1.0 if wire else 0.86)
    var sides := 6 if wire else SIDES
    var prev := PackedVector3Array()
    var normals_a := PackedVector3Array()
    var tints := PackedColorArray()
    for i in path.size():
        var ring := PackedVector3Array()
        var normals_b := PackedVector3Array()
        var next := PackedColorArray()
        if wire:
            along = (path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
            n = n.slide(along).normalized()
        var side := along.cross(n)
        var h := _f(0.73,0.93) if wire else _f(0.44,0.84)
        var twist := 0.0 if wire else _f(-0.15,0.15)
        var root := smoothstep(0.0,3.8,float(i))
        for j in sides:
            var t := j*TAU/sides+twist
            var wave := cos(t)
            var rad := n*(wave*h)+side*sin(t)
            var m := (n*(wave/h)+side*sin(t)).normalized()
            var tint := shade
            tint.a = 0.36+0.57*root if wire else maxf(0.0,wave)
            ring.append(path[i]+rad*sizes[i]*_f(0.83,1.12))
            normals_b.append(m)
            next.append(tint)
        if i>0:
            for j in sides:
                if i<path.size()-1:
                    _face(prev[j-1],ring[j-1],ring[j],normals_a[j-1],normals_b[j-1],normals_b[j],
                        tints[j-1],next[j-1],next[j],uv)
                if i>1:
                    _face(prev[j-1],ring[j],prev[j],normals_a[j-1],normals_b[j],normals_a[j],
                        tints[j-1],next[j],tints[j],uv)
        prev = ring
        normals_a = normals_b
        tints = next
    wires += 1

func _face(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3,
        ca: Color, cb: Color, cc: Color, uv: Vector2) -> void:
    var outward := (c-a).cross(b-a)
    if outward.length_squared()<1e-18:
        return
    outward = outward.normalized()
    var batch := grains
    var flat := 0.18 if uv.y==1.0 else 0.46
    batch.vertex(a,na.lerp(outward,flat).normalized(),ca,uv)
    batch.vertex(b,nb.lerp(outward,flat).normalized(),cb,uv)
    batch.vertex(c,nc.lerp(outward,flat).normalized(),cc,uv)
    var anchor := (a+b+c)/3.0
    var facing := outward.dot(VIEW)
    # Point to an exposed coil when it is on the same ledge as a
    # low seam. The final pin resolver still checks all occluders.
    var coil := 0.27 if uv.y==1.0 else 0.0
    var score := anchor.dot(VIEW)+0.13*facing+0.064*ca.a+coil
    if facing>0.24 and score>best:
        best = score
        pin = [anchor,outward]
