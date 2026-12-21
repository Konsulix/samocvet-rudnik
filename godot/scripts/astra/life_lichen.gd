## One mesh of small tangent charts draped over the surveyed shell.
## The same charts fit a shelf, a steep sheet of schist or an eye socket.
extends RefCounted

const Survey := preload("res://scripts/astra/life_survey.gd")
const LIGHT := Vector3(0.476,0.667,0.572)
const MAG := 64.0
const RELIEF := 0.135
var random := RandomNumberGenerator.new()
var species: int
var shell: TriangleMesh
var mask: Survey.Mask
var limit: int
var pin := Vector3.INF
var best := -INF
var bounds: Array[AABB] = []
var points := PackedVector3Array()
var normals := PackedVector3Array()
var tangents := PackedFloat32Array()
var coords := PackedVector2Array()
var params := PackedVector2Array()
var indices := PackedInt32Array()

func _init(sd: int, host: TriangleMesh, barriers: Survey.Mask, budget: int) -> void:
    shell=host
    mask=barriers
    limit=budget
    random.seed=sd ^ 0x4ab537
    species=((sd*2654435761 >> 30) ^ (sd >> 4)) & 3

# Anchor on the dry side of the reserved patch. Prefer an unbroken
# surface and a normal facing the key. The reserve itself may span a fold.
func patch(center: Vector3, radius: float, surface: PackedVector3Array,
        up: PackedVector3Array, damp: PackedFloat32Array, stride: int) -> bool:
    var sites := PackedInt32Array()
    var anchor := -1
    var score := -INF
    for i in range(stride,surface.size()-stride):
        var d := surface[i].distance_squared_to(center)
        if d>radius*radius: continue
        var light := up[i].dot(LIGHT)
        if light< -0.36: continue
        sites.append(i)
        var value := light*0.52-damp[i]*0.64-d/(radius*radius)
        var span := Vector3.ONE*radius*0.18
        if not mask.clear(surface[i]-span,surface[i]+span): value-=0.74
        for j: int in [i-1,i+1,i-stride,i+stride]:
            if surface[j].distance_squared_to(surface[i])>radius*radius*0.11: value-=0.31
        if value>score:
            score=value
            anchor=i
    if anchor<0: return false
    var seeds := PackedVector3Array()
    var sizes := PackedFloat32Array()
    var initial := radius*random.randf_range(0.44,0.56)
    for k in random.randi_range(8,12):
        var r := initial if k==0 else initial*random.randf_range(0.22,0.83)
        var steps := 10 if k==0 else (7 if r>initial*0.6 else 5)
        if indices.size()/3+steps*steps*2>limit: break
        var at := anchor
        if k>0:
            at=-1
            score=-INF
            # A daughter overlaps a lobe, or sits just beyond its rim.
            var target := random.randf_range(0.60,0.95)
            for i in sites:
                var p := surface[i]
                if p.distance_to(center)+r*0.56>radius: continue
                var gap := INF
                for j in seeds.size():
                    gap=minf(gap,p.distance_to(seeds[j])/(r+sizes[j]))
                if gap<0.53: continue
                var value := -absf(gap-target)+0.21*(up[i].dot(LIGHT)-damp[i])+random.randf()*0.13
                if value>score:
                    at=i
                    score=value
        if at<0: continue
        if rosette(surface[at],up[at],r,steps):
            seeds.append(surface[at])
            sizes.append(r)
        elif k==0:
            # Narrow shelves among grains can only support a smaller parent.
            initial*=0.58
            if not rosette(surface[at],up[at],initial,7): return false
            seeds.append(surface[at])
            sizes.append(initial)
    return not seeds.is_empty()

func rosette(p: Vector3, n: Vector3, r: float, steps: int) -> bool:
    var frame := Basis(Quaternion(Vector3.UP,n))*Basis(Vector3.UP,random.randf()*TAU)
    var variant := random.randi_range(0,2)
    if steps>=7 and random.randf()<0.13: variant=3
    var tile := Vector2(variant,species)
    var height := r*RELIEF
    var tint := random.randf_range(0.78,1.19)
    var start := points.size()
    var first := indices.size()
    var row := steps+1
    var pitch := r*2.0/steps
    var valid := PackedByteArray()
    valid.resize(row*row)
    for y in row:
        for x in row:
            var uv := Vector2(x,y)/steps
            var q := p+frame.x*((uv.x-0.5)*2*r)+frame.z*((uv.y-0.5)*2*r)
            var hit := shell.intersect_segment((q+n*r*0.82)*MAG,(q-n*r*0.82)*MAG)
            var normal := n
            if not hit.is_empty() and hit.normal.dot(n)>0.46:
                q=hit.position/MAG
                normal=n.lerp(hit.normal,0.66).normalized()
                valid[y*row+x]=1
            var tangent := frame.x.slide(normal).normalized()
            points.append(q+normal*r*0.012)
            normals.append(normal)
            tangents.append_array([tangent.x,tangent.y,tangent.z,-1.0])
            coords.append((tile+uv)*0.25)
            params.append(Vector2(height,tint))
    var box := AABB(p,Vector3.ZERO)
    var closest := INF
    var tip := p
    for y in steps:
        for x in steps:
            var i := y*row+x
            for tri: Vector3i in [Vector3i(i,i+1,i+row),Vector3i(i+1,i+row+1,i+row)]:
                if not valid[tri.x] or not valid[tri.y] or not valid[tri.z]: continue
                var a := points[start+tri.x]
                var b := points[start+tri.y]
                var c := points[start+tri.z]
                var lo := a.min(b).min(c)
                var hi := a.max(b).max(c)
                if lo.distance_squared_to(hi)>pitch*pitch*4.8: continue
                # Include the entire displacement envelope in clearance tests.
                var va := a+normals[start+tri.x]*height
                var vb := b+normals[start+tri.y]*height
                var vc := c+normals[start+tri.z]*height
                lo=lo.min(va).min(vb).min(vc)
                hi=hi.max(va).max(vb).max(vc)
                if not mask.clear(lo,hi): continue
                indices.append_array([start+tri.x,start+tri.y,start+tri.z])
                box=box.expand(lo).expand(hi)
                var dist := absf(p.distance_to(a)-r*0.45)
                if dist<closest:
                    closest=dist
                    tip=(a+va)*0.5
    if indices.size()-first<steps*steps*2:
        indices.resize(first)
        points.resize(start)
        normals.resize(start)
        tangents.resize(start*4)
        coords.resize(start)
        params.resize(start)
        return false
    # Six incident triangles in a complete grid. Taper the relief and
    # coverage at cut edges so missing rock cannot leave a square notch.
    var faces := PackedByteArray()
    faces.resize(row*row)
    for i in range(first,indices.size()): faces[indices[i]-start]+=1
    for i in faces.size():
        if faces[i]<6: params[start+i]=Vector2(height*0.19,0.0)
    bounds.append(box)
    var value := p.z+r*(1.9+n.z)
    if value>best:
        best=value
        pin=tip
    return true

func finish(root: Node3D) -> void:
    var data := []
    data.resize(Mesh.ARRAY_MAX)
    data[Mesh.ARRAY_VERTEX]=points
    data[Mesh.ARRAY_NORMAL]=normals
    data[Mesh.ARRAY_TANGENT]=tangents
    data[Mesh.ARRAY_TEX_UV]=coords
    data[Mesh.ARRAY_TEX_UV2]=params
    data[Mesh.ARRAY_INDEX]=indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
    var mat := ShaderMaterial.new()
    mat.shader=load("res://shaders/astra/lichen.gdshader")
    mat.set_shader_parameter("pigment",load("res://assets/astra/lichen.png"))
    mat.set_shader_parameter("relief",load("res://assets/astra/lichen_relief.png"))
    var node := MeshInstance3D.new()
    node.mesh=mesh
    node.material_override=mat
    node.set_meta("gene","lichen")
    node.set_meta("our_life",true)
    root.add_child(node)
