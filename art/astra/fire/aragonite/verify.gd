## Rebuild each specimen on a worker and check the CPU data and tap targets.
## Pass a comma-separated seed list. "sheet" additionally requires all genes.
extends SceneTree

const Stone := preload("res://scripts/astra/aragonite.gd")
const SCALE := Stone.Bed.SCALE
var failed := 0
var species := {}
var palettes := {}
var forms := {}
var pin_count := 0
var tris := 0

func check(ok: bool,sd: int,reason: String) -> void:
    if ok: return
    failed+=1
    print("MISMATCH ",sd," ",reason)

func validate(sd: int) -> void:
    var worker := Thread.new()
    if worker.start(Stone.build.bind(sd))!=OK:
        check(false,sd,"worker")
        return
    # The worker may request a resource that is initialised on the main thread.
    while worker.is_alive(): await process_frame
    var item: Node3D = worker.wait_to_finish()
    var twin := Stone.build(sd)
    if not item or not twin:
        check(false,sd,"no result")
        return
    var genes: Dictionary = item.get_meta("astra_genes")
    var pins: Dictionary = item.get_meta("grown")
    var shape: String = item.get_meta("composition")
    forms[shape]=sd
    for key in ["astra_genes","grown","glow","aragonite_seed","composition","rock_share","mass","palette","astra_palette"]:
        check(item.get_meta(key)==twin.get_meta(key),sd,key)
    var bed := "free"
    if item.has_meta("rock_mineral"):
        bed=item.get_meta("rock_mineral")
        palettes[bed]=sd
        check(twin.get_meta("rock_mineral")==bed,sd,"different rock")
    check(Stone.genes(sd)==genes and genes.size()<=5 and genes.size()==pins.size(),sd,"badge count")
    check(item.get_child_count()==twin.get_child_count(),sd,"mesh count")
    var count := 0
    var surfaces := {}
    for i in item.get_child_count():
        var part := item.get_child(i) as MeshInstance3D
        if not part: continue
        var other := twin.get_child(i) as MeshInstance3D
        check(part.transform==other.transform,sd,"transform")
        check(part.mesh.get_surface_count()==1,sd,str(part.name))
        var arr := part.mesh.surface_get_arrays(0)
        var again := other.mesh.surface_get_arrays(0)
        for k in arr.size():
            check(arr[k]==again[k],sd,"%s array %d" % [part.name,k])
        var mat := part.get_active_material(0) as ShaderMaterial
        var mat2 := other.get_active_material(0) as ShaderMaterial
        check(mat!=mat2 and mat.shader==mat2.shader,sd,str(part.name)+" material")
        for u in mat.shader.get_shader_uniform_list():
            var a: Variant = mat.get_shader_parameter(u.name)
            var b: Variant = mat2.get_shader_parameter(u.name)
            if a is Texture2D:
                check(a.get_size()==b.get_size() and maxi(a.get_width(),a.get_height())<=1024,sd,u.name)
            else:
                if a!=b: print("PARAM ",part.name," ",u.name," ",type_string(typeof(a))," ",a," ",type_string(typeof(b))," ",b)
                check(a==b,sd,u.name)
        var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
        count+=int(verts.size()/3.0)
        if part.has_meta("sprout"): continue
        var surface := TriangleMesh.new()
        surface.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*verts)
        surfaces[part.name]=surface
    check(count>0 and count<200000,sd,"triangle count %d" % count)
    tris=maxi(tris,count)
    for id in genes:
        species[id]=sd
        if not pins.has(id):
            check(false,sd,"no pin for "+id)
            continue
        var pin: Array = pins[id][0]
        var p: Vector3 = pin[0]
        var n: Vector3 = pin[1]
        check(p.is_finite() and n.is_normalized(),sd,id+" position")
        var valid := false
        for key in surfaces:
            if (id=="sprout")!=(key=="Limestone"): continue
            if (id=="druzy")!=(key=="Druzy"): continue
            if (id=="ar_marcasite")!=(key=="Marcasite"): continue
            if (id=="ar_cradle")!=(key=="InnerSun"): continue
            var hit: Dictionary = surfaces[key].intersect_segment((p+n*0.002)*SCALE,(p-n*0.002)*SCALE)
            if not hit.is_empty():
                valid=true
                break
        if not valid:
            var eye := Vector3(-0.06,0.12,1.0).normalized()
            var scan: Dictionary = surfaces[&"AragoniteCrystals"].intersect_segment((p+eye*4.0)*SCALE,(p-eye*4.0)*SCALE)
            print("OFF ",sd," ",id," ",p," ",n," ",scan)
        check(valid,sd,id+" detached")
        pin_count+=1
    print("SAMPLE ",sd," ",shape," ",bed," ",count," ",genes.keys())
    item.free()
    twin.free()

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var picks := args[0].split(",",false)
    for sd in picks: await validate(int(sd))
    if args.has("sheet"):
        check(forms.size()==10,0,"incomplete forms")
        check(palettes.size()==3,0,"incomplete rocks")
        check(species.size()==17,0,"incomplete badges")
    print("VERIFY ",picks.size()," seeds ",forms.size()," forms ",palettes.size()," rocks ",
            species.size()," unique genes ",pin_count," pins, max ",tris," triangles, failures ",failed)
    quit(1 if failed>0 else 0)
