## The game's growers own species, ages, colours and composition. Fit their
## CPU instance buffers to the surveyed rock before uploading the final pose.
extends RefCounted

const Survey := preload("res://scripts/astra/life_survey.gd")
const Bubbles := preload("res://scripts/astra/common/bubbles.gd")
const Moss := preload("res://scripts/astra/life_moss.gd")
const HULLS := preload("res://assets/astra/life/hulls.res")
static var flower_scale := 2.0
static var packs := {}
static var lock := Mutex.new()

static func request(paths: Array) -> void:
    lock.lock()
    for path: String in paths:
        if not packs.has(path) and ResourceLoader.load_threaded_request(path)==OK: packs[path]=null
    lock.unlock()

# Begin loading this seed's scans while the species builds its rock.
static func scans(sd: int, kinds: Array) -> Array:
    var paths := []
    for source in [SpecFlora,SpecFungi]:
        if source==SpecFlora and "flowers" not in kinds: continue
        if source==SpecFungi and "fungi" not in kinds and "mushrooms" not in kinds: continue
        var k := posmod(sd,source.KINDS.size())
        var look: int = source.find_look(sd,k)
        for key: String in source.KINDS[k].looks[look]:
            for suffix: String in [".obj","_d.png","_n.png"]:
                paths.append(source.DIR+key+suffix)
    return paths

static func prefetch(sd: int, kinds: Array) -> void:
    request(scans(sd,kinds))

static var ground_paths := []
static func prepare(kinds: Array) -> void:
    Survey.prefetch=prefetch.bind(kinds) if Survey.crowns else Callable()
    var paths := []
    for kind: String in SpecPlants.KINDS:
        if kind=="moss" and "moss" not in kinds: continue
        if kind=="fern" and "fern" not in kinds and "fronds" not in kinds: continue
        if kind not in ["fern","moss"]: continue
        var pack: String = SpecPlants.KINDS[kind][0]
        var folder := "res://assets/plants/"+pack+"/"
        paths.append(folder+pack+".gltf")
        paths.append(folder+"textures/"+pack+"_diff_1k.png")
        paths.append(folder+"textures/"+pack+"_nor_gl_1k.jpg")
    if "moss" in kinds or "lichen" in kinds:
        for suffix: String in ["diff","height"]:
            paths.append("res://assets/plants/moss_bed/moss_bed_"+suffix+".png")
    ground_paths=paths
    request(paths)

var field := Survey.Field.new()
var ground: TriangleMesh
var ground_scale := 1.0
var sites := []
var used: Array[Vector3] = []
var rock_width := 1.0
var rock_box := AABB()
var span := 1.0
const MIN_SIZE := {"flowers":0.073, "mushrooms":0.047}
var counts := {}
var moss: Moss
var tips := []
var obstacles: Array[AABB] = []
var hulls: Dictionary = HULLS.get_meta("vertices")
var feet: Dictionary = HULLS.get_meta("feet")
var triangles := 0
var body_tris := 0

# Select separated patches, then keep close neighbours for the grower's
# clump search. Its big-flower test is quadratic in the size of this pool.
func patch(pool: Array, avoid: Array) -> Array:
    var best := -INF
    var choice := []
    for row: Array in pool:
        var p: Vector3 = row[0]
        var space := rock_width*0.32
        for other: Vector3 in avoid:
            space=minf(space,p.distance_to(other))
        var score: float = row[2]*(0.05+space/rock_width*2.95)*(0.55+0.45*row[1].y)
        if score>best:
            best=score
            choice=row
    return choice

func beds(patches: int, radius: float) -> Array:
    var out := []
    var centers := []
    var avoid := used.duplicate()
    for i in patches:
        var site := patch(sites,avoid)
        var p: Vector3 = site[0]
        if p in centers: break
        centers.append(p)
        avoid.append(p)
        var n := 0
        for row: Array in sites:
            if row[0].distance_to(p)>radius or row in out: continue
            out.append(row)
            n+=1
            if n==14: break
    return out

# Include all lower scan triangles crossing the 15% stem cut.
func footprint(key: String, pose: Transform3D) -> PackedVector2Array:
    var points := PackedVector2Array([Vector2.ZERO])
    for v in pose*feet[key]: points.append(Vector2(v.x,v.z))
    return Geometry2D.convex_hull(points)

# Sort by visible space, then gather neighbours of the first successful
# root. A second patch can grow on the far side of the turning stone.
var pins := {}
var limit := 0

func candidates(kind: String, center: Vector3, back: bool) -> Array:
    var order: Array[Vector2] = []
    var close := center.is_finite()
    var gap := span*(0.033 if kind=="flowers" else 0.024)
    for i in sites.size():
        var row: Array = sites[i]
        var p: Vector3 = row[0]
        var d := p.distance_to(center) if close else 0.0
        if d>span*0.155: continue
        var nearest := span*0.20
        for other in used: nearest=minf(nearest,p.distance_to(other))
        if nearest<gap or (not close and nearest<span*0.059): continue
        var side := -1.0 if back else 1.0
        var view: float = (p.z/rock_width+0.15*row[1].z)*side
        var score: float = minf(0.06,row[2]/span)*14.0+0.26*row[1].y
        if close:
            score+=view*0.45-absf(d/span-0.078)*3.2+minf(nearest/span,0.062)*4.0
        else:
            score+=view*1.45+nearest/span*2.7+0.36*absf(p.x)/rock_width
        order.append(Vector2(-score,i))
    order.sort()
    var out := []
    for entry in order:
        var row: Array = sites[int(entry.y)]
        var duplicate := false
        for other: Array in out:
            if row[0].distance_to(other[0])<span*0.021:
                duplicate=true
                break
        if duplicate: continue
        out.append(row)
        if out.size()==(10 if close else 20): break
    return out

# One rooted pose at a time. An overhanging crown needs neither a disk
# the size of its leaves nor a horizontal bed. Its foot still needs both
# a supported footprint and a buried point of the actual scan.
func fit(row: Array, basis: Basis, key: String) -> Transform3D:
    var p: Vector3 = row[0]
    var n: Vector3 = row[1]
    var size := basis.y.length()
    var offset := -n*size*0.058
    var pose := Transform3D(basis,offset)
    var foot := footprint(key,pose)
    var base := 0.0
    for v in foot: base=maxf(base,v.length())
    if base*1.04>row[2]:
        if field.measured_base or (field.shelves and base*1.04>row[3]):
            return FAILED
        var xf := Transform2D(0.0,Vector2.ONE*1.04,0.0,Vector2(p.x,p.z))
        if field.rim.is_empty():
            # The geode has separate lips. Test the actual foot around
            # its perimeter where the inherited disk ends.
            var edge := xf*foot
            for i in range(1,edge.size()):
                var delta := edge[i]-edge[i-1]
                var steps := maxi(1,ceili(delta.length()/(span*0.006)))
                for j in steps:
                    var q := edge[i-1]+delta*float(j)/steps
                    var ray := Vector3(q.x,p.y,q.y)*ground_scale
                    var height := Vector3.UP*ground_scale*base*1.6
                    if ground.intersect_segment(ray+height,ray-height).is_empty(): return FAILED
        elif not Geometry2D.clip_polygons(xf*foot,field.rim).is_empty(): return FAILED
    var local: PackedVector3Array = pose*hulls[key]
    var reach := 0.0
    var projection := PackedVector2Array([Vector2(p.x,p.z)])
    for v in local:
        var q := Vector2(v.x,v.z)
        reach=maxf(reach,q.length())
        projection.append(projection[0]+q*1.04)
    if reach*1.04>row[2]:
        if field.bounds.is_empty() or not field.fits(Geometry2D.convex_hull(projection),p,local,1.0):
            return FAILED
    # Lower leaves can lie on the soil. Check exposed frond tips and
    # crowns against raised shelves, independently of root contact.
    var crown := 0
    var clear := 0
    var attached := false
    var vertices: PackedVector3Array = hulls[key]
    for i in local.size():
        var v := vertices[i]
        var root_vertex := v.y<0.035
        var high := v.y>0.36
        if not high and (attached or not root_vertex): continue
        var at := (p+local[i])*ground_scale
        var hit := ground.intersect_segment(at+Vector3.UP*span*ground_scale,at)
        if root_vertex and not hit.is_empty(): attached=true
        if high:
            crown+=1
            if hit.is_empty(): clear+=1
    if not attached or not clear or clear<crown*0.96: return FAILED
    return Transform3D(basis,p+offset)

const FAILED := Transform3D(Basis(Vector3.ZERO,Vector3.ZERO,Vector3.ZERO),Vector3.ZERO)

func place(options: Array, kind: String, key: String, b: Basis, length: float, j: int) -> Array:
    var minimum: float = MIN_SIZE[kind]*span/length
    var target := span*(0.142 if kind=="flowers" else 0.101)/length
    if j>0: target*=0.74+0.16*fposmod(j*0.618,1.0)
    var size := clampf(b.y.length(),target*0.85,target*1.13)
    var spin := atan2(b.z.x,b.z.z)+j*2.39996
    var tries := 0
    for scale_v: float in [size,lerpf(size,minimum,0.54),minimum]:
        for row: Array in options:
            var p: Vector3 = row[0]
            var out := Vector3(p.x,0,p.z).normalized()
            var up := Vector3.UP.lerp(row[1],0.48)
            up=(up+out*0.19+0.13*b.y.normalized()).normalized()
            var basis := Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,spin+tries*2.39996)*scale_v
            var xf := fit(row,basis,key)
            if xf!=FAILED: return [row,xf]
            tries+=1
    return []

# A grower's clump may only supply one scan. Reuse its mesh, tint and
# animation on neighbouring real seats. Commit a patch only as a group.
func finish(root: Node3D, first: int, kind: String, target: int) -> void:
    var caps: Array[Transform3D] = []
    var halo: MultiMeshInstance3D
    var light: OmniLight3D
    var scans_in := []
    var batches := {}
    var attr := "ibuf"
    for i in range(first,root.get_child_count()):
        var node := root.get_child(i)
        node.set_meta("our_life",true)
        if node is OmniLight3D:
            light=node
            continue
        var mm: MultiMesh = node.multimesh
        if mm.mesh is QuadMesh:
            halo=node
            continue
        node.set_meta("gene",kind)
        var key := mm.mesh.resource_path.get_file().get_basename()
        var buf: PackedFloat32Array = node.get_meta(attr)
        var tris: int = mm.mesh.surface_get_array_index_len(0)/3
        var box := mm.mesh.get_aabb()
        var length := box.size.y
        batches[node]=[]
        for j in range(0,buf.size(),16):
            var b := Basis(Vector3(buf[j],buf[j+4],buf[j+8]),Vector3(buf[j+1],buf[j+5],buf[j+9]),
                Vector3(buf[j+2],buf[j+6],buf[j+10]))
            scans_in.append([node,key,b,length,tris,Color(buf[j+12],buf[j+13],buf[j+14],buf[j+15])])
    var start := used.size()
    var group := []
    var spent := 0
    var pool := candidates(kind,Vector3.INF,counts.get(kind,0)>0)
    var anchor := Vector3.INF
    var misses := 0
    for j in target:
        if scans_in.is_empty() or pool.is_empty(): break
        var scan: Array = scans_in[j%scans_in.size()]
        if spent+triangles+scan[4]>limit: break
        var result := place(pool,kind,scan[1],scan[2],scan[3],j)
        if result.is_empty():
            misses+=1
            if misses>=2: break
            continue
        var p: Vector3 = result[0][0]
        if group.is_empty():
            anchor=p
        var xf: Transform3D = result[1]
        group.append([scan,xf])
        used.append(p)
        spent+=scan[4]
        pool=candidates(kind,anchor,false)
    if group.size()<2:
        used.resize(start)
        for i in range(root.get_child_count()-1,first-1,-1): root.get_child(i).free()
        return
    triangles+=spent
    counts[kind]=counts.get(kind,0)+group.size()
    for entry: Array in group:
        var scan: Array = entry[0]
        var node: MultiMeshInstance3D = scan[0]
        var xf: Transform3D = entry[1]
        var color: Color = scan[5]
        color.a=fposmod(color.a+0.271*batches[node].size(),1.0)
        batches[node].append([xf,color])
        var vertices: PackedVector3Array = xf*hulls[scan[1]]
        var tip := vertices[0]
        for v in vertices:
            if v.y>tip.y: tip=v
        if not pins.has(kind): pins[kind]=tip
        var site := [tip,Vector3.UP,kind,obstacles.size()]
        if kind=="flowers" and Survey.enabled:
            site.append({pose=xf,phase=color.a*40.0,mat=node.material_override})
        tips.append(site)
        if kind=="mushrooms": caps.append(xf)
        obstacles.append(xf*node.multimesh.mesh.get_aabb())
    for node: MultiMeshInstance3D in batches:
        var rows: Array = batches[node]
        if rows.is_empty():
            node.free()
            continue
        var buf := SpecUtil.mm_buf(rows.size())
        for i in rows.size(): SpecUtil.put(buf,i,rows[i][0],rows[i][1])
        node.multimesh.instance_count=rows.size()
        node.multimesh.buffer=buf
        node.set_meta(attr,buf)

    # Mycena lights follow their fitted caps. The quad is an optical effect.
    if halo:
        halo.multimesh.instance_count=caps.size()
        if caps.is_empty():
            light.visible=false
            return
        var buf := SpecUtil.mm_buf(caps.size())
        for i in caps.size():
            var xf := caps[i]
            var basis := Basis.from_scale(Vector3.ONE*xf.basis.y.length()*1.25)
            SpecUtil.put(buf,i,Transform3D(basis,xf*Vector3(0,0.88,0)),Color(float(i)/caps.size(),1,1))
        halo.multimesh.buffer=buf
        light.position=caps[0]*Vector3(0,0.8,0)

# The two original rosettes each have seven connected fronds. Baked
# separately, they can turn outwards from a single supported rhizome.
const FERN_PACK := preload("res://assets/astra/life/fern_blades.res")
var fern_groups := 0

func rim_sites(back: bool, side: float) -> Array:
    var order: Array[Vector2] = []
    var center := rock_box.get_center()
    for i in sites.size():
        var row: Array = sites[i]
        if row[2]<span*0.006: continue
        var p: Vector3 = row[0]
        var d := span*0.35
        for other in used: d=minf(d,p.distance_to(other))
        if d<span*0.107: continue
        var u := (p-center)/rock_width
        var score := Vector2(u.x,u.z).length()*0.74+0.20*absf(u.x)+d/span
        score+=u.x*side+u.z*(-0.82 if back else 0.72)+0.25*row[1].y+minf(0.042,row[2]/span)*5.5
        order.append(Vector2(-score,i))
    order.sort()
    var pool := []
    for pair in order:
        var row: Array = sites[int(pair.y)]
        var duplicate := false
        for other: Array in pool:
            if row[0].distance_to(other[0])<span*0.047:
                duplicate=true
                break
        if not duplicate: pool.append(row)
        if pool.size()==12: break
    return pool

func frond_pose(p: Vector3, blade: Dictionary, size: float, az: float, pitch: float, roll: float) -> Transform3D:
    var rot := Basis(Vector3.UP,az)*Basis(Vector3.RIGHT,-pitch)*Basis(Vector3.BACK,roll)
    var pose := Transform3D(rot*(size/blade.reach),Vector3.DOWN*span*0.007)
    var local: PackedVector3Array = pose*blade.points
    var projection := PackedVector2Array([Vector2(p.x,p.z)])
    for v in local: projection.append(projection[0]+Vector2(v.x,v.z)*1.045)
    if not field.fits(Geometry2D.convex_hull(projection),p,local,1.0): return FAILED
    # The pivot is an actual buried stalk vertex. Test the bent distal
    # half on the raised shelves too, letting free tips hang below Y=0.
    var step := maxi(1,local.size()/12)
    var tests := 0
    var hidden := 0
    for i in range(0,local.size(),step):
        if local[i].length_squared()<size*size*0.16: continue
        var q := (p+local[i])*ground_scale
        tests+=1
        if not ground.intersect_segment(q+Vector3.UP*span*ground_scale,q).is_empty():
            hidden+=1
    if not tests or hidden*4>tests: return FAILED
    pose.origin+=p
    return pose

func ferns(root: Node3D, sd: int, gs: float) -> void:
    if field.bounds.is_empty(): return
    var rng := Rng32.new(sd*7+3)
    var pal: Array = SpecAccents.FROND[posmod(sd,SpecAccents.FROND.size())]
    var blades: Array = FERN_PACK.get_meta("blades")
    var batches := {}
    # Use four distinct shapes per specimen. Each shape costs one draw,
    # regardless of how many bushes share it.
    var choices := [1,3,7,9] if rng.next()<0.5 else [0,5,8,12]
    var count := 2+int(rng.next()*2.2)
    var side := rng.next()*1.8-0.9
    for k in count:
        var placed := false
        for row: Array in rim_sites(k==2,side if k==0 else -side*0.45):
            var p: Vector3 = row[0]
            var root_ray := p*ground_scale
            var delta := Vector3.UP*span*ground_scale*0.006
            var hit := ground.intersect_segment(root_ray+delta,root_ray-delta)
            if hit.is_empty() or hit.normal.y<0.30: continue
            p=hit.position/ground_scale
            var dir := p-rock_box.get_center()
            var az := atan2(dir.x,dir.z)
            var cluster := []
            var spent := 0
            var reach := span*(0.231+0.037*rng.next())*(1.0 if k==0 else (0.85 if k==1 else 0.71))
            for j in 24:
                var index: int = choices[(j+k)%choices.size()]
                var blade: Dictionary = blades[index]
                if triangles+spent+blade.tris>limit: break
                var high := j%3==2
                var angle := az+(fposmod(j*0.618,1.0)-0.5)*(5.7 if high else 3.65)+0.21*rng.next()
                var pitch := (0.64 if high else (-0.36 if j%3==0 else 0.12))+rng.next()*0.33
                var size := reach*(0.8+rng.next()*0.23)*(0.74 if high else 1.0)
                var pose := frond_pose(p,blade,size,angle,pitch,rng.next()*0.74-0.37)
                if pose!=FAILED:
                    cluster.append([index,pose])
                    spent+=blade.tris
                    if cluster.size()==(17 if k==0 else 13): break
                if j==6 and cluster.is_empty(): break
            if cluster.size()<5: continue
            used.append(p)
            fern_groups+=1
            counts.fronds=counts.get("fronds",0)+cluster.size()
            triangles+=spent
            for entry: Array in cluster:
                var index: int = entry[0]
                var pose: Transform3D = entry[1]
                var blade: Dictionary = blades[index]
                if not batches.has(index): batches[index]=[]
                batches[index].append(pose)
                obstacles.append(pose*blade.mesh.get_aabb())
                if not pins.has("fronds"): pins.fronds=pose*(Vector3.BACK*blade.reach)
            placed=true
            break
        if not placed and k>=2: break
    if batches.is_empty(): return
    # Obtain the current scan's cutout material and seasonal tint from
    # the native grower. No GPU buffer reads or duplicated textures.
    var sample := Node3D.new()
    SpecAccents.fronds(sample,rng,[sites[0]],4,gs,pal)
    var model := sample.get_child(0) as MultiMeshInstance3D
    var colors: PackedFloat32Array = model.get_meta("mmbuf")
    var tint := Color(colors[12],colors[13],colors[14],colors[15])
    for index: int in batches:
        var rows: Array = batches[index]
        var node := MultiMeshInstance3D.new()
        var mm := MultiMesh.new()
        mm.transform_format=MultiMesh.TRANSFORM_3D
        mm.mesh=blades[index].mesh
        mm.use_colors=true
        mm.instance_count=rows.size()
        var buf := SpecUtil.mm_buf(rows.size())
        for i in rows.size():
            var color := tint*(0.79+0.36*rng.next())
            color.a=tint.a
            SpecUtil.put(buf,i,rows[i],color)
        mm.buffer=buf
        node.multimesh=mm
        node.material_override=model.material_override
        node.set_meta("mmbuf",buf)
        node.set_meta("our_life",true)
        node.set_meta("gene","fronds")
        root.add_child(node)
    sample.free()

func flowers(root: Node3D, sd: int, gs: float) -> void:
    var rng := Rng32.new((sd*22695477+7)%4294967296)
    var kind := posmod(sd,SpecFlora.KINDS.size())
    var look := SpecFlora.find_look(sd,kind)
    for i in (3 if kind==0 else 2):
        if i and triangles+7000>limit: break
        var pool := beds(4,rock_width*0.12)
        var first := root.get_child_count()
        SpecFlora.grow(root,rng,pool,kind,gs*flower_scale,[],look)
        finish(root,first,"flowers",4+int(rng.next()*3))

func fungi(root: Node3D, sd: int, gs: float) -> void:
    var rng := Rng32.new((sd*69069+12345)%4294967296)
    var kind := posmod(sd,SpecFungi.KINDS.size())
    var tiny := kind==3
    var look := SpecFungi.find_look(sd,kind)
    for i in 2+int(tiny and rng.next()<0.3):
        var pool := beds(2,rock_width*0.105)
        var first := root.get_child_count()
        var n := (6+int(rng.next()*4)) if tiny else (4+int(rng.next()*3))
        var size := (0.38+rng.next()*0.22)*gs*(0.72 if tiny else 1.0)*SpecimenBuilder.SHROOM_K*1.30
        SpecFungi.cluster(root,rng,pool,kind,n,size,[],look)
        finish(root,first,"mushrooms",n)

# Living druses can open wider than their socket. Include their grown
# extents and the raised beads in both crown and cushion clearance.
func reserve(root: Node3D) -> void:
    var boxes: Array = root.get_meta("life_beads",[]).duplicate()
    for part in root.get_children():
        if part is MeshInstance3D and part.has_meta("sprout"):
            boxes.append(part.transform*part.get_aabb())
    for box: AABB in boxes:
        var a := Vector2(box.position.x,box.position.z)
        var b := Vector2(box.end.x,box.end.z)
        field.add(PackedVector2Array([a,Vector2(a.x,b.y),b,Vector2(b.x,a.y)]))
        var free := []
        for row: Array in sites:
            var q := Vector2(row[0].x,row[0].z)
            var room := q.distance_to(q.clamp(a,b))
            if room<=span*0.0025: continue
            if room<row[2]:
                row=row.duplicate()
                row[2]=room
            free.append(row)
        sites=free

func grow(root: Node3D, sd: int, kinds: Array, width: float, sparse: bool) -> void:
    var spots: Array = root.get_meta("life_spots",[])
    var area: Array = spots if sparse else root.get_meta("life_area",spots)
    # The sparse seats were protected before the grain scatter. Some
    # (especially on garnet) fall between samples of the dense map.
    var seen := {}
    for row: Array in area+spots:
        if row.size()<3 or row[2]<=width*0.0025 or seen.has(row[0]): continue
        seen[row[0]]=true
        sites.append(row)
    if sites.is_empty(): return
    if "bubbles" in kinds and not root.has_meta("life_bubbles"):
        if not Bubbles.place(root,sd,width).is_empty(): counts.bubbles=root.get_meta("life_bubbles")
    rock_width=width
    span=width
    for part in root.get_children():
        if part is MeshInstance3D and part.has_meta("base"):
            var box: AABB = part.transform*part.get_aabb()
            rock_box=box
            rock_width=maxf(box.size.x,box.size.z)
            break
    for part: PackedVector3Array in root.get_meta("life_geometry",[]): body_tris+=part.size()/3
    if kinds.any(func(k): return k in ["fern","fronds","flowers","fungi","mushrooms","moss","lichen"]):
        field.collect(root)
    reserve(root)
    if sites.is_empty(): return
    if root.has_meta("life_top"):
        var top: Array = root.get_meta("life_top")
        ground=top[0]
        ground_scale=top[1]
    if root.has_meta("life_bubbles"):
        for child in root.get_children():
            if child is MultiMeshInstance3D and child.get_meta("gene","")=="bubbles":
                var beads: MultiMesh = child.multimesh
                body_tris+=beads.instance_count*beads.mesh.surface_get_array_index_len(0)/3
    # The growers supply the native scan sets, ages, orientation and tint.
    # The final pose is tested against the actual solids in fit().
    var gs := maxf(rock_width*0.25,width*0.19)
    lock.lock()
    for path: String in ground_paths+scans(sd,kinds):
        if packs.has(path) and packs[path]==null: packs[path]=ResourceLoader.load_threaded_get(path)
    lock.unlock()
    var caps := "fungi" in kinds or "mushrooms" in kinds
    var floor_budget := (18000 if "moss" in kinds else 0)+(4000 if "lichen" in kinds else 0)
    limit=193000-body_tris-floor_budget-(26000 if caps else 0)
    if ground:
        if "fern" in kinds or "fronds" in kinds: ferns(root,sd,gs)
        if "flowers" in kinds: flowers(root,sd,gs)
        limit=193000-body_tris-floor_budget
        if caps: fungi(root,sd,gs)
    if "moss" in kinds or "lichen" in kinds:
        moss=Moss.new()
        moss.grow(root,sd,rock_box,kinds,limit+floor_budget-triangles,field)
        pins.merge(moss.pins)
        if "moss" in kinds: counts.moss=moss.patches
        if "lichen" in kinds: counts.lichen=moss.lichens
        for tip: Array in moss.tips:
            tip[3]+=obstacles.size()
            tips.append(tip)
        obstacles.append_array(moss.obstacles)
