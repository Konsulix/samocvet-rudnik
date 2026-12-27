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
var shade := PackedFloat32Array()
var drift: Vector2
var phase: float
var split: Vector3
var roof: float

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
    drift=Vector2(_f(-.16,.16),_f(-.21,.21))
    split=Vector3(_f(-.28,.28),1.,_f(-.27,.27)).normalized()
    roof=_f(-.041,.039)
    var hull := Poly.new()
    var start := _f(0.,TAU)
    var count := rng.randi_range(7,10)
    for i in count:
        var theta := start + TAU*float(i)/count + _f(-.128,.128)
        var r := Vector3(cos(theta),0.,sin(theta))
        hull.cut(r+Vector3.UP*_f(-.21,.13),_f(.83,1.07))
        # The lower cleavage planes remove unequal portions of the foot.
        if rng.randf()<.82: hull.cut(r+Vector3.DOWN*_f(.49,.94),_f(1.13,1.38))
        if rng.randf()<.78: hull.cut(r+Vector3.UP*_f(.35,.68),_f(1.09,1.34))
    hull.cut(Vector3(_f(-.72,.72),-1.,_f(-.82,.82)),_f(.75,1.01))
    hull.cut(Vector3(_f(-.84,.84),-1.,_f(-.58,.58)),_f(.89,1.19))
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
    var broad := noise.get_noise_3dv(q*2.83)
    var slabs := noise.get_noise_3dv(q*Vector3(5.1,10.8,5.1)+Vector3(7,1,1))
    var chips := noise.get_noise_3dv(q*20.8)
    var side := smoothstep(.47,1.08,Vector2(p.x,p.z).length())
    var level := split.dot(q)+.081*broad+.023*chips+phase*.31
    var lip := smoothstep(-.029,.025,level+.17)-smoothstep(-.014,.028,level+.113)
    var shear := .061*broad+.043*slabs+.028*chips+.083*lip
    var tilt := Vector2(p.x,p.z).dot(drift)
    var drop := .5-.5*p.y
    q.x+=p.x*shear+.035*slabs+(.245*tilt+.046*broad)*drop
    q.z+=p.z*shear-.03*broad+.063*slabs*drop
    q.y+=tilt*(.22+.78*side)+roof+drop*.114*broad
    q.y+=(.033+.069*side)*broad+.052*slabs+.024*chips-.018*lip
    return q

func _patch(a: Vector3,b: Vector3,c: Vector3,normal: Vector3,paint: Color) -> void:
    const STEPS := 11
    var last := PackedVector3Array()
    for i in range(STEPS+1):
        var row := PackedVector3Array()
        for j in range(STEPS+1-i):
            var p := (a*(STEPS-i-j)+b*j+c*i)/float(STEPS)
            row.append(_break(p))
            if i==0: continue
            mesh.triangle(last[j],last[j+1],row[j],normal,paint)
            if j>0: mesh.triangle(last[j],row[j],row[j-1],normal,paint)
        last=row

func grid(p: Vector2) -> Vector2:
    return (p/(size*BORDER)*.5+Vector2(.5,.5))*(GRID-1)

# Capture the uppermost triangle at each texel, including overhangs.
# Keeping heights on the CPU lets the smaller grains find a true footing.
func _elevations() -> void:
    levels.resize(GRID*GRID)
    levels.fill(-2.)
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
                levels[k]=maxf(levels[k],a.y+t*(b.y-a.y)+s*(c.y-a.y))

func footing(xz: Vector2) -> Vector3:
    var g := Vector2i(grid(xz).round())
    g=g.clampi(0,GRID-1)
    var p := (Vector2(g)*(2./(GRID-1))-Vector2.ONE)*size*BORDER
    return Vector3(p.x,levels[g.x+g.y*GRID],p.y)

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
