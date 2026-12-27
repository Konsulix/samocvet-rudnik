## --headless --path godot -s <absolute path>/audit.gd -- <out> 1-160,186,200
## Mesh readback and file writes belong to this off-card test only.
extends SceneTree

var _gen: GDScript
var _dir: String
var _failed := false
var _max_tris := 0

func _init() -> void:
    run.call_deferred()

func _check(ok: bool, why: String) -> void:
    if ok: return
    _failed=true
    push_error(why)

func _test(node: Node3D, sd: int, save: bool) -> int:
    var labels: Dictionary=node.get_meta("astra_genes")
    var marks: Dictionary=node.get_meta("grown")
    var expected: Dictionary=_gen.genes(sd)
    _check(labels==expected and labels.size()<=5 and marks.size()==labels.size(),"bad labels %s"%sd)
    _check(node.has_node("Pitch")==labels.has("obsidian_fall"),"missing fall %s"%sd)
    # Export permanent shells and coatings. GrowthLight, its ring and
    # the normally hidden blades are checked by iter2_life.gd separately.
    var parts := node.get_children().filter(func(n: Node) -> bool:
        return n is MeshInstance3D and not n.has_meta("sprout"))
    var total := 0
    var sig := hash([labels,marks,node.get_meta("glow")])
    var out: FileAccess
    if save:
        out=FileAccess.open(_dir.path_join("%s.bin"%sd),FileAccess.WRITE)
        out.store_32(parts.size())
    for child in parts:
        var mesh: ArrayMesh=child.mesh
        var arrays := mesh.surface_get_arrays(0)
        var v: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
        var n: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
        var uv: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
        var indices := PackedInt32Array()
        if arrays[Mesh.ARRAY_INDEX]!=null:
            indices=arrays[Mesh.ARRAY_INDEX]
        else:
            indices.resize(v.size())
            for i in v.size(): indices[i]=i
        var mat := child.get_active_material(0) as ShaderMaterial
        _check(mat!=null and mat.shader!=null,"missing shader %s"%sd)
        _check(indices.size()%3==0 and v.size()==uv.size() and v.size()==n.size(),"bad arrays %s"%sd)
        for i in v.size():
            if not v[i].is_finite() or not n[i].is_finite() or absf(n[i].length_squared()-1)>0.003:
                _check(false,"bad vertex %s"%sd)
                break
        total+=int(indices.size()/3.0)
        sig=hash([sig,v,n,uv,arrays[Mesh.ARRAY_TEX_UV2],indices,
            mat.get_shader_parameter("cores"),mat.get_shader_parameter("spans"),
            mat.get_shader_parameter("spins"),mat.get_shader_parameter("curls")])
        if child.name=="Pitch":
            var vents: PackedVector4Array=mat.get_shader_parameter("vents")
            var rhythm: PackedVector4Array=mat.get_shader_parameter("rhythm")
            var basin: ShaderMaterial=node.get_node("Glass").mesh.surface_get_material(0)
            _check(vents.size() in [1,2] and vents.size()==rhythm.size(),"bad streams %s"%sd)
            _check(vents==basin.get_shader_parameter("vents") and
                rhythm==basin.get_shader_parameter("rhythm"),"unsynchronised fall %s"%sd)
            sig=hash([sig,vents,rhythm])
        if save:
            var group := 2 if child.name=="Pitch" else int(child.has_meta("crystal"))
            out.store_32(3 if child.name=="Druzy" else group)
            out.store_32(v.size())
            out.store_32(indices.size())
            out.store_buffer(v.to_byte_array())
            out.store_buffer(uv.to_byte_array())
            out.store_buffer(indices.to_byte_array())
    _max_tris=maxi(total,_max_tris)
    _check(total>0 and total<200000,"triangle budget %s"%sd)
    if save: out.store_32(marks.size())
    for key in labels:
        var pin: Array=marks[key][0]
        _check(pin[0].is_finite() and pin[1].is_finite() and is_equal_approx(pin[1].length(),1.0),"bad pin %s"%sd)
        if save:
            out.store_pascal_string(key)
            out.store_buffer(PackedVector3Array(pin).to_byte_array())
    if save:
        out.close()
        print("OBSIDIAN ",sd," ",node.get_meta("composition")," ",total," ",sig," ",labels.keys())
    node.free()
    return sig

func run() -> void:
    _gen=load("res://scripts/astra/obsidian.gd")
    var args := OS.get_cmdline_user_args()
    if args.size()<2 or args[1].strip_edges().is_empty():
        push_error("Provide a destination and a list of obsidian seeds.")
        quit(2)
        return
    _dir=args[0]
    DirAccess.make_dir_recursive_absolute(_dir)
    var seeds := PackedInt64Array()
    for key in args[1].split(",",false):
        var bounds := key.split("-")
        for sd in range(int(bounds[0]),int(bounds[-1])+1): seeds.append(sd)
    for i in seeds.size():
        var sd := seeds[i]
        var worker := Thread.new()
        worker.start(_gen.build.bind(sd))
        while worker.is_alive(): await process_frame
        var node: Node3D=worker.wait_to_finish()
        if not node:
            quit(2)
            return
        var signature := _test(node,sd,true)
        if i%13==0 or args.has("repeat"):
            _check(signature==_test(_gen.build(sd),sd,false),"different builds %s"%sd)
    print("CHECKED ", seeds.size()," MAX_TRIS ",_max_tris," FAILED ",_failed)
    quit(2 if _failed else 0)
