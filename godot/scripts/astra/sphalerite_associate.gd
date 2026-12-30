## One quieter accessory mineral in a pocket on the front lip.
## Galena cleaves into stepped cubes. Saddle dolomite warps its rhombs.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Grain := preload("res://scripts/astra/sphalerite_grain.gd")
const Host := preload("res://scripts/astra/sphalerite_host.gd")
const Poly := preload("res://scripts/astra/alex_poly.gd")
const SADDLE_SPAR := false
const GALENA_KEY := "sph_galena"
const SPAR_KEY := "sph_dolomite"

# The only companion draw and the only builder for the temporary galena.
static func choose(roll: float) -> String:
    if roll<.36: return SPAR_KEY if SADDLE_SPAR else ""
    return GALENA_KEY if roll<.62 else ""

var rng := RandomNumberGenerator.new()
var mesh := Batch.new()
var lead: bool
var foot: Vector3
var pin: Array
var main_radius: float
var basis: Basis
var at: Vector3
var size: float
var bend: float
var aspect: Vector3
var target := -INF
var main := true
var texture_seed: float

func _f(low: float,high: float) -> float:
    return rng.randf_range(low,high)

func _exposed(host: Host, gems: Array[Grain], p: Vector3) -> bool:
    var sight := (Vector3(0.,1.98,7.23)-p).normalized()
    if host.screens(p,sight): return false
    for g in gems:
        if g.occludes(p,sight): return false
    return true

func _seat(host: Host, gems: Array[Grain]) -> Vector3:
    var best := -INF
    var chosen := host.footing(Vector2(0.,host.size.y*.61))
    var flank := _f(-1.03,1.03)
    for i in 106:
        var theta := _f(-1.176,1.176)
        var v := Vector2(sin(theta),cos(theta))
        var p := host.footing(v*host.size*_f(.461,.798))
        if p.y<-.181: continue
        var rim := 0.
        for side in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
            var sample_v := host.footing(Vector2(p.x,p.z)+side*main_radius*1.04)
            rim+=smoothstep(.046,.202,p.y-sample_v.y)
        var near := INF
        var cover := INF
        var center := p+Vector3.UP*main_radius*.62
        for g in gems:
            near=minf(near,g.gap(center))
            cover=minf(cover,g.gap(center+Vector3.BACK*main_radius*1.42))
        var exposed := smoothstep(-.075,.07,near)*smoothstep(-.04,.102,cover)
        var close := 1.-smoothstep(.078,.39,absf(near-.122))
        var spot := 1.-.72*absf(theta-flank)+.19*v.y
        var score := exposed*1.39+close*.44+spot+p.y*.38+_f(-.078,.078)-rim*.89
        if score>best and not _exposed(host,gems,center+Vector3.BACK*main_radius*.68):
            score-=2.7
        if score>best:
            chosen=p
            best=score
    # A steeply raked outcrop may only have free space low on the lip.
    if best<.45:
        for i in 106:
            var theta := _f(-1.43,1.43)
            var v := Vector2(sin(theta),cos(theta))
            var p := host.footing(v*host.size*_f(.628,.884))
            if p.y<-.39: continue
            var center := p+Vector3.UP*main_radius*.55
            if not _exposed(host,gems,center): continue
            var foothold := 0.
            for side in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
                var sample_v := host.footing(Vector2(p.x,p.z)+side*main_radius*.94)
                foothold+=smoothstep(-.17,-.024,sample_v.y-p.y)
            var score := 1.+.47*foothold-.43*absf(theta-flank)+p.y*1.43
            if score>best:
                chosen=p
                best=score
    return chosen

func _warp(v: Vector3) -> Vector3:
    if lead: return v*aspect
    # A saddle raises one diagonal while depressing the other. The
    # opposite face follows it, keeping a solid thickness at the rim.
    return Vector3(v.x+.327*v.y+.254*v.z,
        v.y+bend*v.x*v.z+.09*(v.x*v.x-v.z*v.z),
        v.z+.23*v.y-.112*v.x)*aspect

func _vertex(p: Vector3, n: Vector3, tint: Color, uv: Vector2, edge: float) -> void:
    mesh.vertex(p,n,tint,uv)
    mesh.film.append(Vector2(edge,texture_seed))

func _tri(a: Vector3,b: Vector3,c: Vector3,
        u: Vector3,v: Vector3,center: Vector3,tint: Color,margin: Vector3) -> void:
    var x := at+basis*_warp(a)*size
    var y := at+basis*_warp(b)*size
    var z := at+basis*_warp(c)*size
    var n := (y-x).cross(z-x)
    n=n.normalized()
    var q := (x+y+z)/3.
    if main:
        var score := (q-at).dot(Grain.EYE)/size+.37*n.dot(Grain.EYE)-.38*q.distance_to(at)/size
        if score>target:
            target=score
            pin=[q,n]
    _vertex(x,n,tint,Vector2(u.dot(a-center),v.dot(a-center)),margin.x)
    _vertex(z,n,tint,Vector2(u.dot(c-center),v.dot(c-center)),margin.z)
    _vertex(y,n,tint,Vector2(u.dot(b-center),v.dot(b-center)),margin.y)

func _piece(host: Host, pos: Vector3, frame: Basis, r: float) -> void:
    at=pos
    size=r
    basis=frame
    texture_seed=rng.randf()
    var shape := Poly.new()
    if lead:
        bend=0.
        aspect=Vector3(_f(.92,1.09),_f(.77,1.13),_f(.91,1.08))
        for axis in Grain.PAIR:
            shape.cut(axis,_f(1.87,1.98))
            shape.cut(-axis,_f(1.848,1.973))
    else:
        bend=_f(.24,.53)
        aspect=Vector3(1.,_f(.39,.72),_f(.73,.97))
    for axis in Grain.FACE:
        shape.cut(axis,_f(2.19,2.77))
        shape.cut(-axis,_f(2.24,2.91))
    host.shadow(pos,r*1.47)
    var steps := 1 if lead else 4 if r>.09 else 2
    for i in shape.faces.size():
        var poly := shape.faces[i]
        if poly.size()<3: continue
        var n := shape.planes[i].normal
        var u := n.cross(Vector3.UP if absf(n.y)<.8 else Vector3.RIGHT).normalized()
        var v := n.cross(u)
        var center := Poly.mean(poly)
        var tint := Color(rng.randf(),1. if i>=6 else 0.,_f(.16,.79),1. if main else .41)
        for k in poly.size():
            var a := poly[k-1]
            var b := poly[k]
            var width := (a-center).cross(b-center).length()/maxf(.0001,a.distance_to(b))
            if steps==1:
                _tri(a,b,center,u,v,center,tint,Vector3(0.,0.,width))
                continue
            # The bent rhombs need samples along the shared edges as well.
            # Integer barycentric weights give identical boundary positions
            # even if the neighbouring face runs in the opposite direction.
            var points := PackedVector3Array()
            for row in range(steps+1):
                for col in range(steps+1-row):
                    points.append((a*(steps-row-col)+b*col+center*row)/steps)
            var k0 := 0
            for row in steps:
                var lower := width*row/steps
                var upper := width*(row+1)/steps
                var next := k0+steps-row+1
                for j in range(steps-row):
                    var x := points[k0+j]
                    var y := points[k0+j+1]
                    var z := points[next+j]
                    _tri(x,y,z,u,v,center,tint,Vector3(lower,lower,upper))
                    if j+1<steps-row:
                        _tri(y,points[next+j+1],z,u,v,center,tint,Vector3(lower,upper,upper))
                k0=next

func build(seed_v: int, host: Host, gems: Array[Grain], galena: bool) -> void:
    rng.seed=seed_v ^ 0x65239cf
    lead=galena
    main_radius=_f(.119,.15) if lead else _f(.127,.162)
    foot=_seat(host,gems)
    var flip := -1. if foot.x<0. else 1.
    var yaw := _f(.46,.93)*flip
    var frame := Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,_f(-.32,.32))*Basis(Vector3.BACK,_f(-.39,.43))
    var hub := foot+Vector3.UP*main_radius*(.29 if lead else .18)
    if not lead: frame=Basis(Vector3.BACK,-.44*flip)*frame
    _piece(host,hub,frame,main_radius)
    main=false
    if lead:
        for i in rng.randi_range(2,5):
            var direction := Vector3.RIGHT if i%2 else Vector3.UP
            var center := hub+frame*(direction*.87+Vector3.BACK*_f(.22,1.03))*main_radius
            _piece(host,center,frame.rotated(Vector3.UP,_f(-.044,.07)),main_radius*_f(.236,.56))
    else:
        var count := rng.randi_range(4,8)
        for i in count:
            var turn := TAU*float(i)/count
            var direction := Vector3(.74*cos(turn),_f(.09,.47),.66*sin(turn))
            var petal := Basis(Vector3.UP,turn)*Basis(Vector3.BACK,_f(.42,1.18))
            _piece(host,hub+direction*main_radius,petal,main_radius*_f(.47,.911))
    var trend := Vector2(-flip,.13)
    for i in rng.randi_range(6,14):
        var t := _f(-.58,1.)
        var xz := Vector2(foot.x,foot.z)+main_radius*(trend*(t*2.77)+Vector2(_f(-.53,.39),_f(-.74,.65)))
        var p := host.footing(xz)
        if p.y<-.181 or absf(p.y-foot.y)>.143: continue
        var r := main_radius*_f(.227,.72)*(1.-.39*absf(t))
        var tilt := frame.rotated(Vector3.RIGHT,_f(-.4,.74)).rotated(Vector3.UP,_f(-1.12,1.29))
        _piece(host,p+Vector3.UP*.233*r,tilt,r)

func finish(parent: Node3D, mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("galena",lead)
    mat.set_shader_parameter("pocket",foot)
    mesh.finish(parent,"Galena" if lead else "Dolomite",mat,GALENA_KEY if lead else SPAR_KEY)
