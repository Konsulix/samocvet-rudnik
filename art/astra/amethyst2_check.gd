## Run headless, passing an absolute path to this script. No game code needed.
extends SceneTree

const CARDS := [727,133,55,143,593,120]
const EXTRA_GENES := [156,103,29,110]
const Species := preload("res://scripts/astra/amethyst2.gd")
const Point := preload("res://scripts/astra/amethyst2_point.gd")
const Batch := preload("res://scripts/astra/batch.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
    if ok: return
    failures += 1
    if failures<12: printerr("CHECK ",message)

func planes() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 52843
    var worst := 0.0
    var scars := 0
    for i in 200:
        var size := rng.randf_range(0.048,0.44)
        var gem := Point.new(Vector3.ZERO,Vector3.UP,size,size*rng.randf_range(2.42,8.0),
                0,rng.randf(),rng,i%2==1)
        scars += gem.chips.size()
        var batch := Batch.new()
        gem.draw(batch,0)
        var maximum := -INF
        for p in gem.polygons:
            for v in p:
                for k in 6:
                    var side: float = Point.SIDES[k].dot(v)
                    var limit := gem.high+gem.delay*(k%2)
                    maximum = maxf(maximum,maxf(side-Point.A,v.y+Point.K*side-limit))
                    if gem.double_tip:
                        maximum = maxf(maximum,Point.K*side-v.y-gem.delay*(1-k%2))
                for cut in gem.chips:
                    maximum = maxf(maximum,cut.dot(Vector4(v.x,v.y,v.z,-1.0)))
        worst = maxf(worst,maximum)
        check(maximum<0.00002,"point %d escapes its optical hull by %.8f"%[i,maximum])
        check(batch.volume()>0.0, "empty point %d"%i)
        for j in range(0,batch.positions.size(),3):
            var a := batch.positions[j]
            var b := batch.positions[j+1]
            var c := batch.positions[j+2]
            check(batch.normals[j].is_normalized() and (c-a).cross(b-a).dot(batch.normals[j])>0.0,
                    "bad winding point %d, vertex %d"%[i,j])
    print("HULLS 200, cuts ",scars,", worst overshoot ",worst)

func census() -> void:
    var counts := {}
    for i in range(1,4097):
        var v := Species.recipe(i)
        var traits := [v.form,v.share.kind,v.rock,v.zone if v.zone!="" else "plain"]
        if v.stepped: traits.append("cathedral")
        if "companion" in v and v.companion!="": traits.append(v.companion)
        for key in traits: counts[key] = counts.get(key,0)+1
        if i<=96: print("SEED ",i," ",traits," hue %.2f wear %.2f density %.2f"%[v.hue,v.age,v.shade])
    print("CENSUS 4096 ",counts)

func collider(vertices: PackedVector3Array) -> TriangleMesh:
    var mesh := TriangleMesh.new()
    mesh.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*16.0)*vertices)
    return mesh

func open_fraction(stone: Species, rock: TriangleMesh, growth: TriangleMesh) -> float:
    var hits := 0
    var open := 0
    var bed := stone.bed
    for j in 35:
        for i in 35:
            var xz := (Vector2(i+0.5,j+0.5)/35.0-Vector2.ONE*0.5)*bed.area
            var p := bed.basis*Vector3(xz.x,0,xz.y)
            var a := (p+bed.basis.y*4.0)*16.0
            var b := (p-bed.basis.y*2.0)*16.0
            if bed is Species.Arc:
                # A cut ring grows inward. Cast from the void outwards,
                # along the radius of each point on its unrolled ribbon.
                var angle := xz.x+PI+Species.Arc.GAP
                var q: Vector2 = Vector2.from_angle(angle)*bed.ellipse
                a = Vector3(0,0,xz.y)*16.0
                b = Vector3(2.2*q.x,2.2*q.y,xz.y)*16.0
            var hit := rock.intersect_segment(a,b)
            if hit.is_empty(): continue
            hits += 1
            if growth.intersect_segment(a,hit.position).is_empty(): open += 1
    return float(open)/maxi(1,hits)

# A doubly terminated point does not need its own contact with the rock.
# Its edges must instead penetrate the actual solid of a parent crystal.
func joined(a: Point, b: Point) -> bool:
    var faces := PackedVector3Array()
    for poly in b.polygons:
        for i in range(2,poly.size()):
            faces.append(b.world(poly[0]))
            faces.append(b.world(poly[i-1]))
            faces.append(b.world(poly[i]))
    var solid := collider(faces)
    for poly in a.polygons:
        for i in poly.size():
            var p := a.world(poly[i-1])
            var q := a.world(poly[i])
            if not solid.intersect_segment(16*p,16*q).is_empty(): return true
    return false

func connected(stone: Species, seed_v: int) -> void:
    var lead := stone.points[0]
    var support := stone.points[1]
    if lead.double_tip:
        check(joined(support,lead) or joined(lead,support),"missing support %d"%seed_v)
        if stone.recipe_v.form=="bridge":
            var other := stone.points[2]
            check(joined(other,lead) or joined(lead,other),"missing second support %d"%seed_v)
    for gem in stone.points:
        if gem.purpose=="step":
            check(joined(gem,lead) or joined(lead,gem),"free step %d"%seed_v)
        if gem.purpose=="bud":
            check(joined(gem,support) or joined(gem,lead),"free bud %d"%seed_v)

func inspect(stone: Species, root: Node3D, seed_v: int) -> void:
    var genes: Dictionary = root.get_meta("astra_genes")
    var grown: Dictionary = root.get_meta("grown")
    var share := Species.rock_share(seed_v)
    check(root.get_meta("rock_share")==share,"share mismatch %d"%seed_v)
    check(root.get_meta("rock_kind")==stone.recipe_v.rock,"rock_kind mismatch %d"%seed_v)
    check(root.get_meta("composition")==stone.recipe_v.form,"form mismatch %d"%seed_v)
    check(root.get_meta("kind")==("geode" if stone.bed.geode else "cluster"),"bad kind %d"%seed_v)
    check(genes.size()==grown.size() and genes.size()<=5,"callouts %d %s %s"%[seed_v,genes,grown])
    var bed := stone.bed
    var crystal := stone.quartz.positions.duplicate()
    if stone.guest: crystal.append_array(stone.guest.data.positions)
    var growth := collider(crystal)
    var rock := collider(bed.mesh.positions)
    var faces := (crystal.size()+bed.mesh.positions.size())/3
    check(faces<=200000,"too many triangles %d"%seed_v)
    var normals := bed.mesh.normals.duplicate()
    normals.append_array(stone.quartz.normals)
    if stone.guest: normals.append_array(stone.guest.data.normals)
    for n in normals:
        if not n.is_finite() or not n.is_normalized():
            check(false,"bad normal in %d "%seed_v+str(n))
            break
    for key in genes:
        if not grown.has(key): continue
        var position: Vector3 = grown[key][0][0]
        var normal: Vector3 = grown[key][0][1]
        var start := (position+Species.EYE*0.0007)*16.0
        var finish := (position+Species.EYE*5.0)*16.0
        check(position.is_finite() and normal.is_normalized() and normal.dot(Species.EYE)>0.0,"bad pin %d "%seed_v+key)
        check(growth.intersect_segment(start,finish).is_empty() and rock.intersect_segment(start,finish).is_empty(),
                "hidden pin %d "%seed_v+key)
        var toward := start-Species.EYE*0.032
        check(not growth.intersect_segment(start,toward).is_empty(),"pin off crystal %d "%seed_v+key)
    connected(stone,seed_v)
    var free := open_fraction(stone,rock,growth)
    var ungrounded := 0
    var breaks := 0
    if bed.geode and stone.guest:
        var teeth := stone.guest.data.positions
        for j in range(0,teeth.size(),3):
            for k in 3:
                var a := teeth[j+k]
                var b := teeth[j+(k+1)%3]
                if not bed.outer_wall.intersect_segment(16*a,16*b).is_empty():
                    breaks += 1
    for gem in stone.points:
        if gem.double_tip or gem.purpose=="step": continue
        var a := gem.foot
        var b := gem.tip()
        if bed.geode:
            for v: Vector3 in Point.CORNERS:
                var corner := a+gem.axes*v*gem.radius
                if not bed.outer_wall.intersect_segment(16*corner,16*b).is_empty():
                    breaks += 1
                    break
        if not rock.intersect_segment(16*a,16*b).is_empty(): continue
        var gap := true
        for direction: Vector3 in Point.CORNERS:
            var shift := gem.axes*direction*gem.radius*0.84
            if not rock.intersect_segment(16*(a+shift),16*(b+shift-gem.axes.y*gem.radius)).is_empty():
                gap = false
                break
        if gap:
            ungrounded += 1
            print("GAP ",seed_v," ",gem.purpose," ",gem.radius," ",a," ",b)
    check(breaks==0,"back wall breached %d (%d)"%[seed_v,breaks])
    check(ungrounded==0,"missing contacts %d"%seed_v)
    print("SAMPLE ",seed_v," ",stone.recipe_v.form," ",share.kind," ",free," ",faces," ",ungrounded," ",genes.keys())

func audit(first: int, last: int) -> void:
    for i in range(first,last+1):
        var species := Species.new()
        var root := species._grow(i)
        inspect(species,root,i)
        root.free()

# Check both sheets against the active catalogue of labels,
# silhouettes, rock types and sizes.
func collection() -> void:
    var badges := {}
    var forms := {}
    var hosts := {}
    var shares := {}
    for i in CARDS+EXTRA_GENES:
        var specimen := Species.new()
        var node := specimen._grow(i)
        inspect(specimen,node,i)
        var traits: Dictionary = node.get_meta("astra_genes")
        for key in traits: badges[key] = traits[key]
        forms[node.get_meta("composition")] = true
        hosts[node.get_meta("rock_kind")] = true
        shares[node.get_meta("rock_share").kind] = true
        node.free()
    var expected := Species.BADGES.duplicate()
    if not Species.ENABLE_COMPANIONS:
        expected.erase("barite")
        expected.erase("calcite")
    check(badges==expected,"unexpected badge set "+str(badges))
    check(forms.size()==6 and forms.has("spire"),"missing forms "+str(forms))
    check(hosts.size()==3 and hosts.has("quartzite"),"missing stone "+str(hosts))
    check(shares.size()==3,"missing share "+str(shares))
    print("COLLECTION ",forms.keys()," ",hosts.keys()," ",shares.keys()," ",badges.values())

func compare(a: Node3D, b: Node3D, seed_v: int) -> void:
    check(a.get_child_count()==b.get_child_count(),"node count %d"%seed_v)
    for key in ["rock_kind","rock_share","kind","composition","glow","grown","astra_genes"]:
        check(a.get_meta(key)==b.get_meta(key),"changed %s %d"%[key,seed_v])
    for j in a.get_child_count():
        var ma: Mesh = a.get_child(j).mesh
        var mb: Mesh = b.get_child(j).mesh
        check(ma.surface_get_arrays(0)==mb.surface_get_arrays(0),"changed mesh %d / %d"%[seed_v,j])
    a.free()
    b.free()
    print("REPEAT ",seed_v)

# Run this stress test with the actual Mobile renderer.
# Compare two independent worker builds while the main thread services
# rendering requests. The nodes are never added to a SceneTree.
func paired(seed_v: int) -> void:
    var first := Thread.new()
    var second := Thread.new()
    if first.start(Species.build.bind(seed_v))!=OK:
        check(false,"cannot start first worker")
        return
    var started := second.start(Species.build.bind(seed_v))==OK
    while first.is_alive() or second.is_alive():
        await process_frame
    var a: Node3D = first.wait_to_finish()
    if not started:
        a.free()
        check(false,"cannot start second worker")
        return
    var b: Node3D = second.wait_to_finish()
    compare(a,b,seed_v)

func repeats(workers: bool) -> void:
    for i in CARDS+[14,7,13,17,33,117,0,-1]:
        if workers: await paired(i)
        else: compare(Species.build(i),Species.build(i),i)

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    if args.has("collection"):
        collection()
    elif args.has("sample"):
        for i in args[1].split(","):
            audit(int(i),int(i))
    elif args.has("audit"):
        audit(int(args[1]),int(args[2]))
    elif args.has("repeat") or args.has("workers"):
        await repeats(args.has("workers"))
    elif args.has("census"):
        census()
    else:
        planes()
    print("FAILURES ",failures)
    quit(1 if failures>0 else 0)
