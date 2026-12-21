## Folded leaf. A single connected growth front on a triangular lattice.
## The two skins share the cut contour of every perforation and tear.
extends RefCounted

const Gold := preload("res://scripts/astra/gold_smith.gd")
const Lode := preload("res://scripts/astra/gold_lode.gd")
const Branches := preload("res://scripts/astra/gold_branches.gd")

var smith: Gold
var bed: Lode
var rng := RandomNumberGenerator.new()
var fold := FastNoiseLite.new()
var phase: float
var width: float
var pitch: float
var holes := PackedVector4Array()
var points := PackedVector2Array()
var mask := PackedFloat32Array()
var faces := PackedInt32Array()
var splits := {}
var rim := PackedInt32Array()
var row_size: int

func _init(seed_v: int, cluster: Branches) -> void:
    smith = cluster.smith
    bed = cluster.bed
    rng.seed = seed_v ^ 0x171bd25c
    if not bed: return # Embedded leaf supplies its own attachment and frame.
    var hand := cluster.hand
    var x := hand*_f(-0.31,-0.063)
    var p := bed.point(x,_f(-0.18,-0.06))
    var rise := _f(1.33,1.81)
    var lean := _f(-0.04,0.44)*hand
    var tilt := _f(-0.21,0.18)
    var axes := Basis.from_euler(Vector3(tilt,_f(-0.26,0.27),-lean))
    _leaf(p,axes,rise,_f(0.82,1.21),54,cluster)
    var count := rng.randi_range(2,4)
    for i in count:
        var side := hand if i%2==0 else -hand
        var root := bed.point(_f(0.13,0.41)*side,_f(-0.04,0.24))
        var y := _f(0.24,0.93)*side
        var angle := _f(0.27,0.94)*side
        var plane := Basis.from_euler(Vector3(_f(-0.25,0.51),y,-angle))
        var scale_v := _f(0.43,0.70) if i<2 else _f(0.24,0.42)
        _leaf(root,plane,rise*scale_v,_f(0.66,1.12),31,null)

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _edge(p: Vector2) -> float:
    var s := p.x/width
    var y := p.y
    var split := absf(s+0.058*sin(y*5.7+phase)-pitch*y)
    var rim_line := minf(0.965-y-0.64*split,y*0.55+0.094-split)
    rim_line = minf(rim_line,0.34-split+0.067*sin(9.4*y+phase))
    var wear := fold.get_noise_2d(s*6.2,y*4.8)
    var stripe := sin(39.0*(y-s*0.51)+phase+0.38*wear)
    var nick := -0.084*maxf(0.0,stripe)*smoothstep(0.07,0.21,split)
    var level := rim_line+0.161*wear+nick
    for hole in holes:
        var a := (s-hole.x)/hole.z
        var b := (y-hole.y+0.43*(s-hole.x))/hole.w
        var d := maxf(absf(a)*0.82+absf(b)*0.48,absf(b))
        level = minf(level,(d-1.0)*hole.w+0.025*wear)
    # A continuous rib running out of the quartz, split near the tip.
    var keel := minf(y+0.052,0.51-y)
    level = maxf(level,minf(keel,0.071-absf(s-0.041*sin(y*6.3))))
    return minf(level,y+0.059)

func _grid(res: int) -> void:
    points.clear()
    mask.clear()
    splits.clear()
    faces.clear()
    rim.clear()
    row_size = res+1
    var root := 0
    var best := INF
    for j in row_size:
        for i in row_size:
            var x := i+0.5*(j%2)+_f(-0.16,0.16)
            var q := Vector2((x/res-0.50)*1.32*width,(j+_f(-0.14,0.14))/res*1.25-0.12)
            if q.length_squared()<best:
                best = q.length_squared()
                root = points.size()
            points.append(q)
            var v := _edge(q)
            if i==0 or i==res or j==0 or j==res:
                v = -0.09
            mask.append(v)
    # Silhouettes can be deeply notched. Only plate material continuous
    # with the root survives. Each cut edge is inserted exactly once.
    var alive := PackedByteArray()
    alive.resize(mask.size())
    var stack := PackedInt32Array([root])
    alive[root] = 1
    var even := PackedInt32Array([-1,1,-row_size,row_size,-row_size-1,row_size-1])
    var odd := PackedInt32Array([-1,1,-row_size,row_size,-row_size+1,row_size+1])
    while not stack.is_empty():
        var k := stack[-1]
        stack.resize(stack.size()-1)
        for offset in (odd if floori(float(k)/row_size)%2 else even):
            var next := k+offset
            if alive[next]==0 and mask[next]>0.0:
                alive[next] = 1
                stack.append(next)
    for i in alive.size():
        if alive[i]==0:
            mask[i] = minf(-0.0001,mask[i])
    for y in res:
        for x in res:
            var a := y*row_size+x
            var b := a+1
            var c := a+row_size
            var d := c+1
            if y%2==0:
                _clip(a,b,c)
                _clip(b,d,c)
            else:
                _clip(a,b,d)
                _clip(a,d,c)

func _cut(a: int,b: int) -> int:
    var key := mini(a,b)*mask.size()+maxi(a,b)
    if not splits.has(key):
        var t := clampf(mask[a]/(mask[a]-mask[b]),0.04,0.96)
        splits[key] = points.size()
        points.append(points[a].lerp(points[b],t))
    return splits[key]

func _tri(a: int,b: int,c: int) -> void:
    faces.append(a)
    faces.append(b)
    faces.append(c)

func _clip(a: int,b: int,c: int) -> void:
    var code := int(mask[a]>0)+int(mask[b]>0)*2+int(mask[c]>0)*4
    if code==0: return
    if code==7:
        _tri(a,b,c)
        return
    # Rotate the lone inside (or outside) corner to the start.
    if code==2 or code==5:
        var swap := a
        a = b
        b = c
        c = swap
    elif code==4 or code==3:
        var swap := c
        c = b
        b = a
        a = swap
    var u := _cut(a,b)
    var v := _cut(a,c)
    if mask[a]>0:
        _tri(a,u,v)
        rim.append(u)
        rim.append(v)
    else:
        _tri(u,b,c)
        _tri(u,c,v)
        rim.append(v)
        rim.append(u)

func _wave(x: float,y: float) -> float:
    var warp := fold.get_noise_2d(x*4.4,y*3.1)
    var s := 0.051*sin(8.7*x+1.93*y+phase)+0.063*warp
    var step := absf(sin(17.5*(y-0.51*x)+phase+0.67*warp))
    return s+0.016*step+0.018*fold.get_noise_2d(x*17.0,y*18.0)

func _leaf(p: Vector3,basis: Basis,size: float,span: float,res: int,hero: Branches) -> void:
    phase = _f(0.0,TAU)
    width = span
    pitch = _f(-0.15,0.16)
    fold.seed = rng.randi()
    fold.frequency = 1.0
    fold.fractal_octaves = 3
    holes.clear()
    var lacunae := rng.randi_range(7,20)
    for i in lacunae:
        var y := _f(0.18,0.92)
        var r := _f(0.019,0.073)
        holes.append(Vector4(_f(-0.34,0.34)+pitch*y,y,r,r*_f(0.34,1.28)))
    _grid(res)
    var origin := _wave(0,0)
    var bow := _f(-0.23,0.18)
    var roll := _f(-0.95,0.97)
    var stain := Color(_f(0.21,0.66),1.0,0.43)
    var base := PackedVector3Array()
    var n := PackedVector3Array()
    var front := PackedVector3Array()
    var back := PackedVector3Array()
    var nb := PackedVector3Array()
    var curl := PackedVector3Array()
    var bands := PackedFloat32Array()
    var count := points.size()
    base.resize(count)
    n.resize(count)
    front.resize(count)
    back.resize(count)
    nb.resize(count)
    curl.resize(count)
    bands.resize(count)
    var max_y := -INF
    var best := INF
    for i in count:
        if i<mask.size() and mask[i]<=0.0: continue
        var q := points[i]
        var z := _wave(q.x,q.y)-origin+bow*q.y*q.y+roll*q.x*q.y
        base[i] = p+basis*Vector3(q.x,q.y,z)*size
        # The faint advancing growth lines follow the same lattice as
        # the tears. Their phase travels with the metal as it folds.
        bands[i] = 1.24+1.87*(q.y-0.51*q.x)+0.063*fold.get_noise_2d(q.x*4.4,q.y*3.1)
        if hero and base[i].y>max_y:
            hero.tip = base[i]
            max_y = base[i].y
        if hero and q.distance_squared_to(Vector2(0,0.62))<best:
            best = q.distance_squared_to(Vector2(0,0.62))
            hero.main = base[i]
        var t := 0.0
        if i<mask.size():
            t = clampf(0.48+12.0*mask[i],0.5,1.0)
            t *= (0.014+0.007*sin(16.0*q.x+phase)+0.017*(1.0-q.y))*size
        front[i] = base[i]+basis.z*t
        back[i] = base[i]-basis.z*t
        if bed and i%11==0 and q.y<0.24:
            bed.shade(base[i],size*0.067)
    for i in range(0,faces.size(),3):
        var a := faces[i]
        var b := faces[i+1]
        var c := faces[i+2]
        var normal := (base[b]-base[a]).cross(base[c]-base[a])
        n[a] += normal
        n[b] += normal
        n[c] += normal
        # Thickness displaces points parallel to basis.z. Its contribution
        # to each area normal is linear and has opposite signs on the skins.
        var slope := (front[b]-front[a]).cross(front[c]-front[a])-normal
        curl[a] += slope
        curl[b] += slope
        curl[c] += slope
    for i in mask.size():
        if mask[i]>0.0:
            nb[i] = (-n[i]+0.43*curl[i]).normalized()
            n[i] = (n[i]+0.43*curl[i]).normalized()
    for i in range(0,rim.size(),2):
        var a := rim[i]
        var b := rim[i+1]
        var edge := (base[b]-base[a]).cross(basis.z).normalized()
        nb[a] += edge
        nb[b] += edge
    for i in range(mask.size(),count):
        var normal := n[i].normalized()
        var outside := nb[i].normalized()
        n[i] = (outside+0.48*normal).normalized()
        nb[i] = (outside-0.48*normal).normalized()
    for i in range(0,faces.size(),3):
        var a := faces[i]
        var b := faces[i+1]
        var c := faces[i+2]
        var zone := Vector3(bands[a],bands[b],bands[c])
        smith.facet(front[a],front[b],front[c],n[a],n[b],n[c],stain,0.13,zone)
        smith.facet(back[a],back[b],back[c],nb[a],nb[b],nb[c],stain,0.13,zone)
    # A leaf thickens into local twinned plates along its torn edges.
    for i in range(rng.randi_range(0,11),rim.size(),rng.randi_range(26,41)):
        var j := rim[i]
        var r := size*_f(0.013,0.046)
        var turn := basis.rotated(basis.z,0.51+_f(-0.12,0.14))
        if rng.randf()<0.64:
            smith.bud(base[j],turn,Vector3(1.12,1.42,0.42)*r,stain.r)
        else:
            smith.clot(base[j],turn,Vector3(0.89,1.26,0.64)*r,stain.r)
