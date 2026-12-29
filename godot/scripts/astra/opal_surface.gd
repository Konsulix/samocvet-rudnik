## Indexed, welded shells. All geometry is in the local optical frame of
## a piece. The caller specifies triangles in right-handed outward order.
extends RefCounted

var points := PackedVector3Array()
var ink := PackedColorArray()
var coords := PackedVector2Array()
var indices := PackedInt32Array()
var normals := PackedVector3Array()
var secondary := PackedVector2Array()
var volume := 0.0

func point(p: Vector3, data: Color, uv := Vector2.ZERO) -> int:
    points.append(p)
    ink.append(data)
    coords.append(uv)
    return points.size()-1

func triangle(a: int, b: int, c: int) -> void:
    indices.append(a)
    indices.append(c)
    indices.append(b)

func quad(a: int, b: int, c: int, d: int) -> void:
    if points[a].distance_squared_to(points[c])<points[b].distance_squared_to(points[d]):
        triangle(a,b,c)
        triangle(c,d,a)
    else:
        triangle(a,b,d)
        triangle(b,c,d)

# Angular subdivision of the octahedron gives the front the same sampling
# density as the rim. Reuse boundary vertices between all eight patches.
func sphere(resolution: int) -> void:
    var seen := {}
    var k := PI*0.5/resolution
    for octant in 8:
        var sx := 1 if octant&1 else -1
        var sy := 1 if octant&2 else -1
        var sz := 1 if octant&4 else -1
        var flip := sx*sy*sz<0
        var prev := PackedInt32Array()
        for row in resolution+1:
            var ids := PackedInt32Array()
            for col in resolution-row+1:
                var key := Vector3i(sx*row,sy*col,sz*(resolution-row-col))
                var id: int = seen.get(key,-1)
                if id<0:
                    var v := Vector3(sin(k*key.x),sin(k*key.y),sin(k*key.z)).normalized()
                    id = point(v,Color.WHITE)
                    seen[key] = id
                ids.append(id)
                if row==0: continue
                var a := prev[col]
                var b := prev[col+1]
                if flip: triangle(a,b,id)
                else: triangle(a,id,b)
                if col>0:
                    if flip: triangle(a,id,ids[col-1])
                    else: triangle(a,ids[col-1],id)
            prev=ids

func smooth() -> void:
    normals.resize(points.size())
    normals.fill(Vector3.ZERO)
    var six := 0.0
    for t in range(0,indices.size(),3):
        var a := indices[t]
        var b := indices[t+2]
        var c := indices[t+1]
        var n := (points[b]-points[a]).cross(points[c]-points[a])
        six+=points[a].dot(n)
        normals[a]+=n
        normals[b]+=n
        normals[c]+=n
    volume=absf(six)/6.0
    for i in normals.size():
        normals[i]=normals[i].normalized()

func create(label: String, mat: Material, parent: Node3D, local := Transform3D.IDENTITY) -> MeshInstance3D:
    if normals.is_empty(): smooth()
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = points
    arrays[Mesh.ARRAY_NORMAL] = normals
    arrays[Mesh.ARRAY_COLOR] = ink
    arrays[Mesh.ARRAY_TEX_UV] = coords
    arrays[Mesh.ARRAY_INDEX] = indices
    if not secondary.is_empty(): arrays[Mesh.ARRAY_TEX_UV2]=secondary
    var shell := ArrayMesh.new()
    shell.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    shell.surface_set_material(0,mat)
    var instance := MeshInstance3D.new()
    instance.name=label
    instance.transform=local
    instance.mesh=shell
    instance.set_meta("opal_volume",volume*absf(local.basis.determinant()))
    parent.add_child(instance)
    return instance

# Progressively take oblique flakes off a shoulder. The final movement
# along the strike stays monotone: both lips remain welded even when
# most of the corner is gone. Call before taking the optical impression.
static func damage(integ: int) -> float:
    if integ>=88: return 0.0
    if integ>=70: return lerpf(0.048,0.091,(87-integ)/17.0)
    if integ>=50: return lerpf(0.129,0.182,(69-integ)/19.0)
    return lerpf(0.216,0.319,(49-integ)/49.0)

func break_edge(root: Node3D, strike := Vector3.ZERO, plain := false) -> bool:
    var cut := damage(int(root.get_meta("integ")))
    if cut==0.0: return false
    var noise := FastNoiseLite.new()
    noise.seed=int(root.get_meta("opal_seed")) ^ 0x684d08
    noise.frequency=4.8
    if strike==Vector3.ZERO:
        var side := -1.0 if noise.seed&1 else 1.0
        strike=Vector3(side,0.56+0.22*sin(noise.seed),0.49)
    for pass_id in (2 if cut>0.12 else 1):
        var axis := strike.normalized()
        if pass_id: axis=Vector3(-axis.x,0.71,0.53).normalized()
        var left := INF
        var right := -INF
        for p in points:
            var h := p.dot(axis)
            left=minf(h,left)
            right=maxf(h,right)
        var span := right-left
        var distance := span*cut*(0.6 if pass_id else 1.0)
        for i in points.size():
            var p := points[i]
            var h := p.dot(axis)
            if h<right-distance*1.35: continue
            var xy := p-axis*h
            var fracture := noise.get_noise_3dv(xy)+0.29*noise.get_noise_3dv(xy*5.7)
            var loss := h-right+distance*(1.0+0.31*fracture)
            if loss<=0.0: continue
            var mark := smoothstep(0.0,0.12*distance,loss)
            points[i]-=axis*loss*0.953
            var color := ink[i]
            color.g=lerpf(color.g,0.89,mark)
            color.b=lerpf(color.b,0.87,mark)
            color.r*=1.0-0.18*mark
            ink[i]=color
            if not plain:
                var uv := coords[i]
                uv.x=lerpf(uv.x,-0.009+0.094*fracture,mark)
                coords[i]=uv
    smooth()
    return true

# Pick a real point and normal, penalising samples that turn away from the card.
func anchor(local: Transform3D, aim: Vector3, on_rock := false) -> Array:
    var best := INF
    var chosen := 0
    var forward := local.basis.inverse()*Vector3.BACK
    forward = forward.normalized()
    for i in points.size():
        var score := points[i].distance_squared_to(aim)+maxf(0.0,0.42-normals[i].dot(forward))
        if on_rock:
            # UV.x measures clearance from every embedded nodule. A ledge
            # outside their footprints remains visible as the card sways.
            score+=3.0*maxf(0.0,0.113-coords[i].x)-0.25*forward.dot(points[i])
            score+=0.12*maxf(0.0,0.81-normals[i].dot(forward))
        if score<best:
            chosen=i
            best=score
    return [local*points[chosen],(local.basis*normals[chosen]).normalized()]
