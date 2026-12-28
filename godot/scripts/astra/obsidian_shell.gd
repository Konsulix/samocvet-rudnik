## A break in glass, in ellipsoid coordinates. Each cut keeps
## dot(n,p) + k*length(p) <= 1. Negative k scoops a concave scar.
## Along any ray from the core, inverse radius is simply the largest
## of the supports. The same equations are used for the optical path.
extends RefCounted

var cuts := PackedVector4Array()
var _norm := PackedVector3Array()
var _bend := PackedFloat32Array()

var center: Vector3
var frame: Basis
var axes: Vector3
# z += a*xВІ + b*yВІ + c*x*y, x += d*yВІ in a flake's own frame.
# Inverse transpose normals preserve the sharp lip between curved scars.
var curl := Vector4.ZERO
var _id: int
var _positions := PackedVector3Array()
var _starts := PackedInt32Array()
var _normals := PackedVector3Array()
var _faces := PackedVector2Array()
var _detail := PackedVector2Array()
var _indices := PackedInt32Array()
var _dirs := PackedVector3Array()
var _edges := {}
var _wear := FastNoiseLite.new()
var _depth := 0.0
var faces := PackedVector3Array()
var volume := 0.0
var coarse := false

func cut(axis: Vector3, reach: float, curve: float) -> void:
    var n := axis.normalized() * (1.0 / reach - curve)
    _norm.append(n)
    _bend.append(curve)
    cuts.append(Vector4(n.x,n.y,n.z,curve))

# Little flake scars run in short groups along a sharp arris. These only
# affect the surface mesh. The back-wall calculation uses the parent cuts.
func chip(rng: RandomNumberGenerator, count: int, roughness: float) -> void:
    _wear.seed=rng.randi()
    _wear.frequency=4.7
    _wear.fractal_octaves=4
    _depth=roughness
    var u := Vector3.ZERO
    var line := Vector3.ZERO
    var width := 0.0
    for j in count:
        if j%3==0:
            var a := rng.randf_range(0,TAU)
            u=Vector3(cos(a),sin(a),rng.randf_range(-0.74,1.3)).normalized()
            width=rng.randf_range(0.104,0.271)
        else:
            u=(u+line*width*rng.randf_range(0.57,1.3)).normalized()
            width*=rng.randf_range(0.53,0.95)
        var lead := -1.0
        var second := -1.0
        var f := 0
        var g := 0
        for i in _norm.size():
            var h := u.dot(_norm[i])+_bend[i]
            if h>lead:
                second=lead
                g=f
                lead=h
                f=i
            elif h>second:
                second=h
                g=i
        var across := _norm[f]-_norm[g]
        var grad := across-u*across.dot(u)
        if grad.length_squared()<0.0001: continue
        line=u.cross(grad).normalized()
        var offset := minf(0.26,(lead-second)/grad.length())
        u=(u-grad.normalized()*offset).normalized()
        var lift := maxf(_norm[f].dot(u)+_bend[f],_norm[g].dot(u)+_bend[g])
        var depth := rng.randf_range(0.28,0.94)*width
        var n := _norm[f].lerp(_norm[g],rng.randf_range(0.22,0.78))
        var bend := -2.0*depth/(width*width)
        _norm.append(n+u*(lift+depth-bend-n.dot(u)))
        _bend.append(bend)

# Later blows truncate the existing piece. Keep them ahead of the tiny
# mesh-only scars in the face table so the ray meets the same new walls.
# No random draw here may change a neighbouring blade or the old wear.
func fracture(rim: Vector3, level: int, count: int) -> void:
    if level==0:
        # A protected face, e.g. the pool beneath a fall. Zero support
        # cannot win, but keeps the stride of the cut table constant.
        for i in 3:
            _norm.insert(count+i,Vector3.ZERO)
            _bend.insert(count+i,0.0)
            cuts.append(Vector4.ZERO)
        return
    var across := Vector3.BACK.cross(rim).normalized()
    var deepest := 0.0
    var peak := rim
    for j in range(-9,10):
        for k in range(-3,4):
            var u := (rim+across*(0.058*j)+Vector3.BACK*(0.12*k)).normalized()
            var support := 0.0
            for f in count: support=maxf(support,_norm[f].dot(u)+_bend[f])
            var extent := u.dot(rim)/support
            if extent>deepest:
                deepest=extent
                peak=u
    # Two small percussion hollows and the principal conchoidal break.
    # A deep cut leaves the centre and the embedded heel on the same side.
    var lip := peak.lerp(rim,0.42).normalized()
    var reach: float=deepest*[1.0,0.936,0.695,0.285][level]
    var bend: float=[-0.5,-4.6,-1.02,-0.36][level]
    for i in 3:
        var tilt: float=[0.0,0.24,-0.18][i]
        var axis := (lip+across*tilt+Vector3.BACK*(0.12 if i==0 else 0.43)).normalized()
        var k := bend if i==0 else bend*1.63
        var dist := reach*(1.0 if i==0 else 1.07)
        var n := axis*(1.0/dist-k)
        _norm.insert(count+i,n)
        _bend.insert(count+i,k)
        cuts.append(Vector4(n.x,n.y,n.z,k))

func _point(dir: Vector3, height: float, face: int, margin: float) -> int:
    var index := _positions.size()
    var radius := 1.0/height
    if _depth>0.0: radius+=_depth*_wear.get_noise_3dv(dir)
    var p := dir*radius
    var n := _norm[face]+_bend[face]*dir
    if curl!=Vector4.ZERO:
        n.x-=(2.0*curl.x*p.x+curl.z*p.y)*n.z
        n.y-=(2.0*curl.y*p.y+curl.z*p.x)*n.z+2.0*curl.w*p.y*n.x
        p.z+=curl.x*p.x*p.x+curl.y*p.y*p.y+curl.z*p.x*p.y
        p.x+=curl.w*p.y*p.y
    _positions.append(center + frame * (axes * p))
    _dirs.append(dir)
    _normals.append(frame * (n/axes).normalized())
    _faces.append(Vector2(_id,face))
    _detail.append(Vector2(margin,1.0/height))
    return index

# Conservative support bounds for a tile of the cube. Its four corners
# lie in one circular cone, so the cone also contains the whole tile.
# Keep both highest supports: their difference controls the polished lip.
func _active(mid: Vector3, dx: Vector3, dy: Vector3) -> PackedInt32Array:
    var u := mid.normalized()
    var c := minf(u.dot((mid+dx+dy).normalized()),u.dot((mid-dx-dy).normalized()))
    c=minf(c,minf(u.dot((mid+dx-dy).normalized()),u.dot((mid-dx+dy).normalized())))-0.000002
    var s := sqrt(1.0-c*c)
    var first := -INF
    var second := -INF
    var ceiling := PackedFloat32Array()
    ceiling.resize(_norm.size())
    for i in _norm.size():
        var n := _norm[i]
        var along := u.dot(n)
        var across := s*sqrt(maxf(0.0,n.length_squared()-along*along))
        var low := minf(along,c*along)-across+_bend[i]
        ceiling[i]=maxf(along,c*along)+across+_bend[i]
        if low>first:
            second=first
            first=low
        elif low>second:
            second=low
    var ids := PackedInt32Array()
    for i in _norm.size():
        if ceiling[i]>=second-0.0001: ids.append(i)
    return ids

func _sample(dir: Vector3, active: PackedInt32Array) -> void:
    var lead := -1.0
    var next := -1.0
    var face := 0
    for i in active:
        var h := _norm[i].dot(dir)+_bend[i]
        if h>lead:
            next = lead
            lead = h
            face = i
        elif h>next:
            next = h
    _point(dir,lead,face,lead-next)

# The join is shared in space, but not in normal. Keep the two vertices
# adjacent so each neighbour can use the side belonging to its own cut.
# On very small fragments a single triangle can span several intervening
# scars. The two endpoint planes may meet far outside the shard. Project
# the shared seam back onto the full envelope, once for both sides.
func _support(dir: Vector3) -> float:
    var h := 0.0
    for i in _norm.size(): h=maxf(h,_norm[i].dot(dir)+_bend[i])
    return h

func _divide(a: int, b: int, i: int, j: int) -> int:
    # Two cube patches can approach this edge from opposite directions.
    # Always interpolate starting at the lower cut ID, including across
    # patch boundaries where the index cache is deliberately local.
    if i>j: return _divide(b,a,j,i)+1
    var key := (mini(a,b)<<32) | maxi(a,b)
    var seam := int(_edges.get(key,-1))
    if seam>=0: return seam
    var n := _norm[i]-_norm[j]
    var k := _bend[i]-_bend[j]
    var da := n.dot(_dirs[a])+k
    var db := n.dot(_dirs[b])+k
    var dir := _dirs[a].lerp(_dirs[b],clampf(da/maxf(da-db,1e-10),0.0,1.0)).normalized()
    var h := (_norm[i].dot(dir)+_bend[i]+_norm[j].dot(dir)+_bend[j])*0.5
    if coarse: h=_support(dir)
    seam = _point(dir,h,i,0.0)
    _point(dir,h,j,0.0)
    _edges[key]=seam
    return seam

func _other(v: int, f: int) -> int:
    return v+1 if int(_faces[v].y)<f else v-1

func _tri(a: int, b: int, c: int) -> void:
    _indices.append(a)
    _indices.append(c)
    _indices.append(b)

func _split(a: int, b: int, c: int, i: int, j: int) -> void:
    var ab := _divide(a,b,i,j)
    var ac := _divide(a,c,i,j)
    _tri(a,ab,ac)
    ab = _other(ab,j)
    ac = _other(ac,j)
    _tri(ab,b,c)
    _tri(ab,c,ac)

func _triangle(a: int, b: int, c: int) -> void:
    var i := int(_faces[a].y)
    var j := int(_faces[b].y)
    var k := int(_faces[c].y)
    if i==j and i==k:
        _tri(a,b,c)
    elif j==k:
        _split(a,b,c,i,j)
    elif k==i:
        _split(b,c,a,j,k)
    elif i==j:
        _split(c,a,b,k,i)
    else:
        var ab := _divide(a,b,i,j)
        var bc := _divide(b,c,j,k)
        var ca := _divide(c,a,k,i)
        var dir := (_dirs[ab]+_dirs[bc]+_dirs[ca]).normalized()
        var h := ((_norm[i]+_norm[j]+_norm[k]).dot(dir)+_bend[i]+_bend[j]+_bend[k])/3.0
        if coarse: h=_support(dir)
        var mid := _point(dir,h,i,0.0)
        _point(dir,h,j,0.0)
        _point(dir,h,k,0.0)
        _tri(a,ab,mid)
        _tri(a,mid,_other(ca,i))
        _tri(b,bc,mid+1)
        _tri(b,mid+1,_other(ab,j))
        _tri(c,ca,mid+2)
        _tri(c,mid+2,_other(bc,k))

func _patch(z: Vector3, x: Vector3, steps: int) -> void:
    var y := z.cross(x)
    var start := _positions.size()
    var side := steps+1
    var line := PackedFloat32Array()
    for i in side:
        var t := (2.0*i-steps)/steps
        line.append(t*(0.804+0.196*t*t))
    const TILE := 8
    var tiles: Array[PackedInt32Array]=[]
    for j in side:
        var row := z+y*line[j]
        if j%TILE==0:
            tiles.clear()
            var dy := y*(line[mini(steps,j+TILE-1)]-line[j])*0.5
            for i in range(0,side,TILE):
                var dx := x*(line[mini(steps,i+TILE-1)]-line[i])*0.5
                tiles.append(_active(row+x*line[i]+dx+dy,dx,dy))
        for i in side: _sample((row+x*line[i]).normalized(),tiles[i/TILE])
    _edges.clear()
    for j in steps:
        for i in steps:
            var v := start+j*side+i
            _triangle(v,v+1,v+1+side)
            _triangle(v,v+1+side,v+side)

func shell(id: int, at: Vector3, pose: Basis, size: Vector3, steps: int) -> void:
    _starts.append(_positions.size())
    center=at
    frame=pose
    axes=size
    _id=id
    _patch(Vector3.BACK,Vector3.RIGHT,steps)
    _patch(Vector3.FORWARD,Vector3.LEFT,steps)
    _patch(Vector3.RIGHT,Vector3.FORWARD,steps)
    _patch(Vector3.LEFT,Vector3.BACK,steps)
    _patch(Vector3.UP,Vector3.RIGHT,steps)
    _patch(Vector3.DOWN,Vector3.RIGHT,steps)
    _norm.clear()
    _bend.clear()

func parts() -> Array[PackedVector3Array]:
    var pieces: Array[PackedVector3Array]=[]
    for i in _starts.size():
        var end := _starts[i+1] if i+1<_starts.size() else _positions.size()
        pieces.append(_positions.slice(_starts[i],end))
    return pieces

# Embed the core of a secondary spall in an existing fracture instead of
# relying on the radius of the unbroken parent.
func nearest(target: Vector3) -> Vector3:
    var closest := Vector3.ZERO
    var distance := INF
    for i in range(0,_positions.size(),3):
        var d := target.distance_squared_to(_positions[i])
        if d<distance:
            distance=d
            closest=_positions[i]
    return closest

# Choose a real, front-facing vertex near the requested projection.
# Overlapping chips are sorted by depth along the tilted card camera.
func pin(target: Vector3) -> Array:
    var best := -INF
    var selected := 0
    for i in range(0,_positions.size(),2):
        var n := _normals[i]
        if n.z+0.12*n.y+0.06*n.x<0.46: continue
        var p := _positions[i]-target
        var x := p.x-0.06*p.z
        var y := p.y-0.12*p.z
        var score := 0.16*(p.z+0.12*p.y+0.06*p.x)-x*x-y*y
        if score>best:
            best=score
            selected=i
    return [_positions[selected],_normals[selected]]

func displace(offset: Callable) -> void:
    for i in _positions.size():
        _positions[i]+=offset.call(_positions[i])

# Clockwise winding. Sum signed tetrahedra on the CPU, after tuff erosion
# and all fractures. The bridge and the drop solver reuse the same faces.
func measure() -> void:
    faces.resize(_indices.size())
    var six := 0.0
    for i in range(0,_indices.size(),3):
        var a := _positions[_indices[i]]
        var b := _positions[_indices[i+1]]
        var c := _positions[_indices[i+2]]
        six+=a.dot(c.cross(b))
        faces[i]=a
        faces[i+1]=b
        faces[i+2]=c
    volume=absf(six)/6.0

var _surface: TriangleMesh
func surface() -> TriangleMesh:
    if _surface: return _surface
    if faces.is_empty(): measure()
    var query := TriangleMesh.new()
    query.create_from_faces(faces)
    _surface=query
    return query

func finish(root: Node3D, label: String, mat: Material, tag: String) -> MeshInstance3D:
    var data := []
    data.resize(Mesh.ARRAY_MAX)
    data[Mesh.ARRAY_VERTEX] = _positions
    data[Mesh.ARRAY_NORMAL] = _normals
    data[Mesh.ARRAY_TEX_UV] = _faces
    data[Mesh.ARRAY_TEX_UV2] = _detail
    data[Mesh.ARRAY_INDEX] = _indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
    mesh.surface_set_material(0,mat)
    var instance := MeshInstance3D.new()
    instance.name=label
    instance.mesh=mesh
    instance.set_meta(tag,true)
    root.add_child(instance)
    return instance
