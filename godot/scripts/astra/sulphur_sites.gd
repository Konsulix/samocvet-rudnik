## Root-space geometry for the shared plant and flight bridge. The rock
## owns the height field. Use the same cell centres for the free columns.
extends RefCounted

const Survey := preload("res://scripts/astra/life_survey.gd")
const Growth := preload("res://scripts/astra/sulphur_growth.gd")
const Bed := preload("res://scripts/astra/sulphur_bed.gd")
const N := Bed.MAP
const SIDE := Survey.Mask.SIDE
const PAD := (SIDE-N)>>1
const SCALE := 32.0

var rock: Bed
var field := Survey.Field.new()
var parts := []
var keys := {}

# Store the same vertices as rendering, including bevels. The projection
# of a grain is tiny, so handle its triangles as one obstacle, never a
# hull around an entire vein. Flat per-body coordinates group the glass.
func _add(vertices: PackedVector3Array, ids := PackedVector2Array(), stride := 0) -> void:
    if vertices.is_empty(): return
    if not ids.is_empty(): keys[parts.size()] = ids
    parts.append(vertices)
    var section := PackedVector2Array()
    for i in vertices.size():
        if i>0 and ((stride>0 and i%stride==0) or (not ids.is_empty() and ids[i].x!=ids[i-1].x)):
            field.add(section)
            section.clear()
        var p := vertices[i]
        section.append(Vector2(p.x,p.z))
    if not section.is_empty(): field.add(section)

# Two distance passes over the conservative projected mask. The chamfer
# metric can overestimate a Euclidean distance by at most 8.24 percent.
# Keep the radius strictly inside the nearest occupied square.
func _clearance() -> PackedFloat32Array:
    var cell := rock.width/N
    var mask := Survey.Mask.new(field,Vector3.ZERO,cell*SIDE/1.30)
    var distance := PackedFloat32Array()
    distance.resize(N*N)
    var diag := sqrt(2.0)
    for y in range(1,N-1):
        for x in range(1,N-1):
            var k := y*N+x
            if rock.shelf[k]<-2.0 or mask.occupied[(y+PAD)*SIDE+x+PAD]: continue
            distance[k] = minf(1+minf(distance[k-1],distance[k-N]),
                    diag+minf(distance[k-N-1],distance[k-N+1]))
    for y in range(N-2,0,-1):
        for x in range(N-2,0,-1):
            var k := y*N+x
            if distance[k]<=1.0: continue
            var next := minf(1+minf(distance[k+1],distance[k+N]),
                    diag+minf(distance[k+N-1],distance[k+N+1]))
            distance[k] = minf(distance[k],next)
    return distance

func _publish_rock(root: Node3D) -> void:
    var scale_v := Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)
    var shell := TriangleMesh.new()
    shell.create_from_faces(scale_v*rock.batch.positions)
    if Survey.ground: root.set_meta("life_top",[shell,SCALE])
    var room := _clearance()
    var step := rock.width/N
    var height := Vector3.UP*3.0*SCALE
    var a := []
    var b := []
    for z in range(2,N-2,3):
        for x in range(2,N-2,3):
            var i := z*N+x
            var radius := (0.915*room[i]-1.12)*step
            if radius<0.008: continue
            var xy := (Vector2(x,z)-Vector2.ONE*(N*0.5-0.5))*step
            var line := Vector3(xy.x,0,xy.y)*SCALE
            var hit := shell.intersect_segment(line+height,line-height)
            if hit.is_empty() or hit.normal.y<0.51: continue
            var p: Vector3 = hit.position/SCALE
            if absf(p.y-rock.shelf[i])>0.003: continue
            var site := [p,hit.normal,radius]
            a.append(site)
            if x%6==2 and z%6==2: b.append(site)
    if b.is_empty() and not a.is_empty(): b.append(a[0])
    root.set_meta("life_area",a)
    root.set_meta("life_spots",b)
    root.set_meta("companion_slot",{})

func _flight_clearance(glass: PackedVector3Array, ids: PackedVector2Array, end: int) -> void:
    var i := 0
    while i<end:
        var start := i
        var box := AABB(glass[i],Vector3.ZERO)
        while i<end and ids[i].x==ids[start].x:
            box = box.expand(glass[i])
            i+=1
        box = box.grow(0.069)
        var a := Vector3(box.position.x,box.end.y,box.position.z)
        var b := a+Vector3.RIGHT*box.size.x
        var c := box.end
        var d := a+Vector3.BACK*box.size.z
        _add(PackedVector3Array([a,b,c,a,c,d]))

func publish(root: Node3D, builder: RefCounted, coat: PackedVector3Array) -> void:
    rock = builder.growth.bed
    var glass: PackedVector3Array = builder.brass.positions
    var ids: PackedVector2Array = builder.brass.coords
    var first := 0
    if builder.growth.form==Growth.Form.STILLFALL:
        # Offer only the rooted faces as perches. Keep suspended solids
        # and their swept bounds in the survey as flight obstacles.
        while first<ids.size() and ids[first].x<9: first+=3
    _add(glass.slice(first),ids.slice(first))
    if rock:
        parts.append(rock.batch.positions)
        if first:
            _add(glass.slice(0,first),ids.slice(0,first))
            _flight_clearance(glass,ids,first)
        _add(builder.seeds.young.positions,PackedVector2Array(),72)
        _add(builder.guest.mesh.positions)
    else:
        parts.append(PackedVector3Array())
    if builder.cap:
        var xf: Transform3D = builder.joint
        _add(xf*builder.upper.brass.positions,builder.upper.brass.coords)
        _add(xf*builder.cap.bed.batch.positions)
        _add(xf*builder.upper.seeds.young.positions,PackedVector2Array(),72)
    if builder.melt:
        var faces := PackedVector3Array()
        var indices: PackedInt32Array = builder.melt.indices
        var points: PackedVector3Array = builder.melt.points
        faces.resize(indices.size())
        for i in indices.size(): faces[i] = points[indices[i]]
        _add(faces,PackedVector2Array(),360)
    _add(coat,PackedVector2Array(),72)
    # The matrix can overhang at the sides. An empty rim asks the bridge
    # to test the actual support mesh at every root instead of a polygon.
    if Survey.enabled or Survey.crowns:
        root.set_meta("life_geometry",parts)
        root.set_meta("life_field",{rim=PackedVector2Array(),boxes=[],keys_by_part=keys,shelves=true})
    if rock: _publish_rock(root)
