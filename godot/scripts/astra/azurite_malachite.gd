## A late replacement at the foot of the blue. Intergrown velvet
## hemispheres, a broken window across growth rings and silky sprays.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Sites := preload("res://scripts/astra/azurite_sites.gd")
const Matrix := preload("res://scripts/astra/azurite_matrix.gd")

var rng := RandomNumberGenerator.new()
var mesh := Batch.new()
var bed: Matrix
var home: Vector3
var size: float
var basis: Basis
var color: Color
var lobes := 0
var focus: Vector3
var style: float

func _init(sd: int, sites: Sites, sun: bool, wear: float) -> void:
    bed=sites.bed
    rng.seed=sd ^ 0x6fd013a
    style=rng.randf()
    size=clampf(_f(0.127,0.168)*sqrt(bed.width),0.121,0.197)
    var direction := -1.0 if rng.randf()<0.5 else 1.0
    var wanted := Vector2(direction*_f(0.43,0.64),_f(0.37,0.56))
    if sun: wanted=wanted.normalized()*0.99
    home=_landing(sites,wanted)
    var q := bed.frame.transposed()*home
    var axis := Vector2.from_angle(_f(-0.88,0.86))
    var crest := 0.42 if style>0.46 else 0.86
    var count := rng.randi_range(10,16)
    for i in count:
        var t := sqrt(float(i)/count)
        var a := i*2.39
        var v := (axis*cos(a)*2.1+axis.orthogonal()*sin(a))*size*t
        var at := bed.point(q.x+v.x,q.z+v.y)
        if not at.is_finite() or at.y<q.y-0.18: continue
        var p := bed.frame*at
        var r := size*(1.0-0.63*t)*_f(0.78,1.17)
        if i==0: r=size
        var normal := (bed.frame.y*0.78+Vector3.BACK*0.54+bed.frame.x*_f(-0.62,0.62)).normalized()
        var y := (normal+bed.frame.z*_f(-0.16,0.34)).normalized()
        var z := bed.frame.x.cross(y).normalized()
        basis=Basis(y.cross(z),y,z)*Basis(Vector3.UP,_f(-PI,PI))
        var center := p+bed.frame.y*r*_f(0.12,0.38)
        var open := (i==0 and style>0.33) or rng.randf()<wear*0.16+0.077
        if i==0: focus=center
        _lobe(center,r,open,19 if i<4 else 11)
        bed.press(p,r*1.11)
        if i==0 or rng.randf()<crest:
            _spray(center,r,open,i==0)
    # Smaller colonies recede into the same fissure.
    for i in 23:
        var t := _f(-2.87,2.93)
        var offset := axis*size*t+axis.orthogonal()*size*_f(-1.5,1.5)
        var at := bed.point(q.x+offset.x,q.z+offset.y)
        if not at.is_finite() or at.y<q.y-0.17: continue
        var p := bed.frame*at
        var r := size*_f(0.08,0.29)
        basis=bed.frame*Basis(Vector3.UP,t)
        _lobe(p,r,false,7)
        bed.press(p,r)
    if style<0.76: _replace(sites,sun)

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

# Early green alteration advances onto the nearest exposed blue face.
# Pick a vein at the contact, then measure each attachment separately:
# crossing a discontinuity in depth ends that branch of the crust.
func _replace(sites: Sites, sun: bool) -> void:
    var blue := sites.body
    var target := home+bed.frame.y*size*(0.6 if sun else 1.48)
    var best := -0.69
    var anchor := Vector3.INF
    for i in range(0,blue.positions.size(),3):
        var face := blue.normals[i]
        var facing := face.dot(Sites.VIEW)
        if facing<0.18: continue
        var p := (blue.positions[i]+blue.positions[i+1]+blue.positions[i+2])/3.0
        var h := bed.frame.y.dot(p)
        if h<0.04 or h>0.52: continue
        var score := 0.19*facing-p.distance_to(target)
        if score>best and sites.visible(p+face*0.0007):
            anchor=p
            best=score
    if not anchor.is_finite(): return
    var across := Vector3.RIGHT if anchor.x<0.0 else Vector3.LEFT
    var axis := (Vector3.UP*_f(0.37,1.1)+across*_f(-0.15,0.87)).normalized()
    var lateral := axis.cross(Sites.VIEW).normalized()
    var count := rng.randi_range(16,28)
    var crest := size*_f(0.33,0.62)
    for j in count:
        var t := sqrt(float(j)/count)
        var a := 2.396*j
        var q := anchor+size*t*(axis*(sin(a)*1.32+0.38)+lateral*cos(a)*0.63)
        var hit := sites.cover.intersect_segment((q+Sites.VIEW*0.172)*Sites.SCALE,(q-Sites.VIEW*0.196)*Sites.SCALE)
        if hit.is_empty(): continue
        var point: Vector3=hit.position/Sites.SCALE
        var normal: Vector3=hit.normal
        if normal.dot(Sites.VIEW)<0.14 or not sites.visible(point+normal*0.001): continue
        var r := crest*_f(0.58,1.17)*(1.0-0.76*t)
        basis=Basis(Quaternion(Vector3.UP,normal))*Basis(Vector3.UP,a)
        var center := point+normal*r*0.14
        var section := j==0 or rng.randf()<0.16
        _lobe(center,r,section,11 if j<5 else 7)
        if j==0 or j==3: _spray(center,r,section,false)

func _landing(sites: Sites, wanted: Vector2) -> Vector3:
    var best := -INF
    var pick := bed.mesh.positions[0]
    for i in range(0,bed.top_count,3):
        var n := bed.mesh.normals[i]
        if n.dot(bed.frame.y)<0.31: continue
        var p := (bed.mesh.positions[i]+bed.mesh.positions[i+1]+bed.mesh.positions[i+2])/3.0
        var q := bed.frame.transposed()*p
        var distance := Vector2(q.x,q.z).distance_to(wanted)
        var score := -distance+0.063*n.dot(Sites.VIEW)
        if score<=best: continue
        if not sites.visible(p+n*size*0.084): score-=1.1
        if not sites.visible(p+bed.frame.y*size): score-=1.6
        if score>best:
            pick=p
            best=score
    return pick

# U and V are local sections through each nodule, continuous across the
# cap. The banding shader reads them only on the fresh broken surfaces.
func _face(a: Vector3, b: Vector3, c: Vector3, n: Vector3, cut: bool) -> void:
    var normal := (c-a).cross(b-a)
    if normal.length_squared()<1e-14: return
    if normal.dot(n)<0.0:
        var tmp := c
        c=b
        b=tmp
        normal= -normal
    normal=(basis*normal).normalized()
    var tone := color
    tone.b=0.5 if cut else 0.0
    for p: Vector3 in [a,b,c]:
        var smooth_normal := normal if cut else normal.lerp((basis*p).normalized(),0.53).normalized()
        tone.a=clampf(0.54+0.54*p.y,0.07,1.0)
        mesh.local_vertex(p,smooth_normal,tone,Vector2(lobes,0.0))

func _lobe(center: Vector3, r: float, cut: bool, sides: int) -> void:
    mesh.origin=center
    mesh.frame=basis
    mesh.scale=r
    mesh.rotation=basis.get_rotation_quaternion()
    mesh.height=1.0
    lobes+=1
    color=Color(rng.randf(),rng.randf(),0)
    var flatten := _f(0.68,0.99)
    # Draw once even when the shell is whole. Breaking one nodule
    # must not move any neighbour to another point on the rock.
    var limit := _f(0.52,0.86)
    if not cut: limit=0.0
    var prev := PackedVector3Array()
    var rings := 7 if sides>10 else 4
    var phase := _f(-PI,PI)
    for k in range(rings+1):
        var t := float(k)/rings
        var lat := lerpf(limit,PI,t)
        var row := PackedVector3Array()
        for j in sides:
            var a := TAU*j/sides
            var noise := 0.086*sin(a*3+phase)+0.067*cos(a*5-phase)
            var rr := sin(lat)*(1.0+noise)*_f(0.934,1.055)
            if k==rings or (k==0 and not cut): rr=0
            row.append(Vector3(cos(a)*rr,cos(lat)*flatten,sin(a)*rr*0.89))
        for j in sides:
            if k==0:
                if cut: _face(Vector3.UP*row[j].y,row[j-1],row[j],Vector3.UP,true)
            else:
                _face(prev[j-1],row[j-1],row[j],prev[j-1]+row[j-1]+row[j],false)
                _face(prev[j-1],row[j],prev[j],prev[j-1]+row[j]+prev[j],false)
        prev=row

func _spray(center: Vector3, r: float, cut: bool, first: bool) -> void:
    var count := 151 if first else 59
    var lift := 1.21 if style<0.46 else 0.96
    var pole := basis.y
    for i in count:
        var a := i*2.39996+_f(-0.26,0.24)
        var angle := _f(0.89 if cut else 0.04,1.64)
        var ray := basis*Vector3(cos(a)*sin(angle),cos(angle),sin(a)*sin(angle))
        var u := ray.cross(pole).normalized()
        var v := ray.cross(u)
        var w := _f(0.009,0.037)
        var h := _f(0.74,1.12)*lift*(1.0+0.13*cos(a*4))
        var point := ray*h
        var foot := ray*0.38
        var neck := point*0.82
        var base := PackedVector3Array([u*w,v*w*0.8,-u*w,-v*w*0.8])
        var tone := Color(_f(0.05,1.0),rng.randf(),1.0)
        var uv := Vector2(lobes,0)
        for j in 4:
            var p := neck+base[j]
            var q := neck+base[j-1]
            mesh.triangle(center+r*foot,center+r*p,center+r*q,base[j]+base[j-1],tone,uv)
            mesh.triangle(center+r*point,center+r*p,center+r*q,ray,tone,uv)
    # Match the custom attribute spans of the nodules. Needle
    # shading uses its face normal, so it needs no local coordinates.
    var first_float := mesh.optical.size()
    mesh.optical.resize(mesh.positions.size()*4)
    mesh.rotations.resize(mesh.optical.size())
    for i in range(first_float,mesh.optical.size(),4):
        mesh.optical[i+1]=1.0
        mesh.rotations[i+3]=1.0

func finish(root: Node3D) -> void:
    var mat := ShaderMaterial.new()
    mat.shader=preload("res://shaders/astra/azurite_malachite.gdshader")
    mat.set_shader_parameter("grain",preload("res://assets/astra/pyrite_etch.png"))
    mat.set_shader_parameter("tone",style)
    mesh.finish(root,"Malachite",mat,"malachite")
