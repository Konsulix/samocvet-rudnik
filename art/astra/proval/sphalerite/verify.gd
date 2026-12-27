## Headless mechanical check. Pass "1-48,66,75,154" and optionally
## "edges" (rock), "closed" (all shells) and "replay" (worker build).
## "pins" casts through the drawn triangles from the presentation angle.
## "info" records the dimensions of each find for the specimen sheet.
extends SceneTree

const Generator := preload("res://scripts/astra/sphalerite.gd")
const Grain := preload("res://scripts/astra/sphalerite_grain.gd")
const Host := preload("res://scripts/astra/sphalerite_host.gd")
const Sites := preload("res://scripts/astra/sphalerite_sites.gd")

var checked := 0
var issues := 0
var sd := 0
var count_buds := 0
var count_gems := 0
var count_wires := 0
var peak := 0
var current := 0
var worst := 0
var pin_total := 0
var overlaps := 0
var covered := 0
var options := OS.get_cmdline_user_args()
var grade := 100
var previous: float
var base_mass: float

func _init() -> void:
    _run.call_deferred()

func _check(condition: bool, message: String) -> void:
    if condition: return
    issues+=1
    if issues<75: print("PROBLEM ",sd,"/",grade," ",message)

func _on_rock(g: Grain, host: Host) -> bool:
    if not host: return false
    var c := Vector2(g.center.x,g.center.z)
    if g.gap(host.footing(c))<.0005: return true
    for face in g.crystal.faces:
        for v in face:
            var p := g.world(v*.72)
            var roof := host.footing(Vector2(p.x,p.z))
            if g.gap(roof)<.0005: return true
    return false

func _intersect(a: Grain,b: Grain) -> bool:
    var d := a.center-b.center
    if d.length_squared()<1.e-9: return true
    var ray := d.normalized()
    if a.reach(-ray)+b.reach(ray)>d.length(): return true
    # Cyrus-Beck clipping of every original edge against the other grain.
    for face in a.crystal.faces:
        for i in face.size():
            var p := b.local(a.world(face[i-1]))
            var q := b.local(a.world(face[i]))
            var t := 0.
            var u := 1.
            for plane in b.crystal.planes:
                var da := plane.distance_to(p)
                var db := plane.distance_to(q)
                if da>0. and db>0.:
                    t=2.
                    break
                if da>0.: t=maxf(t,da/(da-db))
                if db>0.: u=minf(u,da/(da-db))
                if t>u: break
            if t<u: return true
    return false

func _joined(g: Generator) -> void:
    var linked: Array[Grain] = []
    var loose: Array[Grain] = []
    for gem in g.gems:
        if _on_rock(gem,g.rock) or (not g.rock and linked.is_empty()):
            linked.append(gem)
        else:
            loose.append(gem)
    var more := true
    while more and not loose.is_empty():
        more=false
        for i in range(loose.size()-1,-1,-1):
            for other in linked:
                var a := loose[i]
                if _intersect(a,other) or _intersect(other,a):
                    linked.append(a)
                    loose.remove_at(i)
                    more=true
                    break
    for a in loose: _check(false,"unattached grain %d" % g.gems.find(a))
    for bud in g.buds:
        var hit := false
        if g.rock:
            var p := g.rock.footing(Vector2(bud.center.x,bud.center.z))
            hit=bud.gap(p)<.0005
        if hit: continue
        for gem in g.gems:
            if gem.gap(bud.center)<.0005:
                hit=true
                break
        _check(hit,"unattached bud "+str(bud.center))
    if g.harp:
        count_wires+=g.harp.anchors.size()>>1
        for j in g.harp.anchors.size():
            _check(g.gems[j%2].gap(g.harp.anchors[j])<.0,"thread "+str(j))

# For each oriented edge in a closed shell, find its exact reverse.
# Intern coordinates first to avoid hashing large arrays of triangles.
func _surface(points: PackedVector3Array,label: String) -> void:
    var ids := {}
    var edges := {}
    for i in range(0,points.size(),3):
        var a := -1
        for j in [2,0,1,2]:
            var p := points[i+j]
            if not ids.has(p): ids[p]=ids.size()
            var b: int=ids[p]
            if a>=0 and a!=b:
                var edge := Vector2i(mini(a,b),maxi(a,b))
                var k: int=edges.get(edge,0)+(1 if b>a else -1)
                if k==0: edges.erase(edge)
                else: edges[edge]=k
            a=b
    _check(edges.is_empty(),"%s open edges %s" % [label,edges.size()])

func _construct(s: int) -> Node3D:
    return Generator.build(s,{integ=grade})

func _labels(g: Generator,a: Node3D) -> void:
    var tested := PackedVector3Array()
    var parts := {}
    var box := AABB()
    for child in a.get_children():
        if not child is MeshInstance3D or child.has_meta("sprout"): continue
        var m: Mesh=child.mesh
        parts[child.name]=child.transform*(m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array)
        var b: AABB=child.transform*m.get_aabb()
        box=b if parts.size()==1 else box.merge(b)
    var width := box.get_longest_axis_size()
    var camera := box.get_center()+Sites.LOOK*width*2.96
    for key in g.pins:
        var anchor: Vector3=g.pins[key][0][0]
        pin_total+=1
        for previous in tested:
            var gap := (anchor-previous).cross(Sites.LOOK).length()/width
            if gap<.066:
                overlaps+=1
                print("CLOSE ",sd," ",key," gap=",gap)
        tested.append(anchor)
        var sight := (camera-anchor).normalized()
        var start := anchor+sight*(.009*width)
        for part in parts:
            var points: PackedVector3Array=parts[part]
            var blocked := false
            for i in range(0,points.size(),3):
                if Geometry3D.ray_intersects_triangle(start,sight,points[i],points[i+1],points[i+2])!=null:
                    blocked=true
                    break
            if blocked:
                covered+=1
                print("HIDDEN ",sd," ",key," by ",part)
                break

func _replay(a: Node3D) -> void:
    var thread := Thread.new()
    var err := thread.start(_construct.bind(sd))
    _check(err==OK,"could not start worker")
    if err!=OK: return
    var b: Node3D=thread.wait_to_finish()
    for key in ["astra_genes","grown","composition","glow","palette","mass","rock_share"]:
        _check(a.get_meta(key)==b.get_meta(key),"repeat "+key)
    _check(a.get_child_count()==b.get_child_count(),"repeat children")
    for child in a.get_children():
        if not child is MeshInstance3D: continue
        var other := b.get_node(NodePath(child.name)) as MeshInstance3D
        _check(child.mesh.surface_get_arrays(0)==other.mesh.surface_get_arrays(0),
                "worker arrays "+str(child.name))
    b.free()

func _one() -> void:
    var g := Generator.new()
    g.condition=grade
    var t := Time.get_ticks_msec()
    var a := g.generate(sd)
    worst=maxi(worst,Time.get_ticks_msec()-t)
    _check(a.name=="Sphalerite","title")
    _check(g.labels.keys()==g.pins.keys() and g.labels.size()<=5,"badges")
    _check(g.labels.has("sprout")==a.has_meta("sprout"),"sprout")
    _check(g.labels.has("druzy")==a.has_node("Druzy"),"druzy")
    _check(g.labels.has("floater")==a.get_meta("life_area").is_empty(),"planting sites")
    var fast := Generator.genes(sd)
    if fast.has("irid"): fast["irid"]="Rainbow film %d%%"%roundi(a.get_meta("irid_area",0.)*100.)
    _check(fast==g.labels,"fast genes")
    _check(g.share==Generator.rock_share(sd) and g.share==a.get_meta("rock_share"),"share")
    _check(a.get_meta("palette")==g.palette,"palette")
    var mass: Dictionary=a.get_meta("mass")
    _check(mass.min>0. and mass.units>0. and mass.span>0. and is_finite(mass.span),"mass")
    _check((mass.rock==0.)==g.labels.has("floater"),"base")
    _check(mass.units<=previous+.00001,"volume increased %.5f -> %.5f"%[previous,mass.units])
    previous=mass.units
    if grade==100: base_mass=mass.rock
    _check(mass.rock==base_mass,"changed rock")
    _check(g.gems.size()<=24,"storage")
    count_gems+=g.gems.size()
    count_buds+=g.buds.size()
    for key in g.pins:
        var entries: Array=g.pins[key]
        _check(not entries.is_empty(),key+" missing pin")
        for entry in entries:
            if entry.size()<2:
                _check(false,key+" empty")
                continue
            _check(entry[0].is_finite() and entry[1].is_normalized(),key+" pin")
    _joined(g)
    current=0
    for child in a.get_children():
        if not child is MeshInstance3D: continue
        var arrays: Array=child.mesh.surface_get_arrays(0)
        var points: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
        _check(child.get_aabb().is_finite(),"bounds")
        current+=points.size()/3
        if options.has("closed") or (options.has("edges") and child.name=="Gangue"):
            _surface(points,child.name)
    _check(current<200000,"triangles")
    if options.has("info"):
        print("FIND ",sd," ",g.labels.values()," main=",g.gems.size()-g.layer_count,
                " terraces=",g.layer_count," buds=",g.buds.size(),
                " strings=",g.harp.anchors.size()/2 if g.harp else 0,
                " rock=",g.rock_kind if g.rock else -1," wear=",g.weather,
                " triangles=",current," integ=",grade," mass=",mass)
    peak=maxi(peak,current)
    if options.has("pins") and not g.pins.values().any(func(v: Array)->bool: return v.is_empty() or v[0].is_empty()):
        _labels(g,a)
    if options.has("replay"): _replay(a)
    a.free()
    checked+=1
    if checked%16==0: print("CHECK ",checked," last=",sd," failures=",issues)

func _run() -> void:
    for arg in options[0].split(","):
        var parts := arg.split("-")
        for s in range(int(parts[0]),int(parts[-1])+1):
            sd=s
            previous=INF
            for level in ([100,80,60,30] if options.has("wear") else [100]):
                grade=level
                _one()
    if options.has("pins"): print("PINS ",pin_total," covered=",covered," close=",overlaps)
    print("CHECKED ",checked," grains=",count_gems," small=",count_buds," strings=",count_wires,
            " peak=",peak," worst=",worst," ms failures=",issues)
    quit(1 if issues else 0)
