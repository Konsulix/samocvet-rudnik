## Native silver deposited where two thin, folded seams outcrop.
## Each segment is the intersection of a layer with a real rock triangle.
extends RefCounted

const Mica := preload("res://scripts/astra/garnet_mica.gd")
const VIEW := Vector3(0,0.215,1)
const SIDES := 8

var host: Mica
var rng := RandomNumberGenerator.new()
var field := FastNoiseLite.new()
var pin := []
var best := -INF
var starts: Array[Vector3] = []
var roots := PackedVector3Array()
var normals := PackedVector3Array()
var tangents := PackedVector3Array()
var wires := 0

func _init(seed_v: int, scatter: Mica) -> void:
    host = scatter
    rng.seed = seed_v ^ 0x735696c
    field.seed = rng.randi_range(-10000000,10000000)
    field.frequency = _f(2.4,4.4)
    field.fractal_octaves = 3
    var bed := host.bed
    var inv := bed.frame.transposed()
    var vs := bed.rock.positions
    var ns := bed.rock.normals
    var level := bed.thickness*_f(0.23,0.42)
    var tilt := _f(-0.15,0.15)
    var layers := {}
    for p in vs:
        if layers.has(p):
            continue
        var q := inv*p
        var base := q.y+q.x*bed.strike-0.08*q.z+0.051*sin(5.2*q.x+2.6*q.z+bed.phase)
        base += 0.034*sin(8.5*q.z-3.1*q.x+bed.phase)+0.051*field.get_noise_3dv(p)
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
    var r := (0.0062+0.024*size)*(1.0-0.38*k)
    var reach := d*0.5+1.7*r
    if host.sites.occupied(p,reach):
        return
    var front := n.dot(VIEW)
    if front>0.15 and d>0.011 and host.sites._front(p+n*0.025):
        starts.append(Vector3(0.69*p.dot(VIEW)+0.29*front+0.31*size+_f(-0.19,0.19),roots.size(),r))
        roots.append(p)
        normals.append(n)
        tangents.append((b-a).normalized())
    var shade := Color(_f(0.48,1.0),rng.randf(),size)
    var axis := (b-a).normalized()
    _wire(a-axis*r*0.27,b+axis*r*0.27,n,r*_f(0.69,1.21),r*_f(0.69,1.21),shade,0.86)

# Sparse branching bundles of ductile, curled wire on richer stretches.
func _clusters() -> void:
    starts.sort()
    var chosen := PackedVector3Array()
    for j in starts.size():
        var entry := starts[-1-j]
        var i := int(entry.y)
        var p := roots[i]
        var clear := true
        for anchor in chosen:
            if anchor.distance_squared_to(p)<0.069:
                clear = false
                break
        if not clear:
            continue
        var n := normals[i]
        var u := tangents[i]
        var r := clampf(entry.z*0.78,0.0083,0.019)
        var rise := p+n*r*0.57
        var stride := _f(0.022,0.038)
        for k in rng.randi_range(3,6):
            var dir := (n*_f(0.19,0.92)+u.rotated(n,_f(-PI,PI))).normalized()
            var bend := _f(-0.83,0.84)
            var cursor := rise
            var size := r*_f(0.51,1.0)
            var shade := Color(_f(0.69,1.0),rng.randf(),_f(0.66,1.0))
            for step in rng.randi_range(3,7):
                var point := cursor+dir*stride*_f(0.7,1.14)
                var end := size*_f(0.62,1.04)
                if host.sites.occupied((cursor+point)*0.5,0.57*stride+size*1.12):
                    break
                _wire(cursor,point,dir.cross(n).normalized(),size,end,shade,1.0)
                if step>1 and rng.randf()<0.45:
                    var branch := dir.rotated(n,_f(0.68,1.19))
                    var bud := point+branch*stride*1.04
                    if not host.sites.occupied((bud+point)*0.5,0.52*stride+end):
                        _wire(point,bud,branch.cross(n).normalized(),end*0.81,end*0.39,shade,1.0)
                cursor = point
                size = end
                dir = dir.rotated(n,bend+_f(-0.38,0.38)).rotated(u,_f(-0.49,0.41))
        chosen.append(p)
        if chosen.size()>=5:
            break

# Extrude an oval along each outcrop. Keep a little hammering in the
# normals. Colour alpha measures exposure above the dark seam floor.
func _wire(a: Vector3, b: Vector3, n: Vector3, ra: float, rb: float, shade: Color, h: float) -> void:
    var batch := host.grains
    var along := (b-a).normalized()
    var side := along.cross(n).normalized()
    var uv := Vector2(Mica.Kind.SILVER,h)
    var prev := n*h
    var slope := along*clampf((ra-rb)/a.distance_to(b),-0.54,0.54)
    var prev_n := (n/h+slope).normalized()
    var exposed := shade
    var cap := shade
    cap.a = 0.41 if h==1.0 else 0.19
    for i in range(1,SIDES+1):
        var t := i*TAU/SIDES
        var rad := n*(cos(t)*h)+side*sin(t)
        var a0 := a+prev*ra
        var a1 := a+rad*ra
        var b0 := b+prev*rb
        var b1 := b+rad*rb
        var next_n := (n*(cos(t)/h)+side*sin(t)+slope).normalized()
        var outward := (prev_n+next_n).normalized()
        var m := prev_n.lerp(outward,0.24).normalized()
        var l := next_n.lerp(outward,0.24).normalized()
        var tint := shade
        tint.a = 0.94 if h==1.0 else maxf(0.0,cos(t))
        batch.triangle(a,a0,a1,-along,cap,uv)
        batch.triangle(b,b0,b1,along,cap,uv)
        batch.vertex(a0,m,exposed,uv)
        batch.vertex(b0,m,exposed,uv)
        batch.vertex(b1,l,tint,uv)
        batch.vertex(a0,m,exposed,uv)
        batch.vertex(b1,l,tint,uv)
        batch.vertex(a1,l,tint,uv)
        var anchor := (a0+a1+b1)/3.0
        var facing := outward.dot(VIEW)
        var score := anchor.dot(VIEW)+0.12*facing+ra*3.1
        if facing>0.24 and score>best:
            best = score
            pin = [anchor,outward]
        prev = rad
        prev_n = next_n
        exposed = tint
    wires += 1
