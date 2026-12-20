## Run --headless --path godot --script <absolute path> -- 1 48 [repeat]
## Compares emitted meshes and callouts, not the choices before construction.
extends SceneTree

const Generator := preload("res://scripts/astra/gold.gd")
const SCALE := 24.0
const VIEW := Vector3(0,0.2079,0.97815)
var failures := 0
var seed_id := 0
var coverage := {}
var ledges := {}
var no_slot := 0
var low := INF
var high := 0
var count := 0
var min_pins := INF
var min_electrum := INF
var min_eye := INF
var min_tip := 0
var smallest_eye := 0
var labels := 0
var blocked := 0
var records := {}

func _init() -> void:
    run.call_deferred()

func check(good: bool,reason: String) -> void:
    if good: return
    if failures<24: print("GOLD FAIL ",seed_id," ",reason)
    failures += 1

func surface(pts: PackedVector3Array) -> TriangleMesh:
    var triangles := TriangleMesh.new()
    triangles.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*pts)
    return triangles

# Project along the face of the unbroken vein. Only rays reaching the
# host count. A ray hitting a suspended twig counts as covered rock.
func exposure(host: TriangleMesh,ore: TriangleMesh,frame: Basis) -> float:
    var total := 0
    var empty := 0
    var axis := frame.y*4.0*SCALE
    for j in range(-23,24):
        for i in range(-32,33):
            var p := frame*Vector3(i*0.057,0,j*0.057)*SCALE
            var stone := host.intersect_segment(p+axis,p-axis)
            if stone.is_empty(): continue
            total += 1
            if ore.intersect_segment(p+axis,stone.position).is_empty():
                empty += 1
    return float(empty)/maxi(1,total)

# Flood the entire projected silhouette from the outside. A dark pit is
# still opaque to these rays. Only a clear passage close to the rim label
# counts as a river eye, even if a companion stands in front of the metal.
func eye_area(rock: TriangleMesh,minerals: TriangleMesh,marker: Vector3) -> int:
    const SIDE := 111
    const STEP := 0.036
    var mask := PackedByteArray()
    var vertical := Vector3(0,VIEW.z,-VIEW.y)
    mask.resize(SIDE*SIDE)
    var axis := VIEW*(5.0*SCALE)
    for j in SIDE:
        for i in SIDE:
            var origin := vertical*(0.39+(j-55)*STEP)+Vector3.RIGHT*((i-55)*STEP)
            var p := origin*SCALE
            if (not rock or rock.intersect_segment(p+axis,p-axis).is_empty()) and minerals.intersect_segment(p+axis,p-axis).is_empty():
                mask[j*SIDE+i] = 1
    var best := 0
    var pin := Vector2(marker.x,marker.dot(vertical))
    var offsets := PackedInt32Array([1,-1,SIDE,-SIDE])
    for start in mask.size():
        if mask[start]==0: continue
        var region := PackedInt32Array([start])
        mask[start] = 0
        var open := false
        var near := false
        var k := 0
        while k<region.size():
            var pos := region[k]
            k += 1
            var y := floori(pos/float(SIDE))
            var x := pos%SIDE
            if x==0 or x==SIDE-1 or y==0 or y==SIDE-1:
                open = true
            var center := Vector2((x-55)*STEP,0.39+(y-55)*STEP)
            if center.distance_squared_to(pin)<0.22: near = true
            for offset in offsets:
                var other := pos+offset
                if other<0 or other>=mask.size() or mask[other]==0: continue
                mask[other] = 0
                region.append(other)
        if near and not open:
            best = maxi(best,region.size())
    return best

func compare(first: Node3D,second: Node3D) -> void:
    check(first.get_child_count()==second.get_child_count(),"node count changed")
    for key in ["rock_share","grown","glow","astra_genes","mass","life_area","life_spots","companion_slot"]:
        check(first.get_meta(key,{})==second.get_meta(key,{}),"nondeterministic "+key)
    for child: MeshInstance3D in first.get_children():
        var other := second.get_node(NodePath(child.name)) as MeshInstance3D
        check(other!=null,"missing "+child.name)
        if other:
            var a := child.mesh.surface_get_arrays(0)
            var b := other.mesh.surface_get_arrays(0)
            for i in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV]:
                check(a[i]==b[i],"nondeterministic mesh %s channel %d"%[child.name,i])

func inspect(thing: Node3D) -> void:
    var share := Generator.rock_share(seed_id)
    check(thing.name==Generator.TITLE and thing.get_meta("rock_share")==share,"identity")
    var picks := Generator.traits(seed_id)
    var loose: bool = picks.habit==Generator.Habit.PLACER
    if loose:
        check(share=={kind="none",open=0.0},"river rock share")
    else:
        check(share.kind in ["compact","medium","wide"] and share.open>0.0 and share.open<1.0,"rock_share")
    var genes: Dictionary = thing.get_meta("astra_genes")
    var grown: Dictionary = thing.get_meta("grown")
    check(genes.size()==grown.size() and genes.size() in range(1,6),"badge count")
    var host: TriangleMesh
    var all_minerals := PackedVector3Array()
    var frame := Basis.IDENTITY
    var size := 0
    var parts := {}
    for child: MeshInstance3D in thing.get_children():
        var array := child.mesh.surface_get_arrays(0)
        var v: PackedVector3Array = array[Mesh.ARRAY_VERTEX]
        var n: PackedVector3Array = array[Mesh.ARRAY_NORMAL]
        check(v.size()==n.size() and v.size()%3==0,"mesh format")
        size += v.size()
        for i in v.size():
            if not v[i].is_finite() or not n[i].is_finite() or absf(n[i].length_squared()-1)>0.001:
                check(false,"non-unit normal or non-finite vertex in "+child.name)
                break
        if child.has_meta("base"):
            host = surface(v)
            var material := child.mesh.surface_get_material(0) as ShaderMaterial
            frame = material.get_shader_parameter("strata").transposed()
        else:
            var label: String = "Au" if child.name=="NativeGold" else child.get_meta("gene",picks.companion)
            parts[label] = surface(v)
            all_minerals.append_array(v)
    var tris := int(size/3.0)
    check(tris<200000,"triangle budget")
    low = minf(low,tris)
    high = maxi(high,tris)
    var mineral := surface(all_minerals)
    var old := PackedVector3Array()
    for key in genes:
        records[key] = records.get(key,0)+1
        check(grown.has(key),"missing anchor "+key)
        if not grown.has(key): continue
        var pin: Array = grown[key][0]
        var p: Vector3 = pin[0]
        var n: Vector3 = pin[1]
        check(p.is_finite() and n.is_normalized(),"anchor frame")
        if key=="electrum":
            var metal := thing.get_node("NativeGold") as MeshInstance3D
            var mat := metal.mesh.surface_get_material(0) as ShaderMaterial
            var level := p.y*float(mat.get_shader_parameter("alloy_scale"))
            if level<min_electrum:
                min_electrum = level
                min_tip = seed_id
            check(level>=0.58,"alloy below growth zone")
        if key=="eye":
            var area_px := eye_area(host,mineral,p)
            if area_px<min_eye:
                min_eye = area_px
                smallest_eye = seed_id
            if area_px<7: print("GOLD narrow ",seed_id," eye pixels ",area_px)
            check(area_px>0,"no hole visible by river eye")
        var subject: TriangleMesh = host if key=="limonite" else parts.get(key,parts["Au"])
        var hit := subject.intersect_segment((p+n*0.001)*SCALE,(p-n*0.001)*SCALE)
        check(not hit.is_empty() and (hit.position/SCALE).distance_to(p)<0.0011,"off surface "+key)
        var start := (p+VIEW*0.001)*SCALE
        var end := start+VIEW*5.0*SCALE
        labels += 1
        if (host and not host.intersect_segment(start,end).is_empty()) or not mineral.intersect_segment(start,end).is_empty():
            blocked += 1
            print("GOLD hidden ",seed_id," ",key)
        for q in old:
            var sep := (q-p).slide(VIEW.normalized()).length()
            min_pins = minf(min_pins,sep)
            if sep<0.14: print("GOLD close ",seed_id," ",key," ",sep)
        old.append(p)
    var spots: Array = thing.get_meta("life_spots")
    var area: Array = thing.get_meta("life_area")
    var slot: Dictionary = thing.get_meta("companion_slot",{})
    var radius := 0.0
    if loose:
        check(not host and thing.get_child_count()==1,"loose nugget")
        check(spots.is_empty() and area.is_empty() and not thing.has_meta("companion_slot"),"river ledges")
    elif slot.is_empty():
        no_slot += 1
        print("GOLD no slot ",seed_id)
    else:
        radius = slot.size
        check(radius>0 and slot.normal.is_normalized(),"slot")
        var p: Vector3 = slot.pos
        var n: Vector3 = slot.normal
        for direction: Vector3 in [n,Vector3.UP]:
            var top := (p+direction*5.0)*SCALE
            var base := (p+direction*0.0007)*SCALE
            check(mineral.intersect_segment(base,top).is_empty(),"occluded slot")
            check(host.intersect_segment(base,top).is_empty(),"slot under rock")
        check(not host.intersect_segment((p+n*0.001)*SCALE,(p-n*0.001)*SCALE).is_empty(),"unsupported slot")
    var sums: Vector3 = ledges.get(share.kind,Vector3.ZERO)
    ledges[share.kind] = sums+Vector3(spots.size(),area.size(),radius)
    for row: Array in spots+area:
        var p: Vector3 = row[0]
        var n: Vector3 = row[1]
        var high_point := p*SCALE+Vector3.UP*(5.0*SCALE)
        var start := (p+Vector3.UP*0.0007)*SCALE
        check(row[2]>0 and n.y>=0.34 and n.is_normalized(),"invalid ledge")
        check(mineral.intersect_segment(start,high_point).is_empty(),"covered ledge")
        check(host.intersect_segment(start,high_point).is_empty(),"hidden ledge")
        check(not host.intersect_segment(start,(p-Vector3.UP*0.0008)*SCALE).is_empty(),"missing support")
    var open := exposure(host,mineral,frame) if host else 0.0
    var stats: Vector2 = coverage.get(share.kind,Vector2.ZERO)
    coverage[share.kind] = stats+Vector2(open,1)
    var mass: Dictionary = thing.get_meta("mass")
    if loose:
        var ore := Generator.Batch.new()
        ore.positions = all_minerals
        check(mass.rock==0.0 and is_equal_approx(mass.units,ore.volume()),"river volume")
        check(is_equal_approx(mass.min,mass.units*Generator.MINERAL_K),"river weight")
    else:
        check(mass.rock>0,"rock weight")
    check(mass.min>0 and mass.span>0 and mass.units>0,"mass")
    print("GOLD ",seed_id," ",share.kind," ",genes.keys()," ",tris," open %.2f"%open)
    count += 1

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var start := int(args[0]) if args.size()>0 else 1
    var end := int(args[1]) if args.size()>1 else start
    for i in range(start,end+1):
        seed_id = i
        var worker := Thread.new()
        check(worker.start(Generator.build.bind(i))==OK,"worker start")
        while worker.is_alive():
            await process_frame
        var thing := worker.wait_to_finish() as Node3D
        check(thing!=null,"no root")
        if not thing: continue
        inspect(thing)
        if args.has("repeat"):
            var again := Generator.build(i)
            compare(thing,again)
            again.free()
        thing.free()
    for kind in coverage:
        var row: Vector2 = coverage[kind]
        print("GOLD open ",kind," ",row.x/row.y," across ",row.y," ledges ",ledges[kind]/row.y)
    print("GOLD extreme lowest_alloy=",min_electrum," seed=",min_tip," smallest_eye=",min_eye," seed=",smallest_eye)
    print("GOLD summary count=",count," failures=",failures," triangles=",low,"..",high,
            " slots_missing=",no_slot," pins=",labels," hidden=",blocked," nearest=",min_pins," genes=",records)
    quit(1 if failures>0 else 0)
