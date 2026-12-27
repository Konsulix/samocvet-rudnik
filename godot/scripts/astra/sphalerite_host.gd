## A closed chunk with a sloping roof, tilted shear planes and a fresh,
## angular break below. All adjoining faces sample the same displaced edges.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Poly := preload("res://scripts/astra/alex_poly.gd")
const GRID := 96
const BORDER := 1.24
const COLOURS := [Color("536579"),Color("b8a58d"),Color("825748")]

var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var mesh := Batch.new()
var kind: int
var size: Vector2
var thickness: float
var levels := PackedFloat32Array()
var slopes := PackedVector3Array()
var shade := PackedFloat32Array()
var drift: Vector2
var phase: float
var split: Vector3
var roof: float
var shoulder: float
var hollow: float

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _init(seed_v: int, shape: int, extent: Vector2, height: float) -> void:
    rng.seed=seed_v
    phase=rng.randf()
    kind=shape
    size=extent
    thickness=height
    noise.seed=rng.randi()
    noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    noise.frequency=1.0
    noise.fractal_type=FastNoiseLite.FRACTAL_NONE
    drift=Vector2(_f(-.247,.247),_f(-.14,.056))
    split=Vector3(_f(-.28,.28),1.,_f(-.27,.27)).normalized()
    roof=_f(-.014,.055)
    shoulder=lerpf(.016,.254,fmod(phase*11.37,1.))
    hollow=lerpf(-.55,.55,fmod(phase*7.18,1.))
    var hull := Poly.new()
    var start := _f(0.,TAU)
    var count := rng.randi_range(6,9)
    for i in count:
        var theta := start + TAU*float(i)/count + _f(-.128,.128)
        var r := Vector3(cos(theta),0.,sin(theta))
        hull.cut(r+Vector3.UP*_f(-.231,.112),_f(.824,1.063))
        # The lower cleavage planes remove unequal portions of the foot.
        if rng.randf()<.78: hull.cut(r+Vector3.DOWN*_f(.57,.859),_f(1.002,1.346))
        if rng.randf()<.67: hull.cut(r+Vector3.UP*_f(.35,.67),_f(1.13,1.37))
    hull.cut(Vector3(_f(-.92,.92),-1.,_f(-.95,.95)),_f(.72,1.01))
    hull.cut(Vector3(_f(-.97,.97),-1.,_f(-.72,.75)),_f(.82,1.19))
    hull.cut(Vector3(_f(-.23,.23),1.,_f(-.39,.31)),_f(.90,1.09))
    var scale_v := Vector3(size.x,thickness*.5,size.y)
    for i in hull.faces.size():
        var poly := hull.faces[i]
        if poly.size()<3: continue
        var mid := Poly.mean(poly)
        var normal := (hull.planes[i].normal/scale_v).normalized()
        var weather := clampf(.43+.49*normal.y+_f(-.31,.27),.03,1.)
        var color := Color(weather,_f(.14,.84),_f(.22,.91),1.)
        for k in poly.size():
            _patch(poly[k-1],poly[k],mid,normal,color)
    _elevations()

func _break(p: Vector3) -> Vector3:
    var q := Vector3(p.x*size.x,(p.y-1.)*thickness*.5,p.z*size.y)
    var broad := noise.get_noise_3dv(q*2.01)
    var slabs := noise.get_noise_3dv(q*Vector3(3.9,7.44,3.8)+Vector3(7,1,1))
    var chips := noise.get_noise_3dv(q*17.64)
    var side := smoothstep(.47,1.08,Vector2(p.x,p.z).length())
    var level := split.dot(q)+.061*broad+.008*chips+phase*.245
    var lip := smoothstep(-.051,.039,level+.27)-smoothstep(-.033,.048,level+.173)
    var face := smoothstep(.16,.76,.53+.58*broad)*.67+.27
    var shear := .043*broad+face*(.023*slabs+.012*chips)-.038*lip
    var tilt := Vector2(p.x,p.z).dot(drift)
    var drop := .5-.5*p.y
    var rake := maxf(0.,p.x*signf(drift.x)-.24*p.z-.25)
    var notch := maxf(0.,.236-absf(p.x-hollow+.091*p.z)+.037*slabs)*side
    q.x+=p.x*shear+.009*slabs+(.67*tilt+.027*broad)*drop
    q.z+=p.z*shear-.014*broad+.016*slabs*drop
    q.z-=notch*.48*p.z
    q.y+=tilt*(.46+.54*side)+roof+drop*.048*broad
    q.y+=shoulder*rake*(1.-.84*drop)-.385*notch
    q.y+=(.029+.021*side)*broad+face*(.019*slabs+.013*chips)-.013*lip
    return q

# Winding is decided before displacement. A crumpled strip is allowed
# to fold back on itself, but may never flip a single triangle inside out.
func _triangle(a: Vector3,b: Vector3,c: Vector3,normal: Vector3,paint: Color,uv: Vector2) -> void:
    var n := (c-a).cross(b-a).normalized()
    if n.length_squared()<.5: n=normal
    mesh.vertex(a,n,paint,uv)
    mesh.vertex(b,n,paint,uv)
    mesh.vertex(c,n,paint,uv)

func _patch(a: Vector3,b: Vector3,c: Vector3,normal: Vector3,paint: Color) -> void:
    const STEPS := 15
    if (b-a).cross(c-a).dot(normal)>0.:
        var tmp := a
        a=b
        b=tmp
    var uv := Vector2(normal.x*normal.x,normal.z*normal.z)
    var last := PackedVector3Array()
    for i in range(STEPS+1):
        var row := PackedVector3Array()
        for j in range(STEPS+1-i):
            var p := (a*(STEPS-i-j)+b*j+c*i)/float(STEPS)
            row.append(_break(p))
            if i==0: continue
            _triangle(last[j],last[j+1],row[j],normal,paint,uv)
            if j>0: _triangle(last[j],row[j],row[j-1],normal,paint,uv)
        last=row

func grid(p: Vector2) -> Vector2:
    return (p/(size*BORDER)*.5+Vector2(.5,.5))*(GRID-1)

# Capture the uppermost triangle at each texel, including overhangs.
# Keeping heights on the CPU lets the smaller grains find a true footing.
func _elevations() -> void:
    levels.resize(GRID*GRID)
    levels.fill(-2.)
    slopes.resize(GRID*GRID)
    shade.resize(GRID*GRID)
    var vertices := mesh.positions
    for i in range(0,vertices.size(),3):
        if mesh.normals[i].y<.014: continue
        var a := vertices[i]
        var b := vertices[i+1]
        var c := vertices[i+2]
        var v := grid(Vector2(a.x,a.z))
        var v1 := grid(Vector2(b.x,b.z))
        var v2 := grid(Vector2(c.x,c.z))
        var low := v.min(v1).min(v2).ceil().max(Vector2.ZERO)
        var high := v.max(v1).max(v2).floor().min(Vector2.ONE*(GRID-1))
        if low.x>high.x or low.y>high.y: continue
        var e := v1-v
        var f := v2-v
        var det := e.cross(f)
        if absf(det)<1.e-7: continue
        var u := Vector2(f.y,-f.x)/det
        var w := Vector2(-e.y,e.x)/det
        for z in range(int(low.y),int(high.y)+1):
            for x in range(int(low.x),int(high.x)+1):
                var p := Vector2(x,z)-v
                var t := u.dot(p)
                var s := w.dot(p)
                if t<0. or s<0. or t+s>1.: continue
                var k := x+GRID*z
                var height := a.y+t*(b.y-a.y)+s*(c.y-a.y)
                if height>levels[k]:
                    levels[k]=height
                    slopes[k]=mesh.normals[i]

func footing(xz: Vector2) -> Vector3:
    var g := Vector2i(grid(xz).round())
    g=g.clampi(0,GRID-1)
    var p := (Vector2(g)*(2./(GRID-1))-Vector2.ONE)*size*BORDER
    return Vector3(p.x,levels[g.x+g.y*GRID],p.y)

# A high lip between the camera and a small companion can conceal it.
func screens(p: Vector3, direction: Vector3) -> bool:
    for k in 18:
        var q := p+direction*(.009+.037*k)
        if q.z>size.y*BORDER: break
        if footing(Vector2(q.x,q.z)).y>q.y+.008: return true
    return false

func shadow(p: Vector3, radius: float) -> void:
    var g := grid(Vector2(p.x,p.z))
    var half := Vector2.ONE*radius/size*(GRID-1)/BORDER
    var low := Vector2i((g-half).floor()).clampi(0,GRID-1)
    var high := Vector2i((g+half).ceil()).clampi(0,GRID-1)
    for y in range(low.y,high.y+1):
        for x in range(low.x,high.x+1):
            var k := x+y*GRID
            var delta := (Vector2(x,y)-g)*size*(2.*BORDER/(GRID-1))
            var d := delta.length_squared()+pow(levels[k]-p.y,2.)
            shade[k]=maxf(shade[k],1.-smoothstep(.19,2.1,d/(radius*radius)))

func texture_map() -> ImageTexture:
    var raw := PackedByteArray()
    raw.resize(2*GRID*GRID)
    for k in levels.size():
        raw[2*k]=clampi(roundi(170.+123.*levels[k]),0,255)
        raw[2*k+1]=roundi(255.*shade[k])
    return ImageTexture.create_from_image(Image.create_from_data(GRID,GRID,false,Image.FORMAT_RG8,raw))
