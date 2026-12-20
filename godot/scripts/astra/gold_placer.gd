## Water-worn native gold. Smooth booleans in a short-lived volume preserve
## re-entrant bays and through-holes. Only the connected metal leaves it.
extends RefCounted

const Branches := preload("res://scripts/astra/gold_branches.gd")
const N := 50
const Z := 34
const SLICE := N*N
const TOTAL := SLICE*Z
const UNIT := 23.0
const MID := Vector3((N-1)*0.5,(N-1)*0.5,(Z-1)*0.5)

var rng := RandomNumberGenerator.new()
var volume := PackedFloat32Array()
var coords := PackedVector3Array()
var weight := PackedByteArray()
var active := PackedInt32Array()
var quads := PackedInt32Array()
var field := FastNoiseLite.new()
var pose: Basis
var window := Vector3.ZERO
var rim := Vector3.ZERO

func _init(seed_v: int, cluster: Branches, eye: bool) -> void:
    rng.seed = seed_v ^ 0x62abcde1
    field.seed = rng.randi()
    field.frequency = _f(0.109,0.18)
    field.fractal_octaves = 3
    field.fractal_gain = 0.53
    pose = Basis.from_euler(Vector3(_f(-0.15,0.24),_f(-0.32,0.32),_f(-0.60,0.60)))
    if eye:
        # Keep the washed tunnel roughly parallel to the viewing direction.
        pose = Basis(Vector3.RIGHT,-0.19)*Basis(Vector3.UP,_f(-0.079,0.079))*Basis(Vector3.BACK,_f(-0.46,0.46))
    # Preserve the shape stream after removing the two bed coordinates.
    rng.randf()
    rng.randf()
    var geometry := RandomNumberGenerator.new()
    geometry.seed = seed_v ^ 0x70123d55
    pose.x *= geometry.randf_range(0.90,1.26)
    pose.y *= geometry.randf_range(0.81,1.12)
    _carve(eye)
    _connect()
    _net()
    _polish()
    _skin(cluster)
    cluster.main = pose*Vector3(0,-0.17,0.39)
    cluster.tip = pose*Vector3(0,0.49,0.13)
    rim = pose*(window+Vector3(0,0.185,0.17))

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

# Work only inside the expanded bounds of the new inclusion. Distances
# outside a narrow band play no part in the eventual surface.
func _stamp(center: Vector3,r: Vector3,soft: float,cut := false) -> void:
    var p := MID+center*UNIT
    var rad := r*UNIT
    var extra := Vector3.ONE*(0.154*UNIT)
    var lo := Vector3i((p-rad-extra).ceil().max(Vector3.ONE))
    var hi := Vector3i((p+rad+extra).floor().min(Vector3(N-2,N-2,Z-2)))
    var scale_v := r[r.min_axis_index()]
    var inv := Vector3.ONE/rad
    var sign_v := -1.0 if cut else 1.0
    var fade := 0.25/soft
    for z in range(lo.z,hi.z+1):
        var dz := (z-p.z)*inv.z
        for y in range(lo.y,hi.y+1):
            var dy := (y-p.y)*inv.y
            var pyz := dy*dy+dz*dz
            var j := z*SLICE+y*N+lo.x
            for x in range(lo.x,hi.x+1):
                var dx := (x-p.x)*inv.x
                var d := (sqrt(dx*dx+pyz)-1.0)*scale_v
                var old := volume[j]*sign_v
                var blend := maxf(0.0,soft-absf(d-old))
                volume[j] = sign_v*(minf(old,d)-blend*blend*fade)
                j += 1

func _carve(eye: bool) -> void:
    volume.resize(TOTAL)
    volume.fill(0.38)
    var twist := _f(-0.31,0.31)
    var z := _f(0.29,0.44)
    var w := _f(0.46,0.71)
    _stamp(Vector3(0,-0.45,0),Vector3(_f(0.31,0.48),0.29,z*0.82),0.079)
    _stamp(Vector3(0,-0.18,0),Vector3(w,0.41,z),0.11)
    _stamp(Vector3(twist*0.48,0.12,0),Vector3(0.52,0.37,z*0.98),0.102)
    _stamp(Vector3(twist,0.37,0),Vector3(_f(0.32,0.50),_f(0.29,0.45),z*0.79),0.12)
    var lobes := rng.randi_range(16,25)
    for i in lobes:
        var a := TAU*(i+_f(-0.32,0.32))/lobes
        var y := sin(a)*_f(0.45,0.67)
        var r := _f(0.093,0.27)
        var c := Vector3(clampf(cos(a)*w*_f(0.76,1.08)+twist*y,-0.68,0.68),y,_f(-0.18,0.19))
        _stamp(c,Vector3(_f(0.61,1.09)*r,r,_f(0.69,1.34)*r),_f(0.036,0.095))
    for i in rng.randi_range(13,24):
        var y := _f(-0.52,0.56)
        var c := Vector3(_f(-0.46,0.46)+twist*y,y,z*_f(0.43,0.92)*(-1 if i%2 else 1))
        var r := _f(0.087,0.19)
        _stamp(c,Vector3(_f(0.68,1.53)*r,r,r),_f(0.031,0.083))
    # Quartz washed out at the old contacts leaves scoop-shaped pits.
    for i in rng.randi_range(39,70):
        var y := _f(-0.59,0.64)
        var c := Vector3(_f(-0.71,0.71)+twist*y,y,z*_f(0.65,1.22)*(-1 if i%3==0 else 1))
        var r := _f(0.042,0.17)
        _stamp(c,Vector3(_f(0.56,1.57)*r,r,_f(0.68,1.57)*r),0.037,true)
    if eye:
        window = Vector3(twist*0.56+_f(-0.064,0.064),_f(0.086,0.264),0.0)
        _stamp(window,Vector3(_f(0.129,0.203),_f(0.141,0.22),1.31),0.047,true)
        _stamp(window+Vector3(0.104,-0.061,0.0),Vector3(0.125,0.095,0.87),0.038,true)
    var amp := _f(0.035,0.095)
    for k in range(1,Z-1):
        for j in range(1,N-1):
            var idx := k*SLICE+j*N
            for i in range(1,N-1):
                idx += 1
                if absf(volume[idx])<0.153:
                    var swell := field.get_noise_3d(i,j,k)
                    var pits := field.get_noise_3d(2.57*i,2.57*j,2.57*k)
                    volume[idx] += amp*(swell+0.23*pits)

# Remove any completely detached pinpoints left by a cut.
func _connect() -> void:
    var first := roundi(MID.x)+N*roundi(MID.y-0.45*UNIT)+SLICE*roundi(MID.z)
    var visited := PackedByteArray()
    visited.resize(TOTAL)
    var todo := PackedInt32Array([first])
    visited[first] = 1
    var links := PackedInt32Array([-1,1,-N,N,-SLICE,SLICE])
    var start := 0
    while start<todo.size():
        var idx := todo[start]
        start += 1
        for d in links:
            var other := idx+d
            if volume[other]<0.0 and visited[other]==0:
                visited[other] = 1
                todo.append(other)
    for i in TOTAL:
        if volume[i]<0.0 and visited[i]==0:
            volume[i] = 0.071

# One vertex per mixed-sign cell, one quad per cut grid edge. Accumulate
# the edge intersections directly into the four neighbouring cells.
func _crossing(i: int,j: int,a: int,b: int,q: Vector3,axis: Vector3) -> void:
    var t := clampf(volume[i]/(volume[i]-volume[j]),0.04,0.96)
    var hit := q+axis*t
    var start := quads.size()
    quads.append(i)
    quads.append(i-(a if volume[i]<0.0 else b))
    quads.append(i-a-b)
    quads.append(i-(b if volume[i]<0.0 else a))
    for k in range(start,start+4):
        var v := quads[k]
        if weight[v]==0:
            active.append(v)
        weight[v] += 1
        coords[v] += hit

func _net() -> void:
    coords.resize(TOTAL)
    weight.resize(TOTAL)
    for z in range(Z-1):
        for y in range(N-1):
            var i := z*SLICE+y*N
            for x in range(N-1):
                var inside := volume[i]<0.0
                if inside!=(volume[i+1]<0.0):
                    _crossing(i,i+1,N,SLICE,Vector3(x,y,z),Vector3.RIGHT)
                if inside!=(volume[i+N]<0.0):
                    _crossing(i,i+N,SLICE,1,Vector3(x,y,z),Vector3.UP)
                if inside!=(volume[i+SLICE]<0.0):
                    _crossing(i,i+SLICE,1,N,Vector3(x,y,z),Vector3.BACK)
                i += 1
    for i in active:
        coords[i] = pose*((coords[i]/weight[i]-MID)/UNIT)

# Round the lips of pits before calculating normals. Work along the
# surface so opposing sides of the washed tunnel never fuse.
func _polish() -> void:
    for pass_id in 2:
        var sums := PackedVector3Array()
        sums.resize(TOTAL)
        for i in range(0,quads.size(),4):
            var a := quads[i]
            var b := quads[i+1]
            var c := quads[i+2]
            var d := quads[i+3]
            sums[a] += coords[b]
            sums[b] += coords[c]
            sums[c] += coords[d]
            sums[d] += coords[a]
        for i in active:
            coords[i] = coords[i].lerp(sums[i]/weight[i],0.72)

func _skin(cluster: Branches) -> void:
    var normals := PackedVector3Array()
    var average := PackedVector3Array()
    var light := PackedFloat32Array()
    normals.resize(TOTAL)
    average.resize(TOTAL)
    light.resize(TOTAL)
    for i in range(0,quads.size(),4):
        var a := quads[i]
        var b := quads[i+1]
        var c := quads[i+2]
        var d := quads[i+3]
        var n := (coords[c]-coords[a]).cross(coords[d]-coords[b])
        normals[a] += n
        normals[b] += n
        normals[c] += n
        normals[d] += n
        average[a] += coords[b]
        average[b] += coords[c]
        average[c] += coords[d]
        average[d] += coords[a]
    for i in active:
        var n := normals[i].normalized()
        var mean := average[i]/weight[i]
        var curvature := (mean-coords[i]).dot(n)*UNIT
        light[i] = 1.0-0.56*smoothstep(-0.025,0.24,curvature)
        normals[i] = n
        coords[i] = coords[i].lerp(mean,0.64)
    var skin := cluster.smith
    var rough := _f(0.27,0.59)
    for i in range(0,quads.size(),4):
        var a := quads[i]
        var b := quads[i+1]
        var c := quads[i+2]
        var d := quads[i+3]
        var gloss := (light[a]+light[b]+light[c]+light[d])*0.25
        var color := Color(rough,gloss,0.02)
        skin.facet(coords[a],coords[b],coords[c],normals[a],normals[b],normals[c],color,0.046)
        skin.facet(coords[c],coords[d],coords[a],normals[c],normals[d],normals[a],color,0.046)
