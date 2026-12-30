## An unfixed satellite inside a second independent crystal aggregate.
## Both are opaque meshes. Only the small sun turns in the gallery.
extends Node3D

const Prism := preload("res://scripts/astra/aragonite_prisms.gd")
const Sprays := preload("res://scripts/astra/aragonite_sprays.gd")
var rng := RandomNumberGenerator.new()
var moon: MeshInstance3D
var direction: Vector3
var speed: float
var sun_volume: float
var turn := 0.0
var travel := 0.0
var clearance := 1.0
var point := Vector3.ZERO
var facet := Vector3.BACK
var sun_pin := []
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
        turn=fmod(turn+delta*speed,2.0*TAU)
        var a := turn+offset
        moon.position=tilt*Vector3(0.82*sin(a),0.94*cos(a),0.23*sin(a)*cos(a))*travel
        moon.basis=Basis(tilt.z,0.36*sin(a))*Basis(direction,1.5*turn)
        if not sun_pin.is_empty():
            sun_pin[0]=moon.transform*point
            sun_pin[1]=moon.basis*facet

func _orbit(a: float) -> Vector3:
    var radius := 1.02+0.074*sin(3.0*a+phase)+0.043*sin(5.0*a-offset)
    return tilt*Vector3(radius*cos(a),radius*sin(a)*elongation,
            depth*(0.68*sin(a-offset)+0.49*sin(3.0*a+phase)))

func corona(sd: int,spines: Prism,hand: float) -> void:
    rng.seed = sd ^ 0x5ca857b
    offset = _r(0.0,TAU)
    phase = _r(0.0,TAU)
    depth = _r(0.11,0.31)
    elongation = _r(0.91,1.16)
    var incline := _r(-0.19,0.16)
    tilt=Basis(Vector3.UP,_r(-0.21,0.25))*Basis(Vector3.RIGHT,incline)
    direction=Vector3(_r(-0.41,0.33),1.0,_r(-0.26,0.26)).normalized()
    speed=hand*_r(0.76,1.18)
    size_v=_r(0.337,0.392)
    var sheaves := Sprays.new(sd,spines,null,hand)
    var count := rng.randi_range(13,17)
    var knots := PackedFloat32Array()
    for i in count:
        knots.append(phase+TAU*(i+_r(-0.21,0.21))/count)
    # First join the pillars across every fault. The second generation
    # follows the local normals of these same facets.
    spines.structural=true
    for i in count:
        var p := _orbit(knots[i-1])
        var q := _orbit(knots[i])
        var axis := (q-p).normalized()
        var r := _r(0.147,0.201)
        var overlap := 0.51*r
        var h := p.distance_to(q)+2.0*overlap
        var habit := Prism.TWIN if h>2.2*r else Prism.SPAR
        spines.grow(p-axis*overlap,axis,h,r,_r(0.0,TAU),habit)
    spines.structural=false
    var high := 0.0
    for i in count:
        var a := knots[i]
        var p := _orbit(a)
        var out := tilt*Vector3(cos(a),sin(a),0)
        var tangent := tilt.z.cross(out)*hand
        var surge := clampf(0.42+0.41*sin(a-offset)+0.26*cos(3.0*a+phase),0.0,1.0)
        var h := _r(0.29,0.61)+0.77*surge
        var spin := _r(0,TAU)
        var start := p-out*0.06
        var axis := (out+tangent*(_r(-0.53,0.72)+0.57*sin(a+phase))+tilt.z*_r(-0.61,0.75)).normalized()
        var radius := minf(0.32,h*_r(0.164,0.32))
        spines.grow(start,axis,h,radius,spin,Prism.TWIN if h>0.63 else Prism.SPAR)
        var mark := start+axis*spines.reach*0.67
        if mark.y+0.29*mark.z>high:
            high=mark.y+0.29*mark.z
            hue=mark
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
            var reach := h*_r(0.38,1.07)
            sheaves.sheaf(p,v,reach,reach*_r(0.086,0.16),rng.randi_range(4,9),_r(0.17,0.41),0.38)
        for j in rng.randi_range(10,18):
            var u := a+TAU*_r(-0.42,0.38)/count
            var root := _orbit(u)
            var across := tangent*_r(-0.39,0.46)+tilt.z*_r(-0.84,0.89)
            var dir := (across-out).normalized()
            var reach := minf(_r(0.16,0.41),root.length()-size_v-0.27)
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
    # A supporting plane through the nearest projected vertex bounds
    # the whole triangle, including edges between the inward teeth.
    var v := spines.glass.positions
    for i in range(0,v.size(),3):
        var radial := (v[i]+v[i+1]+v[i+2]).normalized()
        clearance=minf(clearance,minf(radial.dot(v[i]),minf(radial.dot(v[i+1]),radial.dot(v[i+2]))))

func satellite(sd: int,mat: ShaderMaterial) -> void:
    var sun := Prism.new(sd ^ 0x4ea2c3)
    var count := rng.randi_range(12,21)
    var start := _r(0.0,TAU)
    var breadth := _r(0.16,0.245)
    for i in count:
        var z := 1.0-2.0*(i+0.5)/count
        var delta := sqrt(1.0-z*z)
        var a := i*2.399+start
        var axis := Vector3(cos(a)*delta,sin(a)*delta,z)
        var h := size_v*_r(0.69,1.09)
        var r := h*breadth*_r(0.76,1.28)
        sun.grow(-axis*0.02,axis,h+0.02,r,a,Prism.TWIN if i%2==0 else Prism.SPAR)
        for j in rng.randi_range(3,8):
            var v := Prism.basis(axis,j*2.39).x
            var d := (axis+v*_r(0.21,0.67)).normalized()
            var kind := Prism.LANCE if j%3==0 else Prism.SPAR
            sun.grow(Vector3.ZERO,d,h*_r(0.52,1.06),r*_r(0.21,0.65),a,kind,0.49)
    sun_volume=sun.glass.volume()
    sun.bind(mat)
    sun.glass.finish(self,"InnerSun",mat,"crystal")
    moon=get_child(-1) as MeshInstance3D
    var radius := 0.0
    for v in sun.glass.positions: radius=maxf(radius,v.length())
    travel=clampf(clearance-radius-0.022,0.0,0.158)
    var surface := TriangleMesh.new()
    const SCALE := 64.0
    surface.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*sun.glass.positions)
    var eye := Vector3(-0.06,0.12,1.0).normalized()
    var hit := surface.intersect_segment(eye*SCALE,-eye*SCALE)
    if not hit.is_empty():
        point=hit.position/SCALE
        facet=hit.normal
