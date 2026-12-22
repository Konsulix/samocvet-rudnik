## Headless integration audit. -- first last [conditions|bounds] [repeat] [open] [columns] [csv=file] [before=file]
## CPU arrays here are the same ones given to Mesh and LifeSurvey.
extends SceneTree

var az: GDScript
var errors := 0
var hidden := {}
var peak := 0
var slow := 0
var elapsed := 0
var count := 0
var min_spots := 9999
var min_area := 9999
var span := 0.0
var exposure := {}
var csv: FileAccess
var baseline := {}
var census := {}
var palettes := {}
var oxide_count := 0
const RETIRED := ["azurite_loom","azurite_hour","azurite_ink","azurite_petrol","limonite"]

func check_genes(sd: int, level: int, obj: Node3D, labels: Dictionary, pins: Dictionary) -> void:
    var expected: Dictionary=az.genes(sd)
    if expected.has("irid"):
        expected.irid="Rainbow film %d%%" % roundi(obj.get_meta("irid_area")*100.0)
    if labels!=expected: problem(sd,level,"genes()")
    if pins.size()!=labels.size(): problem(sd,level,"extra callout")
    for key in RETIRED:
        if labels.has(key) or pins.has(key): problem(sd,level,"retired "+key)
    var palette: String=obj.get_meta("palette")
    var oxide: bool=obj.get_meta("limonite")
    if level==100:
        for key in labels: census[key]=census.get(key,0)+1
        palettes[palette]=palettes.get(palette,0)+1
        oxide_count+=int(oxide)
    if baseline.is_empty(): return
    var row: PackedStringArray=baseline[sd]
    var old := row[4].split(" ",false)
    if row[1]!=obj.get_meta("composition") or row[2]!=obj.get_meta("rock_share").kind:
        problem(sd,level,"layout changed")
    var color := "azurite_ink" if "azurite_ink" in old else ("azurite_petrol" if "azurite_petrol" in old else "azurite")
    if palette!=color or oxide!=("limonite" in old): problem(sd,level,"color or oxide changed")
    for key in old:
        if key not in RETIRED and key!="malachite" and not labels.has(key):
            problem(sd,level,"lost "+key)
    for key in labels:
        if ("azurite_hour" if key=="hidden_horizon" else key) not in old:
            problem(sd,level,"added "+key)

func _init() -> void:
    az = load("res://scripts/astra/azurite.gd")
    test.call_deferred()

func problem(sd: int, level: int, detail: String) -> void:
    errors+=1
    print("FAIL ",sd," / ",level," ",detail)

# Estimate projected rock remaining free along its growth normal, before
# the bridge adds anything. Weight triangle centroids by projected area.
func open_fraction(sites) -> float:
    var bed = sites.bed
    var base: PackedVector3Array = bed.mesh.positions
    var area := 0.0
    var uncovered := 0.0
    var up: Vector3 = bed.frame.y
    for i in range(0,bed.top_count,3):
        var a := base[i]
        var b := base[i+1]
        var c := base[i+2]
        var w := maxf(0.0,(c-a).cross(b-a).dot(up))
        var ray: Vector3 = ((a+b+c)/3.0+up*0.0004)*sites.SCALE
        area+=w
        if sites.cover.intersect_segment(ray,ray+up*4.3*sites.SCALE).is_empty(): uncovered+=w
    return uncovered/maxf(area,0.000001)

func check(sd: int, level: int, again: bool) -> float:
    var start := Time.get_ticks_usec()
    var engine = az.new()
    var obj: Node3D = engine._make(sd,level)
    var ms := int((Time.get_ticks_usec()-start)*0.001)
    count+=1
    elapsed+=ms
    slow=maxi(ms,slow)
    var mass: Dictionary = obj.get_meta("mass")
    var plate: Dictionary = obj.get_meta("rock_share")
    var labels: Dictionary = obj.get_meta("astra_genes")
    var pins: Dictionary = obj.get_meta("grown")
    var spots: Array = obj.get_meta("life_spots")
    var area: Array = obj.get_meta("life_area")
    var slot: Dictionary = obj.get_meta("companion_slot")
    check_genes(sd,level,obj,labels,pins)
    if plate!=az.rock_share(sd): problem(sd,level,"rock_share")
    if spots.is_empty() or area.is_empty() or slot.is_empty(): problem(sd,level,"missing ledge")
    if OS.get_cmdline_user_args().has("columns") and not slot.is_empty():
        # Audit against the complete scene, independently of simplified
        # outlines used by the root and crown tests.
        var cover: TriangleMesh=engine.sites.cover
        var scale_v: float=engine.sites.SCALE
        var up := Vector3.UP*4.6*scale_v
        for row: Array in area+[[slot.pos,slot.normal,slot.size]]:
            var p: Vector3=row[0]*scale_v
            if row[2]<=0.0 or not cover.intersect_segment(p+up,p-up).is_empty():
                problem(sd,level,"blocked plant or companion position")
                break
    min_spots=mini(min_spots,spots.size())
    min_area=mini(min_area,area.size())
    if not is_finite(mass.units) or mass.rock<=0 or mass.min<=0 or mass.span<=0:
        problem(sd,level,"mass")
    if level==100: span=mass.span
    elif span!=mass.span: problem(sd,level,"weight scale changed")
    for key: String in labels:
        if not pins.has(key) or pins[key].is_empty():
            problem(sd,level,"missing "+key)
            continue
        var valid := false
        for anchor: Array in pins[key]:
            var p: Vector3 = anchor[0]
            var n: Vector3 = anchor[1]
            if not p.is_finite() or not n.is_normalized():
                problem(sd,level,"pin "+key)
                continue
            if not engine.sites.visible(p+n*0.00055): continue
            if key in ["malachite","druzy"]:
                # Check that later deposits didn't hide this attachment.
                if not engine.sites.visible(p+n*0.0001) or not engine.sites.visible(p+n*0.0015): continue
            valid=true
        if not valid:
            hidden[key]=hidden.get(key,0)+1
            if hidden[key]<20: print("HIDDEN ",sd," / ",level," ",key)
    var tris := 0
    var bases := 0
    for part in obj.get_children():
        if not part is MeshInstance3D: continue
        if part.has_meta("base"): bases+=1
        if not part.mesh or not part.mesh.get_surface_count():
            problem(sd,level,"empty mesh")
            continue
        for i in part.mesh.get_surface_count():
            var indices: int = part.mesh.surface_get_array_index_len(i)
            tris+=(indices if indices>0 else part.mesh.surface_get_array_len(i))/3
    if tris>199999 or bases!=1: problem(sd,level,"budget or matrix")
    peak=maxi(tris,peak)
    var exposed := -1.0
    if OS.get_cmdline_user_args().has("open") and level==100:
        exposed=open_fraction(engine.sites)
        var record: Vector2 = exposure.get(plate.kind,Vector2.ZERO)
        exposure[plate.kind]=record+Vector2(exposed,1.0)
    if csv: csv.store_csv_line([str(sd),str(level),str(ms),str(tris),str(spots.size()),str(area.size()),
        str(mass.min),str(mass.rock),str(mass.span),engine.group.shape,plate.kind,obj.get_meta("rock_mineral"),str(exposed)])
    if again:
        var clone: Node3D=az.build(sd,{"integ":level})
        for key in ["grown","mass","astra_genes","life_spots","life_area","companion_slot","life_geometry"]:
            if clone.get_meta(key)!=obj.get_meta(key): problem(sd,level,"replay "+key)
        clone.free()
    obj.free()
    return mass.min

func test() -> void:
    var args := OS.get_cmdline_user_args()
    for arg in args:
        if arg.begins_with("before="):
            var file := FileAccess.open(arg.trim_prefix("before="),FileAccess.READ)
            file.get_csv_line()
            while file.get_position()<file.get_length():
                var row := file.get_csv_line()
                baseline[int(row[0])]=row
        if arg.begins_with("csv="):
            csv=FileAccess.open(arg.trim_prefix("csv="),FileAccess.WRITE)
            csv.store_csv_line(["seed","integ","ms","triangles","spots","area","mineral","rock","span","habit","mode","host","open"])
    var levels := [100,77,57,32] if args.has("conditions") else [100]
    if args.has("bounds"): levels=[100,88,87,70,69,50,49,0]
    for sd in range(int(args[0]),int(args[1])+1):
        var previous := INF
        for level: int in levels:
            var units := check(sd,level,args.has("repeat"))
            if level in [88,70,50,0]:
                if units!=previous: problem(sd,level,"condition shifted inside band")
            elif units>=previous: problem(sd,level,"no loss of material")
            previous=units
        if sd%50==0: print("THROUGH ",sd," peak ",peak," max_ms ",slow," errors ",errors)
    if csv: csv.close()
    print("CENSUS ",census," palettes ",palettes," limonite ",oxide_count," baseline ",baseline.size())
    for kind in exposure: print("OPEN ",kind," ",exposure[kind].x/exposure[kind].y," n=",exposure[kind].y)
    print("CHECK ",count," builds. Errors ",errors,", hidden ",hidden,", peak ",peak,", avg_ms ",float(elapsed)/count,", max_ms ",slow,", fewest spots ",min_spots,", area ",min_area)
    quit(int(errors>0 or not hidden.is_empty()))
