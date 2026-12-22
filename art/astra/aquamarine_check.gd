## Seed/mesh checks independent of the display renderer.
## --headless --path godot -s <absolute script path> -- 1 2000 [wear] [repeat] [fix1]
extends SceneTree

var issues:=0
var builds:=0
var maximum:=0
var triangles:=0
var empty:=0
var scant:=0
var contacts:=0
var least:=10000
var species: GDScript
var grades: Array=[100]
var baseline: Array=[]

func _init() -> void:
    var args:=OS.get_cmdline_user_args()
    species=load("res://scripts/astra/aquamarine.gd")
    if args.has("fix1"):
        var old:=FileAccess.open(get_script().resource_path.get_base_dir().path_join("aquamarine_census.csv"),FileAccess.READ)
        for i in 2001: baseline.append(old.get_csv_line())
    if args.has("wear"): grades=[100,78,59,32]
    var t:=Time.get_ticks_msec()
    for sd in range(int(args[0]),int(args[1])+1):
        var badges: Dictionary=species.genes(sd)
        var previous:=INF
        var pattern:=0
        for grade: int in grades:
            var ms:=Time.get_ticks_msec()
            var stone: Node3D=species.build(sd,{integ=grade})
            var cost:=Time.get_ticks_msec()-ms
            maximum=maxi(maximum,cost)
            if cost>=1000: fail(sd,grade,"slow %d"%cost)
            inspect(stone,sd,grade,badges)
            var volume: float=stone.get_meta("mass").units
            if volume>previous+0.001: fail(sd,grade,"volume increased %.5f -> %.5f"%[previous,volume])
            previous=volume
            if grade==100 and args.has("repeat"): pattern=fingerprint(stone)
            stone.free()
            builds+=1
        if args.has("repeat"):
            var again: Node3D=species.build(sd)
            if fingerprint(again)!=pattern: fail(sd,100,"unstable")
            again.free()
        if sd%100==0: print("PROGRESS ",sd," errors=",issues)
    print("CHECK builds=%d worst_ms=%d max_tris=%d first_pool_min=%d empty=%d scant=%d pins=%d errors=%d elapsed_ms=%d" %
        [builds,maximum,triangles,least,empty,scant,contacts,issues,Time.get_ticks_msec()-t])
    quit(int(issues!=0))

func fail(sd: int,grade: int,reason: String) -> void:
    if issues<60: print("FAIL ",sd,"/",grade," ",reason)
    issues+=1

func fingerprint(stone: Node3D) -> int:
    var parts: Array=[stone.get_meta("mass"),stone.get_meta("grown"),stone.get_meta("astra_genes")]
    for item in stone.get_children():
        if item is MeshInstance3D:
            parts.append(item.mesh.surface_get_arrays(0))
    return hash(parts)

func inspect(stone: Node3D,sd: int,grade: int,expected: Dictionary) -> void:
    var tags: Dictionary=stone.get_meta("astra_genes")
    var points: Dictionary=stone.get_meta("grown")
    var mass: Dictionary=stone.get_meta("mass")
    var rock: Dictionary=stone.get_meta("rock_share")
    if tags.keys()!=expected.keys() or points.size()!=tags.size(): fail(sd,grade,"bad keys")
    if not baseline.is_empty():
        var row: PackedStringArray=baseline[sd]
        var previous:=Array(row[4].split(" ",false))
        var palette: String=stone.get_meta("palette")
        var fluted: bool=stone.get_node("Beryl").get_active_material(0).get_shader_parameter("fluted")
        if int(row[0])!=sd or row[1]!=stone.get_meta("composition") or row[2]!=rock.kind:
            fail(sd,grade,"changed layout")
        if row[3]!="" and stone.get_meta("rock_mineral")!=species.Bed.ROCK[int(row[3])]:
            fail(sd,grade,"changed rock")
        if palette not in previous or fluted!=previous.has("aquamarine_rain_flutes"):
            fail(sd,grade,"changed colour or etching")
        previous.erase(palette)
        previous.erase("aquamarine_rain_flutes")
        previous.erase("aquamarine_muscovite")
        var copper:=previous.find("aquamarine_copper_current")
        if copper>=0: previous[copper]="keepers_loom"
        if PackedStringArray(previous)!=PackedStringArray(tags.keys()): fail(sd,grade,"changed gene draw")
    if mass.min<=0 or mass.rock<0 or mass.units<=0 or not is_finite(mass.span): fail(sd,grade,"bad mass")
    if rock!=species.rock_share(sd): fail(sd,grade,"share mismatch")
    var free:=tags.has("floater")
    if (mass.rock==0.0)!=free: fail(sd,grade,"wrong rock mass")
    var slot: Dictionary=stone.get_meta("companion_slot")
    var area: Array=stone.get_meta("life_area")
    var sparse: Array=stone.get_meta("life_spots")
    if free:
        if not (area.is_empty() and slot.is_empty() and sparse.is_empty()): fail(sd,grade,"floating sites")
    else:
        if sparse.size()<32: scant+=1
        if area.is_empty() or slot.is_empty():
            empty+=1
            fail(sd,grade,"no planting space")
        least=mini(least,area.size())
    var count:=0
    var bed_count:=0
    for part in stone.get_children():
        if not part is MeshInstance3D: continue
        if part.has_meta("base"): bed_count+=1
        count+=int(part.mesh.surface_get_array_len(0)/3.0)
        if not part.get_aabb().is_finite(): fail(sd,grade,"nonfinite bounds")
    if (bed_count==0)!=free: fail(sd,grade,"bad base tags")
    triangles=maxi(count,triangles)
    if count>=200000: fail(sd,grade,"over triangle limit")
    for key in tags:
        if not points.has(key) or points[key].is_empty():
            fail(sd,grade,"no pin for "+str(key))
            continue
        if key=="irid":
            var percent:=roundi(stone.get_meta("irid_area",0.0)*100.0)
            if percent<=0 or tags[key]!="Rainbow film %d%%"%percent: fail(sd,grade,"film label")
        elif tags[key]!=expected[key]: fail(sd,grade,"mislabeled "+str(key))
        for pin: Array in points[key]:
            if not pin[0].is_finite() or not pin[1].is_normalized(): fail(sd,grade,"invalid pin")
            contacts+=1
