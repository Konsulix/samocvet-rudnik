## The game's growers own species, ages, colours and composition. Fit their
## CPU instance buffers to the surveyed rock before uploading the final pose.
extends RefCounted

const Survey := preload("res://scripts/astra/life_survey.gd")
const Bubbles := preload("res://scripts/astra/common/bubbles.gd")
const Moss := preload("res://scripts/astra/life_moss.gd")
const Shoots := preload("res://scripts/astra/fern_shoots.gd")
const HULLS := preload("res://assets/astra/life/hulls.res")
const FLOWERS := preload("res://assets/astra/life/flowers.res")
const CLOUDS := preload("res://assets/astra/life/clouds.res")   # points on every scan's surface (tests/astra_clouds)
static var flower_scale := 2.0
static var packs := {}
static var lock := Mutex.new()

static func request(paths: Array) -> void:
    lock.lock()
    for path: String in paths:
        if packs.has(path): continue
        # The dummy renderer cannot upload two meshes concurrently.
        if DisplayServer.get_name()=="headless": packs[path]=load(path)
        elif ResourceLoader.load_threaded_request(path)==OK: packs[path]=null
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
    if "lichen" in kinds:
        paths.append("res://assets/astra/lichen.png")
        paths.append("res://assets/astra/lichen_relief.png")
    if "moss" in kinds:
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
const MIN_SIZE := {"flowers":0.069, "mushrooms":0.052}
var counts := {}
var moss: Moss
var tips := []
var obstacles: Array[AABB] = []
var hulls: Dictionary = HULLS.get_meta("vertices").duplicate()
var feet: Dictionary = HULLS.get_meta("feet").duplicate()
var triangles := 0
var body_tris := 0

# (22.12, owner: "the mushrooms lie over one another") The space the grown caps, petals and fronds take, in cells: a new
# plant with more than a few of its points in it goes elsewhere. The seats alone kept only the roots apart. Flowers of
# one bush may mingle a little, as they do.
var air := {}      # cell -> the plant standing in it
var stand := []    # every plant: [kind, clump]
var clump := 0
var loose := 1.0
const CELL := 0.0125   # of the span
const MINGLE := {"flowers":0.10, "mushrooms":0.06}

func cells(points: PackedVector3Array) -> Dictionary:
    var out := {}
    for p in points: out[Vector3i((p/(span*CELL)).floor())]=true
    return out

func settle(points: PackedVector3Array, kind: String) -> void:
    stand.append([kind,clump])
    for at: Vector3i in cells(points): air[at]=stand.size()-1

func crowded(key: String, pose: Transform3D, kind: String) -> bool:
    if air.is_empty() or not clouds.has(key): return false
    var mine := cells(pose*(clouds[key] as PackedVector3Array))
    var close := 0
    var other := 0
    for at: Vector3i in mine:
        for step: Vector3i in STEPS:
            if not air.has(at+step): continue
            var who: Array = stand[air[at+step]]
            if who[0]==kind and who[1]==clump: close+=1
            else: other+=1
            break
    return close>mine.size()*float(MINGLE[kind])*loose or other>mine.size()*0.06*loose

# (24.12, owner: "all the flowers on a find are one size") The ages of a find's plants, on a stream of their own. Every
# find has a manner — one big plant among small ones, a mixed company, a scatter of little ones — and every clump its
# grown one or two, half-grown ones and seedlings: three to four times between them, never the same ladder twice.
var ages: Rng32
var manner := {}   # kind -> "lush" | "mixed" | "meadow"
var company_kept := false   # flowers or mushrooms come after the ferns: they leave them room
var humble := 1.0   # no room for any so far: smaller ones are better than none
var ladder := []   # the clump now growing: its plants' sizes, the biggest first

func way_of(kind: String) -> String:
    if not manner.has(kind):
        var u := ages.next()
        manner[kind]="lush" if u<0.42 else ("mixed" if u<0.84 else "meadow")
    return manner[kind]

func company(kind: String, count: int, nth: int) -> Array:
    var way := way_of(kind)
    # (never poorer for it: the grown ones are as big as they all were, or bigger; a scatter of little ones is the rarer find)
    var lead := 1.06+0.18*ages.next()
    if way=="lush": lead=1.34+0.24*ages.next() if nth==0 else 0.78+0.34*ages.next()
    elif way=="meadow": lead=0.72+0.18*ages.next()
    elif nth>0: lead*=0.72+0.32*ages.next()
    var out := [lead]
    for i in count-1:
        var u := ages.next()
        var share := 0.74+0.22*ages.next()
        if u>0.74: share=0.28+0.14*ages.next()
        elif u>0.36: share=0.48+0.24*ages.next()
        out.append(maxf(0.24,lead*share))
    var rest := out.slice(1)
    rest.sort()
    rest.reverse()
    return [lead]+rest

const STEPS := [Vector3i.ZERO,Vector3i.UP,Vector3i.DOWN]
var clouds: Dictionary = CLOUDS.get_meta("points")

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
var groups := {}
var attempts := {}
var shade := {}

# Score concavity relative to the local slope. Fungi also favour the
# damp margin of a cushion where their caps can clear its raised centre.
func hollows() -> void:
    for row: Array in sites:
        var p: Vector3 = row[0]
        var score := 0.0
        for dir: Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
            var q := (p+dir*span*0.04)*ground_scale
            var dy := Vector3.UP*ground_scale*span*0.058
            var hit := ground.intersect_segment(q+dy,q-dy)
            if not hit.is_empty():
                score+=clampf((hit.position/ground_scale-p).dot(row[1])/span*6.0,-0.10,0.12)
        if moss and moss.patches:
            var ratio := INF
            for i in moss.banks: ratio=minf(ratio,p.distance_to(moss.focus[i])/moss.scales[i])
            score+=0.57*maxf(0.0,1.0-absf(ratio-0.77)*2.1)
        shade[p]=score

func candidates(kind: String, center: Vector3, back: bool) -> Array:
    var order: Array[Vector2] = []
    var close := center.is_finite()
    var retry: bool = attempts.get(kind,0)>groups.get(kind,0)+(1 if close else 0)
    var gap := span*(0.027 if kind=="flowers" else 0.021)
    for i in sites.size():
        var row: Array = sites[i]
        var p: Vector3 = row[0]
        var d := p.distance_to(center) if close else 0.0
        if d>span*0.155: continue
        var nearest := span*0.20
        for other in used: nearest=minf(nearest,p.distance_to(other))
        if nearest<gap*(0.76 if retry else 1.0) or (not close and nearest<span*(0.032 if retry else 0.052)): continue
        var side := -1.0 if back else 1.0
        var view: float = (p.z/rock_width+0.15*row[1].z)*side
        var score: float = minf(0.045,row[2]/span)*12.0+0.26*row[1].y
        if kind=="mushrooms": score+=shade.get(p,0.0)
        if close:
            score+=view*0.45-absf(d/span-0.078)*3.2+minf(nearest/span,0.062)*4.0
        else:
            score+=view*1.60+nearest/span*3.5+0.28*absf(p.x)/rock_width
            if retry:
                # The front sites can all be on one crowded ledge.
                # Search the whole circumference on the next attempt.
                score=minf(0.064,row[2]/span)*23+0.12*view+0.16*row[1].y+nearest/span
                if attempts[kind]>=2: score-=0.74*view
        order.append(Vector2(-score,i))
    order.sort()
    var out := []
    for entry in order:
        var row: Array = sites[int(entry.y)]
        var duplicate := false
        for other: Array in out:
            if row[0].distance_to(other[0])<span*(0.047 if retry and not close else 0.021):
                duplicate=true
                break
        if duplicate: continue
        out.append(row)
        if out.size()==(12 if close else 24): break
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
        var xf := Transform2D(0.0,Vector2.ONE*1.04,0.0,Vector2(p.x,p.z))
        if field.rim.is_empty() or field.shelves:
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
    if reach*1.04>row[2] or not field.raised.is_empty():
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
    if not attached or not clear or clear<crown*0.90: return FAILED
    return Transform3D(basis,p+offset)

const FAILED := Transform3D(Basis(Vector3.ZERO,Vector3.ZERO,Vector3.ZERO),Vector3.ZERO)

func place(options: Array, kind: String, key: String, b: Basis, length: float, j: int) -> Array:
    var minimum: float = MIN_SIZE[kind]*span/length*humble
    var target := span*(0.205 if kind=="flowers" else 0.111)/length
    # (the grower's own say in it is slight: the ages are the company's)
    var share: float = ladder[mini(j,ladder.size()-1)]*humble
    var size := clampf(b.y.length(),target*0.94,target*1.06)*share
    var spin := atan2(b.z.x,b.z.z)+j*2.39996
    var tries := 0
    var retry: int = attempts[kind]-groups.get(kind,0)-1
    var scales := [size,lerpf(size,minimum,0.28),lerpf(size,minimum,0.6),minimum] if retry==0 else [size*0.88,lerpf(size,minimum,0.45),minimum,minimum*0.84]
    # On a pinched ledge the last two attempts use younger specimens.
    if attempts[kind]>3 and groups.get(kind,0)<2:
        scales=[minimum*0.91,minimum*0.67]
    # a seedling is small on purpose: it does not grow up to find room
    if j>0 and size<minimum*1.25: scales=[size,size*0.82]
    for scale_v: float in scales:
        for row: Array in options:
            var p: Vector3 = row[0]
            var out := Vector3(p.x,0,p.z).normalized()
            var up := Vector3.UP.lerp(row[1],0.48)
            up=(up+out*(0.19 if retry==0 else 0.42)+0.13*b.y.normalized()).normalized()
            var basis := Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,spin+tries*2.39996)*scale_v
            var xf := fit(row,basis,key)
            if xf!=FAILED and not crowded(key,xf,kind): return [row,xf]
            tries+=1
    return []

# A grower's clump may only supply one scan. Reuse its mesh, tint and
# animation on neighbouring real seats. Commit a patch only as a group.
func finish(root: Node3D, first: int, kind: String, target: int) -> void:
    var caps: Array[Transform3D] = []
    var halo: MultiMeshInstance3D
    var light: OmniLight3D
    var scans_in := []
    ladder=company(kind,target,groups.get(kind,0))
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
        if FLOWERS.has_meta(key):
            var small: Dictionary = FLOWERS.get_meta(key)
            mm.mesh=small.mesh
            hulls[key]=small.hull
            feet[key]=small.feet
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
    var before := stand.size()
    clump+=1
    var group := []
    var spent := 0
    var pool := candidates(kind,Vector3.INF,groups.get(kind,0)==2)
    attempts[kind]=attempts.get(kind,0)+1
    var anchor := Vector3.INF
    var seat := []
    var misses := 0
    for j in target:
        if scans_in.is_empty() or pool.is_empty(): break
        var scan: Array = scans_in[j%scans_in.size()]
        if spent+triangles+scan[4]>limit: break
        var result := place(pool,kind,scan[1],scan[2],scan[3],j)
        if result.is_empty():
            misses+=1
            if misses>=2 or (group.is_empty() and scans_in.size()==1): break
            continue
        var p: Vector3 = result[0][0]
        if group.is_empty():
            anchor=p
            seat=result[0]
        var xf: Transform3D = result[1]
        group.append([scan,xf])
        if clouds.has(scan[1]): settle(xf*(clouds[scan[1]] as PackedVector3Array),kind)
        used.append(p)
        spent+=scan[4]
        pool=candidates(kind,anchor,false)
    # A narrow notch can fit two diverging shoots from the same foot.
    # Re-test the whole second scan and keep distinct heads only.
    if group.size()==1 and groups.get(kind,0)<2 and triangles+spent*2<=limit:
        var scan: Array = group[0][0]
        var xf: Transform3D = group[0][1]
        var axis := xf.basis.y.normalized()
        var head: Vector3 = xf*(Vector3.UP*scan[3])
        for side: float in [1.0,-1.0]:
            var turn := Basis(Vector3.UP,side*1.35)*Basis(axis.cross(xf.basis.x).normalized(),0.53*side)
            var twin := fit(seat,turn*xf.basis*(0.50+0.30*ages.next()),scan[1])
            if twin==FAILED or crowded(scan[1],twin,kind) or head.distance_to(twin*(Vector3.UP*scan[3]))<span*0.038: continue
            group.append([scan,twin])
            if clouds.has(scan[1]): settle(twin*(clouds[scan[1]] as PackedVector3Array),kind)
            spent*=2
            break
    if group.size()<2:
        used.resize(start)
        for at: Vector3i in air.keys():
            if air[at]>=before: air.erase(at)
        stand.resize(before)
        for i in range(root.get_child_count()-1,first-1,-1): root.get_child(i).free()
        return
    triangles+=spent
    groups[kind]=groups.get(kind,0)+1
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
        light.light_energy*=0.52

# Plants of a single scan use the same material and phase convention
# across patches. Pool their instance buffers before handing off to sway.
func combine(root: Node3D, first: int) -> void:
    var batches := {}
    for i in range(first,root.get_child_count()):
        var part := root.get_child(i) as MultiMeshInstance3D
        if not part or not part.has_meta("ibuf"): continue
        var key := [part.multimesh.mesh,part.material_override]
        if not batches.has(key): batches[key]=[]
        batches[key].append(part)
    for batch: Array in batches.values():
        if batch.size()<2: continue
        var head: MultiMeshInstance3D = batch[0]
        var buf: PackedFloat32Array = head.get_meta("ibuf")
        for i in range(1,batch.size()):
            buf.append_array(batch[i].get_meta("ibuf"))
            batch[i].free()
        head.multimesh.instance_count=buf.size()/16
        head.multimesh.buffer=buf
        head.set_meta("ibuf",buf)

# The two original rosettes each have seven connected fronds. Baked
# separately, they can turn outwards from a single supported rhizome.
const FERN_PACK := preload("res://assets/astra/life/fern_blades.res")
var fern_groups := 0

func rim_sites(back: bool, side: float, retry: bool) -> Array:
    var order: Array[Vector2] = []
    var center := rock_box.get_center()
    for i in sites.size():
        var row: Array = sites[i]
        if row[2]<span*(0.003 if retry else 0.006): continue
        var p: Vector3 = row[0]
        var d := span*0.35
        for other in used: d=minf(d,p.distance_to(other))
        if d<span*(0.075 if fern_groups==1 else 0.107): continue
        var u := (p-center)/rock_width
        var score := Vector2(u.x,u.z).length()*0.74+0.20*absf(u.x)+d/span
        score+=u.x*side+u.z*(-0.82 if back else 0.72)+0.25*row[1].y+minf(0.042,row[2]/span)*5.5
        if retry: score=0.28*score+row[2]/span*23.0+0.20*row[1].y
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
        if pool.size()==(20 if retry else 12): break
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
    var blades: Array = FERN_PACK.get_meta("blades")+Shoots.all()   # the grown fronds, then the young shoots
    var young: int = blades.size()-Shoots.SHOOTS.size()
    var way := way_of("ferns")
    var batches := {}
    # Use four distinct shapes per specimen. Each shape costs one draw,
    # regardless of how many bushes share it.
    var choices := [1,3,7,9] if rng.next()<0.5 else [0,5,8,12]
    var count := 2+int(rng.next()*2.2)
    var side := rng.next()*1.8-0.9
    if way=="meadow": count+=1
    for k in count+2:
        if k>=count and fern_groups>=2: break
        var placed := false
        var room := rim_sites(k==2,side if k==0 else -side*0.45,k>=count)
        # as big as it may be; only where such a bush finds no room, a smaller one
        for at in room.size()*2:
            if placed: break
            var row: Array = room[at%room.size()]
            var fuller := 1.32 if at<room.size() else 0.92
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
            var reach := span*fuller*(0.231+0.037*rng.next())*(1.0 if k==0 else (0.85 if k==1 else 0.71))
            if way=="lush": reach*=(1.10 if company_kept else 1.30) if fern_groups==0 else 0.62+0.36*ages.next()
            elif way=="meadow": reach*=0.62+0.20*ages.next()
            else: reach*=(1.0 if company_kept else 1.08) if fern_groups==0 else 0.74+0.42*ages.next()
            for j in 28:
                var index: int = choices[(j+k)%choices.size()]
                var blade: Dictionary = blades[index]
                if triangles+spent+blade.tris>limit: break
                var high := j%3==2
                var angle := az+(fposmod(j*0.618,1.0)-0.5)*(5.7 if high else 3.65)+0.21*rng.next()
                var pitch := (0.64 if high else (-0.36 if j%3==0 else 0.12))+rng.next()*0.33
                var size := reach*(0.8+rng.next()*0.23)*(0.74 if high else 1.0)
                # (young fronds among the grown ones, a half to a third of them)
                if j>1 and ages.next()<0.26: size*=0.38+0.30*ages.next()
                var pose := frond_pose(p,blade,size,angle,pitch,rng.next()*0.74-0.37)
                if pose!=FAILED:
                    cluster.append([index,pose])
                    spent+=blade.tris
                    if cluster.size()==((17 if company_kept else 20) if k==0 else (13 if company_kept else 15)): break
                if j==6 and cluster.is_empty(): break
            if cluster.size()<(4 if fern_groups==1 else 5): continue
            # the bush's own children: a shoot or two still rolled, out of its very middle where its fronds meet, their
            # roll to the front; a bigger bush has bigger ones, and two of them are never quite the same height
            var shoots := 1+int(ages.next()*2.6) if ages.next()<0.42 else 0
            var turn := ages.next()*TAU
            var child := reach*(0.33+0.07*ages.next())
            for j in shoots*4:
                if shoots<=0: break
                var index := young+mini(int(ages.next()*Shoots.SHOOTS.size()),Shoots.SHOOTS.size()-1)
                var blade: Dictionary = blades[index]
                if triangles+spent+blade.tris>limit: break
                turn+=2.4
                var foot := p+Vector3(sin(turn),0,cos(turn))*reach*0.035
                var pose := frond_pose(foot,blade,child,(ages.next()-0.5)*0.9,1.26+0.26*ages.next(),sin(turn)*0.22)
                if pose==FAILED: continue
                cluster.append([index,pose])
                spent+=blade.tris
                shoots-=1
                child*=0.72+0.16*ages.next()
            # a frond standing up right before them would hide them: it goes, two at most, from a full bush
            if (cluster[-1][0] as int)>=young:
                var gone := 0
                for i in range(cluster.size()-1,-1,-1):
                    if gone==2 or cluster.size()<9: break
                    var way_up: Vector3 = (cluster[i][1] as Transform3D).basis.z.normalized()
                    if cluster[i][0]>=young or way_up.y<0.42 or way_up.z<0.10 or absf(way_up.x)>0.62: continue
                    spent-=blades[cluster[i][0]].tris
                    cluster.remove_at(i)
                    gone+=1
            used.append(p)
            fern_groups+=1
            counts.fronds=counts.get("fronds",0)+cluster.size()
            triangles+=spent
            clump+=1
            for entry: Array in cluster: settle(entry[1]*(blades[entry[0]].points as PackedVector3Array),"fern")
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
        if not placed and k>=2 and fern_groups>=2: break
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
            if index>=young:   # a shoot is a scan in its own colours; the alpha is its beat in the wind
                var light := 0.88+0.24*rng.next()
                color=Color(light,light,light,rng.next())
                rows[i]=(rows[i] as Transform3D)*Transform3D(Shoots.UPRIGHT,Vector3.ZERO)
            SpecUtil.put(buf,i,rows[i],color)
        mm.buffer=buf
        node.multimesh=mm
        node.material_override=blades[index].mat if index>=young else model.material_override
        node.set_meta("mmbuf",buf)
        node.set_meta("our_life",true)
        node.set_meta("gene","fronds")
        root.add_child(node)
    sample.free()

# (24.12, owner) which flower, which mushroom: of the find's mine (Nature); no mine known - any, by the seed as before
static func our_kind(what: String, sd: int, area: int) -> int:
    if area<0: return posmod(sd,SpecFlora.KINDS.size() if what=="flowers" else SpecFungi.KINDS.size())
    return Nature.flower(area,sd) if what=="flowers" else Nature.mushroom(area,sd)

func flowers(root: Node3D, sd: int, gs: float) -> void:
    var rng := Rng32.new((sd*22695477+7)%4294967296)
    var kind := our_kind("flowers",sd,int(root.get_meta("life_mine",-1)))
    var look := SpecFlora.find_look(sd,kind)
    var want := 3+int(rng.next()<0.36)
    var cap := limit
    for i in 7:
        if i>=want and groups.get("flowers",0)>=2: break
        if i>=5:
            if groups.has("flowers"): break
            humble=0.62
            loose=5.0   # nothing found room at all: touching is better than none
        if triangles+6200>cap: break
        # Leave space for a second patch even on a crowded matrix.
        limit=triangles+(cap-triangles)/2 if not groups.has("flowers") else cap
        var pool := beds(4,rock_width*0.12)
        var first := root.get_child_count()
        SpecFlora.grow(root,rng,pool,kind,gs*flower_scale,[],look)
        finish(root,first,"flowers",3+int(rng.next()*3)+(3 if way_of("flowers")=="meadow" else 2))
    limit=cap
    loose=1.0
    humble=1.0

func fungi(root: Node3D, sd: int, gs: float) -> void:
    var rng := Rng32.new((sd*69069+12345)%4294967296)
    var kind := our_kind("mushrooms",sd,int(root.get_meta("life_mine",-1)))
    var tiny := kind==3
    var look := SpecFungi.find_look(sd,kind)
    hollows()
    var cap := limit
    var want := 3+int(rng.next()<0.52)
    for i in 7:
        if i>=want and groups.get("mushrooms",0)>=2: break
        if i>=5:
            if groups.has("mushrooms"): break
            humble=0.62
            loose=5.0   # nothing found room at all: touching is better than none
        if triangles+3600>cap: break
        limit=triangles+(cap-triangles)/2 if not groups.has("mushrooms") else cap
        var pool := beds(2,rock_width*0.105)
        var first := root.get_child_count()
        var n := (4+int(rng.next()*3)) if tiny else (3+int(rng.next()*3))
        var size := (0.38+rng.next()*0.22)*gs*(0.72 if tiny else 1.0)*SpecimenBuilder.SHROOM_K*1.30
        SpecFungi.cluster(root,rng,pool,kind,n,size,[],look)
        finish(root,first,"mushrooms",n+(3 if way_of("mushrooms")=="meadow" else 2))
    limit=cap
    loose=1.0
    humble=1.0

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
        var index := field.bounds.size()
        field.add(PackedVector2Array([a,Vector2(a.x,b.y),b,Vector2(b.x,a.y)]))
        # A moving gold wire can sweep far over a perfectly clear seat.
        # Reserve its full flight box but only up to the plant's height.
        if field.bounds.size()==index: continue
        if box.position.y>field.ceiling: field.low_outlines[index]=PackedVector2Array()
        if box.position.y>rock_box.end.y:
            field.raised[index]=box.position.y
            continue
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
    ages=Rng32.new((sd*1103515245+24121)%4294967296)
    if root.get_meta("skull_genes",{}).get("show","")=="loose":
        if "moss" in kinds or "lichen" in kinds:
            moss=Moss.new()
            preload("res://scripts/astra/skull_moss.gd").patch(root,sd,moss,"lichen" in kinds)
            if moss.patches: counts.moss=moss.patches
            if moss.lichens: counts.lichen=moss.lichens
            pins=moss.pins
            tips=moss.tips
            obstacles=moss.obstacles
        return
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
    if root.has_meta("skull_genes"):
        # Keep a crown clear of the face at card scale, even on a tall
        # rack of antlers or a long plume with a much smaller base.
        span=minf(width*0.80,1.27)
    for part in root.get_children():
        if part is MeshInstance3D and part.has_meta("base"):
            var box: AABB = part.transform*part.get_aabb()
            rock_box=box
            rock_width=maxf(box.size.x,box.size.z)
            break
    # Count the render batches, including any extra coating or living
    # druse that is absent from the collision survey. Only query lengths.
    for part in root.get_children():
        if part is MeshInstance3D and part.mesh is ArrayMesh:
            var mesh: ArrayMesh = part.mesh
            for i in mesh.get_surface_count():
                var indices := mesh.surface_get_array_index_len(i)
                body_tris+=(indices if indices>0 else mesh.surface_get_array_len(i))/3
    if "moss" in kinds or "lichen" in kinds:
        field.ceiling=rock_box.end.y+rock_width*0.056
        # A steep sheet of schist presents its crown to the camera.
        # Looking straight down would reduce that entire face to a line.
        if not root.has_meta("skull_genes") and rock_box.size.y>rock_width*0.86 and rock_box.size.y>rock_box.size.z*1.35:
            field.chart=Basis(Vector3.RIGHT,1.08)
    # Older specimens keep the exact planting budget of a single pilot.
    # A Fire Horizon or Proval skull reserves the whole flock before planting.
    var wings := 35600 if posmod(sd,5)==0 else 7000
    if "flies" in kinds and root.get_meta("reserve_flock",false):
        var flight := preload("res://scripts/astra/life_flight.gd")
        wings=0
        for kind: String in flight.flock(sd,int(root.get_meta("life_mine",-1))):
            wings+=35600 if kind=="monarch" else (9400 if kind=="bluetiger" else 7000)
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
    limit=198000-body_tris-(wings if "flies" in kinds else 0)
    if "moss" in kinds or "lichen" in kinds:
        moss=Moss.new()
        var allowance := mini(limit,20000)
        moss.grow(root,sd,rock_box,kinds,allowance,field)
        triangles+=allowance-moss.remaining
        pins.merge(moss.pins)
        if "moss" in kinds: counts.moss=moss.patches
        if "lichen" in kinds: counts.lichen=moss.lichens
        for tip: Array in moss.tips:
            tip[3]+=obstacles.size()
            tips.append(tip)
        obstacles.append_array(moss.obstacles)
    if ground:
        company_kept=caps or "flowers" in kinds
        if "fern" in kinds or "fronds" in kinds: ferns(root,sd,gs)
        var first := root.get_child_count()
        if "flowers" in kinds:
            var cap := limit
            if caps: limit-=mini(39000,(limit-triangles)*2/5)
            flowers(root,sd,gs)
            limit=cap
        if caps: fungi(root,sd,gs)
        combine(root,first)
