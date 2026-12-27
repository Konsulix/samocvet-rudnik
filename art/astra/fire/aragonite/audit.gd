## Cross-check the roll, host, price data and game bridge over actual builds.
## -- full_path.csv [first] [last] [all|gene|condition]
extends SceneTree

const Stone := preload("res://scripts/astra/aragonite.gd")
const IMPOSSIBLE := ["ar_cradle","ar_breath","ar_molt","ar_well","hidden_horizon","sprout"]
var bad := 0
var made := 0
var signals := {}
var rare := 0
var slow := Vector2i.ZERO
var large := Vector2i.ZERO
var missing := []
var out: FileAccess

func require(test: bool,sd: int,text: String) -> void:
    if test: return
    bad+=1
    print("MISMATCH ",sd," ",text)

func check(sd: int,integrity: int,last: float) -> float:
    var g := Stone.genes(sd)
    var start := Time.get_ticks_usec()
    var root := Stone.build(sd,{integ=integrity})
    var ms := ceili((Time.get_ticks_usec()-start)*0.001)
    if ms>slow.x: slow=Vector2i(ms,sd)
    var mass: Dictionary = root.get_meta("mass")
    var rock: Dictionary = root.get_meta("rock_share")
    var pins: Dictionary = root.get_meta("grown")
    var shape: String = root.get_meta("composition")
    var count := 0
    var bud_count := 0
    for part in root.find_children("*","MeshInstance3D",true,false):
        var m := part as MeshInstance3D
        if not m.mesh is ArrayMesh:
            count+=2
            continue
        for k in m.mesh.get_surface_count():
            var indexed: int = m.mesh.surface_get_array_index_len(k)
            count+=(indexed if indexed>0 else m.mesh.surface_get_array_len(k))/3
        if m.has_meta("sprout"):
            bud_count+=1
    if count>large.x: large=Vector2i(count,sd)
    require(g==root.get_meta("astra_genes") and g.size()==pins.size() and g.size()<=5,sd,"genes")
    require(Stone.rock_share(sd)==rock and (rock.kind=="none")==(mass.rock==0.0),sd,"rock")
    require(mass.span>0 and mass.min>0 and mass.units>0 and is_finite(mass.units),sd,"mass")
    require(is_equal_approx(mass.min,mass.units*2.94),sd,"mineral coefficient")
    require(mass.units<last,sd,"mass at %d: %.6f after %.6f" % [integrity,mass.units,last])
    require(count>0 and count<200000,sd,"triangles")
    require(g.has("sprout")==bool(bud_count),sd,"sprout")
    if g.has("irid"): require(root.get_meta("irid_area",0.0)>0,sd,"iridescence")
    var n := 0
    for key in g:
        var anchor: Array = pins.get(key,[])
        require(not anchor.is_empty() and anchor[0][0].is_finite() and anchor[0][1].is_normalized(),sd,key)
        if key in IMPOSSIBLE: n+=1
        signals[key]=signals.get(key,0)+1
    require(n<2,sd,"two wonders")
    rare+=n
    var space := 0.0
    var spots: Array = root.get_meta("life_area",[])
    if rock.kind!="none":
        require(root.get_node("Limestone").has_meta("base") and root.has_meta("life_geometry"),sd,"no habitat")
        if spots.is_empty(): missing.append(sd)
        for row in spots: space=maxf(space,row[2])
    var carpet := 0
    if g.has("druzy"): carpet=root.get_node("Druzy").mesh.surface_get_array_len(0)/72
    out.store_csv_line(PackedStringArray([sd,integrity,shape,root.get_meta("palette"),rock.kind,ms,count,
            mass.rock,mass.min,mass.units,mass.span,spots.size(),space,bud_count,carpet,root.get_meta("irid_area",0.0),"+".join(g.keys())]))
    made+=1
    if made%100==0:
        print("MEASURE ",made," slow ",slow," large ",large," errors ",bad)
        out.flush()
    root.free()
    return mass.units

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var a := OS.get_cmdline_user_args()
    var first := int(a[1]) if a.size()>1 else 1
    var last := int(a[2]) if a.size()>2 else 2000
    var mode := a[3] if a.size()>3 else "all"
    out=FileAccess.open(a[0],FileAccess.WRITE)
    out.store_line("seed,integ,form,colour,rock,ms,triangles,host,mineral,units,span,sites,space,buds,grains,film,genes")
    for sd in range(first,last+1):
        if mode not in ["all","condition"] and not Stone.genes(sd).has(mode): continue
        var weight := check(sd,100,INF)
        if mode=="condition":
            for value: int in [80,60,35]: weight=check(sd,value,weight)
        # Give queued RIDs a chance to retire between groups. Frame time
        # and CSV writes stay outside the measured build interval.
        if made%8==0: await process_frame
    out.close()
    print("AUDIT ",made," builds ",signals," rare ",rare," slow ",slow," large ",large," failures ",bad," empty ",missing)
    quit(1 if bad else 0)
