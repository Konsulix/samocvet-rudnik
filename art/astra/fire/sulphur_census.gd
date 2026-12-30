## --headless --path godot -s <absolute path> -- [build] [first] [last]
## Recipes are independent of graphics and the optional life overlay.
extends SceneTree
const Sulphur := preload("res://scripts/astra/sulphur.gd")
const Growth := preload("res://scripts/astra/sulphur_growth.gd")

var errors := 0
var peak := 0
var slow := 0
var total := 0

func fault(sd: int, what: String) -> void:
    print("FAULT ",sd," ",what)
    errors+=1

func verify(sd: int, genes: Dictionary) -> void:
    var start := Time.get_ticks_usec()
    var model := Sulphur.build(sd)
    var ms := Time.get_ticks_usec()-start
    var g: Dictionary = model.get_meta("astra_genes")
    var points: Dictionary = model.get_meta("grown")
    var mass: Dictionary = model.get_meta("mass")
    var share: Dictionary = model.get_meta("rock_share")
    if share!=Sulphur.rock_share(sd): fault(sd,"rock share")
    if g.size()!=genes.size() or g.size()!=points.size() or g.size()>5: fault(sd,"keys")
    for k: String in genes:
        if not g.get(k,"").begins_with(genes[k]): fault(sd,"missing "+k)
        if points.get(k,[]).is_empty():
            fault(sd,"pin "+k)
            continue
        var pin: Array = points[k][0]
        if not pin[0].is_finite() or not pin[1].is_normalized(): fault(sd,"invalid "+k)
    if g.has("irid"):
        var area: float = model.get_meta("irid_area",0.0)
        if area<=0.0 or area>1.0 or g.irid!="Rainbow film %d%%"%roundi(100*area): fault(sd,"film")
    if g.has("sprout")!=model.has_meta("sprout"): fault(sd,"sprout")
    if mass.units<=0 or not is_equal_approx(mass.min,mass.units*2.07) or mass.span<=0: fault(sd,"mass")
    var tris := 0
    var rocks := 0
    for part in model.get_children():
        if not part is MeshInstance3D: continue
        if part.has_meta("base"): rocks+=1
        var mesh: ArrayMesh = part.mesh
        var count := maxi(mesh.surface_get_array_index_len(0),mesh.surface_get_array_len(0))
        tris+=floori(count/3.0)
    var loose := g.has("floater")
    if loose!=(rocks==0) or loose!=(mass.rock==0.0) or loose!=(share.kind=="none"): fault(sd,"floater")
    if tris>=200000: fault(sd,"triangles")
    peak=maxi(peak,tris)
    slow=maxi(slow,ms)
    total+=ms
    print("BUILD ",sd," ",ms," ",tris," ",mass.units," ",mass.rock," ",model.get_meta("life_area",[]).size())
    model.free()

func _init() -> void:
    var args := Array(OS.get_cmdline_user_args())
    var full := args.has("build")
    args.erase("build")
    var start := int(args[0]) if args.size() else 1
    var end := int(args[1]) if args.size()>1 else 2000
    var count := end-start+1
    var groups := {}
    var micros := 0
    for sd in range(start,end+1):
        var t := Time.get_ticks_usec()
        var genes := Sulphur.genes(sd)
        micros+=Time.get_ticks_usec()-t
        var recipe := Growth.new(sd)
        var tags := genes.keys()
        if tags.is_empty(): tags.append("ordinary")
        tags.append("layout_"+Growth.ID[recipe.form])
        tags.append("rock_"+str(recipe.share.kind))
        for key in tags: groups.get_or_add(key,[]).append(sd)
        print("ROLL ",sd," ",Growth.ID[recipe.form]," ",recipe.share.kind," ",Growth.SHADES[recipe.shade],
                " ",recipe.palette," ",snappedf(recipe.mist,0.001)," ",",".join(genes.keys()))
        if full: verify(sd,genes)
    for k: String in groups:
        var n: int = groups[k].size()
        print("SHARE %s %d %.2f%% "%[k,n,100.0*n/count],groups[k].slice(0,12))
    print("SULPHUR ",count," fast us ",float(micros)/count," builds ",full," max tris ",peak,
            " max ms ",slow*0.001," mean ms ",total*0.001/count," errors ",errors)
    quit(1 if errors else 0)
