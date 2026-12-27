## Geometry and repeatability checks. No viewport, no changes to the game.
## --headless --path godot -s <absolute path> -- 1 144 [repeat]
extends SceneTree

const Stone = preload("res://scripts/astra/rhodochrosite.gd")

var issues := 0
var max_tri := 0
var count := 0
var slowest := Vector2i.ZERO
var occupancy := {}
var frequency := {}

func fault(sd: int, what: String) -> void:
    issues += 1
    print("CHECK ",sd,": ",what)

func contained(c: RefCounted, i: int, p: Vector3) -> bool:
    var site: Vector4 = c.sites[i]
    var q: Vector4 = c.spins[i]
    var local := (p-Vector3(site.x,site.y,site.z))/site.w
    var u := Quaternion(q.x,q.y,q.z,q.w)*local
    for j in 8:
        var cut: Vector4 = c.planes[8*i+j]
        var side := u.dot(Vector3(cut.x,cut.y,cut.z))
        if (j<6 and absf(side)>1.002) or (j>=6 and side>cut.w+0.002):
            return false
    return true

# Compare against the actual displaced bed, using the same top-down
# data as contact lighting. Test connected growths by traversal, since
# one overhanging daughter can be completely clear of the host rock.
func attachments(sd: int, gen: RefCounted) -> void:
    var crystals: RefCounted = gen.crystals
    var pts: PackedVector3Array = crystals.glass.positions
    var ids: PackedVector2Array = crystals.glass.coords
    var size: int = crystals.anchors.size()
    var edge := PackedByteArray()
    edge.resize(size*size)
    var planted := PackedByteArray()
    planted.resize(size)
    var min_y := INF
    for p: Vector3 in gen.bed.ore.positions: min_y = minf(min_y,p.y)
    var below := 0.0
    var lowest := PackedFloat32Array()
    lowest.resize(size)
    lowest.fill(INF)
    for k in pts.size():
        var p := pts[k]
        var i := int(ids[k].x)
        below = minf(below,p.y-min_y)
        var bed_y: float = gen.bed.bed_at(p.x,p.z)
        lowest[i] = minf(lowest[i],p.y-bed_y)
        if p.y<=bed_y+0.006: planted[i]=1
    if below< -0.02: fault(sd,"crystal below the host by %.4f" % (-below))
    for k in range(0,pts.size(),3):
        var id := int(ids[k].x)
        if planted[id]: continue
        var center := (pts[k]+pts[k+1]+pts[k+2])/3.0
        if center.y<=gen.bed.bed_at(center.x,center.z)+0.006:
            planted[id]=1
            continue
        for j in size:
            if j==id or edge[id*size+j]: continue
            if contained(crystals,j,pts[k]) or contained(crystals,j,center):
                edge[id*size+j]=1
                edge[j*size+id]=1
    for step in size:
        var changed := false
        for i in size:
            if planted[i]: continue
            for j in size:
                if planted[j] and edge[i*size+j]:
                    planted[i]=1
                    changed=true
                    break
        if not changed: break
    for i in size:
        if not planted[i]:
            fault(sd,"unconfirmed contact %d, gap %.3f" % [i,lowest[i]])

# Resolve each curved crystal in the same canonical coordinates used by
# its optical ray. Use unique nodes of the tessellation for overlap tests.
func curved(sd: int, gen: RefCounted) -> void:
    var g: RefCounted = gen.plates
    var m: RefCounted = g.layers
    var stride := (248 if g.wing else 480)*3
    var total := floori(m.positions.size()/float(stride))
    if m.positions.size()!=stride*total:
        fault(sd,"plate topology")
        return
    var connected := PackedByteArray()
    var matrix := PackedByteArray()
    connected.resize(total)
    matrix.resize(total*total)
    var transforms: Array[Transform3D] = []
    var boxes: Array[AABB] = []
    var dims := PackedVector2Array()
    var points: Array[PackedVector3Array] = []
    for i in total:
        var k := stride*i
        var a := k*4
        var q: PackedFloat32Array = m.rotations
        var p: PackedFloat32Array = m.optical
        var x := Basis(Quaternion(q[a],q[a+1],q[a+2],q[a+3])).scaled(Vector3.ONE*p[a+3])
        var t := Transform3D(x,m.positions[k]-x*Vector3(p[a],p[a+1],p[a+2]))
        transforms.append(t.affine_inverse())
        dims.append(m.coords[k])
        var unique := {}
        var bounds := AABB(m.positions[k],Vector3.ZERO)
        for j in range(k,k+stride):
            var pt: Vector3 = m.positions[j]
            if unique.has(pt): continue
            unique[pt] = true
            bounds = bounds.expand(pt)
            if connected[i]: continue
            if pt.y<gen.bed.bed_at(pt.x,pt.z):
                connected[i]=1
            for b in gen.crystals.anchors.size():
                if contained(gen.crystals,b,pt):
                    connected[i]=1
                    break
        boxes.append(bounds)
        points.append(PackedVector3Array(unique.keys()))
    for i in total:
        for j in total:
            if i==j or matrix[i*total+j] or not boxes[i].intersects(boxes[j]): continue
            for p in points[i]:
                if not boxes[j].has_point(p): continue
                var q := transforms[j]*p
                q.x /= dims[j].x
                if absf(q.y)>=1.0 or absf(q.x)>g.breadth(q.y): continue
                var mid: Vector3 = g.grid(q.x,q.y,0.0,dims[j])
                if absf(mid.z-q.z)<dims[j].y*(1.0-0.18*q.y):
                    matrix[i*total+j]=1
                    matrix[j*total+i]=1
                    break
    for _step in total:
        var changed := false
        for i in total:
            if connected[i]: continue
            for j in total:
                if connected[j] and matrix[i*total+j]:
                    connected[i]=1
                    changed=true
                    break
        if not changed: break
    for i in total:
        if not connected[i]:
            fault(sd,"check plate %d of %d, center %s" % [i,total,boxes[i].get_center()])

func verify(sd: int, again: bool) -> void:
    var gen := Stone.new()
    var start := Time.get_ticks_usec()
    var made := gen.grow(sd)
    var ms := roundi((Time.get_ticks_usec()-start)*0.001)
    if ms>slowest.x: slowest = Vector2i(ms,sd)
    var pins: Dictionary = made.get_meta("grown")
    var names: Dictionary = made.get_meta("astra_genes")
    if made.name!=Stone.TITLE or names.size()>5 or names!=Stone.genes(sd) or pins.size()!=names.size() or not pins.has_all(names.keys()):
        fault(sd,"inconsistent names")
    var total := 0
    var bounds := AABB()
    var has_base := false
    for part in made.get_children():
        if not part is MeshInstance3D: continue
        if part.has_meta("base"): has_base=true
        var shape := part.mesh as ArrayMesh
        var box: AABB = part.transform*shape.get_aabb()
        if not box.is_finite() or not box.has_volume(): fault(sd,"invalid bounds "+str(part.name))
        bounds = bounds.merge(box)
        var size := shape.surface_get_array_len(0)
        if size%3 or size<3: fault(sd,"triangle list "+str(part.name))
        total += floori(size/3.0)
    if total>=200000: fault(sd,"triangle budget")
    max_tri = maxi(max_tri,total)
    for k: String in pins:
        frequency[k] = frequency.get(k,0)+1
        if pins[k].is_empty() or pins[k][0].size()!=2:
            fault(sd,"empty pin "+k)
            continue
        var pair: Array = pins[k][0]
        if not bounds.grow(0.01).has_point(pair[0]) or not pair[1].is_normalized():
            fault(sd,"invalid pin "+k)
    var mass: Dictionary = made.get_meta("mass")
    if mass.units<=0.0 or not is_finite(mass.units): fault(sd,"invalid mass")
    if made.get_meta("rock_share")!=Stone.rock_share(sd): fault(sd,"incorrect rock share")
    if made.get_meta("palette")!=gen.plan.palette: fault(sd,"palette key")
    if names.has("irid") and made.get_meta("irid_area",0.0)<=0: fault(sd,"empty film")
    if names.has("druzy") and gen.late.grains.positions.is_empty(): fault(sd,"missing druzy")
    if names.has("sprout") and not made.has_meta("sprout"): fault(sd,"missing sprout")
    if not made.has_meta("life_geometry"): fault(sd,"missing survey")
    if names.has("floater"):
        if has_base or mass.rock!=0.0 or not made.get_meta("life_area").is_empty():
            fault(sd,"floater with rock")
    else:
        attachments(sd,gen)
        if not has_base or mass.rock<=0.0: fault(sd,"missing host")
        var kind: String = gen.plan.share.kind
        var entry: Array = occupancy.get_or_add(kind,[0,0,0,0,0])
        entry[0] += 1
        entry[1] += made.get_meta("life_spots").size()
        if made.get_meta("life_spots").is_empty(): entry[2] += 1
        var data: PackedFloat32Array = gen.bed.chart.data
        for j in range(0,data.size(),4):
            if data[j]< -1.32: continue
            entry[3] += 1
            if data[j+3]>2.5 and data[j+1]<=data[j]+0.001: entry[4] += 1
    if gen.plates and not gen.plates.wing: curved(sd,gen)
    if gen.plan.quartz and not names.has("rhodo_quartz"): fault(sd,"missing quartz")
    if again:
        var duplicate := Stone.new()
        var copy := duplicate.grow(sd)
        if gen.bed.ore.positions!=duplicate.bed.ore.positions or gen.crystals.glass.positions!=duplicate.crystals.glass.positions:
            fault(sd,"non-repeatable matrix or crystal")
        if gen.druse.grains.positions!=duplicate.druse.grains.positions or gen.bed.chart.data!=duplicate.bed.chart.data:
            fault(sd,"non-repeatable contact")
        if gen.plates and (gen.plates.layers.positions!=duplicate.plates.layers.positions or gen.plates.samples!=duplicate.plates.samples):
            fault(sd,"non-repeatable plates")
        if gen.slice and gen.slice.rock.positions!=duplicate.slice.rock.positions:
            fault(sd,"non-repeatable polish")
        for key in ["mass","astra_genes","grown","glow"]:
            if made.get_meta(key)!=copy.get_meta(key): fault(sd,"non-repeatable "+key)
        copy.free()
    made.free()
    count += 1

# Each threshold must change geometry, and the next value inside that
# condition must give the same cut. Use actual builds, including the
# default with no options, and compare the underlying rock as well.
func check_states(sd: int) -> void:
    var stone := Stone.new()
    var made := stone.grow(sd)
    var base := stone.bed.ore.positions
    var names: Dictionary = made.get_meta("astra_genes")
    var points := stone.crystals.glass.positions
    var mass: float = made.get_meta("mass").min
    var level := 0
    var values := [mass]
    made.free()
    for n: int in [100,88,87,70,69,50,49,0]:
        var g := Stone.new()
        var item := g.grow(sd,{integ=n})
        var state := 0 if n>=88 else (1 if n>=70 else (2 if n>=50 else 3))
        if base!=g.bed.ore.positions or names!=item.get_meta("astra_genes"):
            fault(sd,"condition rerolled the stone")
        var solid: float = item.get_meta("mass").min
        if state==level:
            if solid!=mass or points!=g.crystals.glass.positions: fault(sd,"condition drift at %d" % n)
        else:
            if points==g.crystals.glass.positions: fault(sd,"no damage at %d" % n)
            if solid>=mass: fault(sd,"mass increased at %d" % n)
            values.append(solid)
        if item.get_meta("grown").size()!=names.size(): fault(sd,"lost pin at %d" % n)
        level = state
        mass = solid
        points = g.crystals.glass.positions
        item.free()
    print("CONDITION ",sd," ",values)

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var started := Time.get_ticks_msec()
    if args.has("conditions"):
        for sd: int in [3,6,8,14,15,21,29,32,42,51,87,94,158]: check_states(sd)
    for sd in range(int(args[0]),int(args[1])+1):
        if args.has("saddle") and not Stone.genes(sd).has("atypical"): continue
        verify(sd,args.has("repeat"))
        if count%100==0: print("PROGRESS ",count," problems ",issues," worst ",slowest," max ",max_tri)
    print("SITES ",occupancy,"\nGENES ",frequency,"\nMAX MS/SEED ",slowest)
    print("RESULT ",count," seeds, ",issues," checks to inspect, peak ",max_tri," triangles, ",
            Time.get_ticks_msec()-started," ms")
    quit(1 if issues else 0)
