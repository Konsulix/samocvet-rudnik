## Run with --headless --path godot -s <absolute path> -- rolls|list|scans|life [species,...]
extends SceneTree

const Skull := preload("res://scripts/astra/skull.gd")
var life: GDScript
const MINE := ["azurite","cuprite","aquamarine","emerald","malachite","chrysocolla","nativecu"]
const TRIO := ["","alligator","mouflon"]
const OLD := "144488d88bfe891ee2f34ce73a686effc0f180cf6efe3caa1ca05e07eee72009"
var errors := 0

func _init() -> void:
    run.call_deferred()

func check(ok: bool, message: String) -> void:
    if ok: return
    errors += 1
    if errors<12: push_error(message)

func rolls(ores: Array) -> void:
    var digest := HashingContext.new()
    digest.start(HashingContext.HASH_SHA256)
    var counts := {}
    var tests := 0
    var ids: Array = ["roll"] + Skull.Scan.IDS
    for sd in range(1,2001):
        for id: String in ids:
            var opts := {} if id=="roll" else {beast=id}
            var layout := {}
            var old := Skull._roll(sd,opts,layout)
            digest.update(var_to_bytes([old,layout]))
            if id=="roll": counts[old.mineral]=counts.get(old.mineral,0)+1
            if ores.is_empty(): continue
            opts.mineral="garnet"
            var expected := Skull.genes(sd,opts)
            for ore: String in ores:
                opts.mineral=ore
                expected.mineral=ore
                check(Skull.genes(sd,opts)==expected,"Unexpected genes %s %s %d" % [ore,id,sd])
                tests+=1
    var result := digest.finish().hex_encode()
    print("CENSUS ",counts," new comparisons ",tests," old digest ",result)
    if OLD!="": check(result==OLD,"Original roll changed")

func list_finds() -> void:
    for sd in range(1,2001):
        var l := {}
        var g := Skull._roll(sd,{beast=""},l)
        var a := Skull.genes(sd,{beast="alligator"})
        var old := Skull.genes(sd)
        print("FIND ",sd," ",l.form," ",int(l.iris)," ",int(l.crystal_teeth)," ",int(a.maw),
            " ",g.integ," ",a.skin," ",snappedf(a.get("skin_k",a.get("feather_k",0)),.01)," ",
            a.get("feather_pal",-1)," ",g.show," ",int(a.pulse or a.tide)," ",old.mineral," ",
            old.beast if old.beast!="" else "human"," ",",".join(life.roll(sd)))

func faces(obj: Node) -> int:
    var count := 0
    for part in obj.find_children("*","GeometryInstance3D",true,false):
        var mesh: Mesh
        var n := 1
        if part is MeshInstance3D: mesh=part.mesh
        elif part is MultiMeshInstance3D and part.multimesh:
            mesh=part.multimesh.mesh
            n=part.multimesh.instance_count
        if mesh==null: continue
        if not mesh is ArrayMesh:
            count+=mesh.get_faces().size()/3*n
            continue
        for j in mesh.get_surface_count():
            var index: int = mesh.surface_get_array_index_len(j)
            count+=n*((index if index else mesh.surface_get_array_len(j))/3)
    return count

func measure(ore: String, id: String, sd: int, force: bool) -> void:
    var label := "%s %s %d" % [ore, "human" if id=="" else id, sd]
    var opts := {beast=id,mineral=ore}
    var start := Time.get_ticks_usec()
    var obj := Skull.build(sd,opts)
    var build := Time.get_ticks_usec()-start
    var chips: Dictionary = obj.get_meta("astra_genes")
    var grown: Dictionary = obj.get_meta("grown")
    var g := Skull.genes(sd,opts)
    check(g==obj.get_meta("skull_genes") and g.mineral==ore,label+" skull_genes")
    var expected := ["mineral"]
    if g.skin!="bone": expected.append("skin")
    if g.get("feather_k",0.0)>=0.75: expected.append("feather_k")
    for k in ["pulse","tide","maw"]:
        if g[k]: expected.append(k)
    check(chips.keys()==expected and grown.size()==expected.size(),label+" chips "+str(chips))
    for k in expected:
        check(grown.has(k) and not grown[k].is_empty() and grown[k][0].size()==2 and grown[k][0][0].is_finite(),label+" "+k)
    check(obj.get_meta("mass").quartz_volume>0.0 and obj.has_meta("palette"),label+" ore")
    var base := faces(obj)
    start=Time.get_ticks_usec()
    if force: life.grow(obj,sd)
    else: life.grow_rolled(obj,sd)
    var took := (Time.get_ticks_usec()-start+build)*0.001
    var total := faces(obj)
    print("COST ",label," ",snappedf(build*0.001,0.01)," ",snappedf(took,0.01)," ",base," ",total,
        " ",g.show," ",g.skin," ",obj.get_meta("palette","?")," ",chips.keys())
    check(total<200000 and took<1000.0,label+" budget")
    obj.free()

func run() -> void:
    life=load("res://scripts/astra/our_life.gd")
    var args := OS.get_cmdline_user_args()
    var ores := Array(args[1].split(",")) if args.size()>1 else MINE
    match args[0]:
        "baseline": rolls([])
        "rolls": rolls(ores)
        "list": list_finds()
        "life","scans","force":
            life.kinds=life.ROLL.keys()
            for ore: String in ores:
                for id: String in (TRIO if args[0]=="life" else Skull.Scan.IDS):
                    for sd in (range(1,13) if args[0]=="life" else [13,28]):
                        measure(ore,id,sd,args[0]=="force")
    print("CHECK ",args[0]," errors ",errors)
    quit(1 if errors else 0)
