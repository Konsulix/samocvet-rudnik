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
        if "moss" not in kinds and not (kind=="fern" and ("fern" in kinds or "fronds" in kinds)): continue
        var pack: String = SpecPlants.KINDS[kind][0]
        var folder := "res://assets/plants/"+pack+"/"
        paths.append(folder+pack+".gltf")
        paths.append(folder+"textures/"+pack+"_diff_1k.png")
        paths.append(folder+"textures/"+pack+"_nor_gl_1k.jpg")
    if "moss" in kinds or "lichen" in kinds:
        for suffix: String in ["diff","nrm","height"]:
            paths.append("res://assets/plants/moss_bed/moss_bed_"+suffix+".png")
    ground_paths=paths
    request(paths)

var field := Survey.Field.new()
var ground: TriangleMesh
var ground_scale := 1.0
var sites := []
var used: Array[Vector3] = []
var rock_width := 1.0
var span := 1.0
const MIN_SIZE := {"flowers":0.116, "mushrooms":0.063, "fronds":0.18}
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
            if row!=site and not used.is_empty() and row[0].distance_to(used[0])<rock_width*0.125: continue
            out.append(row)
            n+=1
            if n==14: break
    return out

func nearest(origin: Vector3, pool: Array, bush: bool) -> Array:
    var best := INF
    var choice := []
    for row: Array in pool:
        var p: Vector3 = row[0]
        var score := p.distance_squared_to(origin)
        if score>=best: continue
        if not bush:
            for prev in used:
                if p.distance_to(prev)<rock_width*0.025:
                    score+=rock_width*rock_width*0.015
                    break
        if score<best:
            best=score
            choice=row
    return choice

# The two fern scans have drooping tips as low as the rhizome. Reserve
# the central root ball around their pivot, regardless of tilt. For stems
# use the lower scan triangles, including those crossing the 15% cut.
func footprint(key: String, pose: Transform3D) -> PackedVector2Array:
    var points := PackedVector2Array([Vector2.ZERO])
    if feet.has(key):
        for v in pose*feet[key]: points.append(Vector2(v.x,v.z))
    else:
        var radius := 0.072*pose.basis.y.length()
        for i in 16:
            points.append(Vector2(pose.origin.x,pose.origin.z)+Vector2.from_angle(i*TAU/16)*radius)
    return Geometry2D.convex_hull(points)

# Scale uniformly about the actual root, including its burial offset.
func fitted(row: Array, basis: Basis, offset: Vector3, key: String, beat := 0.0, minimum := 0.0) -> Transform3D:
    var p: Vector3 = row[0]
    var foot := Vector2(p.x,p.z)
    var projection := PackedVector2Array([Vector2.ZERO])
    var reach := 0.0
    var pose := Transform3D(basis,offset)
    var local: PackedVector3Array = pose*hulls[key]
    for v in local:
        var q := Vector2(v.x,v.z)
        projection.append(q)
        reach=maxf(reach,q.length())
    var safe := minf(1.0,row[2]*0.955/maxf(0.00001,reach))
    if safe<1 and (field.measured_base or not field.rim.is_empty() or not field.bounds.is_empty()):
        var hull := Geometry2D.convex_hull(projection)
        var base := footprint(key,pose)
        var base_radius := 0.0
        for v in base: base_radius=maxf(base_radius,v.length())
        var trial := 1.0
        # Gold measures a clear disk on each ledge instead of a single rim.
        if field.measured_base and base_radius>0.0:
            trial=minf(trial,row[2]/(base_radius*1.04))
            if trial<minimum: return Transform3D(basis*safe,p+offset*safe)
        var turns := [0.0,PI*0.5,-PI*0.5,PI] if feet.has(key) else [0.0,0.32,-0.32]
        while trial>maxf(safe,beat):
            for angle: float in turns:
                var xf := Transform2D(-angle,Vector2.ONE*(trial*1.04),0.0,foot)
                # The convex rim bridges inlets on folded alexandrite slabs.
                if field.shelves and base_radius*trial*1.04>row[3]: continue
                if not field.measured_base and base_radius*trial*1.04>row[2]:
                    if field.rim.is_empty() or not Geometry2D.clip_polygons(xf*base,field.rim).is_empty(): continue
                var rotated := local if angle==0.0 else Transform3D(Basis(Vector3.UP,angle),Vector3.ZERO)*local
                if field.fits(xf*hull,p,rotated,trial):
                    return Transform3D(Basis(Vector3.UP,angle)*basis*trial,p+offset.rotated(Vector3.UP,angle)*trial)
            # Test the exact floor even when a shrink step would skip it.
            if trial<=minimum: break
            trial=maxf(minimum,trial*0.89)
    return Transform3D(basis*safe,p+offset*safe)

func shoulder(row: Array, basis: Basis, size: float, key: String, depth: float, bush: bool) -> Transform3D:
    var p: Vector3 = row[0]
    var out := Vector3(p.x,0,p.z).normalized()
    var up := (out+Vector3.UP*(0.14 if bush else 1.15)).normalized()
    var b := Basis(Quaternion(basis.y.normalized(),up))*basis.orthonormalized()*size
    return fitted(row,b,-row[1]*depth*size,key,0.0,1.0)

# The rim certifies the root, but a drooping leaf can enter a higher
# ledge. Keep the original pose wherever the crown clears the surface.
func clear_crown(xf: Transform3D, crown: PackedVector3Array) -> bool:
    for v in xf*crown:
        var p := v*ground_scale
        if not ground.intersect_segment(p,p+Vector3.UP*span*ground_scale).is_empty(): return false
    return true

func lift_crown(row: Array, xf: Transform3D, key: String, crown: PackedVector3Array, minimum: float) -> Transform3D:
    var size := xf.basis.y.length()
    var offset: Vector3 = xf.origin-row[0]
    # Turn at the same root. Check the rock, crystal hulls and minimum
    # scale again for each candidate, without consuming any random draws.
    for up: Vector3 in [row[1],Vector3.UP]:
        var turn := Quaternion(xf.basis.y.normalized(),up.normalized())
        for step: float in [0.33,0.66,1.0]:
            var basis := Basis(Quaternion.IDENTITY.slerp(turn,step))*xf.basis
            var trial := fitted(row,basis,offset,key,0.0,minimum/size)
            if trial.basis.y.length()>=minimum*0.99999 and clear_crown(trial,crown): return trial
    return Transform3D(Basis.IDENTITY*0.0,Vector3.ZERO)

func finish(root: Node3D, first: int, kind: String, pool: Array) -> void:
    var bush := kind=="fronds"
    var placed := 0
    var caps: Array[Transform3D] = []
    var halo: MultiMeshInstance3D
    var light: OmniLight3D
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
        if bush: key="fern%d"%SpecPlants.meshes("fern").find(mm.mesh)
        var vertices: PackedVector3Array = hulls[key]
        var attr := "mmbuf" if bush else "ibuf"
        var buf: PackedFloat32Array = node.get_meta(attr)
        var tris: int = mm.mesh.surface_get_array_index_len(0)/3
        # A frond lies along its long axis. Flowers and fungi stand on Y.
        var box := mm.mesh.get_aabb()
        var length := box.get_longest_axis_size() if bush else box.size.y
        var crown := PackedVector3Array()
        for v in vertices:
            if (v.length()>0.10 if bush else v.y>box.position.y+box.size.y*0.32):
                crown.append(v)
        var minimum: float = span*MIN_SIZE[kind]/length
        var threshold := minimum*0.99999 # single precision basis
        # Leave room for mushrooms and moss on dense druses.
        var flower_budget := 134000 if tris>20000 else field.flower_limit
        var kept := 0
        for j in range(0,buf.size(),16):
            if kind=="flowers" and flower_budget>0 and body_tris+triangles+tris>flower_budget: break
            var b := Basis(Vector3(buf[j],buf[j+4],buf[j+8]),Vector3(buf[j+1],buf[j+5],buf[j+9]),
                Vector3(buf[j+2],buf[j+6],buf[j+10]))
            var at := Vector3(buf[j+3],buf[j+7],buf[j+11])
            var row := nearest(at,pool,bush)
            # SpecFungi introduces independent jitter on three axes.
            # Retain the age (height), tilt and spin of each mushroom.
            var size := b.y.length()
            if bush and used.size()==1:
                size=minf(size,rock_width*0.76)
                b=lean(row,b)
            size=maxf(minimum,size)
            b=b.orthonormalized().scaled(Vector3.ONE*size)
            var depth := 0.014 if bush else lerpf(0.04 if kind=="mushrooms" else 0.03,0.14,1.0-row[1].y)
            var xf := fitted(row,b,-row[1]*depth*size,key,0.0,minimum/size)
            # Keep large stems in the same pocket when a nearby root
            # would let them reach full size. Never split a fern bush.
            if not bush and xf.basis.y.length()<maxf(0.68*size,threshold):
                var tried := 0
                for alt: Array in pool:
                    if alt[2]<=row[2] or at.distance_to(alt[0])>rock_width*0.115: continue
                    if nearest(alt[0],pool,false)!=alt: continue
                    var up := Basis(Quaternion.IDENTITY.slerp(Quaternion(row[1],alt[1]),0.25))
                    var other := fitted(alt,up*b,-alt[1]*depth*size,key,0.0,minimum/size)
                    if other.basis.y.length()>1.1*xf.basis.y.length():
                        xf=other
                        row=alt
                        b=up*b
                    tried+=1
                    if tried==2 or xf.basis.y.length()>=0.95*size: break
            if xf.basis.y.length()<threshold:
                # Never enlarge an already fitted pose through a crystal.
                # Retry at minimum size on a clear shoulder, keeping a fern
                # at its own rhizome. Skip only if there is no safe pose.
                xf=shoulder(row,b,minimum,key,depth,bush)
                var candidates := sites if not placed else pool
                var limit := mini(candidates.size(),40 if not placed else (0 if bush else 6))
                for k in limit:
                    if xf.basis.y.length()>=threshold: break
                    # Check the widest sites, then sample the rest of the rim.
                    var index := k if k<8 else 8+(k-8)*(candidates.size()-8)/(limit-8)
                    var alt: Array = candidates[index]
                    if alt==row or alt[0] in used: continue
                    xf=shoulder(alt,b,minimum,key,depth,bush)
                    if xf.basis.y.length()>=threshold:
                        row=alt
                        if bush:
                            pool[0]=row
                            used[-1]=row[0]
                        break
                if xf.basis.y.length()<threshold: continue
            if ground and not clear_crown(xf,crown):
                xf=lift_crown(row,xf,key,crown,minimum)
                if xf.basis.y.length()<threshold: continue
            SpecUtil.put(buf,kept,xf,Color(buf[j+12],buf[j+13],buf[j+14],buf[j+15]))
            if not bush:
                var tip := xf*vertices[0]
                for v in xf*vertices:
                    if v.y>tip.y: tip=v
                var site := [tip,Vector3.UP,kind,obstacles.size()]
                if kind=="flowers" and Survey.enabled:
                    # Preserve the planted stem axis and the exact vertex
                    # weight from fungi_model for a possible landing.
                    var up := xf.basis.y.normalized()
                    var h := (tip-xf.origin).dot(up)/xf.basis.y.length()
                    var sway: float = node.material_override.get_shader_parameter("sway")
                    var flex := xf.basis.y.length()*smoothstep(0.10,1.0,h)*(0.16+sway)
                    site.append(Vector4(up.x,up.y,up.z,flex))
                tips.append(site)
                used.append(row[0])
            if kind=="mushrooms": caps.append(xf)
            obstacles.append(xf*mm.mesh.get_aabb())
            triangles+=tris
            kept+=1
            placed+=1
        counts[kind]=counts.get(kind,0)+kept
        if kept!=mm.instance_count:
            buf.resize(kept*16)
            mm.instance_count=kept
        if kept: mm.buffer=buf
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

# On a narrow lip the fan grows almost horizontally. Keep the roll
# of the game scan and some spread between neighbouring fronds.
func lean(row: Array, basis: Basis) -> Basis:
    var p: Vector3 = row[0]
    var out := Vector3(p.x,0,p.z).normalized()
    var rise := clampf(row[2]/rock_width*6.0-0.18,-0.1,0.28)
    var axis := basis.y.normalized()
    var up := (out+Vector3.UP*rise+axis*0.21).normalized()
    return Basis(Quaternion(axis,up))*basis

# Prefer a shoulder where the fan reads from either side. If the first
# ledge is crowded, try the actual scan at spaced points around the rim
# before growing the whole bush there.
func edge() -> Array:
    var tight: bool = sites[0][2]<rock_width*0.055
    var ranked := []
    for row: Array in sites:
        var p: Vector3 = row[0]
        var r := Vector2(p.x,p.z)
        var score := minf(row[2]/rock_width,0.078)*(9.0 if tight else 4.0)
        score+=(r.length()+0.48*absf(p.x)+0.13*p.z)/rock_width
        ranked.append([row,score])
    ranked.sort_custom(func(a: Array,b: Array) -> bool: return a[1]>b[1])
    var tried: Array[Vector3] = []
    var choice := []
    var best := -INF
    var size := rock_width*0.68
    for candidate: Array in ranked:
        var row: Array = candidate[0]
        var p: Vector3 = row[0]
        var close := false
        for other in tried:
            if other.distance_to(p)<rock_width*(0.045 if tight else 0.07):
                close=true
                break
        if close: continue
        tried.append(p)
        var b := lean(row,Basis.IDENTITY)*size
        var bonus := 0.24*float(candidate[1])
        var probe := fitted(row,b,-row[1]*0.014*size,"fern0",best-bonus)
        var score := probe.basis.y.length()/size+bonus
        if score>best:
            best=score
            choice=row
        if tried.size()==(18 if tight else 12) or probe.basis.y.length()>size*0.94: break
    return choice

func ferns(root: Node3D, sd: int, gs: float) -> void:
    var rng := Rng32.new(sd*7+3)
    var pal: Array = SpecAccents.FROND[posmod(sd,SpecAccents.FROND.size())]
    for i in 1+int(rng.next()*3):
        var at := edge() if i==0 else patch(sites,used)
        used.append(at[0])
        var first := root.get_child_count()
        var count := 8+int(rng.next()*9)
        var size := (0.3+rng.next()*0.22)*gs*1.30
        if i==0: size=maxf(size,rock_width*0.82/SpecAccents.FROND_MEAN)
        SpecAccents.fronds(root,rng,[at],count,size,pal)
        var previous: int = counts.get("fronds",0)
        finish(root,first,"fronds",[at])
        if counts.get("fronds",0)==previous: used.pop_back()
    counts.bushes=used.size()

func flowers(root: Node3D, sd: int, gs: float) -> void:
    var rng := Rng32.new((sd*22695477+7)%4294967296)
    var kind := posmod(sd,SpecFlora.KINDS.size())
    var pool := beds(8 if kind==0 else 5,rock_width*0.105)
    var first := root.get_child_count()
    var marks := SpecFlora.grow(root,rng,pool,kind,gs*flower_scale,field.blockers,SpecFlora.find_look(sd,kind))
    counts.clumps=marks.size()
    finish(root,first,"flowers",pool)

func fungi(root: Node3D, sd: int, gs: float) -> void:
    var rng := Rng32.new((sd*69069+12345)%4294967296)
    var kind := posmod(sd,SpecFungi.KINDS.size())
    var tiny := kind==3
    var look := SpecFungi.find_look(sd,kind)
    counts.groups=0
    for i in 1+int(rng.next()*(3.0 if tiny else 2.0)):
        var pool := beds(1,rock_width*0.093)
        var first := root.get_child_count()
        var n := (5+int(rng.next()*6)) if tiny else (3+int(rng.next()*4))
        var size := (0.38+rng.next()*0.22)*gs*(0.72 if tiny else 1.0)*SpecimenBuilder.SHROOM_K*1.30
        var mark := SpecFungi.cluster(root,rng,pool,kind,n,size,field.blockers,look)
        if mark.is_empty():
            pool=beds(3,rock_width*0.09)
            mark=SpecFungi.cluster(root,rng,pool,kind,n,size*0.78,field.blockers,look)
        if mark.is_empty(): continue
        counts.groups+=1
        finish(root,first,"mushrooms",pool)

func grow(root: Node3D, sd: int, kinds: Array, width: float, sparse: bool) -> void:
    var spots: Array = root.get_meta("life_spots",[])
    var area: Array = spots if sparse else root.get_meta("life_area",spots)
    for row: Array in area:
        if row.size()>=3 and row[2]>width*0.0025: sites.append(row)
    if sites.is_empty(): return
    if "bubbles" in kinds and not root.has_meta("life_bubbles"):
        if not Bubbles.place(root,sd,width).is_empty(): counts.bubbles=root.get_meta("life_bubbles")
    rock_width=width
    span=width
    for part in root.get_children():
        if part is MeshInstance3D and part.has_meta("base"):
            var box: AABB = part.transform*part.get_aabb()
            rock_width=maxf(box.size.x,box.size.z)
            break
    for part: PackedVector3Array in root.get_meta("life_geometry",[]): body_tris+=part.size()/3
    field.collect(root)
    if root.has_meta("life_top"):
        var top: Array = root.get_meta("life_top")
        ground=top[0]
        ground_scale=top[1]
    if field.flower_limit>0 and root.has_meta("life_bubbles"):
        for child in root.get_children():
            if child is MultiMeshInstance3D and child.get_meta("gene","")=="bubbles":
                var beads: MultiMesh = child.multimesh
                body_tris+=beads.instance_count*beads.mesh.surface_get_array_index_len(0)/3
    # .5 of a game unit is a typical mature plant. Keep the fix-2
    # boost and derive its unit from rock width, with a card-size floor.
    var gs := maxf(rock_width*0.25,width*0.19)
    lock.lock()
    for path: String in ground_paths+scans(sd,kinds):
        if packs.has(path) and packs[path]==null: packs[path]=ResourceLoader.load_threaded_get(path)
    lock.unlock()
    if "fern" in kinds or "fronds" in kinds: ferns(root,sd,gs)
    if "flowers" in kinds: flowers(root,sd,gs)
    if "fungi" in kinds or "mushrooms" in kinds: fungi(root,sd,gs)
    if "moss" in kinds or "lichen" in kinds:
        moss=Moss.new()
        moss.grow(root,sd,sites,rock_width,kinds,clampi((194000-triangles-body_tris)/9000,1,6))
        if "moss" in kinds: counts.moss=moss.patches
        if "lichen" in kinds: counts.lichen=moss.lichens
        for tip: Array in moss.tips:
            tip[3]+=obstacles.size()
            tips.append(tip)
        obstacles.append_array(moss.obstacles)
