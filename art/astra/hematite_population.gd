## Full population check. No scene tree or readback in the worker.
## --headless --path godot -s <absolute>/hematite_population.gd -- 1 2000 [special]
extends SceneTree

const Stone := preload("res://scripts/astra/hematite.gd")
const Roll := preload("res://scripts/astra/hematite_plan.gd")

var failures := 0
var peak := 0
var slow := 0
var peak_id := 0
var slow_id := 0
var sampled := 0
var rocks := {}
var marks := {}
var min_grains := 9999
var min_buds := 9999
var elapsed := 0
var overhead := 0

func _init() -> void:
    _run.call_deferred()

func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var start := int(args[0]) if args.size() else 1
    var last := int(args[1]) if args.size()>1 else 2000
    var mode := args[2] if args.size()>2 else ""
    for sd in range(start,last+1):
        var plan := Roll.new(sd)
        if mode=="special" and not plan.badges.has("druzy") and not plan.badges.has("sprout"): continue
        if mode=="sprout" and not plan.badges.has("sprout"): continue
        var tick := Time.get_ticks_usec()
        var piece := Stone.build(sd)
        var ms := roundi((Time.get_ticks_usec()-tick)*0.001)
        sampled+=1
        elapsed+=ms
        if ms>slow:
            slow=ms
            slow_id=sd
        if ms>=1000:
            overhead+=1
            print("SLOW ",sd," ",ms)
        _inspect(piece,sd,plan,ms)
        piece.free()
        if sd%100==0: print("DONE ",sd," failures=",failures," peak=",peak," slow=",slow)
    for k: String in rocks:
        var sum := 0.0
        for value: float in rocks[k]: sum+=value
        print("ROCK ",k," n=",rocks[k].size()," open=",sum/rocks[k].size())
    print("CENSUS ",sampled," ",marks)
    print("RESULT failures=",failures," peak=",peak," on ",peak_id," slow=",slow," on ",slow_id,
            " avg=",elapsed/float(maxi(1,sampled))," over=",overhead," grains>=",min_grains," buds>=",min_buds)
    quit(1 if failures>0 else 0)

func _test(ok: bool, sd: int, note: String) -> void:
    if ok: return
    print("BAD ",sd," ",note)
    failures+=1

func _inspect(n: Node3D, sd: int, plan: Roll, ms: int) -> void:
    var g: Dictionary = n.get_meta("astra_genes")
    var points: Dictionary = n.get_meta("grown")
    var mass: Dictionary = n.get_meta("mass")
    _test(g==Stone.genes(sd),sd,"roll differs")
    _test(points.size()==g.size() and points.has_all(g.keys()),sd,"pins "+str(points.keys())+" vs "+str(g.keys()))
    _test(n.has_meta("palette") and n.has_meta("astra_palette"),sd,"no colour")
    _test(n.get_meta("rock_share")==Stone.rock_share(sd),sd,"rock")
    _test(mass.min>0.0 and mass.span>0.0 and (mass.rock>0.0)==(plan.host>=0),sd,"mass")
    if plan.host>=0:
        rocks.get_or_add(plan.rock.kind,[]).append(n.get_meta("exposed_rock"))
        _test(n.get_node("Breccia").has_meta("base"),sd,"base tag")
    else: _test(n.get_meta("life_area").is_empty(),sd,"bare")
    var tris := 0
    var grains := 0
    var buds := 0
    for part in n.get_children():
        if not part is MeshInstance3D: continue
        var mesh: ArrayMesh = part.mesh
        var size := mesh.surface_get_array_len(0)
        _test(size>0 and size%3==0,sd,"surface")
        tris+=floori(size/3.0)
        if part.has_meta("sprout"): buds+=1
        if part.name=="Druzy": grains=floori(size/72.0)
    _test(tris<200000,sd,"triangle count")
    if tris>peak:
        peak=tris
        peak_id=sd
    for k in g: marks[k]=marks.get(k,0)+1
    for k in points:
        var p: Vector3 = points[k][0][0]
        var dir: Vector3 = points[k][0][1]
        _test(p.is_finite() and dir.is_normalized(),sd,"bad pin "+k)
    if g.has("druzy"):
        min_grains=mini(min_grains,grains)
        if grains<14: print("SPARSE ",sd," ",grains)
    if g.has("sprout"):
        min_buds=mini(min_buds,buds)
        _test(n.get_meta("sprout",false) and buds>0,sd,"empty druse")
        print("BUD ",sd," ",buds," ",ms," ms ",g.keys())
