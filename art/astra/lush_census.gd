## --headless --path godot -s <absolute path> -- 1 48 [roll|all|fern|moss|...] [species]
extends SceneTree

const SPECIES := ["quartz","amethyst2","smoky","fluorite","calcite","alexandrite","garnet","pyrite","gold"]
var bridge: GDScript
var plants: GDScript

func _init() -> void:
    run.call_deferred()

# Count successful finish() transactions (one rooted clump, possibly several
# mesh batches). Keep counters out of the shipped generator and its metadata.
func instrument() -> void:
    plants=GDScript.new()
    var path := "res://scripts/astra/life_plants.gd"
    plants.source_code=FileAccess.get_file_as_string(path).replace(
        "\n    triangles+=spent","\n    counts[kind+'_groups']=counts.get(kind+'_groups',0)+1\n    triangles+=spent")
    assert(plants.reload()==OK)
    plants.take_over_path(path)
    bridge=GDScript.new()
    bridge.source_code=FileAccess.get_file_as_string("res://scripts/astra/our_life.gd").replace(
        "_chips(root, plants, sites)","if 'fern_groups' in plants: plants.counts.fronds_groups=plants.fern_groups\n\troot.set_meta('census',plants.counts)\n\t_chips(root, plants, sites)")
    assert(bridge.reload()==OK)
    # Garnet's mica pass consults the bridge before allocating fern sites.
    # It must observe the very same forced flag as this census.
    bridge.take_over_path("res://scripts/astra/our_life.gd")

func cost(obj: Node) -> Vector2i:
    var sum := Vector2i()
    for part in obj.find_children("*","GeometryInstance3D",true,false):
        var mesh: Mesh
        var n := 1
        if part is MeshInstance3D: mesh=part.mesh
        elif part is MultiMeshInstance3D and part.multimesh:
            mesh=part.multimesh.mesh
            n=part.multimesh.instance_count
        if mesh==null or n==0: continue
        for j in mesh.get_surface_count():
            if mesh is ArrayMesh:
                sum.x+=n*(maxi(mesh.surface_get_array_index_len(j),mesh.surface_get_array_len(j))/3)
            else:
                sum.x+=n*mesh.get_faces().size()/3
            sum.y+=1
    return sum

func measure(generator: GDScript, species: String, sd: int, mode: String) -> void:
    var wanted: Array = bridge.roll(sd) if mode=="roll" else (bridge.ROLL.keys() if mode=="all" else Array(mode.split(",")))
    var start := Time.get_ticks_usec()
    var stone: Node3D = generator.build(sd)
    var middle := Time.get_ticks_usec()
    if mode=="roll": bridge.grow_rolled(stone,sd)
    else: bridge.grow(stone,sd)
    var end := Time.get_ticks_usec()
    var counts: Dictionary = stone.get_meta("census",{})
    var data := {species=species,sd=sd,mode=mode,wanted=wanted,n=counts,ms=(end-start)*0.001,life=(end-middle)*0.001,
        rock=stone.get_meta("mass",{}).get("rock",0)>0,spots=stone.get_meta("life_area",[]).size(),
        flies=stone.get_meta("astra_genes").has("life_butterflies")}
    var total := cost(stone)
    data.tris=total.x
    data.calls=total.y
    var span: float = stone.get_meta("mass").span
    var reach := 0.0
    var area := 0.0
    for part in stone.get_children():
        if not part.has_meta("our_life"): continue
        if part is MultiMeshInstance3D and part.get_meta("gene","")=="fronds":
            var buf: PackedFloat32Array = part.get_meta("mmbuf")
            for j in range(0,buf.size(),16):
                var scale_v := Vector3(buf[j+1],buf[j+5],buf[j+9]).length()
                reach=maxf(reach,scale_v*part.multimesh.mesh.get_aabb().get_longest_axis_size()/span)
        if part is MeshInstance3D and part.get_meta("gene","")=="moss":
            var faces: PackedVector3Array = part.transform*part.mesh.get_faces()
            for j in range(0,faces.size(),3):
                area+=absf((faces[j+1]-faces[j]).cross(faces[j+2]-faces[j]).y)*0.5
    data.area=area/(span*span)
    data.reach=reach
    for part in stone.get_children():
        if part.has_meta("our_life") or part.has_method("update_pose"): part.free()
    var bare := cost(stone)
    data.extra=total.x-bare.x
    data.draws=total.y-bare.y
    print("CENSUS ",JSON.stringify(data))
    stone.free()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    instrument()
    for mode: String in ([args[2]] if args.size()>2 else ["roll","all"]):
        bridge.forced=mode!="roll"
        bridge.kinds=bridge.ROLL.keys() if mode in ["roll","all"] else Array(mode.split(","))
        for species: String in ([args[3]] if args.size()>3 else SPECIES):
            var generator: GDScript = load("res://scripts/astra/"+species+".gd")
            for sd in range(int(args[0]),int(args[1])+1):
                measure(generator,species,sd,mode)
    quit()
