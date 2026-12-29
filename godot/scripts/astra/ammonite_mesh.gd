## An indexed surface in the local frame of a single fossil.
extends RefCounted

var points := PackedVector3Array()
var normals := PackedVector3Array()
var dyes := PackedColorArray()
var growth := PackedVector2Array()
var layer := PackedVector2Array()
var faces := PackedInt32Array()
var coat := PackedFloat32Array()
var relic := PackedFloat32Array()
var coverage := 0.0

# Add signed volumes before taking the absolute value. A sawn fossil's
# cap, reverse and septa enclose one body. Individually they are open.
func signed_volume() -> float:
    var six:=0.0
    for i in range(0,faces.size(),3):
        six+=points[faces[i]].dot(points[faces[i+1]].cross(points[faces[i+2]]))
    return six/6.0

# Integrate the linear coating over triangles, not vertices or the screen.
# Sorting the weights by a weathering field lets the last bin keep exactly
# the unspent area. The attribute below is the shader's coverage mask.
func paint(sd: int, percent: int, frame: Transform3D, section: bool) -> Array:
    var area:=PackedFloat32Array()
    area.resize(points.size())
    for i in range(0,faces.size(),3):
        var a:=faces[i]
        var b:=faces[i+1]
        var c:=faces[i+2]
        var weight:=(points[b]-points[a]).cross(points[c]-points[a]).length()/6.0
        area[a]+=weight
        area[b]+=weight
        area[c]+=weight
    var field:=FastNoiseLite.new()
    field.seed=sd ^ 0x525ff2
    field.frequency=1.39 if section else 1.16
    field.fractal_octaves=4
    var bins:=PackedFloat64Array()
    bins.resize(512)
    var rank:=PackedInt32Array()
    rank.resize(points.size())
    rank.fill(-1)
    var total:=0.0
    for k in points.size():
        if section:
            if layer[k].y>0.18 or dyes[k].b>0.64: continue
            if minf(growth[k].x,1.0-growth[k].x)<0.046 or minf(growth[k].y,1.0-growth[k].y)<0.047: continue
        elif absf(layer[k].y)>0.03: continue
        var p:=points[k]
        var score:=field.get_noise_3dv(p)+0.23*field.get_noise_3dv(p*3.47)
        # Exposed shoulder plates are more likely to have been polished.
        # This leaves even a few per cent visible on the face of the card.
        if not section: score+=0.23*normals[k].z+0.14*dyes[k].r
        else: score+=0.51*dyes[k].g-0.18
        var bin:=clampi(roundi(227.0+179.0*score),0,511)
        rank[k]=bin
        bins[bin]+=area[k]
        total+=area[k]
    var left:=total*float(percent)/100.0
    var threshold:=bins.size()-1
    while threshold>0 and left>bins[threshold]:
        left-=bins[threshold]
        threshold-=1
    var border:=left/maxf(1e-12,bins[threshold])
    var mass:=0.0
    var best:=-INF
    var anchor:=0
    coat.resize(points.size())
    for k in points.size():
        if rank[k]<threshold: continue
        coat[k]=1.0 if rank[k]>threshold else border
        mass+=area[k]*coat[k]
        var facing:=(frame.basis*normals[k]).normalized().z
        var merit:=0.13*points[k].length()+0.59*facing+rank[k]*0.002+0.82*coat[k]
        if merit>best:
            best=merit
            anchor=k
    coverage=mass/maxf(1e-12,total)
    return [frame*points[anchor],(frame.basis*normals[anchor]).normalized()]

func add(p: Vector3, uv: Vector2, uv2: Vector2, c: Color) -> void:
    points.append(p)
    growth.append(uv)
    layer.append(uv2)
    dyes.append(c)

# Close an irregular rim. The outline may have been collected in either
# direction, so resolve the winding with the local outward direction.
func plug(rim: PackedVector3Array, center: Vector3, outward: Vector3) -> void:
    var base:=points.size()
    add(center,Vector2.ZERO,Vector2(0,1),Color(0.65,0,0))
    normals.append(outward)
    for j in rim.size():
        var a:=rim[j]-center
        var b:=rim[(j+1)%rim.size()]-center
        var n:=a.cross(b).normalized()
        var reverse:=n.dot(outward)>0
        add(rim[j],Vector2(float(j)/rim.size(),1),Vector2(0,1),Color(0.89,0,0))
        normals.append((outward+(-n if reverse else n)).normalized())
        var next:=base+1+(j+1)%rim.size()
        faces.append(base)
        faces.append(next if reverse else base+1+j)
        faces.append(base+1+j if reverse else next)

# Advance along the shell by rows. The last column can be a UV seam.
# Use both neighbours there to keep the light continuous across the keel.
func grid(first: int, columns: int, reverse := false, wrap := false) -> void:
    var past := points.size()
    normals.resize(past)
    var tail := faces.size()
    @warning_ignore("integer_division")
    faces.resize(tail + ((past-first)/columns-1)*(columns-1)*6)
    for row in range(first,past,columns):
        var here := row
        var left := row+columns-2 if wrap else row
        for j in columns:
            var right := here+1
            if j==columns-1: right=row+1 if wrap else here
            var tangent := points[here+columns if row+columns<past else here] - points[here-columns if row>first else here]
            var n := (points[right]-points[left]).cross(tangent).normalized()
            normals[here]=-n if reverse else n
            if j<columns-1 and row+columns<past:
                var a := here+1 if reverse else here+columns
                var b := here+columns if reverse else here+1
                faces[tail]=here
                faces[tail+1]=a
                faces[tail+2]=b
                faces[tail+3]=b
                faces[tail+4]=a
                faces[tail+5]=here+columns+1
                tail+=6
            left=here
            here+=1

func finish(root: Node3D, label: String, frame: Transform3D, material: Material, tag := "crystal") -> void:
    if points.is_empty(): return
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    # Bake the pose before the studio measures the bounds. A rotated box
    # otherwise leaves a large empty margin around a slender crozier.
    arrays[Mesh.ARRAY_VERTEX]=frame*points
    arrays[Mesh.ARRAY_NORMAL]=Transform3D(frame.basis.orthonormalized(),Vector3.ZERO)*normals
    arrays[Mesh.ARRAY_COLOR]=dyes
    arrays[Mesh.ARRAY_TEX_UV]=growth
    arrays[Mesh.ARRAY_TEX_UV2]=layer
    arrays[Mesh.ARRAY_INDEX]=faces
    if frame.basis.determinant()<0.0:
        var mirrored:=faces.duplicate()
        mirrored.reverse()
        arrays[Mesh.ARRAY_INDEX]=mirrored
    var flags:=0
    if not coat.is_empty():
        arrays[Mesh.ARRAY_CUSTOM0]=coat
        flags|=Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
    if not relic.is_empty():
        arrays[Mesh.ARRAY_CUSTOM1]=relic
        flags|=Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
    var surface := ArrayMesh.new()
    surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
    surface.surface_set_material(0,material)
    var part := MeshInstance3D.new()
    part.mesh=surface
    part.name=label
    if tag=="crystal": part.set_meta("crystal",true)
    else: part.set_meta("gene",tag)
    root.add_child(part)
