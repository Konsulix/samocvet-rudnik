## A clear calcite fan on a forward ledge. Sphalerite is kept behind
## the species flag until the corresponding game piece is available.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Section := preload("res://scripts/astra/galena_section.gd")
const Growth := preload("res://scripts/astra/galena_accretion.gd")
const TYPES := ["none","sphalerite","calcite"]
const LABELS := ["","Sphalerite","Calcite"]
const FRONT := Vector3(0,.248,.969)
const Calcite := preload("res://scripts/astra/calcite.gd")
const Piece := preload("res://scripts/astra/copper_piece.gd")
var spar: Piece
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
    else: _calcite(seed_v)

func _locate() -> void:
    # Search the actual front ledges. Allow the sphalerite to occupy
    # a step partway up the galena, keeping clear of the main mirrors.
    var side := f(-.57,.57)
    side += signf(side)*.09
    var want := f(.12,.433) if kind==1 else f(.017,.144)
    var high := -INF
    var bed := surface.bed
    for attempt in (340 if kind==2 else 465):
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
        var top := p+n*.092+Vector3.UP*(.328 if kind==2 else .054)
        var free := minf(surface._gap(top),surface._gap(top+FRONT*.225))
        free = minf(free,surface._gap(top+FRONT*.441))
        if kind==2: free = minf(free,surface._gap(p+Vector3(.0,.161,.053)))
        var weight := .28*n.dot(FRONT) + .33*n.y + .27*p.z
        weight += (.26 if kind==1 else .185) if (kind==2)==rock else .0
        var seam := surface._gap(p,source)
        weight += .37*(1.-smoothstep(.057,.274,absf(seam-.053)))
        weight -= .46*smoothstep(.59,.96,p.z)
        if kind==1: weight -= .35*maxf(0.,.77-n.y)*smoothstep(.42,.75,p.z)
        if not rock and kind==1: weight -= .25*smoothstep(.5,.91,n.dot(FRONT))
        weight -= .61*absf(p.x-side)+1.2*absf(p.y-want)
        if kind==1: weight += .81*minf(.084,surface._space(top))
        weight += 3.2*minf(.122,free)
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
        axes_to_tips[index] = Vector4(0.,0.,0.,tone)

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

# Use the game's clear spar, including its optical coordinates, CPU
# facets and double refraction. Its local zero sits inside the basal fan.
func _calcite(seed_v: int) -> void:
    var lean := Vector3(f(-.24,.24),.83,.14)
    var axis := (lean+.39*pad_n).normalized()
    var basis := Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,f(.0,TAU))
    var size := f(.303,.401)
    var base := pad+axis*size*.034
    spar = Piece.new(Calcite,seed_v,size,Transform3D(basis,base))
    mesh = spar.facets()
    var top := -INF
    var best := -INF
    var tip := Vector3.ZERO
    for i in range(0,mesh.positions.size(),3):
        var a := mesh.positions[i]
        var b := mesh.positions[i+1]
        var c := mesh.positions[i+2]
        var p := (a+b+c)/3.
        var n := mesh.normals[i]
        var score := .61*n.dot(FRONT)+.79*p.y+.45*p.z
        if score>best:
            mark = p
            normal = n
            best = score
        if (p-base).dot(axis)>top:
            top = (p-base).dot(axis)
            tip = p-base
    # Return the wide central point in the neighbouring silver faces.
    near[0] = Vector4(base.x,base.y,base.z,size*.53)
    axes_to_tips[0] = Vector4(tip.x,tip.y,tip.z,0.)

func finish(parent: Node3D, mat: ShaderMaterial) -> void:
    if spar:
        spar.finish(parent,LABELS[kind],TYPES[kind],false)
        return
    mesh.finish(parent,LABELS[kind],mat,TYPES[kind])
