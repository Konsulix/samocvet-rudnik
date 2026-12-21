## A single draped, scalloped bed per material. The projection fans out
## from below the stone so it can also reach the outer faces of the rim.
extends RefCounted

const Survey := preload("res://scripts/astra/life_survey.gd")
const N := 96
var obstacles: Array[AABB] = []
var tips := []
var patches := 0
var banks := 0
var lichens := 0
var pins := {}
var rng: Rng32
var width: float
var field_mask: Survey.Mask
var chart := Basis.IDENTITY
var surface := PackedVector3Array()
var normals := PackedVector3Array()
var texture_uv := PackedVector2Array()
var damp := PackedFloat32Array()
var focus := PackedVector3Array()
var scales := PackedFloat32Array()
var remaining: int
var on := []
var tufts := []

func survey(rock: AABB, top: TriangleMesh, sd: int) -> void:
    const MAG := 64.0
    var center := rock.get_center()
    var eye := center-chart.y*width*0.51
    var noise := FastNoiseLite.new()
    noise.seed=sd
    noise.frequency=10.0
    var phase := Vector2(rng.next(),rng.next())
    surface.resize(N*N)
    surface.fill(Vector3.INF)
    normals.resize(N*N)
    texture_uv.resize(N*N)
    damp.resize(N*N)
    for y in range(1,N-1):
        for x in range(1,N-1):
            var q := (Vector2(x,y)/float(N-1)-Vector2.ONE*0.5)*1.48
            var ray := chart*Vector3(q.x,0.63,q.y)*width
            var hit := top.intersect_segment((eye+ray*2.0)*MAG,eye*MAG)
            if hit.is_empty() or chart.y.dot(hit.normal)< -0.26: continue
            var p: Vector3 = hit.position/MAG
            if (p-center).dot(chart.y)< -rock.size.dot(chart.y)*0.20 or not field_mask.clear(p,p): continue
            var i := y*N+x
            surface[i]=p
            normals[i]=hit.normal
            texture_uv[i]=q*4.7+phase
            var u := (p-center)/width
            # The right shoulder faces away from the studio key.
            damp[i]=noise.get_noise_3dv(u)*0.55+0.19*u.x+0.23*u.y+0.08*hit.normal.y
    for i in range(N,N*N-N):
        var p := surface[i]
        if not p.is_finite(): continue
        var valley := 0.0
        for j: int in [i-1,i+1,i-N,i+N]:
            if p.distance_squared_to(surface[j])<width*width*0.0036:
                valley+=clampf((surface[j]-p).dot(normals[i])/width,-0.01,0.01)
        damp[i]+=valley*5.0

# Keep one bank in view and send the rest around the shoulder. The
# influence of neighbouring centres overlaps even on narrow shelves.
func centres(rock: AABB, count: int, lichen: bool) -> int:
    var start := focus.size()
    for k in count:
        var best := -INF
        var at := Vector3.INF
        for i in surface.size():
            var p := surface[i]
            if not p.is_finite() or normals[i].dot(chart.y)<0.24: continue
            var d := 0.44
            for other in focus: d=minf(d,p.distance_to(other)/width)
            if d<(0.077 if lichen else 0.117): continue
            var u := (p-rock.get_center())/width
            var score := d*3.1+u.z*(2.5 if k==0 else 0.63)+damp[i]+0.23*normals[i].y
            # With mixed growth the existing reserves also shape the moss.
            # Keep those fixed and choose the dry shoulder within each one.
            if lichen and not banks:
                score+=0.68*normals[i].dot(Vector3(0.476,0.667,0.572))-1.86*damp[i]
            for j: int in [i-1,i+1,i-N,i+N]:
                if p.distance_squared_to(surface[j])>width*width*0.0036: score-=0.74
            for j: int in [i-2,i+2,i-2*N,i+2*N]:
                if j>=0 and j<surface.size() and p.distance_squared_to(surface[j])<width*width*0.0064:
                    score+=0.19
            if score>best:
                best=score
                at=p
        if not at.is_finite(): break
        focus.append(at)
        scales.append(width*((0.093+0.039*rng.next()) if lichen else (0.32+0.12*rng.next())))
    return focus.size()-start

func grow(root: Node3D, sd: int, rock: AABB, kinds: Array, budget: int, field: Survey.Field) -> void:
    var parts: Array = root.get_meta("life_geometry",[])
    width=maxf(rock.size.x,rock.size.z)
    chart=field.chart
    if chart!=Basis.IDENTITY: width=maxf(width,rock.size.y)
    if parts.size()<2 or width<=0 or field.bounds.is_empty(): return
    rng=Rng32.new(sd*7+3)
    remaining=budget
    field_mask=Survey.Mask.new(field,rock.get_center(),width)
    # Some growers publish only the upper lip for planting tall stems.
    # Use the complete CPU shell here, including the sides of the slab.
    var shell := TriangleMesh.new()
    shell.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*64.0)*parts[1])
    survey(rock,shell,sd)
    banks=centres(rock,3+int(rng.next()*2),false) if "moss" in kinds else 0
    var crust := centres(rock,3+int(rng.next()*2),true) if "lichen" in kinds else 0
    var green: Color = SpecAccents.MOSS[posmod(sd,SpecAccents.MOSS.size())]
    if banks:
        patches=bed(root,0,banks,green)
    if crust: grow_lichen(root,sd,shell)
    if patches and remaining>0 and not on.is_empty(): scatter(root,green)

func grow_lichen(root: Node3D, sd: int, shell: TriangleMesh) -> void:
    var colonies := preload("res://scripts/astra/life_lichen.gd").new(sd,shell,field_mask,remaining)
    for i in range(banks,focus.size()):
        if colonies.patch(focus[i],scales[i],surface,normals,damp,N): lichens+=1
    if not lichens: return
    colonies.finish(root)
    remaining-=colonies.indices.size()/3
    obstacles.append_array(colonies.bounds)
    pins.lichen=colonies.pin

func bed(root: Node3D, first: int, last: int, tint: Color) -> int:
    var points := PackedVector3Array()
    var blend := PackedFloat32Array()
    var owner := PackedInt32Array()
    points.resize(N*N)
    blend.resize(N*N)
    owner.resize(N*N)
    for i in surface.size():
        var p := surface[i]
        if not p.is_finite(): continue
        var d := 1.5
        for j in range(first,last):
            var ratio := focus[j].distance_to(p)/scales[j]
            if ratio<d:
                d=ratio
                owner[i]=j
        if d>1.3: continue
        var weight := clampf(1.0-d*d+damp[i],0.0,1.0)
        for j in range(last,focus.size()):
            weight=minf(weight,smoothstep(0.82,1.26,p.distance_to(focus[j])/scales[j]))
        blend[i]=weight
    # Roll down into the rock at the boundary, including the edges of
    # holes for crystals. Keep the centre soft and high in depressions.
    var uv2 := PackedVector2Array()
    uv2.resize(N*N)
    var edges := PackedByteArray()
    edges.resize(N*N)
    for i in range(N,N*N-N):
        if blend[i]<=0: continue
        var p := surface[i]
        var w := blend[i]
        var n := normals[i]
        var edge := false
        for j: int in [i-1,i+1,i-N,i+N]:
            if blend[j]<=0 or p.distance_squared_to(surface[j])>width*width*0.0036:
                edge=true
            else:
                n+=normals[j]
        if edge: edges[i]=1
        var lift := 0.038*sqrt(w)*(0.88+damp[i]*0.45)
        if edge: lift=-0.003
        var up := n.normalized().lerp(chart.y,0.54).normalized()
        var at := p+up*width*lift
        if not field_mask.clear(p.min(at),p.max(at)): at=p
        points[i]=at
        uv2[i]=Vector2(1.0 if edge else (1.0-w)*0.83,clampf(damp[i]+0.34*w,0,1))
    for pass_id in 2:
        var next := points.duplicate()
        for i in range(N,N*N-N):
            if blend[i]<=0 or edges[i]: continue
            var at := (points[i]*2+points[i-1]+points[i+1]+points[i-N]+points[i+N])/6.0
            if field_mask.clear(at.min(surface[i]),at.max(surface[i])): next[i]=at
        points=next
    var idx := PackedInt32Array()
    var blocks := {}
    var peaks := {}
    var used := {}
    var seen := {}
    var pin := Vector3.INF
    var best := -INF
    for i in range(N+1,N*N-N):
        if blend[i]<=0: continue
        for corners: Vector2i in [Vector2i(i+1,i+N),Vector2i(i+N,i+N-1)]:
            var j := corners.x
            var k := corners.y
            if blend[j]<=0 or blend[k]<=0: continue
            var a := points[i]
            var b := points[j]
            var c := points[k]
            var low := a.min(b).min(c)
            var high := a.max(b).max(c)
            if low.distance_squared_to(high)>width*width*0.0064 or not field_mask.clear(low,high): continue
            if minf(uv2[i].x,minf(uv2[j].x,uv2[k].x))>0.76: continue
            idx.append_array([i,j,k])
            var key := Vector2i((i%N)/10,(i/N)/10)
            var box: AABB = blocks.get(key,AABB(low,Vector3.ZERO))
            blocks[key]=box.expand(low).expand(high)
            if uv2[i].x>0.54 or seen.has(i): continue
            seen[i]=true
            used[owner[i]]=true
            var score := a.z+width*blend[i]*0.19
            if score>best:
                best=score
                pin=a
            on.append([a,normals[i]])
            if not peaks.has(key) or peaks[key].y<a.y: peaks[key]=a
    if idx.size()<24 or used.is_empty() or idx.size()/3>remaining:
        on.clear()
        return 0
    pins.moss=pin
    remaining-=idx.size()/3
    for key in blocks:
        var box: AABB = blocks[key]
        if peaks.has(key) and peaks[key].y>=box.end.y-0.000001:
            tips.append([peaks[key],Vector3.UP,"moss",obstacles.size()])
        obstacles.append(box)
    # Compact away unused chart samples.
    var remap := {}
    var pos := PackedVector3Array()
    var smooth := PackedVector3Array()
    var uv := PackedVector2Array()
    var colour := PackedVector2Array()
    for j in idx.size():
        var i := idx[j]
        if not remap.has(i):
            remap[i]=pos.size()
            pos.append(points[i])
            smooth.append(normals[i]*width*width*0.00055)
            uv.append(texture_uv[i])
            colour.append(uv2[i])
        idx[j]=remap[i]
    for j in range(0,idx.size(),3):
        var a := idx[j]
        var b := idx[j+1]
        var c := idx[j+2]
        var normal := (pos[c]-pos[a]).cross(pos[b]-pos[a])
        smooth[a]+=normal
        smooth[b]+=normal
        smooth[c]+=normal
    for j in smooth.size(): smooth[j]=smooth[j].normalized()
    var arr := []
    arr.resize(Mesh.ARRAY_MAX)
    arr[Mesh.ARRAY_VERTEX]=pos
    arr[Mesh.ARRAY_NORMAL]=smooth
    arr[Mesh.ARRAY_TEX_UV]=uv
    arr[Mesh.ARRAY_TEX_UV2]=colour
    arr[Mesh.ARRAY_INDEX]=idx
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
    var bed_mesh := MeshInstance3D.new()
    bed_mesh.mesh=mesh
    var mat := ShaderMaterial.new()
    mat.shader=load("res://shaders/astra/life_bed.gdshader")
    mat.set_shader_parameter("tint",Vector3(tint.r,tint.g,tint.b))
    mat.set_shader_parameter("bed",load("res://assets/plants/moss_bed/moss_bed_diff.png"))
    mat.set_shader_parameter("bed_h",load("res://assets/plants/moss_bed/moss_bed_height.png"))
    bed_mesh.material_override=mat
    bed_mesh.set_meta("gene","moss")
    bed_mesh.set_meta("our_life",true)
    root.add_child(bed_mesh)
    return used.size()

# Use a small subset of the native moss scans per stone. Seat each
# sprig on an opaque vertex of the bed and check the whole rotated box.
func scatter(root: Node3D, green: Color) -> void:
    var start := root.get_child_count()
    SpecPlants.scatter(root,rng,[[Vector3.ZERO,Vector3.UP]],Vector3.ZERO,0.02,64,"moss",1.0,0.25,green)
    var per := mini(220,mini(remaining/72,on.size()/3))
    var batches := 0
    for j in range(root.get_child_count()-1,start-1,-1):
        var node := root.get_child(j) as MultiMeshInstance3D
        var mm := node.multimesh
        var bounds := mm.mesh.get_aabb()
        if batches==3 or bounds.size.y<0.014 or per<2:
            node.free()
            continue
        var rows := []
        var buf: PackedFloat32Array = node.get_meta("mmbuf")
        var tint := Color(buf[12],buf[13],buf[14],buf[15])
        for i in per:
            var site: Array = on[int(rng.next()*on.size())]
            var n: Vector3 = site[1]
            var rot := Basis(Quaternion(Vector3.UP,n))*Basis(Vector3.UP,TAU*rng.next())
            var s := width*(0.010+0.013*rng.next())/bounds.size.y
            var xf := Transform3D(rot*s,site[0]-n*width*0.002)
            var box := xf*bounds
            if not field_mask.clear(box.position,box.end): continue
            rows.append([xf,tint])
        if rows.is_empty():
            node.free()
            continue
        node.set_meta("gene","moss")
        node.set_meta("our_life",true)
        remaining-=rows.size()*(mm.mesh.surface_get_array_index_len(0)/3)
        tufts.append([node,rows])
        batches+=1

# Only reserve headroom where a butterfly actually lands. Flight above
# the bed has a full wingspan of clearance, much taller than any sprig.
func finish(_root: Node3D, landings: Array) -> void:
    for batch: Array in tufts:
        var node: MultiMeshInstance3D = batch[0]
        var rows: Array = batch[1]
        var buf := SpecUtil.mm_buf(rows.size())
        var kept := 0
        for row: Array in rows:
            var free := true
            for site: Array in landings:
                if row[0].origin.distance_to(site[0])<0.12*width:
                    free=false
                    break
            if free:
                SpecUtil.put(buf,kept,row[0],row[1])
                kept+=1
        if not kept:
            node.free()
            continue
        buf.resize(kept*16)
        node.multimesh.instance_count=kept
        node.multimesh.buffer=buf
        node.set_meta("mmbuf",buf)
