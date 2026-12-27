## Sulphur drawn between two cleavage planes. The red melt is a closed
## solid. One signed thickness field drives both the mesh and refraction.
extends RefCounted

const Growth := preload("res://scripts/astra/sulphur_growth.gd")
const Habit := preload("res://scripts/astra/sulphur_habit.gd")
const N := 128

var left: Vector3
var right: Vector3
var slopes: Vector2
var heights: Vector2
var sag: float
var bow: float
var reach: float
var blisters: Array[Vector4] = []
var vapour := PackedVector4Array()
var start: Vector2
var step: Vector2
var grid: Vector4
var throat: Vector3
var field: Image
var texture: ImageTexture
var points := PackedVector3Array()
var normals := PackedVector3Array()
var indices := PackedInt32Array()
var rear := PackedInt32Array()
var cuts := {}
var pin := []
var score := INF

func _patch(gem: Habit, side: int) -> Vector3:
    var low := 2.0
    var high := -2.0
    for v in gem.faces[gem.plane_count]:
        low = minf(low,v.y)
        high = maxf(high,v.y)
    slopes[side] = gem.frame.y.x/gem.frame.y.y
    heights[side] = (high-low)*gem.radius*gem.frame.y.y*0.393
    return gem.point(Vector3(1.0/gem.cuts[gem.plane_count].x,(high+low)*0.5,0))

func _shape(g: Growth) -> void:
    var side := int(g.flip<0)
    left = _patch(g.crystals[side],0)
    right = _patch(g.crystals[1-side],1)
    var rng := RandomNumberGenerator.new()
    rng.seed = g.order_seed ^ 0x4c6176
    sag = rng.randf_range(-0.059,0.187)
    bow = rng.randf_range(-0.158,0.18)
    reach = rng.randf_range(0.35,0.61)
    # Anchor the wave beyond both wet roots, including their tilted
    # lower ends. The central shear is volume preserving.
    var lo := left.x+absf(slopes.x)*heights.x+0.006
    var hi := right.x-absf(slopes.y)*heights.y-0.006
    throat = Vector3(lo,1.0/maxf(0.18,hi-lo),g.hero.phase*TAU)
    var sign_x := g.flip
    var gap := rng.randf_range(-0.24,0.24)
    blisters.append(Vector4(0.5-0.057*sign_x,gap,rng.randf_range(0.239,0.35),0.41))
    blisters.append(Vector4(0.5+0.292*sign_x,-0.39-gap,rng.randf_range(0.086,0.156),0.22))
    if rng.randf()<0.67:
        blisters.append(Vector4(0.5+0.25*sign_x,0.46-gap*0.26,0.062,0.124))
    var low := minf(left.y-heights.x,right.y-heights.y)-0.17
    var high := maxf(left.y+heights.x,right.y+heights.y)+0.13
    start = Vector2(left.x+(high-left.y)*slopes.x-0.164,low)
    var end := Vector2(right.x+(high-right.y)*slopes.y+0.164,high)
    step = (end-start)/(N-1.0)
    var origin := start-0.5*step
    grid = Vector4(origin.x,origin.y,1.0/(N*step.x),1.0/(N*step.y))

static func _join(a: float, b: float, blend: float) -> float:
    var d := maxf(0.0,blend-absf(a-b))
    return minf(a,b)-0.25*d*d/blend

# Square the half-thickness so that its gradient remains finite at the
# silhouette. Negative squares are exterior, including the gas pockets.
func _sample(p: Vector2) -> Color:
    var a := left.x+(p.y-left.y)*slopes.x
    var b := right.x+(p.y-right.y)*slopes.y
    var t := clampf((p.x-a)/maxf(0.05,b-a),0,1)
    var pull := 4*t*(1.0-t)
    var mid := lerpf(left.y,right.y,t)-sag*pull
    var h := lerpf(heights.x,heights.y,t)*lerpf(1.0,reach,pull)
    var v := (p.y-mid)/h
    var flute := sin(7.7*v+3.1*t+throat.z)
    var hot := 0.149-0.089*pull+(0.019-0.013*pull)*flute
    hot += (0.062+0.028*flute)*pow(1.0-pull,3.0)
    var fold := v*(0.071+0.207*(t-0.5))
    var z := lerpf(left.z,right.z,t)+pull*(bow+fold+0.04*sin(v*4.6+t*3.1))
    z += 0.031*flute*(1.0-pull)
    var depth := _join(h-absf(p.y-mid),minf(p.x-a,b-p.x)+0.127+flute*0.022,0.14)
    for hole in blisters:
        var q := Vector2((t-hole.x)/hole.z,(v-hole.y+0.153*sin(6.7*t+v*1.94))/hole.w)
        var dist := (q.length()-1.0)*minf(hole.z*(b-a),hole.w*h)
        depth = _join(depth,dist,0.077)
    var r := minf(hot,depth)
    return Color(z,maxf(-0.1,r*(2.0*hot-r)),t,v)

func _read(i: int) -> Color:
    return field.get_pixel(i%N,floori(float(i)/N))

func _gradient(i: int) -> Vector4:
    var dx := (_read(i+1)-_read(i-1))/(2.0*step.x)
    var dy := (_read(i+N)-_read(i-N))/(2.0*step.y)
    return Vector4(dx.r,dy.r,dx.g,dy.g)

func _xy(i: int) -> Vector2:
    return start+step*Vector2(i%N,floorf(float(i)/N))

# Pockets of vapour are wholly enclosed, unlike the large open blisters.
# Check the two surfaces around the whole diameter, including on folds.
func _pockets(sd: int) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = sd ^ 0x4275
    for trial in 520:
        var i := rng.randi_range(0,N*N-1)
        var cell := _read(i)
        if cell.g<0.0031 or cell.b<0.085 or cell.b>0.915: continue
        var r := rng.randf_range(0.021,0.039)/(1.0+0.34*vapour.size())
        var z := cell.r+sqrt(cell.g)*rng.randf_range(-0.4,0.52)
        var at := _xy(i)
        var p := Vector3(at.x,at.y,z)
        var free := true
        for pocket in vapour:
            var dist := p.distance_to(Vector3(pocket.x,pocket.y,pocket.z))
            if dist<1.46*(r+pocket.w): free = false
        if not free: continue
        var w := ceili(r/step.x)
        var h := ceili(r/step.y)
        if i%N<w or i%N>=N-w or i<h*N or i>=(N-h)*N: continue
        for dy in range(-h,h+1):
            for dx in range(-w,w+1):
                var test := _read(i+dx+dy*N)
                var bound := r+absf(z-test.r)
                if test.g<bound*bound:
                    free = false
                    break
            if not free: break
        if free: vapour.append(Vector4(p.x,p.y,p.z,r))
        if vapour.size()==8: break

func _vertex(xy: Vector2, z: float, r: float, grad: Vector4) -> void:
    var p := Vector3(xy.x,xy.y,z+r)
    var n := Vector3(-2*r*grad.x-grad.z,-2*r*grad.y-grad.w,2*r).normalized()
    points.append(p)
    normals.append(n)
    if r<=0.0 or n.z<0.44: return
    var upper := Vector2(left.x+right.x,left.y+right.y)*0.5
    upper.y += (heights.x+heights.y)*0.34*reach-sag
    var dist := xy.distance_squared_to(upper)-1.4*r*r
    if dist<score:
        score = dist
        pin = [p,n]

# All triangles touching a rim share the same interpolated zero of the
# field. There is only one vertex there for the two sides of the film.
func _rim(i: int, j: int) -> int:
    var key := mini(i,j)*N*N+maxi(i,j)
    if cuts.has(key): return cuts[key]
    var a := _read(i)
    var b := _read(j)
    var t := a.g/(a.g-b.g)
    var id := points.size()
    _vertex(_xy(i).lerp(_xy(j),t),lerpf(a.r,b.r,t),0.0,_gradient(i).lerp(_gradient(j),t))
    rear.append(id)
    cuts[key] = id
    return id

func _both(a: int, b: int, c: int) -> void:
    indices.append_array(PackedInt32Array([a,b,c,rear[a],rear[c],rear[b]]))

func _triangle(ids: PackedInt32Array, i: int, j: int, k: int) -> void:
    var a := ids[i]
    var b := ids[j]
    var c := ids[k]
    if a<0 and b<0 and c<0: return
    if a>=0 and b>=0 and c>=0:
        _both(a,b,c)
        return
    var poly := PackedInt32Array()
    var prev := k
    for v in [i,j,k]:
        if (ids[v]<0)!=(ids[prev]<0): poly.append(_rim(v,prev))
        if ids[v]>=0: poly.append(ids[v])
        prev = v
    _both(poly[0],poly[1],poly[2])
    if poly.size()==4: _both(poly[0],poly[2],poly[3])

func build(g: Growth, root: Node3D) -> void:
    _shape(g)
    field = Image.create_empty(N,N,false,Image.FORMAT_RGBAH)
    var ids := PackedInt32Array()
    ids.resize(N*N)
    ids.fill(-1)
    for y in N:
        for x in N: field.set_pixel(x,y,_sample(start+step*Vector2(x,y)))
    for i in range(N+1,N*(N-1)-1):
        var cell := _read(i)
        if cell.g<=0: continue
        var id := points.size()
        ids[i] = id
        var grad := _gradient(i)
        var h := sqrt(cell.g)
        _vertex(_xy(i),cell.r,h,grad)
        _vertex(_xy(i),cell.r,-h,grad)
        rear.append(id+1)
        rear.append(id)
    for y in N-1:
        for x in N-1:
            var i := y*N+x
            _triangle(ids,i,i+N,i+1)
            _triangle(ids,i+1,i+N,i+N+1)
    texture = ImageTexture.create_from_image(field)
    _pockets(g.order_seed)
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/sulphur_melt.gdshader")
    mat.set_shader_parameter("throat",throat)
    mat.set_shader_parameter("bubbles",vapour)
    mat.set_shader_parameter("count",vapour.size())
    mat.set_shader_parameter("fields",load("res://assets/astra/sulphur_fields.png"))
    g.bed.bind(mat)
    bind(mat)
    var data := []
    data.resize(Mesh.ARRAY_MAX)
    data[Mesh.ARRAY_VERTEX] = points
    data[Mesh.ARRAY_NORMAL] = normals
    data[Mesh.ARRAY_INDEX] = indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
    mesh.surface_set_material(0,mat)
    var part := MeshInstance3D.new()
    part.mesh = mesh
    part.name = "Melt"
    part.set_meta("crystal",true)
    root.add_child(part)

func bind(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("melt",texture)
    mat.set_shader_parameter("melt_grid",grid)
