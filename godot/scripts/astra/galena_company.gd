## A rosin-coloured cluster of sphalerite or a spray of calcite.
## Both the shape here and the exits of the ray in the material use
## the same plane intercepts. Lengths are in units of the basal radius.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Section := preload("res://scripts/astra/galena_section.gd")
const Growth := preload("res://scripts/astra/galena_accretion.gd")
const TYPES := ["none","sphalerite","calcite"]
const LABELS := ["","Sphalerite","Calcite"]
const FRONT := Vector3(0,.248,.969)
const SIDES := [Vector3(1,0,0),Vector3(-.5,0,.8660254),Vector3(-.5,0,-.8660254)]
var rng := RandomNumberGenerator.new()
var mesh := Batch.new()
var mark := Vector3.ZERO
var normal := Vector3.BACK
var kind: int
var tone: float
var surface: Growth
var pad := Vector3.ZERO
var pad_n := Vector3.UP
var near := PackedVector4Array()
var axes_to_tips := PackedVector4Array()

func f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _init(seed_v: int, variant: int, host: Growth) -> void:
    kind = variant
    near.resize(4)
    axes_to_tips.resize(4)
    if kind==0: return
    surface = host
    rng.seed = seed_v ^ 0x64364a79
    tone = rng.randf()
    _locate()
    if kind==1: _blende()
    else: _teeth()

func _locate() -> void:
    # Search the actual front ledges. Allow the sphalerite to occupy
    # a step partway up the galena, keeping clear of the main mirrors.
    var side := f(-.57,.57)
    side += signf(side)*.09
    var want := f(.12,.433) if kind==1 else f(.017,.144)
    var high := -INF
    var bed := surface.bed
    for attempt in 465:
        var rock := attempt<340 or surface.tip_ids.is_empty()
        var p: Vector3
        var n: Vector3
        var source := -1
        if rock:
            if bed.samples.is_empty(): continue
            var i := rng.randi_range(0,bed.samples.size()-1)
            p = bed.samples[i]
            n = bed.normals[i]
        else:
            var i := rng.randi_range(0,surface.tip_ids.size()-1)
            p = surface.tip_positions[i]
            n = surface.tip_normals[i]
            source = surface.tip_ids[i]
        if p.z<.055 or p.y<-.107 or n.y<-.34 or n.dot(FRONT)<-.16: continue
        var top := p+n*.092+Vector3.UP*(.20 if kind==2 else .054)
        var free := minf(surface._gap(top),surface._gap(top+FRONT*.225))
        free = minf(free,surface._gap(top+FRONT*.441))
        var weight := .28*n.dot(FRONT) + .33*n.y + .27*p.z
        weight += (.26 if kind==1 else .185) if (kind==2)==rock else .0
        var seam := surface._gap(p,source)
        weight += .37*(1.-smoothstep(.057,.274,absf(seam-.053)))
        weight -= .57*smoothstep(.51,.81,p.z)
        if kind==1: weight -= .35*maxf(0.,.77-n.y)*smoothstep(.42,.75,p.z)
        if not rock and kind==1: weight -= .25*smoothstep(.5,.91,n.dot(FRONT))
        weight -= .61*absf(p.x-side)+1.2*absf(p.y-want)
        weight += .81*minf(.084,surface._space(top)) + 3.2*minf(.122,free)
        weight -= 2.*maxf(.0,absf(p.x)-.687)
        if not rock and kind==2: weight -= .26
        weight += f(-.109,.115)
        if weight>high:
            high = weight
            pad = p
            pad_n = n
    if high==-INF:
        pad = surface.primaries[0].world(Vector3(.0,-.54,.99))
        pad_n = surface.primaries[0].axes.z

func _start_grain(p: Vector3, q: Basis, r: float, h: float, index: int) -> void:
    mesh.origin = p
    mesh.frame = q
    mesh.rotation = q.get_rotation_quaternion()
    mesh.scale = r
    mesh.height = h
    if index<near.size():
        near[index] = Vector4(p.x,p.y,p.z,r)
        var axis := q.y*r*h if kind==2 else Vector3.ZERO
        axes_to_tips[index] = Vector4(axis.x,axis.y,axis.z,tone)

func _emit(stock: Section, dims: Vector3, upper: float, index: int, light: float) -> void:
    var color := Color(rng.randf(),f(.07,.88),clampf(tone+f(-.176,.176),.02,.98),light)
    var info := Vector2(mesh.scale,upper)
    var weight := -INF
    for face in stock.faces:
        var p := face.p
        var n := (face.n/dims).normalized()
        var root_n := mesh.frame*n
        var a := p[0]*dims
        for i in range(1,p.size()-1):
            var b := p[i]*dims
            var c := p[i+1]*dims
            mesh.local_tri(a,b,c,n,color,info)
            if index==0:
                var pos := mesh.origin + mesh.frame*((a+b+c)*mesh.scale/3.)
                var rate := root_n.dot(FRONT)+pos.y*.91+pos.z*.61
                if rate>weight:
                    weight = rate
                    normal = root_n
                    mark = pos

## Exact radius to the first of the cube or tetrahedral faces along d.
func _reach(d: Vector3, short: float, long: float) -> float:
    var a := d.x+d.y+d.z
    var b := Vector3.ONE*a-2.*d
    return 1./maxf(d.abs()[d.abs().max_axis_index()],maxf(
        maxf(a,-b[b.min_axis_index()])/short,maxf(-a,b[b.max_axis_index()])/long))

func _blende() -> void:
    var r := f(.113,.149)
    var support := pad+pad_n*r*.182
    var common := Basis.from_euler(Vector3(f(-.9,.8),f(.11,1.9),f(-.4,.62)))
    var u := Vector3.RIGHT.slide(pad_n).normalized()
    if absf(pad_n.x)>.91: u = Vector3.BACK.slide(pad_n).normalized()
    var v := pad_n.cross(u)
    var start := f(.0,TAU)
    var arm := (u*(-1.0 if pad.x>0 else 1.0)+v*f(-.72,.72)).normalized()
    var total := rng.randi_range(11,21)
    var parents: Array[Vector3] = []
    var axes: Array[Basis] = []
    var cuts: Array[Vector3] = []
    var twin := common*Basis(Vector3.ONE.normalized(),PI/3.)
    for j in total:
        var theta := start + j*2.39996
        var edge := 1.0 - float(j)/total
        var size := r if j==0 else r*f(.31,.645)*(.32+.69*edge)
        if j==1: size = r*f(.61,.893)
        var turn := twin if j%2 else common
        if j>1: turn *= Basis.from_euler(Vector3(f(-.39,.42),f(-.84,.93),f(-.46,.57)))
        var short := f(1.033,1.341)
        var long := f(1.61,2.271)
        var p := support
        if j>0:
            var ref := 1 if j>2 and j%2 else 0
            var d := arm if j==1 else (u*cos(theta)+v*sin(theta)+pad_n*f(-.64,.35)).normalized()
            if j==2: d = -arm
            var h := cuts[ref]
            var span := _reach(axes[ref].transposed()*d,h.x,h.y)*h.z
            span += _reach(turn.transposed()*(-d),short,long)*size
            p = parents[ref]+d*span*f(.724,.91)
        if j<2:
            parents.append(p)
            axes.append(turn)
            cuts.append(Vector3(short,long,size))
        _start_grain(p,turn,size,short,j)
        var stock := Section.new()
        for i in 8:
            var n := Vector3(1 if i&1 else -1,1 if i&2 else -1,1 if i&4 else -1)
            stock.cut(n,short if n.x*n.y*n.z>0 else long,0.0)
        _emit(stock,Vector3.ONE,long,j,1.0 if j==0 else f(.64,.99))

func _teeth() -> void:
    var r := f(.081,.109)
    var long := f(3.41,4.52)
    var axis := (Vector3.UP*.83+pad_n*.42+Vector3(f(-.33,.33),0,.072)).normalized()
    var base := Vector3.RIGHT.slide(axis).normalized()
    var across := base.cross(axis)
    var count := rng.randi_range(9,17)
    var opening := f(.54,1.13)
    var tall := f(.39,.79)
    for j in count:
        var ring := float(j)/count
        var phi := j*2.39996
        var radial := base*cos(phi)+across*sin(phi)
        var size := r if j==0 else r*f(.68,.95)*(1.0-.49*ring)
        var h := long if j==0 else long*f(tall,1.)
        var p := pad+pad_n*(.16*size)
        if j>0: p += radial*r*f(.46,1.04)
        var aim := axis
        if j>0: aim = (axis+radial*(.27+ring*1.4)*opening).normalized()
        var q := Basis(Quaternion(Vector3.UP,aim))*Basis(Vector3.UP,f(.0,TAU))
        _start_grain(p,q,size,h,j)
        var stock := Section.new()
        for n: Vector3 in SIDES:
            stock.cut(n+Vector3.UP*.795,.795,.0)
            stock.cut(-n+Vector3.UP*.471,.795,.0)
            stock.cut(n-Vector3.UP*(h*.795/.78),.795,.0)
            stock.cut(-n-Vector3.UP*(h*.795/.78),.795,.0)
        var cap := f(.79,.941) if rng.randf()<.26 else f(.963,.995)
        stock.cut(Vector3.UP,cap,.0)
        _emit(stock,Vector3(1,h,1),cap,j,f(.81,1.0))

func finish(parent: Node3D, mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("calcite",kind==2)
    mesh.finish(parent,LABELS[kind],mat,TYPES[kind])
