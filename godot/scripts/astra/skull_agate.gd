## A sawn vesicle carried by a quartz vein. Each break has its own pose,
## but all the pieces share the complete growth field and sequence of bands.
extends "res://scripts/astra/skull_proval.gd"

const Agate := preload("res://scripts/astra/agate.gd")
const Bands := Agate.Bands
const Section := Agate.Section
const Quartz := Agate.Quartz
const Body := Agate.Body
var shell: Body
var quartz: Quartz
var prisms := Batch.new()
var turn := Basis.IDENTITY
var extent := AABB()
var heel: Vector3
var heart: Vector3
var clear := PackedInt32Array()
var twist: float

# Select two midpoints inside the actual closed slab. The first is low on
# the broken edge for the vault. The other lies behind the centre of the cut.
func _measure() -> void:
    if shell.s.form in ["rift","shelf","twins"]: turn=Basis(Vector3.BACK,PI*0.5)
    extent = AABB(turn*shell.verts[0],Vector3.ZERO)
    for p in shell.verts: extent=extent.expand(turn*p)
    var a := INF
    var b := INF
    for k in shell.ids.size():
        var i := shell.ids[k]
        if i<0 or shell.edge[k]<0.084: continue
        var mid := turn*((shell.verts[i]+shell.verts[i+1])*0.5)
        var q := (mid-extent.get_center())/extent.size
        var foot := absf(q.y+0.32)+absf(q.x)*0.45
        var centre := q.x*q.x+q.y*q.y
        if foot<a:
            a = foot
            heel = mid
        if centre<b:
            b = centre
            heart = mid
        if shell.s.age[k]>shell.cavity+0.012: clear.append(i)

func _slice(s: Site, at: Vector3, b: Basis, anchor: Vector3, size: Vector3) -> void:
    var origin := at-b*(size*anchor)
    var axes := b*turn
    var normal := b*Basis.from_scale(Vector3.ONE/size)*turn
    batch.frame = b*Basis.from_scale(size)*turn
    batch.rotation = axes.get_rotation_quaternion()
    batch.origin = origin
    var first := batch.positions.size()
    for i in shell.indices:
        batch.local_vertex(shell.verts[i],(normal*shell.normals[i]).normalized(),Color.WHITE,shell.data[i])
        batch.film.append(shell.surface[i])
    var middle := extent.get_center()+Vector3(0,0.07,0.28)*extent.size
    s.pin(batch,first,origin+b*(size*middle))
    # A broken cave carries only the druse attached to the sampled floor.
    # Deposit each point on an existing vertex of the smaller relief.
    var count := mini(clear.size(),69)
    for j in count:
        var i := clear[j*clear.size()/count]
        var p := origin+batch.frame*shell.verts[i]
        var dir := (normal*shell.normals[i]).normalized()
        var r := size.x*f(0.026,0.063)
        quartz._crystal(p,dir,r,f(0.56,1.93),f(0.66,1.23),f(0.31,0.83))

func _vault(s: Site) -> void:
    var axis := s.axis.slerp(Vector3.UP,0.22)
    var w := s.r*f(1.71,2.13)
    var h := s.h
    var angle := twist
    match g.form:
        "seam":
            h = maxf(h,3.8*s.r)
            w *= 1.17
        "twins":
            # Opposing fracture faces. Let one half turn away so the rough
            # wall and polished cut are not identical silhouettes.
            if s==lead.form:
                w *= 0.89
                angle *= signf(axis.x)
            else:
                w *= f(0.65,0.77)
                h *= f(0.57,0.74)
                axis = axis.slerp(Vector3.UP,0.57)
                angle = -signf(axis.x)*f(0.77,1.16)
        "plume": h*=1.08
    var b := blade(axis,angle)*Basis(Vector3.BACK,f(-0.15,0.15))
    if g.form=="twins" and s!=lead.form:
        b *= Basis(Vector3.BACK,-signf(s.axis.x)*0.38)
    var size := Vector3(2*w/extent.size.x,h/(extent.end.y-heel.y),w*1.14)
    _slice(s,s.p,b,heel,size)
    # Smaller prisms span the root on either side of the open section.
    for i in 12:
        var dir := (b.y+b.x*f(-0.98,0.98)+b.z*f(-0.27,0.84)).normalized()
        var r := s.r*f(0.18,0.56)
        quartz._crystal(s.p,dir,r,f(1.13,3.04),f(0.78,1.31),f(0.51,0.96))

func _socket(s: Site) -> void:
    var b := socket(s)*Basis(Vector3.BACK,0.61*s.spin)
    var centre := s.focus-b.z*s.r*0.24
    var delta := centre-s.p
    var r := s.r
    var axis := delta.normalized() if delta.length()>0.0001 else s.axis
    quartz._crystal(s.p,axis,r*0.81,delta.length()/(r*0.81),0.38,0.55)
    var size := Vector3(f(3.07,3.33)*r/extent.size.x,f(2.84,3.22)*r/extent.size.y,1.48*r)
    _slice(s,centre,b,heart,size)

func _quartz(s: Site) -> void:
    var r := s.r*f(0.92,1.29)
    var h := s.h*f(0.51,0.92)
    if s.main and s.region=="tooth":
        r = s.r*f(0.79,0.96)
        h = s.h*(0.39 if s.broken else f(0.77,1.01))
    elif s.main and s.region=="vault":
        h *= 1.07 if g.form=="halo" else 0.76
        r *= 0.83
        for i in 3:
            var outward := s.frame().x.rotated(s.axis,TAU*i/3.0)
            var axis := (s.axis+outward*f(0.31,0.66)).normalized()
            quartz._crystal(s.p,axis,r*f(0.33,0.59),f(0.75,2.1),f(0.64,1.16),f(0.43,0.81))
    elif s.region in ["horn","eye"]: r*=0.79
    var cap := minf(h/r*0.76,f(0.69,1.33))
    var start := quartz.indices.size()
    quartz._crystal(s.p,s.axis,r,h/r-cap,cap,f(0.64,1.0))
    if not s.main: return
    var best := -INF
    var aim := s.p+s.axis*h*0.73
    for j in range(start,quartz.indices.size(),3):
        var p := quartz.points[quartz.indices[j]]
        var q := quartz.points[quartz.indices[j+1]]
        var v := quartz.points[quartz.indices[j+2]]
        var n := (v-p).cross(q-p).normalized()
        var a := (p+q+v)/3.0
        var score := r*n.dot(VIEW)-a.distance_to(aim)
        if score>best:
            best=score
            s.hit=[a,n]

func draw(root: Node3D, sites: Array[Site]) -> float:
    var plan := Agate.traits(seed_v)
    root.set_meta("palette",Bands.PALETTE_NAMES[plan.palette])
    root.set_meta("glow",Color(Bands.GLOW[plan.palette]))
    plan.winter = false
    var section := Section.new(seed_v,plan.shape)
    section.basis = Basis.IDENTITY
    shell = Body.new(seed_v,section,plan.hollow,100,"medium",true)
    var bands := Bands.new(seed_v,plan.palette,plan.iron,plan.layers)
    var mat := Agate.material(plan,shell,bands)
    if section.crown: section.crown.bind(mat,plan.palette)
    mat.set_shader_parameter("mounted_sections",true)
    quartz = Quartz.new(seed_v,shell,true)
    _measure()
    twist = f(-0.34,0.34)
    for s in select_sites(sites,112):
        if s==lead.form or (s.main and s.region=="vault" and g.form=="twins" and s.h==lead.form.h):
            _vault(s)
        elif s.focus!=Vector3.ZERO: _socket(s)
        else: _quartz(s)
    batch.finish(root,"Agate",mat,"crystal")
    quartz.add(root,plan.phase,Color(Bands.RAMPS[plan.palette][3]))
    for i in quartz.indices: prisms.positions.append(quartz.points[i])
    if root.has_meta("survey_crystals"): root.get_meta("survey_crystals").append(prisms.positions)
    return batch.volume()+prisms.volume()
