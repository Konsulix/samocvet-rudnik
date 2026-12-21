## Native copper and malachite are separate small growths. Chalcotrichite
## is the same oxide as the main crystal, in a hair-like habit.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Bed := preload("res://scripts/astra/cuprite_ironstone.gd")
const Sites := preload("res://scripts/astra/cuprite_sites.gd")
const ITEMS := ["nativecu","malachite","cuprite_chalcotrichite"]
const LABELS := ["NativeCopper","Malachite","Chalcotrichite"]
const SCALE := Bed.SCALE
const RELIEF := preload("res://assets/astra/cuprite_etch.png")
static var vein_shader := load("res://shaders/astra/cuprite_vein.gdshader") as Shader

var rng := RandomNumberGenerator.new()
var bed: Bed
var branch := Batch.new()
var avoid := PackedVector4Array()
var cover := TriangleMesh.new()
var metal := false
var tilt: Basis
var home: Vector3

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func grow(root: Node3D, sd: int, badges: Dictionary, matrix: Bed, gems: Batch) -> Dictionary:
    var pieces := {}
    bed = matrix
    for i in ITEMS.size():
        var key: String = ITEMS[i]
        if not key in badges: continue
        if pieces.is_empty():
            cover.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*gems.positions)
        rng.seed = sd ^ (0x4ab1cd+99181*i)
        var span := _f(0.188,0.255)
        if i==2: span *= 1.15
        home = _spot(span)
        tilt = bed.frame*Basis(Vector3.UP,_f(-0.49,0.5))
        branch = Batch.new()
        metal = i==0
        if i==0: _copper(span)
        elif i==1: _malachite(span)
        else: _felt(span)
        bed.shade(home,span*1.14)
        avoid.append(Vector4(home.x,home.y,home.z,span))
        pieces[key] = branch
        var mat := ShaderMaterial.new()
        mat.shader = vein_shader
        mat.set_shader_parameter("mineral",i)
        mat.set_shader_parameter("origin",home)
        mat.set_shader_parameter("up",bed.frame.y)
        mat.set_shader_parameter("radius",span)
        mat.set_shader_parameter("salt",rng.randf())
        mat.set_shader_parameter("relief",RELIEF)
        branch.finish(root,LABELS[i],mat,key)
    return pieces

# Prefer the visible flank of the same ledge, away from prior arrivals.
# Leave the back of the rock open to the common plant survey.
func _spot(radius: float) -> Vector3:
    var best := -INF
    var choice := bed.ledge(0.0,bed.size.z*0.68)
    for i in 78:
        var angle := _f(-0.31,PI+0.31)
        var depth := _f(0.56,0.83)
        var p := bed.ledge(bed.size.x*cos(angle)*depth,bed.size.z*sin(angle)*depth)
        var tip := p+bed.frame.y*radius*0.94
        var score := p.z*0.76+p.y*0.21+_f(0.0,0.39)+0.23*sin(angle)
        for neighbor in avoid:
            var delta := p.distance_to(Vector3(neighbor.x,neighbor.y,neighbor.z))
            score -= 4.1*(1.0-smoothstep(0.0,1.3*(radius+neighbor.w),delta))
        for test: Vector3 in [tip,tip+bed.frame.x*radius*0.65,tip-bed.frame.x*radius*0.65,p+bed.frame.y*0.042]:
            if cover.intersect_segment(test*SCALE,Sites.EYE*SCALE).is_empty() and bed.ground.intersect_segment(test*SCALE,Sites.EYE*SCALE).is_empty():
                score += 1.24
            else:
                score -= 0.48
        if not cover.intersect_segment(p*SCALE,(p+bed.frame.y*(radius*2.2))*SCALE).is_empty(): score -= 1.73
        if score>best:
            best = score
            choice = p
    return choice

func _on_rock(delta: Vector3) -> Vector3:
    var q := bed.project(home+tilt*delta,bed.frame.y)
    return q if q.is_finite() else home

# The metal widens again at a kink or fork. Facet ridges remain coherent
# from one cross section to the next, even on a very small sprig.
func _rib(a: Vector3, b: Vector3, width: float, taper: float) -> void:
    var axis := (b-a).normalized()
    var u := axis.cross(tilt.z).normalized()
    var v := axis.cross(u)
    var color := Color(rng.randf(),_f(0.35,0.91),rng.randf(),1.0)
    var prev := PackedVector3Array()
    var prev_at := a
    var phase := _f(0,TAU)
    var offset := u*_f(-0.37,0.37)*width
    for k in 6:
        var t := [0.0,0.17,0.49,0.76,0.9,1.0][k] as float
        var r: float = width*lerpf(1.0,taper,t)*[0.59,1.0,0.92,1.26,1.19,0.54][k]
        var p := a.lerp(b,t)+offset*sin(PI*t)
        var row := PackedVector3Array()
        for j in 7:
            var angle := j*TAU/7+phase+0.33*t
            var point := p+r*(u*cos(angle)*_f(0.91,1.18)+v*sin(angle)*_f(0.46,0.86))
            row.append(point)
        for j in 7:
            if k==0:
                branch.triangle(a,row[j-1],row[j],-axis,color)
            else:
                var n := row[j-1]+row[j]-p*2.0
                branch.triangle(prev[j-1],row[j-1],row[j],n,color)
                branch.triangle(prev[j-1],row[j],prev[j],prev[j]+prev[j-1]-prev_at*2.0,color)
                if k==5: branch.triangle(p,row[j],row[j-1],axis,color)
        prev = row
        prev_at = p

func _sprig(at: Vector3, axis: Vector3, length_v: float, width_v: float, depth: int) -> void:
    var b := at+axis*length_v
    _rib(at,b,width_v,_f(0.56,0.91))
    if depth<1:
        if rng.randf()<0.72:
            _nodule(b,Vector3(1.52,0.94,1.23)*width_v,6,4)
        return
    var forks := 3 if rng.randf()<0.37 else 2
    for k in forks:
        var off := _f(-0.31,0.21)
        if k==1: off = _f(0.72,1.34)
        if k==2: off = _f(-1.28,-0.67)
        off *= 1 if rng.randf()<0.5 else -1
        var d := axis.rotated(tilt.z,off).rotated(tilt.x,_f(-0.39,0.42))
        var child := at.lerp(b,_f(0.47,0.82) if k else 0.89)
        _sprig(child,d,length_v*_f(0.52,0.84),width_v*_f(0.49,0.79),depth-1)

func _copper(span: float) -> void:
    var hand := -1.0 if rng.randf()<0.5 else 1.0
    var axis := Vector3(hand*_f(0.09,0.43),1,_f(-0.33,0.27)).normalized()
    _sprig(home-tilt.y*0.045,tilt*axis,span*1.04,span*0.244,3)
    _sprig(home-tilt.y*0.032,tilt*Vector3(-hand*0.86,0.73,0.14).normalized(),span*0.91,span*0.18,2)
    for j in rng.randi_range(10,18):
        var p := _on_rock(Vector3(_f(-0.98,0.94),0,_f(-0.51,0.63))*span)
        var r := _f(0.09,0.38)*span
        bed.shade(p,r*1.34)
        _nodule(p,Vector3(1.22,_f(0.73,1.6),0.78)*r,7,5)

# Irregular contact twins between botryoids. Store latitude and longitude
# for a radial, fibrous texture with independent growth fronts.
func _nodule(p: Vector3, radii: Vector3, div: int, rings: int) -> void:
    var rot := tilt*Basis.from_euler(Vector3(_f(-0.73,0.67),_f(-0.47,0.43),_f(-0.69,0.57)))
    var drift := _f(-0.37,0.37)
    var phase := rng.randf()
    var prev := PackedVector3Array()
    var prev_uv := PackedVector2Array()
    var color := Color(phase,_f(0.28,0.84),rng.randf(),1)
    for i in rings+1:
        var t := -PI/2.0+PI*i/rings
        var row := PackedVector3Array()
        var uv := PackedVector2Array()
        for j in div:
            var a := TAU*j/div
            var bump := 1.0+0.083*sin(3.0*a+phase*6.28)+0.072*cos(2.0*a+t)
            var v := Vector3(cos(a)*cos(t)*bump,sin(t),sin(a)*cos(t)*bump)
            v.x += drift*v.y
            if i==0 or i==rings:
                v = Vector3(drift,1,0)*signf(t)
            else:
                v *= _f(0.89,1.13) if metal else _f(0.981,1.024)
            row.append(p+rot*(v*radii))
            uv.append(Vector2(a,t))
        if i>0:
            for j in div:
                if i<rings:
                    _facet(prev[j-1],row[j-1],row[j],p,color,prev_uv[j-1],uv[j-1],uv[j])
                if i>1:
                    _facet(prev[j-1],row[j],prev[j],p,color,prev_uv[j-1],uv[j],prev_uv[j])
        prev = row
        prev_uv = uv

func _facet(a: Vector3, b: Vector3, c: Vector3, p: Vector3, tint: Color,
        u: Vector2, v: Vector2, w: Vector2) -> void:
    var n := (c-a).cross(b-a).normalized()
    var outward := n.dot(a-p)>0
    if not outward: n = -n
    var blend := 0.0 if metal else 0.67
    if v.x<u.x-PI: v.x += TAU
    if w.x<u.x-PI: w.x += TAU
    var na := n.lerp((a-p).normalized(),blend).normalized()
    var nb := n.lerp((b-p).normalized(),blend).normalized()
    var nc := n.lerp((c-p).normalized(),blend).normalized()
    branch.vertex(a,na,tint,u)
    if outward:
        branch.vertex(b,nb,tint,v)
        branch.vertex(c,nc,tint,w)
    else:
        branch.vertex(c,nc,tint,w)
        branch.vertex(b,nb,tint,v)

func _malachite(span: float) -> void:
    var groups := rng.randi_range(4,7)
    for k in groups:
        var a := TAU*k/groups
        var d := _f(0.42,0.96) if k else 0.
        var pos := Vector3(cos(a),0,0.73*sin(a))*d*span
        var foot := _on_rock(pos)
        var r := span*(0.78 if k==0 else _f(0.28,0.61))
        var at := foot+tilt.y*r*_f(0.22,0.53)
        bed.shade(foot,r*1.53)
        _nodule(at,Vector3(_f(0.82,1.17),_f(0.78,1.23),0.93)*r,15,10)
        for i in rng.randi_range(3,6):
            var t := _f(0,TAU)
            var q := Vector3(cos(t),_f(-0.31,0.94),sin(t)).normalized()
            var b := at+tilt*q*r*0.78
            _nodule(b,Vector3(1,_f(0.87,1.47),1)*r*_f(0.22,0.46),10,7)

func _hair(foot: Vector3, shaft: Vector3, bend: Vector3, size: float) -> void:
    var tip := foot+shaft
    var knee := foot+shaft*0.63+bend
    var u := shaft.cross(tilt.z).normalized()*size
    var v := shaft.normalized().cross(u)
    var t := rng.randf()
    var dark := Color(t,0.0,rng.randf(),1)
    var light := Color(t,1.0,dark.b,1)
    var prev := u
    for k in 3:
        var angle := TAU*(k+1)/3
        var dir := u*cos(angle)+v*sin(angle)
        var n := (prev+dir).normalized()
        var a := knee+prev*0.76
        var b := knee+dir*0.76
        branch.triangle(foot+prev,foot+dir,b,n,dark)
        branch.triangle(foot+prev,b,a,n,dark)
        branch.triangle(a,b,tip,n,light)
        prev = dir

func _felt(span: float) -> void:
    var wave := _f(-0.52,0.49)
    for k in 15:
        var x := (k-7.0)/7.0
        var a := _f(0,TAU)
        var delta := Vector3(x,0,0.25*sin(x*3.0)+_f(-0.32,0.32))*span
        var foot := _on_rock(delta)
        var height := span*_f(0.47,0.92)*(1.0-0.39*absf(x))
        var drift := Vector3(wave+0.38*cos(a),1.0,0.23*sin(a)+0.34)
        bed.shade(foot,height*0.69)
        for h in rng.randi_range(32,56):
            var source := _on_rock(delta+Vector3(_f(-0.19,0.19),0,_f(-0.22,0.19))*span)
            var path := (drift+Vector3(_f(-0.48,0.47),0,_f(-0.66,0.51))).normalized()
            var arc := tilt*Vector3(_f(-0.033,0.034),0.013,_f(-0.021,0.043))*height
            _hair(source-tilt.y*0.009,tilt*path*height*_f(0.62,1.34),arc,span*_f(0.009,0.024))
