## Negative. Clip both sides of the fused sand around a tapered,
## branching void. Every crossing on the cut also belongs to the rim.
extends RefCounted

const Stroke := preload("res://scripts/astra/fulgurite_stroke.gd")
const Shell := preload("res://scripts/astra/fulgurite_shell.gd")
const SIZE := 145
const CELLS := SIZE*SIZE
var shell: Shell
var base := Vector2.ZERO
var step := 0.02
var gap := PackedFloat32Array()
var span := PackedFloat32Array()
var field := PackedFloat32Array()
var front := PackedInt32Array()
var cuts := {}
var phase: float

func _init(strike: Stroke, glass: Shell) -> void:
    shell = glass
    phase = strike.phase
    var bounds := Rect2()
    for line in strike.voids:
        for p in line: bounds = bounds.expand(Vector2(p.x,p.y))
    step = (maxf(bounds.size.x,bounds.size.y)+1.43)/(SIZE-1)
    base = bounds.get_center()-Vector2.ONE*step*(SIZE-1)*0.5
    gap.resize(CELLS)
    gap.fill(1.0)
    span.resize(CELLS)
    span.fill(-1.0)
    field.resize(CELLS)
    front.resize(CELLS)
    front.fill(-1)
    for line in strike.voids:
        for i in range(1,line.size()): channel(line[i-1],line[i])
    var start := shell.verts.size()
    var begin := shell.indices.size()
    for y in SIZE:
        for x in SIZE:
            var i := y*SIZE+x
            var p := base+Vector2(x,y)*step
            var broad := shell.noise.get_noise_2dv(p*3.1)
            var grain := shell.noise.get_noise_2dv(p*17.0)
            gap[i] += broad*0.022+grain*0.011
            span[i] += broad*0.153+grain*0.046
            field[i] = minf(gap[i],span[i])
            if field[i]>0.0: front[i] = pair(p,gap[i],span[i])
    for y in SIZE-1:
        for x in SIZE-1:
            var i := y*SIZE+x
            if maxi(maxi(front[i],front[i+1]),maxi(front[i+SIZE],front[i+SIZE+1]))<0: continue
            cell(i,i+SIZE,i+1)
            cell(i+1,i+SIZE,i+SIZE+1)
    frames(start,begin)

# Distance to the missing channel and to the outer boundary of the
# frit. Restrict each segment to a small rectangle in the lattice.
func channel(a: Vector4, b: Vector4) -> void:
    var p := Vector2(a.x,a.y)
    var q := Vector2(b.x,b.y)
    var delta := q-p
    var inv := 1.0/maxf(1e-8,delta.length_squared())
    var lo := (p.min(q)-base-Vector2.ONE*0.71)/step
    var hi := (p.max(q)-base+Vector2.ONE*0.71)/step
    for y in range(maxi(0,floori(lo.y)),mini(SIZE,ceili(hi.y))):
        for x in range(maxi(0,floori(lo.x)),mini(SIZE,ceili(hi.x))):
            var v := base+Vector2(x,y)*step-p
            var t := clampf(v.dot(delta)*inv,0.0,1.0)
            var width := lerpf(a.w,b.w,t)
            var d := (v-delta*t).length()-width
            var i := y*SIZE+x
            gap[i] = minf(gap[i],d)
            span[i] = maxf(span[i],0.234+1.12*width-d)

# Two irregular faces. The turned-in lip is clear, and at its outer
# edge the unmolten grains still adhere to the glass.
func pair(p: Vector2, inside: float, outer: float) -> int:
    var i := shell.verts.size()
    var broad := shell.noise.get_noise_2dv(p*2.7+Vector2(phase,0.0))
    var crag := shell.noise.get_noise_2dv(p*6.67)
    var rough := shell.noise.get_noise_2dv(p*21.1)
    var crust := smoothstep(0.071,0.228,inside+0.091*broad+0.053*crag+0.021*rough)
    var rim := smoothstep(0.0,0.071,minf(inside,outer))
    var lip := 1.0-smoothstep(0.0,0.096,absf(inside-0.059))
    var half := 0.078+0.071*rim+0.047*lip+0.047*broad+0.014*crag
    half += crust*(0.038*crag+0.026*rough)
    half = maxf(half,0.041)
    var plane := Vector3(p.x,p.y,0.053*broad+0.017*crag-0.145*p.y)
    var shade := clampf(0.67+0.25*rim+crag*0.21+rough*crust*0.42,0.32,1.0)
    var tint := Color(crust,shade,0.0,0.5+crag*0.43)
    var radius := 0.28+half
    shell.vertex(plane+Vector3.BACK*half,tint,plane-Vector3.BACK*0.28,radius,Vector3.UP,radius-half*1.41)
    shell.vertex(plane-Vector3.BACK*half,tint,plane+Vector3.BACK*0.28,radius,Vector3.UP,radius-half*1.41)
    return i

func position(i: int) -> Vector2:
    return base+Vector2(i%SIZE,floori(float(i)/SIZE))*step

func crossing(a: int, b: int) -> int:
    var key := mini(a,b)*CELLS+maxi(a,b)
    if cuts.has(key): return cuts[key]
    var t := clampf(field[a]/(field[a]-field[b]),0.012,0.988)
    var p := position(a).lerp(position(b),t)
    var i := pair(p,lerpf(gap[a],gap[b],t),lerpf(span[a],span[b],t))
    cuts[key] = i
    return i

func triangle(a: int, b: int, c: int) -> void:
    shell.indices.append(a)
    shell.indices.append(b)
    shell.indices.append(c)

func cap(a: int, b: int, c: int) -> void:
    triangle(a,b,c)
    triangle(c+1,b+1,a+1)

# Rotate a mixed triangle until A is the lone corner. The two
# intersections are shared by both faces and the wall of the void.
func cell(a: int, b: int, c: int) -> void:
    var ia := front[a]>=0
    var ib := front[b]>=0
    var ic := front[c]>=0
    if ia==ib and ib==ic:
        if ia: cap(front[a],front[b],front[c])
        return
    if ia==ib:
        boundary(c,a,b)
    elif ia==ic:
        boundary(b,c,a)
    else:
        boundary(a,b,c)

func boundary(a: int, b: int, c: int) -> void:
    var m := crossing(a,b)
    var n := crossing(a,c)
    if front[a]>=0:
        cap(front[a],m,n)
        triangle(n,m,m+1)
        triangle(n,m+1,n+1)
    else:
        cap(m,front[b],front[c])
        cap(front[c],n,m)
        triangle(m,n,n+1)
        triangle(m,n+1,m+1)

func frames(start: int, begin: int) -> void:
    for j in range(begin,shell.indices.size(),3):
        var a := shell.indices[j]
        var b := shell.indices[j+1]
        var c := shell.indices[j+2]
        var n := (shell.verts[c]-shell.verts[a]).cross(shell.verts[b]-shell.verts[a])
        shell.norms[a] += n
        shell.norms[b] += n
        shell.norms[c] += n
    for i in range(start,shell.verts.size()):
        var n := shell.norms[i].normalized()
        if n.length_squared()<0.5: n = Vector3.BACK
        shell.norms[i] = n
        # Local meridian for the same refraction solver as the tube.
        var axis := Vector3.UP if absf(n.y)<0.92 else Vector3.RIGHT
        axis = axis.slide(n).normalized()
        var p := shell.verts[i]-n*shell.centers[i*4+3]
        for k in 3:
            shell.axes[i*4+k] = axis[k]
            shell.centers[i*4+k] = p[k]
