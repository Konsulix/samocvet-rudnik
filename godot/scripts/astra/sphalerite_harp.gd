## Filaments of native metal, pulled from the two actual (111) walls.
## The end of each string is buried in a different crystal at both sides.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Grain := preload("res://scripts/astra/sphalerite_grain.gd")
const SECTIONS := 20
const SIDES := 12

var threads := Batch.new()
var sockets := PackedVector3Array()
var anchors := PackedVector3Array()
var rng := RandomNumberGenerator.new()
var pin: Array

func _exit(g: Grain, start: Vector3, direction: Vector3) -> Vector3:
    var o := g.local(start)
    var d := g.inverse(g.frame.transposed()*direction)/g.scale
    var best := INF
    for plane in g.crystal.planes:
        var slope := plane.normal.dot(d)
        if slope>.00001:
            best=minf(best,-plane.distance_to(o)/slope)
    return start+direction*best

func _add(p: Vector3, normal: Vector3, tint: Color, uv: Vector2) -> void:
    threads.vertex(p,normal,tint,uv)

func _string(a: Vector3, b: Vector3, gauge: float, note: float, focus: bool) -> void:
    var d := b-a
    var axis := d.normalized()
    var u := axis.cross(Vector3.BACK).normalized()
    var v := axis.cross(u)
    var salt := rng.randf()
    var points := PackedVector3Array()
    var normals := PackedVector3Array()
    var tints := PackedColorArray()
    # A drawn wire has one gauge all the way into both crystals. Each
    # radial normal runs along a generator of a straight cylinder.
    for i in range(SECTIONS+1):
        var t := float(i)/SECTIONS
        var p := a+t*d
        var tint := Color(salt,note,.5,1.)
        if focus and i==SECTIONS/2:
            var front := v if v.z>0. else -v
            pin=[p+front*gauge,front]
        for j in SIDES:
            var azimuth := TAU*float(j)/SIDES
            var radial := u*cos(azimuth)+v*sin(azimuth)
            points.append(p+radial*gauge)
            normals.append(radial)
            tints.append(tint)
    for i in SECTIONS:
        var lo := Vector2(float(i)/SECTIONS,note)
        var hi := Vector2(float(i+1)/SECTIONS,note)
        for j in SIDES:
            var a0 := i*SIDES+j
            var a1 := i*SIDES+((j+1)%SIDES)
            var b0 := a0+SIDES
            var b1 := a1+SIDES
            _add(points[a0],normals[a0],tints[a0],lo)
            _add(points[b0],normals[b0],tints[b0],hi)
            _add(points[b1],normals[b1],tints[b1],hi)
            _add(points[a0],normals[a0],tints[a0],lo)
            _add(points[b1],normals[b1],tints[b1],hi)
            _add(points[a1],normals[a1],tints[a1],lo)
    # Close both roots, even though their centres lie in the walls.
    var last := SECTIONS*SIDES
    var u0 := Vector2(0.,note)
    var u1 := Vector2(1.,note)
    var n0 := -axis
    var n1 := axis
    for j in SIDES:
        var k := (j+1)%SIDES
        _add(a,n0,tints[0],u0)
        _add(points[j],n0,tints[0],u0)
        _add(points[k],n0,tints[0],u0)
        _add(b,n1,tints[last],u1)
        _add(points[last+k],n1,tints[last],u1)
        _add(points[last+j],n1,tints[last],u1)

func build(seed_v: int, root: Node3D, left: Grain, right: Grain) -> void:
    rng.seed=seed_v
    var count := rng.randi_range(7,10)
    var up_a := left.frame*Grain.AXIS
    var up_b := right.frame*Grain.AXIS
    var rise := rng.randf_range(.641,.838)
    for i in count:
        var t := float(i)/(count-1)
        var l := left.center + up_a*left.reach(up_a)*lerpf(-.104,.882,t)
        var r := right.center + up_b*right.reach(up_b)*lerpf(-.19,rise,pow(t,1.26))
        var d := (r-l).normalized()
        var a := _exit(left,l,d)
        var b := _exit(right,r,-d)
        if (b-a).dot(d)<.057: continue
        sockets.append(a)
        sockets.append(b)
        var width := rng.randf_range(.011,.013)*lerpf(1.13,.83,t)
        var begin := a-d*minf(2.8*width,.68*l.distance_to(a))
        var end := b+d*minf(2.8*width,.68*r.distance_to(b))
        anchors.append(begin)
        anchors.append(end)
        _string(begin,end,width,t,i==roundi(float(count)*.65) or pin.is_empty())
    var mat := ShaderMaterial.new()
    mat.shader=load("res://shaders/astra/sphalerite_harp.gdshader")
    mat.set_shader_parameter("phase",rng.randf())
    threads.finish(root,"Strings",mat,"sph_harp")
