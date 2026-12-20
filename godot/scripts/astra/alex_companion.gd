## A neighbouring, non-colour-changing species makes the lamp comparison
## particularly clear. Find a visible pocket before growing any associates.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Matrix := preload("res://scripts/astra/alex_matrix.gd")
const Prism := preload("res://scripts/astra/alex_prism.gd")
const EYE := Vector3(-0.14,0.23,1.0)

var bed: Matrix
var gems: Array[Prism]
var rng := RandomNumberGenerator.new()
var batch := Batch.new()
var emerald := false
var site: Vector3
var axis: Vector3
var size := 1.0
var pin := []
var key := ""
var label := ""

func _init(seed_v: int, base: Matrix, crystals: Array[Prism], kind: String) -> void:
    rng.seed = seed_v ^ 0x54f39e01
    bed = base
    gems = crystals
    var roll := rng.randf()
    var rate := 0.42
    if kind=="compact":
        rate = 0.24
        size = 0.84
    elif kind=="wide":
        rate = 0.51
        size = 1.13
    if roll>=rate or bed.high_faces.is_empty():
        return
    emerald = roll<rate*0.46
    size *= _f(0.82,1.16)
    if not _place():
        return
    key = "emerald" if emerald else "phenakite"
    label = "Emerald" if emerald else "Phenakite"
    _spray()

func _f(low: float,high: float) -> float:
    return rng.randf_range(low,high)

func _intercepts(gem: Prism,p: Vector3,margin: float) -> bool:
    var local := (gem.axes.transposed()*(p-gem.centre))/(gem.abc+Vector3.ONE*margin)
    var d := (gem.axes.transposed()*EYE)/(gem.abc+Vector3.ONE*margin)
    var first := 0.0
    var last := 5.0
    for plane in gem.cut.planes:
        var v := plane.normal.dot(d)
        var r := -plane.distance_to(local)
        if absf(v)<0.00001:
            if r<0.0:
                return false
        elif v>0.0:
            last = minf(last,r/v)
        else:
            first = maxf(first,r/v)
        if last<first:
            return false
    return true

func _place() -> bool:
    var v := bed.rock.positions
    var side := -1.0 if rng.randf()<0.5 else 1.0
    var best := -INF
    var incline := _f(0.13,0.43)
    for i in 106:
        var j := bed.high_faces[rng.randi_range(0,bed.high_faces.size()-1)]
        var p := (v[j]+v[j+1]+v[j+2])/3.0
        var u := bed.frame.transposed()*p
        var a := bed.frame.y*0.72+Vector3.UP*0.53+Vector3.RIGHT*signf(p.x)*incline
        a = (a+bed.rock.normals[j]*0.22).normalized()
        var tip := p+a*(size*0.234)
        var hidden := false
        var gap := INF
        for gem in gems:
            if gem.contains(p,0.022) or _intercepts(gem,tip,0.029) or _intercepts(gem,p+a*0.076,0.0):
                hidden = true
                break
            var delta := (gem.axes.transposed()*(p-gem.centre)).abs()
            gap = minf(gap,(delta-gem.abc*0.89).max(Vector3.ZERO).length())
        if hidden:
            continue
        var end := Vector2(u.x/bed.size.x,u.z/bed.size.z)
        var reach := (end-Vector2(0.61*side,0.47)).length()
        var lip := maxf(0.0,end.length()-0.78)
        var score := -0.39*reach-0.64*lip+0.27*p.z+_f(0.0,0.145)
        score -= 0.69*absf(gap-size*0.16)
        score += 0.14*bed.rock.normals[j].dot(EYE.normalized())
        if score>best:
            best = score
            site = p
            axis = a
    return is_finite(best)

func _spray() -> void:
    var up := Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,_f(0.0,TAU))
    var span := _f(0.29,0.394)*size
    var width := _f(0.058,0.091)*size
    if not emerald:
        span *= 0.84
        width *= 0.93
    var count := rng.randi_range(3,6) if emerald else rng.randi_range(7,11)
    for i in count:
        var angle := TAU*(i+_f(-0.27,0.27))/(count-1.0)
        var tuft := up*Basis(Vector3.UP,angle)
        var a := 0.0 if i==0 else _f(0.12,0.89)
        var turn := tuft*Basis(Vector3.BACK,-a)*Basis(Vector3.UP,_f(-0.63,0.37))
        var local := bed.frame.transposed()*(site+tuft.x*width*_f(0.61,1.46))
        var foot := site if i==0 else bed.point(local.x,local.z)
        if foot.distance_to(site)>0.20*size:
            foot = site+tuft.x*width*0.34
        var r := width if i==0 else width*_f(0.37,0.84)
        var h := span if i==0 else span*_f(0.32,0.85)
        _stem(foot,turn,r,h,i==0)

func _stem(p: Vector3,basis: Basis,r: float,h: float,lead: bool) -> void:
    batch.origin = p
    batch.frame = basis
    batch.rotation = basis.get_rotation_quaternion()
    batch.scale = r
    batch.height = h/r
    var t := batch.height
    var tone := _f(0.03,0.96)
    var uv := Vector2(tone,1.0 if emerald else 0.0)
    var base := PackedVector3Array()
    var shoulder := PackedVector3Array()
    var cap := PackedVector3Array()
    var rim := PackedVector3Array()
    var slope := _f(0.12,0.36) if emerald else minf(_f(1.13,1.83),t*0.68)
    var crown := _f(0.61,0.91) if emerald else _f(0.07,0.27)
    var shift := Vector3(_f(-0.15,0.15),0,_f(-0.12,0.13))
    var best := -INF
    for j in 6:
        var angle := j*TAU/6.0
        var v := Vector3(cos(angle),0,sin(angle))
        var uneven := 1.0 if emerald else (0.73 if j%2==0 else 1.08)
        base.append(v*_f(0.87,1.02)+Vector3.DOWN*0.84)
        shoulder.append(v*uneven+Vector3.UP*(t-slope*_f(0.78,1.21)))
        rim.append(v*uneven*0.97+Vector3.UP*(t-slope*_f(0.66,0.76)))
        cap.append(v*crown+shift*crown+Vector3.UP*t)
    for j in 6:
        var n := (shoulder[j-1]+shoulder[j])*Vector3(1,0,1)
        n = n.normalized()
        var color := Color(tone,_f(0.27,0.72),0.0)
        var luster := Color(tone,_f(0.34,0.81),0.69)
        batch.local_tri(base[j-1],base[j],shoulder[j],n,color,uv)
        batch.local_tri(shoulder[j],shoulder[j-1],base[j-1],n,color,uv)
        batch.local_tri(shoulder[j-1],shoulder[j],rim[j],n,luster,uv)
        batch.local_tri(rim[j],rim[j-1],shoulder[j-1],n,luster,uv)
        batch.local_tri(rim[j-1],rim[j],cap[j],n+Vector3.UP,color,uv)
        batch.local_tri(cap[j],cap[j-1],rim[j-1],n+Vector3.UP,color,uv)
        batch.local_tri(cap[j],cap[j-1],shift*crown+Vector3.UP*t,Vector3.UP,luster,uv)
        batch.local_tri(base[j],base[j-1],Vector3.DOWN*0.84,Vector3.DOWN,color,uv)
        if lead:
            var face := (shoulder[j]+shoulder[j-1]+base[j-1])/3.0
            var index := batch.positions.size()-21
            var normal := batch.normals[index]
            if normal.dot(EYE)>best:
                best = normal.dot(EYE)
                pin = [p+basis*face*r,normal]

func finish(root: Node3D,genes: Dictionary,grown: Dictionary) -> void:
    if key.is_empty():
        return
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/alex_companion.gdshader")
    mat.set_shader_parameter("lattice",load("res://assets/astra/alex_lattice.png"))
    batch.finish(root,label,mat,key)
    genes[key] = label
    grown[key] = [pin]
    root.set_meta("alex_associate",mat)
    var host := bed.host
    host.set_shader_parameter("pocket",Vector4(site.x,site.y,site.z,size*0.17))
