## Headless inspection of assembled specimens. Use a seed list or range
## after --. "repeat" compares a fresh worker build to the first one.
extends SceneTree

const Sulphur := preload("res://scripts/astra/sulphur.gd")
const Growth := preload("res://scripts/astra/sulphur_growth.gd")
const Habit := preload("res://scripts/astra/sulphur_habit.gd")

var failures := 0
var max_faces := 0
var max_gems := 0
var features := {}
var detached := 0
var underside := 0
var bad_pins := 0
var minimum := 1.0

func _init() -> void:
    run.call_deferred()

func problem(sd: int, text: String) -> void:
    print("FAULT ",sd," ",text)
    failures += 1

func rim_contact(g: Growth, gem: Habit, sd: int, id: int) -> bool:
    var bed := g.bed
    var foot := -10.0
    var touching := false
    var scale := bed.MAP/bed.width
    for face in gem.faces:
        for pt in face:
            var v := gem.point(pt)
            var xy := Vector2(v.x,v.z)
            if bed.height(xy)< -2.0: continue
            var uv := Vector2i((xy*scale+Vector2.ONE*bed.MAP*0.5).floor())
            var col := bed.profile.get_pixelv(uv)
            if v.y<=col.r+0.006 and v.y>=col.g: touching=true
            if (xy/Vector2(bed.size.x,bed.size.z)).length()<0.79 and col.r-col.g>0.122:
                foot = maxf(foot,col.g-v.y)
    if foot>0.015:
        print("BELOW ",sd," #",id," depth ",foot," at ",gem.at," r ",gem.radius,
                " contact ",gem.first_touch(bed)," need ",gem.foot)
        underside+=1
    if touching: return true
    # A small crystal can cross a face without putting a corner inside.
    var origin := Vector2(gem.at.x,gem.at.z)
    for i in 12:
        var xy := origin+Vector2.RIGHT.rotated(0.73*i)*(i*0.083*gem.radius)
        var h := bed.height(xy)
        if h< -2.0: continue
        var local := (Vector3(xy.x,h,xy.y)-gem.at)*gem.frame/gem.radius
        var inside := true
        for q in gem.cuts:
            if q.dot(local)>1.0:
                inside = false
                break
        if inside: return true
    return false

# Oblique crystals can share an end well away from the segment between
# their centres. Clip real faces in the neighbour's coordinate system.
func overlap(a: Habit, b: Habit) -> bool:
    var d := b.at-a.at
    if d.length_squared()>4.84*(a.radius+b.radius)*(a.radius+b.radius): return false
    if d.is_zero_approx(): return true
    var p: Vector3 = a.surface(d)[0]
    var q: Vector3 = b.surface(-d)[0]
    if (p-q).dot(d)>=0.0: return true
    var axis := d.normalized()
    var reach := -INF
    var first := INF
    for face in a.faces:
        for pt in face: reach = maxf(reach,axis.dot(a.point(pt)))
    for face in b.faces:
        for pt in face: first = minf(first,axis.dot(b.point(pt)))
    if first>reach: return false
    for face in a.faces:
        var polygon := PackedVector3Array()
        for pt in face: polygon.append((a.point(pt)-b.at)*b.frame/b.radius)
        for plane in b.cuts:
            polygon = Habit.clip(polygon,plane)
            if polygon.is_empty(): break
        if not polygon.is_empty(): return true
    return false

# Recover the buried joints from the axes of successive crystals. Count
# signed piercings of the first crown's spanning disk by the second one.
func check_link(g: Growth, sd: int) -> void:
    var joint := PackedVector3Array()
    var center := Vector3.ZERO
    for k in [0,8]:
        for i in 8:
            var a := g.crystals[k+i]
            var b := g.crystals[k+(i+1)%8]
            if not overlap(a,b): problem(sd,"open crown at "+str(k+i))
            var normal := a.frame.y.cross(b.frame.y)
            var t := (b.at-a.at).cross(b.frame.y).dot(normal)/normal.length_squared()
            var p := a.at+a.frame.y*t
            joint.append(p)
            if k==0: center += p*0.125
    var crossings := 0
    for i in 8:
        var a := joint[i]
        var b := joint[(i+1)%8]
        for j in 8:
            if overlap(g.crystals[i],g.crystals[8+j]):
                problem(sd,"fused crowns at "+str(i)+", "+str(j))
            var p := joint[j+8]
            var q := joint[(j+1)%8+8]
            if Geometry3D.segment_intersects_triangle(p,q,center,a,b)!=null:
                crossings += int(signf((q-p).dot((a-center).cross(b-center))))
    if absi(crossings)!=1: problem(sd,"unlinked crowns")

func connected(g: Growth, sd: int) -> void:
    var linked := {}
    if g.form==Growth.Form.CATENA: check_link(g,sd)
    for i in g.crystals.size():
        if g.form==Growth.Form.FLOATER:
            if i==0: linked[i]=true
        elif g.form==Growth.Form.STILLFALL and i<9:
            linked[i]=true
        elif rim_contact(g,g.crystals[i],sd,i):
            linked[i]=true
    var changed := true
    while changed:
        changed = false
        for i in g.crystals.size():
            if linked.has(i): continue
            var a := g.crystals[i]
            for j in g.crystals.size():
                if not linked.has(j): continue
                var b := g.crystals[j]
                if overlap(a,b):
                    linked[i]=true
                    changed = true
                    break
    if linked.size()!=g.crystals.size():
        var ids := []
        for i in g.crystals.size():
            if not linked.has(i):
                ids.append(i)
                var gem := g.crystals[i]
                if not g.bed: continue
                var point := Vector2(gem.at.x,gem.at.z)
                print("INSPECT ",sd," #",i," at ",gem.at," radius ",gem.radius,
                    " top ",gem.highest()," first touch ",gem.first_touch(g.bed),
                    " local surface ",g.bed.height(point))
        print("SUPPORT ",sd," ",ids)
        detached+=1

func check_pins(g: Growth, sd: int, glass: Growth.Bed.Batch) -> void:
    if g.anchors.size()!=g.badges.size() or g.badges.size()>5: problem(sd,"labels")
    var direction := Vector3(0,0.2,1).normalized()
    for key in g.badges:
        features[key]=features.get(key,0)+1
        if not g.anchors.has(key):
            problem(sd,"no pin for "+key)
            continue
        var site: Array = g.anchors[key][0]
        var p: Vector3 = site[0]
        var n: Vector3 = site[1]
        if not p.is_finite() or not n.is_normalized(): problem(sd,"bad pin "+key)
        var hidden := false
        for i in range(0,glass.positions.size(),3):
            var intersection = Geometry3D.ray_intersects_triangle(p+0.007*direction,direction,
                    glass.positions[i],glass.positions[i+1],glass.positions[i+2])
            if intersection!=null:
                hidden = true
                break
        if hidden:
            print("PIN ",sd," ",key," occluded at front")
            bad_pins+=1

# Test the top outcrop in its own coordinates first. In the assembled
# frame only the two load-bearing points should touch one another.
func check_poise(builder: Sulphur, sd: int) -> void:
    var upper := builder.cap
    var lower := builder.growth
    connected(upper,sd)
    if upper.crystals.size()>48: problem(sd,"upper uniform capacity")
    for a in upper.crystals:
        var old := Transform3D(a.frame,a.at)
        var placed := builder.joint*old
        a.frame = placed.basis
        a.at = placed.origin
        for b in lower.crystals:
            var bearing := a==upper.hero and b==lower.hero
            if overlap(a,b)!=bearing:
                problem(sd,"lost fulcrum" if bearing else "secondary contact")
        for key in lower.anchors:
            var view := Vector3(0,0.2,1).normalized()
            var start: Vector3 = lower.anchors[key][0][0]+0.007*view
            if a.blocks(start,view): problem(sd,"cap over "+key)
        a.frame = old.basis
        a.at = old.origin

func check_melt(builder: Sulphur, sd: int) -> void:
    var melt := builder.melt
    var seams := {}
    var edges := {}
    var joined := PackedInt32Array()
    for i in melt.points.size(): joined.append(i)
    for i in range(0,melt.indices.size(),3):
        for k in 3:
            var a := melt.indices[i+k]
            var b := melt.indices[i+(k+1)%3]
            if a==b: problem(sd,"coincident indices")
            var key := Vector2i(mini(a,b),maxi(a,b))
            seams[key] = seams.get(key,0)+(1 if a<b else -1)
            edges[key] = edges.get(key,0)+1
            while joined[a]!=a: a = joined[a]
            while joined[b]!=b: b = joined[b]
            joined[maxi(a,b)] = mini(a,b)
    if seams.values().any(func(v: int) -> bool: return v!=0):
        problem(sd,"open melt")
    if edges.values().any(func(v: int) -> bool: return v!=2):
        problem(sd,"non-manifold rim")
    for i in melt.points.size():
        if i>0 and joined[i]==i:
            problem(sd,"detached melt")
            break
        if not melt.points[i].is_finite() or not melt.normals[i].is_normalized():
            problem(sd,"bad melt vertex")
            break
    for k in 2:
        var gem := builder.growth.crystals[k]
        var wet := false
        for p in melt.points:
            var q := (p-gem.at)*gem.frame/gem.radius
            if gem.cuts[gem.plane_count].dot(q)>0.97: continue
            var inside := true
            for cut in gem.cuts:
                if cut.dot(q)>1.0:
                    inside = false
                    break
            if inside:
                wet = true
                break
        if not wet: problem(sd,"dry cleft")

func check(builder: Sulphur, root_node: Node3D, sd: int) -> void:
    var g := builder.growth
    if root_node.name!=Sulphur.TITLE: problem(sd,"title")
    var total := 0
    for child in root_node.get_children():
        if child.name=="GrowthLight": continue
        if not child is MeshInstance3D:
            problem(sd,"unexpected node")
            continue
        var mesh: ArrayMesh = child.mesh
        if not mesh.get_aabb().is_finite(): problem(sd,"bounds")
        if mesh.surface_get_material(0)==null: problem(sd,"material")
        var vertices := mesh.surface_get_array_index_len(0)
        if vertices<=0: vertices = mesh.surface_get_array_len(0)
        if vertices%3!=0 or vertices<=0: problem(sd,"mesh count")
        total+=int(vertices/3.0)
    if total>=200000: problem(sd,"triangle limit")
    max_faces=maxi(max_faces,total)
    max_gems=maxi(max_gems,g.crystals.size())
    if g.crystals.size()>48: problem(sd,"uniform capacity")
    if g.hopper:
        var opening := g.hero.aperture
        minimum=minf(minimum,minf(opening.z,opening.w))
        if opening.z<=0.01 or opening.w<=0.01: problem(sd,"negative step radius")
    check_pins(g,sd,builder.brass)
    connected(g,sd)
    if g.form==Growth.Form.POISE: check_poise(builder,sd)
    if g.form==Growth.Form.DUCTILE: check_melt(builder,sd)
    print("SPEC ",sd," ",g.crystals.size()," ",total," ",g.badges.keys())

func signature(node: Node3D) -> Array:
    var result := [node.get_meta("grown"),node.get_meta("astra_genes"),node.get_meta("glow")]
    for part in node.get_children():
        if not part is MeshInstance3D: continue
        var mesh: ArrayMesh = part.mesh
        result.append(part.transform)
        result.append(hash(mesh.surface_get_arrays(0)))
        var mat: ShaderMaterial = mesh.surface_get_material(0)
        for key in ["habit","trims","inclusions","centers","scars","aperture","neighbours",
                "pit_drift","offset_uv","axes","path_frame","cycle","terrace_widths","terrace_floors",
                "melt_grid","bubbles","count"]:
            result.append(hash(mat.get_shader_parameter(key)))
    return result

func run() -> void:
    var args := OS.get_cmdline_user_args()
    if args.is_empty():
        print("Supply comma-separated seeds or an inclusive range.")
        quit(2)
        return
    var seeds := PackedInt64Array()
    for token in args[0].split(","):
        if token.contains(".."):
            for sd in range(int(token.get_slice("..",0)),int(token.get_slice("..",1))+1):
                seeds.append(sd)
        else:
            seeds.append(int(token))
    for sd in seeds:
        var builder := Sulphur.new()
        var node := builder._make(sd)
        check(builder,node,sd)
        if args.has("repeat"):
            var worker := Thread.new()
            var status := worker.start(Sulphur.build.bind(sd))
            if status!=OK: problem(sd,"no worker")
            var again: Node3D = worker.wait_to_finish()
            if signature(again)!=signature(node): problem(sd,"nonrepeatable")
            again.free()
        node.free()
    print("SULPHUR CHECK ",seeds.size()," max triangles ",max_faces," max large ",max_gems,
            " failures ",failures," inspect support ",detached," below ",underside," obscured pins ",bad_pins,
            " min hopper ",minimum," worker ",args.has("repeat"))
    print("SULPHUR GENES ",features)
    quit(1 if failures+detached+underside+bad_pins>0 else 0)
