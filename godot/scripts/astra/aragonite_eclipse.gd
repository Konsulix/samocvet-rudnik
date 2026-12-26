## An unfixed satellite inside a second independent crystal aggregate.
## Both are opaque meshes. Only the small sun turns in the gallery.
extends Node3D

const Prism := preload("res://scripts/astra/aragonite_prisms.gd")
const Sprays := preload("res://scripts/astra/aragonite_sprays.gd")
var rng := RandomNumberGenerator.new()
var moon: MeshInstance3D
var direction: Vector3
var speed: float
var turn := 0.0
var rim := Vector3.ZERO
var point := Vector3.ZERO
var hue := Vector3.ZERO
var tilt: Basis
var size_v: float
var offset: float
var depth: float
var elongation: float
var phase: float

func _r(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _process(delta: float) -> void:
    if is_instance_valid(moon):
        turn=fmod(turn+delta*speed,TAU)
        moon.basis=Basis(direction,turn)

func _orbit(a: float) -> Vector3:
    var radius := 1.0+0.048*sin(3.0*a+phase)+0.031*sin(5.0*a-offset)
    return tilt*Vector3(radius*cos(a),radius*sin(a)*elongation,
            depth*(0.68*sin(a-offset)+0.49*sin(3.0*a+phase)))

func corona(sd: int,spines: Prism,hand: float) -> void:
    rng.seed = sd ^ 0x5ca857b
    offset = _r(0.0,TAU)
    phase = _r(0.0,TAU)
    depth = _r(0.11,0.31)
    elongation = _r(0.91,1.12)
    var incline := _r(-0.19,0.16)
    tilt=Basis(Vector3.UP,_r(-0.21,0.25))*Basis(Vector3.RIGHT,incline)
    direction=Vector3(_r(-0.41,0.33),1.0,_r(-0.26,0.26)).normalized()
    speed=hand*_r(0.18,0.37)
    size_v=_r(0.314,0.382)
    var sheaves := Sprays.new(sd,spines,null,hand)
    var count := rng.randi_range(13,17)
    var knots := PackedFloat32Array()
    for i in count:
        knots.append(phase+TAU*(i+_r(-0.21,0.21))/count)
    # First join the pillars across every fault. The second generation
    # follows the local normals of these same facets.
    for i in count:
        var p := _orbit(knots[i-1])
        var q := _orbit(knots[i])
        var axis := (q-p).normalized()
        var r := _r(0.147,0.201)
        var overlap := 0.51*r
        var h := p.distance_to(q)+2.0*overlap
        var habit := Prism.TWIN if h>2.2*r else Prism.SPAR
        spines.grow(p-axis*overlap,axis,h,r,_r(0.0,TAU),habit)
    var high := 0.0
    var best := 0.0
    for i in count:
        var a := knots[i]
        var p := _orbit(a)
        var out := tilt*Vector3(cos(a),sin(a),0)
        var tangent := tilt.z.cross(out)*hand
        var surge := 0.52+0.28*sin(a-offset)+0.17*cos(3.0*a+phase)
        var h := _r(0.35,0.56)+0.58*surge
        var spin := _r(0,TAU)
        var start := p-out*0.06
        var axis := (out+tangent*_r(-0.39,0.87)+tilt.z*_r(-0.57,0.64)).normalized()
        var radius := h*_r(0.15,0.33)
        spines.grow(start,axis,h,radius,spin,Prism.TWIN if h>0.63 else Prism.SPAR)
        var mark := start+axis*h*0.67
        if mark.y+0.29*mark.z>high:
            high=mark.y+0.29*mark.z
            hue=mark
        if p.z+0.18*p.x>best:
            best=p.z+0.18*p.x
            rim=p-out*0.19
        var crown := Prism.basis(axis,spin)
        for j in rng.randi_range(4,9):
            var v := crown.x.rotated(axis,j*2.39)
            var root := p+v*radius*_r(0.41,0.73)
            var d := (axis+v*_r(0.067,0.39)).normalized()
            var reach := h*_r(0.47,1.14)
            spines.grow(root,d,reach,minf(0.32*reach,radius*_r(0.23,0.64)),spin,Prism.SPAR,0.49)
        # Oblique splashes on the outside and a smaller comb facing the void.
        for j in rng.randi_range(2,5):
            var v := (tangent*0.44+out*_r(0.17,0.87)+tilt.z*_r(-1.36,1.41)).normalized()
            var reach := h*_r(0.44,1.16)
            sheaves.sheaf(p,v,reach,reach*_r(0.086,0.16),rng.randi_range(4,9),_r(0.17,0.41),0.38)
        for j in rng.randi_range(10,18):
            var u := a+TAU*_r(-0.42,0.38)/count
            var root := _orbit(u)
            var across := tangent*_r(-0.39,0.46)+tilt.z*_r(-0.84,0.89)
            var dir := (across-out).normalized()
            var reach := minf(_r(0.17,0.39),root.length()-size_v-0.18)
            var r := reach*_r(0.099,0.26)
            spines.grow(root,dir,reach,r,spin+j,Prism.LANCE if j%3==0 else Prism.SPAR,0.53)
        for face in [-1,1]:
            var dir := (tangent*_r(-0.71,0.86)+tilt.z*float(face)+out*_r(-0.34,0.51)).normalized()
            var width := _r(0.084,0.174)
            var length := _r(0.28,0.49)+0.24*surge
            spines.grow(p,dir,length,width,spin,Prism.TWIN if length>2.4*width else Prism.SPAR)
            for k in rng.randi_range(3,8):
                var v := dir.rotated(out,_r(-0.44,0.46))
                spines.grow(p+out*_r(-0.06,0.08),v,length*_r(0.61,1.17),width*_r(0.29,0.58),spin,Prism.SPAR,0.57)

func satellite(sd: int,mat: ShaderMaterial) -> void:
    var sun := Prism.new(sd ^ 0x4ea2c3)
    var count := rng.randi_range(17,26)
    var start := _r(0.0,TAU)
    var breadth := _r(0.24,0.36)
    for i in count:
        var z := 1.0-2.0*(i+0.5)/count
        var delta := sqrt(1.0-z*z)
        var a := i*2.399+start
        var axis := Vector3(cos(a)*delta,sin(a)*delta,z)
        var h := size_v*_r(0.77,1.09)
        var r := h*breadth*_r(0.76,1.28)
        sun.grow(-axis*0.02,axis,h+0.02,r,a,Prism.TWIN if i%2==0 else Prism.SPAR)
        for j in rng.randi_range(2,6):
            var v := Prism.basis(axis,j*2.39).x
            var d := (axis+v*_r(0.21,0.67)).normalized()
            sun.grow(Vector3.ZERO,d,h*_r(0.49,1.02),r*_r(0.23,0.63),a,Prism.SPAR,0.49)
    sun.bind(mat)
    sun.glass.finish(self,"InnerSun",mat,"crystal")
    moon=get_child(-1) as MeshInstance3D
    point=Vector3.BACK*size_v*0.84
