## --headless --path godot -s <absolute script path> -- time|rolls|patches|flight [first last]
## Or -- cards mineral/beast:seed,roll:seed,...
extends SceneTree

var bridge: GDScript
var skull: GDScript
var errors := 0
var samples := 0
var collisions := 0
var crossings := 0
var missed := 0
var plant_hits := 0
var plant_faces := 0
var joints := 0
var stops := {}
const MAG := 256.0

func _init() -> void:
    run.call_deferred()

func triangles(obj: Node) -> int:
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

# Keep original vertex positions. Mesh.get_faces() goes through the
# engine's welded collision mesh, which can move a supporting vertex.
func exact(mesh: Mesh) -> PackedVector3Array:
    var all := PackedVector3Array()
    for i in mesh.get_surface_count():
        var arr := mesh.surface_get_arrays(i)
        var points: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
        if arr[Mesh.ARRAY_INDEX]==null: all.append_array(points)
        else:
            for j in arr[Mesh.ARRAY_INDEX]: all.append(points[j])
    return all

func flight(obj: Node3D,sd: int) -> void:
    var faces := PackedVector3Array()
    var plants := PackedVector3Array()
    var forbidden := PackedVector3Array()
    var rock: bool = obj.get_meta("skull_genes").show=="rock"
    for part in obj.get_children():
        if part is MeshInstance3D:
            var surface: PackedVector3Array = part.transform*exact(part.mesh)
            faces.append_array(surface)
            if part.has_meta("our_life"): plants.append_array(surface)
            elif part.has_meta("crystal") or (rock and not part.has_meta("base")):
                forbidden.append_array(surface)
        elif part is MultiMeshInstance3D:
            var mm: MultiMesh = part.multimesh
            if mm.mesh is QuadMesh: continue
            var buffer: PackedFloat32Array = part.get_meta("mmbuf",part.get_meta("ibuf",PackedFloat32Array()))
            assert(buffer.size()==mm.instance_count*16)
            var src := exact(mm.mesh)
            for j in range(0,buffer.size(),16):
                var b := Basis(Vector3(buffer[j],buffer[j+4],buffer[j+8]),Vector3(buffer[j+1],buffer[j+5],buffer[j+9]),
                    Vector3(buffer[j+2],buffer[j+6],buffer[j+10]))
                var xf := Transform3D(b,Vector3(buffer[j+3],buffer[j+7],buffer[j+11]))
                var placed: PackedVector3Array = (part.transform*xf)*src
                faces.append_array(placed)
                plants.append_array(placed)
    if not plants.is_empty():
        var barrier := TriangleMesh.new()
        barrier.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*MAG)*forbidden)
        for i in range(0,plants.size(),3):
            var a := plants[i]*MAG
            var b := plants[i+1]*MAG
            var c := plants[i+2]*MAG
            plant_faces+=1
            if not barrier.intersect_segment(a,b).is_empty() or not barrier.intersect_segment(b,c).is_empty() or not barrier.intersect_segment(c,a).is_empty():
                plant_hits+=1
    var soup := TriangleMesh.new()
    soup.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*MAG)*faces)
    root.add_child(obj)
    var pilot = obj.get_child(-1)
    pilot.set_process(false)
    for spot: Array in pilot.sites:
        var verified := false
        for point in faces:
            if point.distance_squared_to(spot[0])<0.00004*0.00004:
                verified=true
                break
        if not verified:
            print("NO SUPPORT ",sd," ",spot)
            errors+=1
    var fly = pilot.fly
    var prev: Vector3 = fly.position*MAG
    var down := false
    var landings := 0
    for i in 3600:
        pilot.update_pose(1.0/60)
        samples+=1
        var p: Vector3 = fly.position*MAG
        if not p.is_finite(): errors+=1
        if not soup.intersect_segment(p,p+Vector3.UP*10*MAG).is_empty(): collisions+=1
        if prev!=p and not soup.intersect_segment(prev,p).is_empty(): crossings+=1
        if fly.state==fly.SIT and not down:
            landings+=1
            var key: String = fly.spot[2]
            stops[key]=stops.get(key,0)+1
            var foot: Vector3 = p/MAG-fly.basis.y*pilot.wings*pilot.FEET[fly.kind]
            if foot.distance_to(fly.spot[0])>0.00004 or key=="crystal": errors+=1
        down=fly.state==fly.SIT
        prev=p
    if not landings: missed+=1
    print("FLIGHT ",sd," ",fly.kind," sites=",pilot.sites.map(func(s):return s[2])," landings=",landings,
        " cumulative hits=",collisions," crossings=",crossings)

func check(generator: GDScript,sd: int,mode: String,opts := {}) -> void:
    var start := Time.get_ticks_usec()
    var obj: Node3D = generator.build(sd,opts) if generator==skull else generator.build(sd)
    var mid := Time.get_ticks_usec()
    var g: Dictionary = obj.get_meta("skull_genes")
    if mode=="flight": bridge.grow(obj,sd)
    else: bridge.grow_rolled(obj,sd)
    var end := Time.get_ticks_usec()
    var total := triangles(obj)
    var genes: Dictionary = obj.get_meta("astra_genes")
    var has_patch := genes.has("life_lichen") or genes.has("life_moss")
    if g.show=="loose":
        if has_patch and not preload("res://scripts/astra/skull_life.gd").eligible(g.skin): errors+=1
        for k in ["life_flowers","life_mushrooms","life_ferns"]:
            if genes.has(k): errors+=1
    else:
        if obj.get_meta("mass").rock<=0 or obj.get_meta("life_area").is_empty(): errors+=1
        if not obj.has_meta("rock_share") or obj.get_meta("rock_share").open<=0: errors+=1
        var host := TriangleMesh.new()
        var matrix := obj.get_node("Matrix") as MeshInstance3D
        if not matrix.has_meta("base"): errors+=1
        host.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*MAG)*exact(matrix.mesh))
        var bone := exact(obj.get_node("cranium").mesh)
        var touching := false
        for i in range(0,bone.size(),3):
            var a := bone[i]*MAG
            var b := bone[i+1]*MAG
            var c := bone[i+2]*MAG
            if not host.intersect_segment(a,b).is_empty() or not host.intersect_segment(b,c).is_empty() or not host.intersect_segment(c,a).is_empty():
                touching=true
                break
        if touching: joints+=1
        else:
            print("NO JOINT ",sd," ",g.beast)
            errors+=1
    if mode=="flight": flight(obj,sd)
    for part in obj.get_children():
        if part.has_meta("our_life"): part.free()
    var bare := triangles(obj)
    print("BUILD ",JSON.stringify({sd=sd,id=g.beast,mineral=g.mineral,skin=g.skin,show=g.show,
        tris=total,extra=total-bare,ms=(end-start)*0.001,life=(end-mid)*0.001,patch=has_patch,
        area=obj.get_meta("life_area",[]).size(),genes=genes.keys()}))
    if total>=200000: errors+=1
    obj.free()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var mode: String = args[0]
    var first := int(args[1]) if args.size()>1 and mode!="cards" else 1
    var last := int(args[2]) if args.size()>2 else 12
    skull=load("res://scripts/astra/skull.gd")
    bridge=load("res://scripts/astra/our_life.gd")
    if mode=="time":
        for mineral: String in ["quartz","garnet","calcite"]:
            for id: String in ["human","wolf"]:
                var wrapper: GDScript = load("res://scripts/astra/skull_%s_%s.gd"%[id,mineral])
                for sd in range(first,last+1): check(wrapper,sd,mode)
    elif mode in ["rolls","patches"]:
        var amount := 0
        var patches := 0
        for sd in range(first,last+1):
            var g: Dictionary = skull.genes(sd)
            var wanted: Array = bridge.roll(sd)
            var dummy := Node3D.new()
            dummy.set_meta("skull_genes",g)
            var filtered := preload("res://scripts/astra/skull_life.gd").prepare(dummy,sd,wanted,false)
            dummy.free()
            if g.show=="loose":
                amount+=1
                if "moss" in filtered or "lichen" in filtered:
                    patches+=1
                    if mode=="patches": check(skull,sd,mode)
            if mode=="patches": continue
            if "flies" in filtered or (g.show=="rock" and wanted.size()>=4):
                print("PICK ",sd," ",g," ",filtered)
        print("ROLLS loose=",amount," patches=",patches)
    elif mode=="cards":
        for item in args[1].split(","):
            var id := item.get_slice(":",0)
            var sd := int(item.get_slice(":",1))
            var opts := {}
            if "/" in id:
                opts.mineral=id.get_slice("/",0)
                id=id.get_slice("/",1)
            if id!="roll": opts.beast="" if id=="human" else id
            check(skull,sd,mode,opts)
    else:
        if mode=="flight": bridge.kinds=bridge.ROLL.keys()
        for sd in range(first,last+1):
            var opts := {}
            if mode=="flight":
                opts.beast=skull.Scan.IDS[(sd-1)%17]
                opts.mineral=skull.MINERALS.keys()[(sd-1)%9]
                opts.show="rock" if sd%2 else "loose"
            check(skull,sd,mode,opts)
    print("RESULT samples=",samples," collisions=",collisions," crossings=",crossings," stops=",stops,
        " missed=",missed," plant_hits=",plant_hits,"/",plant_faces," joints=",joints," errors=",errors)
    quit(int(errors+collisions+crossings+plant_hits+missed>0))
