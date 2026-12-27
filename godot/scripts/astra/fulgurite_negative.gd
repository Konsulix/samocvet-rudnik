## Negative. Clip both sides of the fused sand around a tapered,
## branching void. Every crossing on the cut also belongs to the rim.
extends RefCounted

const Stroke := preload("res://scripts/astra/fulgurite_stroke.gd")
const Shell := preload("res://scripts/astra/fulgurite_shell.gd")
const SIZE := 161
const CELLS := SIZE*SIZE
const DEPTH := 5
var shell: Shell
var base := Vector2.ZERO
var step := 0.02
var gap := PackedFloat32Array()
var span := PackedFloat32Array()
var front_heat := PackedFloat32Array()
var field := PackedFloat32Array()
var front := PackedInt32Array()
var cuts := {}
var phase: float
var stroke: Stroke
var depths := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGBAH)

func _init(sd: int, strike: Stroke, glass: Shell, mat: ShaderMaterial) -> void:
    shell = glass
    stroke = strike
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
    front_heat.resize(CELLS)
    front_heat.fill(-1.0)
    field.resize(CELLS)
    front.resize(CELLS)
    front.fill(-1)
    for line in strike.voids:
        for i in range(1,line.size()): channel(line[i-1],line[i])
    # Weathering the mouth changes the number of grains on the channels.
    # The fracture planes of the surrounding slab must stay put.
    var fracture := RandomNumberGenerator.new()
    fracture.seed = sd ^ 0x68319c
    var edges := PackedVector3Array()
    for k in 10:
        var normal := Vector2.from_angle(phase+TAU*(k+fracture.randf_range(-0.25,0.25))/10)
        var limit := -INF
        for line in strike.voids:
            for v in line: limit = maxf(limit,Vector2(v.x,v.y).dot(normal)+v.w)
        edges.append(Vector3(normal.x,normal.y,limit+fracture.randf_range(0.12,0.284)))
    var start := shell.verts.size()
    var begin := shell.indices.size()
    # Thin walls flake off towards the void. Keep the outer break
    # planes and re-cut the actual rim and its optical depth together.
    var loss := [0.0,0.003,0.016,0.047][stroke.damage] as float
    for y in SIZE:
        for x in SIZE:
            var i := y*SIZE+x
            var p := base+Vector2(x,y)*step
            var broad := shell.noise.get_noise_2dv(p*3.1)
            var grain := shell.noise.get_noise_2dv(p*17.0)
            for e in edges: span[i] = minf(span[i],e.z-e.x*p.x-e.y*p.y)
            gap[i] += broad*0.026+grain*0.012
            gap[i] -= loss*(1.0+0.47*broad+0.32*grain)
            span[i] += broad*0.064+grain*0.017
            field[i] = minf(gap[i],span[i])
    keep_body()
    for y in SIZE:
        for x in SIZE:
            var i := y*SIZE+x
            var p := base+Vector2(x,y)*step
            var broad := shell.noise.get_noise_2dv(p*3.1)
            if field[i]>0.0:
                var vertex := pair(p,gap[i],span[i],front_heat[i])
                front[i] = vertex
                var grain := shell.noise.get_noise_2dv(p*17.0)
                var melt := front_heat[i]-0.049*broad-0.013*grain
                depths.set_pixel(x,y,Color(shell.verts[vertex+1].z,shell.verts[vertex].z,field[i],melt))
            else:
                var z := strike.dish(p)+0.033*broad
                depths.set_pixel(x,y,Color(z-0.067,z+0.067,field[i],front_heat[i]))
    for y in SIZE-1:
        for x in SIZE-1:
            var i := y*SIZE+x
            if maxi(maxi(front[i],front[i+1]),maxi(front[i+SIZE],front[i+SIZE+1]))<0: continue
            cell(i,i+SIZE,i+1)
            cell(i+1,i+SIZE,i+SIZE+1)
    frames(start,begin)
    mat.set_shader_parameter("plate",ImageTexture.create_from_image(depths))
    mat.set_shader_parameter("plate_uv",Vector3(base.x-0.5*step,base.y-0.5*step,1.0/(step*SIZE)))

# Noise at the silhouette can leave a disconnected crumb. Flood by the
# six edges of the actual triangulation before generating either face.
func keep_body() -> void:
    const NEIGHBOURS := [-1,1,-SIZE,SIZE,SIZE-1,1-SIZE]
    var labels := PackedInt32Array()
    labels.resize(CELLS)
    var best := 0
    var largest := 0
    var queue := PackedInt32Array()
    # The frame around the field lies entirely outside the break planes.
    for start in range(SIZE+1,CELLS-SIZE-1):
        if field[start]<=0.0 or labels[start]!=0: continue
        queue.clear()
        queue.append(start)
        labels[start] = start
        var k := 0
        while k<queue.size():
            var index := queue[k]
            for hop: int in NEIGHBOURS:
                var j := index+hop
                if field[j]>0.0 and labels[j]==0:
                    labels[j] = start
                    queue.append(j)
            k += 1
        if queue.size()>largest:
            largest = queue.size()
            best = start
    for i in CELLS:
        if field[i]>0.0 and labels[i]!=best: field[i] = -step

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
            span[i] = maxf(span[i],0.324+1.16*width-d)
            front_heat[i] = maxf(front_heat[i],0.049+width*1.126-d)

# Two irregular faces. The turned-in lip is clear, and at its outer
# edge the unmolten grains still adhere to the glass.
func pair(p: Vector2, inside: float, outer: float, heat: float) -> int:
    var i := shell.verts.size()
    var broad := shell.noise.get_noise_2dv(p*2.7+Vector2(phase,0.0))
    var crag := shell.noise.get_noise_2dv(p*6.67)
    var rough := shell.noise.get_noise_2dv(p*21.1)
    var crust := smoothstep(-0.052,0.059,-heat+0.081*broad+0.048*crag+0.034*rough)
    var rim := smoothstep(0.0,0.109,minf(inside,outer))
    var lip := 1.0-smoothstep(0.0,0.096,absf(inside-0.059))
    var half := 0.061+0.046*rim+0.043*lip+0.022*broad+0.008*crag
    half += crust*(0.021+0.039*crag+0.021*rough)
    half = maxf(half,0.041)
    var plane := Vector3(p.x,p.y,0.033*broad+0.009*crag+stroke.dish(p))
    var shade := clampf(0.67+0.25*rim+crag*0.21+rough*crust*0.42,0.32,1.0)
    var tint := Color(crust,shade*(1.0-0.16*crust),0.0,0.5+crag*0.43)
    shell.vertex(plane+Vector3.BACK*half,tint,plane,half,Vector3.UP,0.0)
    shell.vertex(plane-Vector3.BACK*half,tint,plane,half,Vector3.UP,0.0)
    return i

func position(i: int) -> Vector2:
    return base+Vector2(i%SIZE,floori(float(i)/SIZE))*step

func crossing(a: int, b: int) -> int:
    var key := mini(a,b)*CELLS+maxi(a,b)
    if cuts.has(key): return cuts[key]
    var t := clampf(field[a]/(field[a]-field[b]),0.012,0.988)
    var p := position(a).lerp(position(b),t)
    var i := pair(p,lerpf(gap[a],gap[b],t),lerpf(span[a],span[b],t),lerpf(front_heat[a],front_heat[b],t))
    var r := shell.centers[4*i+3]
    var tint := shell.pigment[i]
    # Work in specimen coordinates so adjacent fragments of the same
    # wall meet, even where clipping has produced very short edges.
    for j in range(1,DEPTH):
        var w := float(j)/DEPTH
        var site := shell.verts[i].lerp(shell.verts[i+1],w)
        var size := sin(PI*w)*(0.021+0.057*tint.r)
        var x := shell.noise.get_noise_3dv(site*6.6)
        var y := shell.noise.get_noise_3dv(site*7.7+Vector3.RIGHT)
        site += Vector3(x,y,0.0)*size
        var color := Color(tint.r,tint.g*(0.78+0.17*y),1.0,0.48+x*0.29)
        shell.vertex(site,color,site,r,Vector3.UP,0.0)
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
        wall(n,m)
    else:
        cap(m,front[b],front[c])
        cap(front[c],n,m)
        wall(m,n)

func wall(m: int, n: int) -> void:
    var previous := 0
    for j in range(1,DEPTH+1):
        var next := 1 if j==DEPTH else j+1
        triangle(m+previous,n+previous,n+next)
        triangle(m+previous,n+next,m+next)
        previous = next

func frames(start: int, begin: int) -> void:
    var last := shell.verts.size()
    var stop := shell.indices.size()
    for j in range(begin,stop,3):
        var a := shell.indices[j]
        var b := shell.indices[j+1]
        var c := shell.indices[j+2]
        var p := shell.verts[a]
        var u := shell.verts[b]-p
        var v := shell.verts[c]-p
        var n := v.cross(u)
        shell.norms[a] += n
        shell.norms[b] += n
        shell.norms[c] += n
    for i in range(start,last):
        var n := shell.norms[i].normalized()
        if n.length_squared()<0.5: n = Vector3.BACK
        shell.norms[i] = n
        shell.section[i].y = -3.0
    # Scatter over both faces. Traversing in scanline order would spend
    # all of the sand on just one edge of a large piece.
    var count := roundi((stop-begin)/3.0)
    var offset := 0
    const STRIDE := 104729 # Prime greater than the number of faces.
    for k in count:
        if shell.stones>=4250: break
        offset = (offset+STRIDE)%count
        var j := begin+offset*3
        var a := shell.indices[j]
        if shell.pigment[a].r<0.72: continue
        var p := shell.verts[a]
        var u := shell.verts[shell.indices[j+1]]-p
        var v := shell.verts[shell.indices[j+2]]-p
        var cross_vec := u.cross(v)
        if shell.rng.randf()<cross_vec.length()*1280.0:
            shell.grain(a,p,u,v,cross_vec)
