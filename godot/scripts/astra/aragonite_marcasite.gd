## Marcasite. Small twinned spearheads take root on an exposed seam of
## the front edge. Their own metal has a quiet, uneven tarnish.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Prism := preload("res://scripts/astra/aragonite_prisms.gd")
const Bed := preload("res://scripts/astra/aragonite_bed.gd")
const SCALE := Bed.SCALE

var rng := RandomNumberGenerator.new()
var blades := Batch.new()
var root: Vector3
var normal: Vector3
var anchor: Vector3
var frame: Basis
var tint: Color
var length_v: float
var width_v: float
var origin: Vector3
var host: Bed

func _r(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _init(sd: int,stone: Bed,crystals: TriangleMesh) -> void:
    rng.seed = sd ^ 0x6ad21f9
    host=stone
    var radius := _r(0.191,0.257)
    var aim := _r(-0.74,0.71)
    var best := -INF
    var eye := Vector3(-0.06,0.12,1.0).normalized()
    for _i in 28:
        var x := _r(-0.71,0.72)
        var depth := _r(0.09,0.42)
        var lane := host.frame*Vector3(host.dim.x*x,-host.dim.y*depth,0.0)
        var hit := host.terrain.intersect_segment((lane+eye*3.0)*SCALE,(lane-eye*3.0)*SCALE)
        if hit.is_empty(): continue
        var p: Vector3 = hit.position/SCALE
        var n: Vector3 = hit.normal
        var score := n.dot(eye)*0.43+n.y*0.16-0.59*absf(aim-x)-0.25*depth
        for j in 7:
            var a := TAU*j/6.0
            var point := p+Vector3(cos(a),sin(a),0)*radius*(0.0 if j==6 else 0.63)
            var seen := crystals.intersect_segment((point+eye*4.0)*SCALE,(point-eye*0.056)*SCALE)
            if not seen.is_empty(): score-=1.4 if j==6 else 0.34
        if score>best:
            best=score
            root=p
            normal=n
    if not is_finite(best):
        root=host.seat(0.24,0.48)
        normal=host.frame.y
    normal=(normal+Vector3(0,0.27,0.38)).normalized()
    host.shade(root,radius*1.03)
    var spin := _r(-0.93,0.41)
    _comb(root,normal,radius,spin)
    for i in rng.randi_range(1,3):
        var across := normal.cross(Vector3.UP).normalized()
        var at := root+across*radius*_r(0.67,1.17)*(-1 if i%2 else 1)
        var hit := host.terrain.intersect_segment((at+normal*0.26)*SCALE,(at-normal*0.22)*SCALE)
        if hit.is_empty(): continue
        var p: Vector3 = hit.position/SCALE
        host.shade(p,radius*0.54)
        _comb(p,(hit.normal+normal).normalized(),radius*_r(0.32,0.61),spin+_r(-0.69,0.38))
    var surface := TriangleMesh.new()
    surface.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*blades.positions)
    var hit := surface.intersect_segment((root+eye*2.0)*SCALE,(root-eye*0.21)*SCALE)
    anchor=hit.position/SCALE if not hit.is_empty() else root
    if not hit.is_empty(): normal=hit.normal

func _vertex(p: Vector3,n: Vector3) -> void:
    blades.vertex(origin+frame*p,n,tint,Vector2(p.x/width_v,p.y/length_v))

func _facet(a: Vector3,b: Vector3,c: Vector3,out: Vector3) -> void:
    var n := (b-a).cross(c-a)
    if n.length_squared()<1e-18: return
    var reverse := n.dot(out)<0.0
    n=(frame*n).normalized()*(-1.0 if reverse else 1.0)
    _vertex(a,n)
    _vertex(b if reverse else c,n)
    _vertex(c if reverse else b,n)

func _blade(p: Vector3,axis: Vector3,right: Vector3,h: float,r: float) -> void:
    var across := (right-axis*right.dot(axis)).normalized()
    frame=Basis(across,axis,across.cross(axis))
    width_v=r
    length_v=h
    origin=p
    tint=Color(_r(0.0,1.0),_r(0.29,0.93),_r(0.31,0.94),1)
    var t := r*_r(0.26,0.52)
    var peak := Vector3(_r(-0.33,0.27)*r,h,0)
    var line := _r(0.53,0.76)
    var heel := Vector3(0,0,0)
    for s in [-1,1]:
        var foot := Vector3(s*r*0.56,0.21*h,0)
        var edge := Vector3(s*r,h*(line+_r(-0.081,0.13)),0)
        for k in [-1,1]:
            var spine := Vector3(0,h*0.59,k*t)
            var n := Vector3(0,0,k)
            var shoulder := Vector3(s*r*0.76,edge.y*0.89,k*t*0.52)
            var break_v := peak.lerp(edge,0.53).lerp(spine,0.18)
            break_v.z=k*t*0.19
            var crown := Vector3(0,0.83*h,k*t*0.76)
            _facet(heel,foot,spine,n)
            _facet(foot,spine,shoulder,n)
            _facet(foot,shoulder,edge,n)
            _facet(spine,shoulder,crown,n)
            _facet(shoulder,edge,break_v,n)
            _facet(shoulder,break_v,crown,n)
            _facet(crown,break_v,peak,n)
            _facet(break_v,edge,peak,n)

func _comb(p: Vector3,up: Vector3,r: float,spin: float) -> void:
    var axes := Prism.basis(up,spin)
    var count := rng.randi_range(7,12)
    var foot := p-up*r*0.18
    for i in count:
        var a := lerpf(-1.42,1.38,(i+rng.randf()*0.49)/count)
        var ray := (up*cos(a)+axes.x*sin(a)+axes.z*_r(-0.63,0.68)).normalized()
        var h := r*_r(0.82,1.29)
        var across := axes.z.rotated(ray,_r(-0.57,0.48))
        var width := h*_r(0.19,0.38)
        _blade(foot,ray,across,h,width)
        for j in rng.randi_range(1,3):
            var axis := (ray+across*_r(-0.46,0.4)).normalized()
            var pos := foot+(ray+axes.x*_r(-0.26,0.26))*h*_r(0.12,0.27)
            _blade(pos,axis,across,h*_r(0.54,0.92),width*_r(0.46,0.93))

func finish(parent: Node3D,silk: Texture2D) -> void:
    var mat := ShaderMaterial.new()
    mat.shader=load("res://shaders/astra/aragonite_marcasite.gdshader")
    mat.set_shader_parameter("striae",silk)
    mat.set_shader_parameter("age",_r(0.17,0.87))
    blades.finish(parent,"Marcasite",mat,"ar_marcasite")
