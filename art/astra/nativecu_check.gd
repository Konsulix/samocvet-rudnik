## Validation outside build(), with no GPU readback. Run headless with
## -- FIRST LAST [deep] [conditions] [repeat] [floaters] after the absolute script.
extends SceneTree

const Copper := preload("res://scripts/astra/nativecu.gd")
const View := Copper.Ore.VIEW
const K := Copper.Bed.K
var errors := 0
var count := 0
var marks := 0
var roots := 0
var low := 10000000
var high := 0
var slow := 0
var peak := 0
var sums := {}
var deep := false
var films := 0
var max_delta := 0.
var sprigs := 0
var baseline := {}

# The v2 census is a fixture. No new companion may replace a removed one.
func read_baseline() -> void:
    var file := FileAccess.open(get_script().resource_path.get_base_dir().path_join("nativecu_seeds.csv"),FileAccess.READ)
    file.get_csv_line()
    while not file.eof_reached():
        var row := file.get_csv_line()
        if row.size()==6: baseline[int(row[0])]=row

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var first := int(args[0]) if args.size() else 1
    var last := int(args[1]) if args.size()>1 else 48
    deep=args.has("deep")
    if args.has("baseline"): read_baseline()
    for sd in range(first,last+1):
        if args.has("companions"):
            sprig(sd)
            continue
        var loose := Copper.genes(sd).has("floater")
        if args.has("floaters") and not loose: continue
        var last_weight := INF
        for integ: int in ([100,78,59,25] if args.has("conditions") else [100]):
            var start := Time.get_ticks_usec()
            var obj := Copper.build(sd,{integ=integ})
            var ms := int((Time.get_ticks_usec()-start)*0.001)
            count+=1
            if ms>high:
                high=ms
                slow=sd
            low=mini(low,ms)
            check(sd,integ,obj)
            if loose and args.has("conditions"):
                var m: Dictionary = obj.get_meta("mass")
                var weight := float(m.min)/pow(m.span,3.)
                if weight>last_weight*1.0001: fail(sd,integ,"weight grew "+str(weight/last_weight))
                last_weight=weight
            if args.has("repeat"):
                var other := Copper.build(sd,{integ=integ})
                for k in ["mass","astra_genes","grown","rock_share","companion_slot","life_spots","life_area"]:
                    if obj.get_meta(k)!=other.get_meta(k): fail(sd,integ,"repeat "+k)
                var g: Array = obj.get_meta("life_geometry")
                var r: Array = other.get_meta("life_geometry")
                if g!=r: fail(sd,integ,"non-deterministic mesh")
                other.free()
            obj.free()
        if sd%25==0: print("CHECK ",sd," errors=",errors," peak=",peak," ms=",high," slow=",slow)
    if films: print("FILM count=",films," largest_absolute_error_pp=",max_delta*100.0)
    if sprigs:
        print("SPRIG count=",sprigs," errors=",errors)
        quit(int(errors>0))
        return
    for k in sums:
        var row: Array = sums[k]
        print("BED ",k," n=",row[0]," projected_open=",row[1]/row[0]," sites=",row[2]/row[0]," slot=",row[3]/row[0])
    print("RESULT models=",count," errors=",errors," pins=",marks," roots=",roots," time=",low,"..",high," slow=",slow," max_tris=",peak)
    quit(int(errors>0))

func fail(sd: int,integ: int,why: String) -> void:
    print("FAIL ",sd,"/",integ," ",why)
    errors+=1

func compare(sd: int,integ: int,obj: Node3D,badges: Dictionary) -> void:
    var row: PackedStringArray = baseline[sd]
    var old := row[5].split(" ",false)
    var pick := Copper._roll(sd)
    var palette := "Lake verdigris" if "nativecu_bloom" in old else ("Oxblood copper" if "nativecu_liver" in old else "Copper")
    if obj.get_meta("astra_palette")!=palette or ("limonite" in old)!=(pick.late=="limonite"):
        fail(sd,integ,"colour or iron changed")
    if row[1]!=obj.get_meta("composition") or row[2]!=obj.get_meta("rock_share").kind or (row[3]!="-" and int(row[3])!=pick.palette):
        fail(sd,integ,"layout changed")
    if roundi(pick.film*100)!=int(row[4]) or badges.get("zoned","Zoned")!="Zoned":
        fail(sd,integ,"zone extent or label")
    var rename := {"nativecu_folio":"cu_bookends","nativecu_tide":"living_tide","nativecu_mirage":"malachite_mirage","irid":"zoned"}
    var allowed := []
    for key in old:
        if key in ["nativecu_bloom","nativecu_liver","limonite"]: continue
        if key in ["cuprite","calcite","quartz"] and not badges.has(key): continue
        allowed.append(rename.get(key,key))
    for tag in ["astra_genes","grown","astra_points","astra_prices"]:
        for key in obj.get_meta(tag):
            if key not in allowed: fail(sd,integ,"unexpected "+tag+" "+key)
    for key in allowed:
        if not badges.has(key): fail(sd,integ,"lost "+key)

func check(sd: int,integ: int,obj: Node3D) -> void:
    var badges := Copper.genes(sd)
    if baseline.has(sd): compare(sd,integ,obj,badges)
    var grown: Dictionary = obj.get_meta("grown")
    if badges!=obj.get_meta("astra_genes") or badges.size()!=grown.size():
        fail(sd,integ,"genes "+str(badges.keys())+" vs "+str(grown.keys()))
    var share := Copper.rock_share(sd)
    if share!=obj.get_meta("rock_share"): fail(sd,integ,"share")
    var loose: bool = share.kind=="none"
    var mass: Dictionary = obj.get_meta("mass")
    if mass.min<=0 or (mass.rock==0)!=loose or mass.span<=0 or not is_finite(mass.units):
        fail(sd,integ,"mass "+str(mass))
    var parts: Array = obj.get_meta("life_geometry")
    var tris := 0
    var all := PackedVector3Array()
    for i in parts.size():
        tris+=parts[i].size()/3
        if deep and i!=1: all.append_array(parts[i])
    peak=maxi(peak,tris)
    if tris>199999 or tris<=0: fail(sd,integ,"budget "+str(tris))
    var spots: Array = obj.get_meta("life_spots")
    var area: Array = obj.get_meta("life_area")
    var slot: Dictionary = obj.get_meta("companion_slot")
    if loose and not (spots.is_empty() and area.is_empty() and slot.is_empty()): fail(sd,integ,"floater ground")
    if not loose and (spots.is_empty() or area.is_empty() or slot.is_empty()):
        fail(sd,integ,"no ground "+str(share.kind)+" "+str(obj.get_meta("composition")))
    var tm := TriangleMesh.new()
    var rock: TriangleMesh
    if deep:
        tm.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*K)*all)
        if not loose: rock=obj.get_meta("life_top")[0]
    for key in badges:
        if not grown.has(key):
            fail(sd,integ,"missing callout "+key)
            continue
        var item: Array = grown[key][0]
        if not item[0].is_finite() or not item[1].is_normalized(): fail(sd,integ,"normal "+key)
        marks+=1
        if deep:
            var v: Vector3 = (item[0]+View*0.001)*K
            if not tm.intersect_segment(v,v+View*6*K).is_empty() or (rock and not rock.intersect_segment(v,v+View*6*K).is_empty()):
                fail(sd,integ,"obscured "+key)
    if deep and badges.has("zoned"): check_film(sd,integ,obj,parts[0])
    if loose or not deep: return
    var check_sites := area.duplicate()
    if not slot.is_empty(): check_sites.append([slot.pos,slot.normal,slot.size])
    for row: Array in check_sites:
        var v: Vector3 = row[0]*K
        var ground := rock.intersect_segment(v+Vector3.UP*K*3,v-Vector3.UP*K*3)
        if ground.is_empty() or v.distance_to(ground.position)>0.00015*K or not tm.intersect_segment(v,v+Vector3.UP*K*6).is_empty():
            fail(sd,integ,"root "+str(row))
            break
        roots+=1
    var free := 0
    var total := 0
    for z in range(-10,11):
        for x in range(-14,15):
            var q := Vector3(x*0.112,0,z*0.115)*K
            var start := q+Vector3.UP*4*K
            var h := rock.intersect_segment(start,q-Vector3.UP*4*K)
            if h.is_empty(): continue
            total+=1
            if tm.intersect_segment(start,h.position).is_empty(): free+=1
    if not sums.has(share.kind): sums[share.kind]=[0,0.0,0.0,0.0]
    var rec: Array = sums[share.kind]
    rec[0]+=1
    rec[1]+=float(free)/maxi(total,1)
    rec[2]+=area.size()
    rec[3]+=slot.get("size",0.0)

# Independently clip the triangles at the nominal boundary and add their
# actual areas. Do not reuse the generator's area solver in this audit.
func check_film(sd: int,integ: int,obj: Node3D,points: PackedVector3Array) -> void:
    var copper := obj.get_node("Copper") as MeshInstance3D
    var mat := copper.mesh.surface_get_material(0) as ShaderMaterial
    var mask: Vector4 = mat.get_shader_parameter("deposition")
    var area: float = mat.get_shader_parameter("irid_area")
    var center := Vector3(mask.x,mask.y,mask.z)
    var scale_v := Vector3(1.,1.14,0.84)
    var visible := 0.
    var total := 0.
    for i in range(0,points.size(),3):
        var a := points[i]
        var b := points[i+1]
        var c := points[i+2]
        var size := (b-a).cross(c-a).length()
        total+=size
        var da := ((a-center)*scale_v).length()-mask.w
        var db := ((b-center)*scale_v).length()-mask.w
        var dc := ((c-center)*scale_v).length()-mask.w
        if maxf(da,maxf(db,dc))<=0.:
            visible+=size
            continue
        if minf(da,minf(db,dc))>0.: continue
        var ring := PackedVector3Array()
        var p := c
        var d := dc
        for j in 3:
            var q := points[i+j]
            var e := ((q-center)*scale_v).length()-mask.w
            if (e>0.)!=(d>0.): ring.append(p.lerp(q,d/(d-e)))
            if e<=0.: ring.append(q)
            p=q
            d=e
        for j in range(2,ring.size()):
            visible+=(ring[j-1]-ring[0]).cross(ring[j]-ring[0]).length()
    var error := absf(visible/total-area)
    if error>0.0008 or not is_finite(error): fail(sd,integ,"film area "+str(error))
    max_delta=maxf(max_delta,error)
    films+=1

func sprig(sd: int) -> void:
    var size := [0.07,0.23,1.15][sd%3] as float
    var tree := Copper.companion_piece(sd,size)
    var twig := tree.get_child(0) as MeshInstance3D
    var bounds: AABB = twig.transform*twig.get_aabb()
    if absf(bounds.get_longest_axis_size()-size)>0.0001: fail(sd,100,"sprig size")
    if not bounds.grow(0.00001).has_point(Vector3.ZERO): fail(sd,100,"sprig foot")
    if tree.get_child_count()!=1 or tree.has_meta("astra_genes") or twig.has_meta("base"):
        fail(sd,100,"sprig metadata")
    sprigs+=1
    tree.free()
