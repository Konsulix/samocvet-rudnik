## A dipping mineral bed. Its high shoulder grips the occiput and the
## front lip falls away under the jaw. All queries are in specimen space.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Share := preload("res://scripts/astra/common/rock_share.gd")
const Scan := preload("res://scripts/astra/skull_scan.gd")
const MAG := 64.0
const SEGMENTS := 44
const STONE := {
    "celestine":Vector3(.097,.075,.061),
    "trilobite":Vector3(.093,.059,.046),
    "ammonite":Vector3(.045,.062,.069),
    "wood":Vector3(.048,.059,.067),
    "amber":Vector3(.038,.051,.056),
    "opal":Vector3(.081,.042,.032),
    "selenite":Vector3(.051,.063,.078),
    "rhodochrosite":Vector3(.073,.067,.068),
    "fern":Vector3(.060,.078,.073),
    "agate":Vector3(.066,.083,.101),
    "sphalerite":Vector3(.071,.071,.085),
    "galena":Vector3(.106,.073,.046),
    "barite":Vector3(.099,.067,.055),
    "siderite":Vector3(.048,.065,.089),
    "nativecu":Vector3(.041,.067,.067),
    "chrysocolla":Vector3(.086,.061,.045),
    "malachite":Vector3(.080,.061,.049),
    "emerald":Vector3(.048,.057,.070),
    "aquamarine":Vector3(.093,.097,.117),
    "cuprite":Vector3(.071,.051,.041),
    "azurite":Vector3(.128,.083,.051),
    "hauyne":Vector3(.061,.049,.043),
    "hematite":Vector3(.112,.059,.039),
    "realgar":Vector3(.067,.054,.064),
    "olivine":Vector3(.047,.049,.044),
    "fulgurite":Vector3(.113,.072,.041),
    "obsidian":Vector3(.107,.069,.056),
    "aragonite":Vector3(.092,.058,.039),
    "sulphur":Vector3(.044,.057,.077),
    "amethyst2":Vector3(.058,.052,.065), "quartz":Vector3(.122,.078,.050),
    "smoky":Vector3(.15,.125,.095), "calcite":Vector3(.088,.064,.058),
    "garnet":Vector3(.095,.106,.112), "gold":Vector3(.090,.076,.065),
    "alexandrite":Vector3(.056,.076,.067), "fluorite":Vector3(.107,.081,.071),
    "pyrite":Vector3(.059,.068,.084)
}

var batch := Batch.new()
var top := TriangleMesh.new()
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var frame: Basis
var center: Vector3
var rx: float
var rz: float
var dip: float
var side: float
var depth: float
var scale_v: float
var seam: Vector3
var run: Vector3
var contacts := PackedVector3Array()
var share: Dictionary

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _roof(x: float,z: float) -> Vector3:
    var p := Vector3(rx*x,0,rz*z)
    # A saddle with a broken, higher lip on the near side.
    var rise := 0.13*x*x+0.07*x*side-0.09*z*z
    p.y = -dip*p.z+scale_v*(rise+0.116*noise.get_noise_3dv(p))
    return center+frame*p

func _shell() -> void:
    var rim := PackedVector2Array()
    var cleft := _f(0,TAU)
    for i in SEGMENTS:
        var a := TAU*(i+_f(-0.19,0.19))/SEGMENTS
        var radial := Vector2.from_angle(a)
        var r := 0.91+0.085*sin(3*a+cleft)+0.061*sin(7*a-2*cleft)+_f(-0.052,0.052)
        rim.append(radial*r)
    var last := PackedVector3Array()
    var pole := _roof(0,0)
    # Ordered radial strips, then split bedding planes down to a torn keel.
    var sink := PackedFloat32Array()
    for i in SEGMENTS: sink.append(_f(0.78,1.14))
    for k in 15:
        var ring := PackedVector3Array()
        for i in SEGMENTS:
            var u := rim[i]
            var point: Vector3
            if k<9:
                var t := (k+1.0)/9
                var q := u*(t+_f(-0.032,0.032) if k<8 else t)
                point = _roof(q.x,q.y)
            else:
                var j := k-9
                var down: float = [0.09,0.23,0.31,0.67,0.88,1.06][j]
                var slope: float = [1.035,0.97,1.01,0.88,0.63,0.34][j]
                var q := u*(slope+_f(-0.051,0.051))+Vector2(0.12,-0.09)*down
                point = _roof(q.x,q.y)
                point.y -= depth*down*sink[i]+scale_v*(0.14*q.x*q.x+0.07*q.x*side)*down
            ring.append(point)
        for i in SEGMENTS:
            var next := (i+1)%SEGMENTS
            var a := pole if k==0 else last[i]
            var b := ring[i]
            var c := ring[next]
            var d := pole if k==0 else last[next]
            _face(a,b,c)
            if k: _face(a,c,d)
        last=ring
    pole = center+frame*Vector3(0.07,-depth*1.21,-0.06)
    for i in SEGMENTS: _face(last[i],pole,last[(i+1)%SEGMENTS])
    top.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*MAG)*batch.positions)

func _face(a: Vector3,b: Vector3,c: Vector3) -> void:
    var n := (c-a).cross(b-a).normalized()
    var shade := Color(1,_f(0.69,1.0),0)
    for p: Vector3 in [a,b,c]: batch.vertex(p,n,shade)

func hit(at: Vector3) -> Dictionary:
    var q := Vector3(at.x,0,at.z)*MAG
    var ray := Vector3.UP*2*MAG
    var result := top.intersect_segment(q+ray,q-ray)
    if not result.is_empty(): result.position/=MAG
    return result

# How far a point under the roof hangs out below the slab's own underside; less than 0 — it is that deep inside.
func below(at: Vector3) -> float:
    var q := Vector3(at.x,0,at.z)*MAG
    var ray := Vector3.UP*2*MAG
    var under := top.intersect_segment(q-ray,q+ray)
    return -INF if under.is_empty() else under.position.y/MAG-at.y

# Keep the joint on the actual scan, including posed jaws. Only vertices
# near the roof can contribute to the contact shadow or seed a clod.
func _joint(growth: RefCounted) -> Vector3:
    var best := INF
    var source := Vector3.ZERO
    var aim := center+frame*Vector3(rx*side*0.52,0.08,-rz*0.14)
    for key: String in ["cranium","mandible"]:
        if not growth.parts.has(key): continue
        var part: Scan = growth.parts[key]
        for i in part.verts.size():
            var p: Vector3 = growth.basis*part.verts[i]
            var v := frame.transposed()*(p-center)
            if absf(v.y+dip*v.z)>0.42 or absf(v.x)>rx*1.13 or absf(v.z)>rz*1.13: continue
            var seat := hit(p)
            if seat.is_empty(): continue
            var d: float = p.y-seat.position.y
            if absf(d)<0.054: contacts.append(seat.position)
            if key!="cranium": continue
            var n: Vector3 = growth.basis*part.normals[i]
            var cost := 3.6*absf(d-0.008)+p.distance_to(aim)-0.125*n.z
            if cost<best:
                best=cost
                source=part.verts[i]
                seam=seat.position
    return source

func make(growth: RefCounted) -> void:
    var sd: int = growth.seed_v
    rng.seed = sd ^ 0x295a3
    noise.seed = sd ^ 0x661a1
    noise.frequency=4.5
    noise.fractal_octaves=4
    # Open area is measured on the finished specimen in skull_life.
    share = Share.roll(sd ^ 0x3910a,Vector3.ZERO)
    side = growth.hand
    var forward: Vector3 = growth.basis.z.slide(Vector3.UP).normalized()
    frame = Basis(Vector3.UP.cross(forward),Vector3.UP,forward)
    var id: String = growth.g.beast
    var mounted: bool = growth.lm.get("mount",false)
    var bird := id in ["raven","hornbill","spoonbill"]
    scale_v = 0.73 if bird else (1.13 if mounted else 1.0)
    var width: float = {"compact":0.55,"medium":0.64,"wide":0.72}[share.kind]
    rx = width*scale_v
    rz = _f(0.55,0.69)*scale_v
    depth = _f(0.29,0.425)*scale_v
    dip = _f(0.27,0.47)
    var z := -0.17
    var y := -0.185
    if id=="":
        z=-0.08
        y=-0.297
        dip=_f(0.55,0.74)
    elif mounted:
        z=-0.28
        dip=_f(0.70,0.90)
        y=-0.106
        rz*=0.80
    elif bird:
        z=-0.32
        y=-0.155
        if id=="spoonbill":
            z=-0.38
            y=0.11
            dip=0.83
    elif id=="wolf":
        y=-0.144
    elif id in ["trex","triceratops"]:
        y=-0.318
    elif id=="alligator":
        y=-0.113
    center = frame*Vector3(side*_f(0.028,0.105),y+_f(-0.027,0.037),z)
    _shell()
    var source := _joint(growth)
    run = frame*Vector3(side*_f(0.51,0.95),0,_f(0.35,0.93)).normalized()
    _vein(growth,source)
    _soil()

# One seam in both materials. Walk up the bone from its intersection with
# the roof, and out across the strike of the rock with the same mineral.
func _vein(growth: RefCounted,source: Vector3) -> void:
    var inv: Basis = growth.basis.transposed()
    var part: Scan = growth.parts.cranium
    var toward := Vector3(side*0.17,0.96,-0.21)
    var view := inv*Vector3(0,0.3,1)
    growth.region="joint"
    var prev := Vector3.INF
    for i in 9:
        var aim := source+toward*(i*0.042*scale_v)+view*(0.013*sin(i*1.7))
        var j: int = growth._nearest("cranium",aim,view)
        var p := part.verts[j]
        if p==prev or growth._in_orbit(p): continue
        if i and prev.is_finite() and p.distance_to(prev)>0.117: break
        prev=p
        var r := _f(0.026,0.049)*scale_v*(1.0-i*0.058)
        var axis := (part.normals[j]+view*0.44+Vector3.UP*0.68).normalized()
        growth._brush("cranium",p,axis,r,r*_f(1.6,3.4),2,0.95)
    var across := run.cross(Vector3.UP)
    for i in 23:
        var t := i/22.0
        var aim := seam+(run*t*0.34+across*_f(-0.046,0.046))*scale_v
        var seat := hit(aim)
        if seat.is_empty(): continue
        var r := _f(0.016,0.043)*scale_v*(1.16-0.62*t)
        if i in [3,7,10]: r*=1.83
        var dir: Vector3 = (seat.normal*0.58+Vector3.UP+run*(t-0.35)+across*_f(-0.58,0.58)).normalized()
        var gem = growth._point(inv*seat.position,inv*dir,r,r*_f(1.8,3.65))
        gem.main=true

func _soil() -> void:
    # Bake the contact field into the stone and leave the broken underside light.
    var shadows := {}
    var samples := PackedVector3Array()
    var cells := {}
    for q in contacts:
        var cell := Vector3i((q*32).floor())
        if cells.has(cell): continue
        cells[cell]=true
        samples.append(q)
    for i in batch.positions.size():
        var p := batch.positions[i]
        if not shadows.has(p):
            var d := 0.030
            for q in samples: d=minf(d,p.distance_squared_to(q))
            shadows[p]=0.13+0.87*smoothstep(0.0,0.142,sqrt(d))
        batch.tints[i].r=shadows[p]
    if contacts.is_empty(): return
    for i in 140:
        var p := contacts[rng.randi_range(0,contacts.size()-1)]
        var a := _f(0,TAU)
        var seat := hit(p+Vector3(cos(a),0,sin(a))*_f(0.01,0.118)*scale_v)
        if seat.is_empty(): continue
        var r := _f(0.008,0.024)*scale_v
        if i<32: r*=_f(2.0,3.9)
        var tint := Color(_f(0.38,0.82),_f(0.52,1.0),_f(0.27,0.97))
        var axes := Basis(Quaternion(Vector3.UP,seat.normal))*Basis(Vector3.UP,a)
        var origin: Vector3 = seat.position
        var peak := origin+axes.y*r*_f(0.43,1.24)
        var foot := origin-axes.y*r*0.75
        var rim := PackedVector3Array()
        for j in 6:
            var t := TAU*(j+_f(-0.19,0.19))/6
            rim.append(origin+axes*Vector3(cos(t),_f(-0.28,0.46),0.77*sin(t))*r*_f(0.76,1.26))
        for j in 6:
            batch.triangle(peak,rim[j],rim[j-1],axes.y,tint)
            batch.triangle(foot,rim[j],rim[j-1],-axes.y,tint)

func finish(root: Node3D,mineral: String,ore: Vector3) -> float:
    var mat := ShaderMaterial.new()
    mat.shader=load("res://shaders/astra/skull_rock.gdshader")
    mat.set_shader_parameter("stone",load("res://assets/textures/rock_04/rock_04_diff_1k.jpg"))
    mat.set_shader_parameter("relief",load("res://assets/textures/rock_04/rock_04_nor_gl_1k.jpg"))
    mat.set_shader_parameter("pattern",load("res://assets/astra/skull_fields.png"))
    mat.set_shader_parameter("host",STONE[mineral])
    mat.set_shader_parameter("ore",ore)
    mat.set_shader_parameter("junction",seam)
    mat.set_shader_parameter("strike",Vector4(run.z,0,-run.x,run.x*seam.z-run.z*seam.x))
    mat.set_shader_parameter("bedding",frame*Vector3(_f(-0.42,0.42),1,dip*0.75))
    batch.finish(root,"Matrix",mat,"base")
    # The vein changes the tint of this layered slab, not its material.
    root.set_meta("rock_mineral","slate")
    return batch.volume()
