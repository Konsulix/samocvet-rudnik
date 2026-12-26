## Two impossible growth laws for a crystal plate. The same stepped
## cleavage can close with a half turn or fuse across a woven seam.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const SEGMENTS := 112
const STRIPS := 52

class Station:
    var center: Vector3
    var basis: Basis
    var width: float
    var thickness: float
    var along: float
    var tone: float
    var ambient: float
    var skew: float
    var points := PackedVector3Array()

var ink: Batch
var rng: RandomNumberGenerator
var iron: float
var rough: float
var shift: float
var hand: float
var cross := PackedVector2Array()
var pin := []
var flanks: Array[Transform3D] = []
var focus := Vector3.ZERO
var pin_score := 0.0
var frame: Basis
var root: Vector3
var reach: Vector2
var turn: float
var phase: float
var spacing: float
var rise: float
var a: Vector3
var b: Vector3
var tint: Color

func _init(mesh: Batch, stream: RandomNumberGenerator, tone: float, wear: float, sign_v: float) -> void:
    ink = mesh
    rng = stream
    iron = tone
    rough = wear
    hand = sign_v
    phase = _f(0.,TAU)
    # Opposite halves must be point-symmetric for a seamless half turn.
    cross = PackedVector2Array([
        Vector2(-1.,.51),Vector2(-.931,.824),Vector2(-.861,.831),
        Vector2(-.825,.928),Vector2(-.583,.949),Vector2(-.546,.982),
        Vector2(-.18,1.),Vector2(.23,.989),Vector2(.711,.954),
        Vector2(.737,.901),Vector2(.928,.886),Vector2(1.,.636)])
    var n := cross.size()
    for i in n: cross.append(-cross[i])

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func _section(st: Station, tangent: Vector3, across: Vector3) -> void:
    var v := tangent.normalized()
    var u := (across-v*across.dot(v)).normalized()
    var w := u.cross(v)
    st.basis = Basis(u,v,w)
    for xy in cross:
        var z := xy.y*st.thickness
        st.points.append(st.center+u*(xy.x*st.width+z*.237)+v*xy.x*st.skew+w*z)
    var direction := Vector3(.0,.196,.981)
    var score := maxf(.0,st.center.y+.23)*(.23+.77*absf(w.dot(direction)))*st.ambient
    if score>pin_score:
        pin_score = score
        var outward := w if w.dot(direction)>.0 else -w
        var index := 6 if w.dot(direction)>.0 else 6+(cross.size()>>1)
        pin = [st.points[index],outward]
        focus = st.center

func _add(st: Station, i: int, n: Vector3) -> void:
    var p := cross[i]
    tint.r = st.tone
    ink.vertex(st.points[i],n,tint,Vector2(st.width,1.))
    ink.film.append(Vector2(st.thickness,st.ambient))
    ink.optical.append(p.x)
    ink.optical.append(st.along)
    ink.optical.append(p.y)
    ink.optical.append(0.)
    ink.rotations.append(ink.rotation.x)
    ink.rotations.append(ink.rotation.y)
    ink.rotations.append(ink.rotation.z)
    ink.rotations.append(ink.rotation.w)

func _cap(st: Station, side: float) -> void:
    ink.rotation = st.basis.get_rotation_quaternion()
    var axis := st.basis.y*side
    for i in range(1,cross.size()-1):
        var pa := st.points[i]-st.points[0]
        var pb := st.points[i+1]-st.points[0]
        if pa.cross(pb).dot(axis)>.0:
            _add(st,0,axis)
            _add(st,i+1,axis)
            _add(st,i,axis)
        else:
            _add(st,0,axis)
            _add(st,i,axis)
            _add(st,i+1,axis)

func _sweep(sections: Array[Station], joined: bool) -> void:
    tint = Color(.5,rough,shift,250./255.)
    for j in range(1,sections.size()):
        var c := sections[j-1]
        var d := sections[j]
        ink.rotation = c.basis.get_rotation_quaternion()
        for i in cross.size():
            var edge_a := c.points[i]-c.points[i-1]
            var edge_b := d.points[i]-d.points[i-1]
            var v := d.points[i]-c.points[i]+d.points[i-1]-c.points[i-1]
            var normal := (edge_a+edge_b).cross(v).normalized()
            var na := normal
            var nb := normal
            if j>1:
                var e := sections[j-2]
                var tangent := d.points[i]+d.points[i-1]-e.points[i]-e.points[i-1]
                na = normal.lerp(edge_a.cross(tangent).normalized(),.669).normalized()
            if j<sections.size()-1:
                var e := sections[j+1]
                var tangent := e.points[i]+e.points[i-1]-c.points[i]-c.points[i-1]
                nb = normal.lerp(edge_b.cross(tangent).normalized(),.669).normalized()
            _add(c,i-1,na)
            _add(d,i-1,nb)
            _add(d,i,nb)
            _add(c,i-1,na)
            _add(d,i,nb)
            _add(c,i,na)
    if not joined:
        _cap(sections[0],-1.)
        _cap(sections[-1],1.)

func _trail(t: float) -> Vector3:
    var q := t-PI*.5
    var uneven := 1.+.058*cos(3.*q+phase)+.031*sin(5.*q-phase)
    var z := .178*sin(2.*q+phase)+.086*cos(q+phase)+.033*sin(5.*q)
    return root+frame*Vector3(reach.x*cos(q)*uneven,reach.y*sin(q)*uneven,z)

func _loop_axis(t: float) -> Vector3:
    var angle := turn+.5*t*hand+.319*sin(t+phase)+.127*sin(2.*t-phase)
    return frame*Vector3(sin(t)*cos(angle),-cos(t)*cos(angle),sin(angle))

func mobius(orientation: Basis) -> void:
    frame = orientation
    root = Vector3(.0,_f(.531,.642),-.042)
    reach = Vector2(_f(.603,.728),_f(.574,.742))
    shift = rng.randf()
    turn = _f(-.983,.837)*hand
    var stations: Array[Station] = []
    var width := _f(.257,.33)
    var depth := _f(.046,.089)
    var offset := _f(.137,.34)
    var bottom := 1.
    for j in SEGMENTS+1:
        var t := j*TAU/SEGMENTS
        var st := Station.new()
        st.center = _trail(t)
        st.width = width*(1.+.174*sin(3.*t+phase)+.159*sin(5.*t-phase)+.042*sin(14.*t)+.015*sin(27.*t+phase))
        st.thickness = depth*(1.+.172*cos(3.*t-phase)+.094*sin(t*7.))
        st.along = 4.*t/TAU
        st.ambient = .67+.33*smoothstep(-.38,.276,st.center.z)
        st.skew = -.06*cos(.5*t)*hand
        st.tone = clampf(iron+offset*sin(2.*t+phase),.034,.94)
        _section(st,_trail(t+.003)-_trail(t-.003),_loop_axis(t))
        for p in st.points: bottom = minf(bottom,p.y)
        stations.append(st)
    var delta := Vector3.DOWN*(bottom+.125)
    pin[0] += delta
    for st in stations:
        st.center += delta
        for i in st.points.size(): st.points[i] += delta
    for s: int in [rng.randi_range(16,25),rng.randi_range(78,93)]:
        for k in rng.randi_range(2,5):
            var st := stations[s+k*2]
            var dir := signf(st.basis.x.dot(st.center-root-delta))
            var at := st.center+st.basis.x*dir*st.width*.762
            flanks.append(Transform3D(st.basis,at))
    # Close on exactly the original vertices, with the two edges exchanged.
    var n := cross.size()
    for k in n:
        stations[-1].points[k] = stations[0].points[(k+(n>>1))%n]
    _sweep(stations,true)

func _thread(s: float, row: int, group: int) -> Vector3:
    var axes := a if group==0 else b
    var offset := (b if group==0 else a)*spacing*row
    var lift := cos(PI*(s/spacing+row+group))
    var z := rise*lift+.038*row+.027*s
    return root+frame*(axes*s+offset+Vector3.BACK*z)

func weave(orientation: Basis) -> void:
    frame = orientation
    root = Vector3(.0,_f(.514,.641),.0)
    var angle := _f(.653,.916)
    a = Vector3(hand*cos(angle),sin(angle),0.)
    b = Vector3(-a.x,a.y,0.)
    spacing = _f(.306,.36)
    rise = spacing*_f(.169,.234)
    for group in 2:
        for i in range(-1,2):
            shift = rng.randf()
            var stations: Array[Station] = []
            var lower := -spacing-_f(.21,.407)-maxf(i,0.)*.132
            var upper := spacing+_f(.215,.642)
            var half_width := spacing*(_f(.415,.55) if i==0 else _f(.239,.431))
            var shade := clampf(iron+_f(-.091,.108)+(.36 if group==1 else -.25),.036,.883)
            var cut := _f(.071,.263)
            var nick := _f(.37,.91)
            var skew := _f(.48,1.08)*signf(shift-.5)
            var arch := _f(-.32,.292)
            var cross_axis := (a if group==1 else -b)
            if hand<0.: cross_axis = -cross_axis
            for j in STRIPS+1:
                var s := lerpf(lower,upper,float(j)/STRIPS)
                var trim := minf(1.,minf((upper-s)/cut,(s-lower)/.158))
                var st := Station.new()
                st.center = _thread(s,i,group)
                var across := frame*(cross_axis+Vector3.BACK*(.139*sin(phase+s*5.+i*.65)+arch))
                st.width = half_width*lerpf(nick,1.,trim)*(1.+.126*sin(7.*s+phase+i)+.046*sin(18.*s+i)+.014*sin(58.*s))
                st.thickness = rise*(.57+.56*trim+.065*sin(s*11.+phase))
                st.skew = half_width*skew*smoothstep(spacing-.029,upper,s)
                st.along = s
                st.tone = clampf(shade+sin(s*4.8+i)*.12,.071,.925)
                var lift := cos(PI*(s/spacing+i+group))
                st.ambient = .184+.816*smoothstep(-1.,.27,lift)
                if absf(s)>spacing+.146: st.ambient = 1.
                var tangent := _thread(s+.003,i,group)-_thread(s-.003,i,group)
                _section(st,tangent,across)
                stations.append(st)
            if group==int(i==0):
                for j in range(STRIPS-7,STRIPS-2,2):
                    var st := stations[j]
                    var at := st.center+st.basis.x*st.width*.824
                    flanks.append(Transform3D(st.basis,at))
            _sweep(stations,false)
