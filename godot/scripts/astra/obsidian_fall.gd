## Suspended pitch. Locate each fall on the actual chipped surfaces, then
## revolve two closed profiles around its plumb line. The shader deforms
## these same profiles, solves the exit ray and sends the impact to the pool.
extends RefCounted

const BURIAL := 0.152
var vents := PackedVector4Array() # xyz inside the lip, w distance to the pool
var rhythm := PackedVector4Array() # radius, draw as a fraction of w, phase, frequency
var _rng := RandomNumberGenerator.new()
var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _cells := PackedVector2Array()
var _radial := PackedVector2Array()
var _indices := PackedInt32Array()

func faces() -> PackedVector3Array:
    var triangles := PackedVector3Array()
    triangles.resize(_indices.size())
    for i in _indices.size(): triangles[i]=_verts[_indices[i]]
    return triangles

func volume() -> float:
    var six := 0.0
    for i in range(0,_indices.size(),3):
        var a := _verts[_indices[i]]
        var b := _verts[_indices[i+1]]
        var c := _verts[_indices[i+2]]
        six+=a.dot(c.cross(b))
    return absf(six)/6.0

func _init(seed_v: int, surface: TriangleMesh, parts: Array[Dictionary]) -> void:
    _rng.seed=seed_v ^ 0x6532C3B
    var basin := parts[0]
    var hand := signf(basin.at.x)
    var aim: Vector3=basin.at+Vector3(hand*_rng.randf_range(0.06,0.19),0,0.036)
    var sites := PackedVector4Array()
    for i in 16:
        for j in 10:
            var x := hand*(0.012+0.042*i)
            var z := 0.255-0.046*j
            var point := Vector3(x,0.381,z)
            var low := surface.intersect_ray(point,Vector3.DOWN)
            if low.is_empty() or low.normal.y<0.92 or absf(low.position.y-0.163)>0.018:
                continue
            var high := surface.intersect_ray(point,Vector3.UP)
            if high.is_empty() or high.position.y<0.59: continue
            var top := surface.intersect_ray(point+2.6*Vector3.UP,Vector3.DOWN)
            if top.is_empty() or top.position.y-high.position.y<BURIAL+0.032: continue
            if not surface.intersect_ray(point,Vector3.BACK).is_empty(): continue
            var height: float=high.position.y+BURIAL
            sites.append(Vector4(x,height,z,height-low.position.y))
    _pick(surface,sites,aim,1.0)
    if _rng.randf()<0.83:
        _pick(surface,sites,aim,_rng.randf_range(0.52,0.72))
    for i in vents.size():
        _revolve(i,false,40 if i==0 else 26,36 if i==0 else 24)
        _revolve(i,true,40 if i==0 else 26,30 if i==0 else 22)

func _socket(surface: TriangleMesh, v: Vector4, width: float) -> bool:
    # A plumb line alone can catch a single projecting chip. Require
    # enough glass around the line to cover the whole shoulder.
    for i in 8:
        var off := Vector2.from_angle(i*TAU/8.0)*width
        var p := Vector3(v.x+off.x,0.381,v.z+off.y)
        var low := surface.intersect_ray(p,Vector3.UP)
        if low.is_empty() or low.position.y>v.y-0.053: return false
        var high := surface.intersect_ray(p+2.6*Vector3.UP,Vector3.DOWN)
        if high.is_empty() or high.position.y<v.y+0.014: return false
    return true

func _pick(surface: TriangleMesh, sites: PackedVector4Array, aim: Vector3, weight: float) -> void:
    var best := -INF
    var chosen := Vector4.ZERO
    var radius := 0.0
    for v in sites:
        var dx := v.x-aim.x
        var dz := v.z-aim.z
        var score := -3.2*dx*dx-4.1*dz*dz+0.27*minf(1.05,v.w)
        if not vents.is_empty():
            var gap := absf(v.x-vents[0].x)
            if gap<0.291: continue
            score-=0.5*gap
        if score<=best: continue
        var size := minf(0.134*v.w,0.147)*weight
        if not _socket(surface,v,size*0.99):
            if not vents.is_empty(): continue
            score-=0.5
            size*=0.76
            if score>best and not _socket(surface,v,size*0.88): score-=0.5
        if score>best:
            chosen=v
            best=score
            radius=size
    if best==-INF: return
    var draw := _rng.randf_range(0.38,0.448)*sqrt(weight)
    var period := _rng.randi_range(755,942) if vents.is_empty() else _rng.randi_range(452,673)
    vents.append(chosen)
    rhythm.append(Vector4(radius,draw,_rng.randf(),float(period)/3600.0))

func bind(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("falls",vents.size())
    mat.set_shader_parameter("vents",vents)
    mat.set_shader_parameter("rhythm",rhythm)

# Rest mesh with a formed drop still on the neck. UV.x selects a body,
# UV.y is its axial coordinate and UV2 is the unit vector in the section.
func _revolve(stream: int, bead: bool, slices: int, rows: int) -> void:
    var vent := vents[stream]
    var timing := rhythm[stream]
    var radius := timing.x
    var length := timing.y*vent.w
    var center := Vector3(vent.x,vent.y,vent.z)
    var axes := Vector3(2.07*radius,0.5*length,1.76*radius)
    if bead:
        axes=radius*Vector3(0.844,1.41,0.844)
        center.y-=length+0.36*radius
    else:
        center.y-=0.5*length
    var last := -1
    for j in rows+1:
        var row := _verts.size()
        var y := cos(PI*j/rows)
        var q := 0.5+0.5*y
        var width: float
        var slope: float
        if bead:
            width=sqrt(maxf(0,1-y*y))*(1.0-0.38*y)
            slope=(y+0.38*(1-2*y*y))*(1.0-0.38*y)
        else:
            width=sqrt(_neck(q))
            slope=(_neck(q-0.0001)-_neck(q+0.0001))*1250.0
        var pole := j==0 or j==rows
        # Last ring and first ring meet at one section before release.
        # The extra pole caps a section that collapses at pinch-off.
        var axial := y
        if bead and j==1: axial=1.0
        if not bead and j==rows-1: axial=-1.0
        for i in (1 if pole else slices):
            var dir := Vector2.ZERO if pole else Vector2.from_angle(TAU*i/slices)
            _verts.append(center+axes*Vector3(width*dir.x,y,width*dir.y))
            var n := Vector3(dir.x*width,slope,dir.y*width)
            _normals.append((n/axes).normalized() if not pole else Vector3.UP*signf(y))
            _cells.append(Vector2(2*stream+int(bead),axial))
            _radial.append(dir)
        if last>=0:
            for i in slices:
                var k := (i+1)%slices
                var a := last if j==1 else last+i
                var b := row if j==rows else row+i
                var c := last if j==1 else last+k
                if j>1:
                    _indices.append(a)
                    _indices.append(b)
                    _indices.append(c)
                if j<rows:
                    _indices.append(c)
                    _indices.append(b)
                    _indices.append(row+k)
        last=row

func _neck(q: float) -> float:
    var r := 0.154+0.846*q*q*q
    return maxf(0.0,r*r*(1.0-pow(q,16))*(1.0-pow(1-q,12)))

func finish(root: Node3D, mat: ShaderMaterial) -> void:
    if vents.is_empty(): return
    bind(mat)
    var data := []
    data.resize(Mesh.ARRAY_MAX)
    data[Mesh.ARRAY_VERTEX]=_verts
    data[Mesh.ARRAY_NORMAL]=_normals
    data[Mesh.ARRAY_TEX_UV]=_cells
    data[Mesh.ARRAY_TEX_UV2]=_radial
    data[Mesh.ARRAY_INDEX]=_indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
    mesh.surface_set_material(0,mat)
    var node := MeshInstance3D.new()
    node.name="Pitch"
    node.mesh=mesh
    node.set_meta("crystal",true)
    var extent := mesh.get_aabb()
    for v in vents:
        extent=extent.expand(Vector3(v.x,v.y-v.w-0.12,v.z))
    node.custom_aabb=extent.grow(0.044)
    root.add_child(node)
