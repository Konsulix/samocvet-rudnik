## Run headless after -- with an interval (1-2000), optional "rich"
## (all surface genes), "life" (ray-check plant sites), or "fast"
## (seed census without building). "gene=irid" limits the sample to
## finds carrying that gene. Optional additional bare seed numbers.
extends SceneTree

const Galena := preload("res://scripts/astra/galena.gd")
var failures := 0
var count := 0
var max_ms := Vector2i.ZERO
var max_tris := Vector2i.ZERO
var found := {}
var sites := 0
var classes := {}
var t0 := Time.get_ticks_msec()

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var ids := PackedInt32Array()
    var need := ""
    var integ := 100
    for arg in args:
        if arg.begins_with("gene="): need = arg.get_slice("=",1)
        elif arg.begins_with("integ="): integ = int(arg.get_slice("=",1))
        elif arg.is_valid_int(): ids.append(int(arg))
        elif arg.contains("-"):
            var nums := arg.split("-")
            for sd in range(int(nums[0]),int(nums[1])+1): ids.append(sd)
    if ids.is_empty():
        for sd in range(1,2001): ids.append(sd)
    for sd in ids:
        var gene := Galena.genes(sd)
        if need and not gene.has(need): continue
        if args.has("rich") and not (gene.has("druzy") or gene.has("sprout") or gene.has("galena_infinity")): continue
        var item := Galena.new()
        item.roll_find(sd)
        var group: String = Galena.Layout[item.layout] if not item.floating else "free"
        var shape: String = item._share(sd).kind
        var labels := gene.keys()
        if item.split: labels.append("split")
        if group in ["interlock","citadel","octahedra","free"]: labels.append(group)
        if gene.is_empty(): labels.append("ordinary")
        for label in labels: found.get_or_add(label,[]).append(sd)
        classes[shape] = int(classes.get(shape,0))+1
        if not args.has("fast"): _verify(sd,gene,item,args,integ)
        print("DRAW ",sd," ",shape," ",group," ",int(item.split)," ",",".join(gene.keys()))
        count += 1
        if count%100==0: print("DONE ",sd," ",count," records in ",(Time.get_ticks_msec()-t0)/1000.," s")
    for key in found:
        var list: Array = found[key]
        print("COUNT %s %d %.2f%% %s" % [key,list.size(),100.*list.size()/maxi(1,count),list.slice(0,12)])
    print("RESULT ",count," records, rock ",classes," slowest (ms,seed) ",max_ms," largest (tris,seed) ",max_tris," seats ",sites," failures ",failures)
    quit(1 if failures else 0)

func _test(ok: bool, sd: int, reason: String) -> void:
    if ok: return
    print("FAIL ",sd," ",reason)
    failures += 1

func _verify(sd: int, gene: Dictionary, item: RefCounted, args: PackedStringArray, integ: int) -> void:
    var t := Time.get_ticks_msec()
    var root: Node3D = item._make(sd,integ)
    var ms := Time.get_ticks_msec()-t
    if ms>max_ms.x: max_ms = Vector2i(ms,sd)
    var pins: Dictionary = root.get_meta("grown")
    var mass: Dictionary = root.get_meta("mass")
    _test(gene==root.get_meta("astra_genes"),sd,"seed census differs")
    _test(root.get_meta("rock_share")==Galena.rock_share(sd),sd,"rock census differs")
    _test(mass.units>0. and mass.span>0. and (mass.rock==0.)==gene.has("floater"),sd,"weight")
    _test((root.get_meta("irid_area")>0.)==gene.has("irid"),sd,"film area")
    for key in gene:
        _test(pins.has(key) and pins[key].size()>0,sd,"missing pin "+key)
    if not item.hidden.is_empty(): print("HIDDEN ",sd," ",item.hidden)
    var triangles := 0
    var bud_count := 0
    var grains := 0
    for m: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
        if m.has_meta("sprout"): bud_count += 1
        if m.mesh is PlaneMesh: triangles += 2
        if m.mesh is ArrayMesh:
            var size: int = m.mesh.surface_get_array_index_len(0)
            if not size: size = m.mesh.surface_get_array_len(0)
            triangles += int(size/3.)
            if m.name=="Druzy": grains = int(size/72.)
    _test(triangles<200000,sd,"triangle count")
    _test((grains>0)==gene.has("druzy"),sd,"quartz grains")
    _test((bud_count>0)==gene.has("sprout"),sd,"growing cubes")
    if triangles>max_tris.x: max_tris = Vector2i(triangles,sd)
    var area: Array = root.get_meta("life_area")
    if args.has("life") and not gene.has("floater"):
        var parts: Array = root.get_meta("life_geometry")
        var hard := PackedVector3Array()
        for i in parts.size():
            if i!=1: hard.append_array(parts[i])
        var cover := TriangleMesh.new()
        cover.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*48.)*hard)
        for row: Array in area:
            var p: Vector3 = row[0]*48.
            _test(cover.intersect_segment(p-Vector3.UP*.004,p+Vector3.UP*180.).is_empty(),sd,"covered seed bed")
            sites += 1
    print("MEASURE ",sd," ",ms," ",triangles," ",area.size()," ",grains," ",bud_count," ",mass.units," ",mass.rock)
    root.free()
