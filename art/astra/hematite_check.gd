## --headless --path godot --script <absolute>/hematite_check.gd --
## seeds=1-48,99,133 [repeat] [out=<existing directory for binary geometry>]
## No scene access or GPU readback in the worker.
extends SceneTree

const Generator := preload("res://scripts/astra/hematite.gd")
const Roll := preload("res://scripts/astra/hematite_plan.gd")

var ids := PackedInt64Array()
var folder := ""
var verify_twice := false
var failures := 0

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg=="repeat": verify_twice = true
        if arg.begins_with("out="): folder = arg.trim_prefix("out=")
        if arg.begins_with("seeds="):
            for token in arg.trim_prefix("seeds=").split(",",false):
                var bounds := token.split("-")
                if bounds.size()==2:
                    for i in range(int(bounds[0]),int(bounds[1])+1): ids.append(i)
                else: ids.append(int(token))
    if ids.is_empty():
        for i in range(1,49): ids.append(i)
    _run.call_deferred()

func _require(test: bool, sd: int, reason: String) -> void:
    if test: return
    print("HEMATITE FAIL ",sd," ",reason)
    failures += 1

func _make(sd: int) -> Node3D:
    return Generator.build(sd)

func _run() -> void:
    var all := {}
    for sd in ids:
        var worker := Thread.new()
        worker.start(_make.bind(sd))
        while worker.is_alive(): await process_frame
        var piece := worker.wait_to_finish() as Node3D
        var code := _inspect(piece,sd,true)
        all.merge(piece.get_meta("astra_genes"))
        piece.free()
        if verify_twice:
            var other := _make(sd)
            var again := _inspect(other,sd,false)
            _require(again==code,sd,"non-reproducible geometry or metadata")
            other.free()
    print("HEMATITE CHECK ",ids.size()," worker builds, replay=",verify_twice," failures=",failures," badges=",all)
    quit(1 if failures>0 else 0)

func _inspect(n: Node3D, sd: int, report: bool) -> int:
    var names: Dictionary = n.get_meta("astra_genes",{})
    var points: Dictionary = n.get_meta("grown",{})
    var plan := Roll.new(sd)
    _require(n.name=="Hematite",sd,"title")
    _require(names==Generator.genes(sd),sd,"gene list")
    _require(points.size()==names.size() and points.has_all(names.keys()),sd,"pins "+str(points.keys()))
    var code := hash([names,points,n.get_meta("glow"),n.get_meta("composition"),n.get_meta("mass"),n.get_meta("palette"),n.get_meta("rock_share"),n.get_meta("life_spots")])
    var parts := 0
    var tris := 0
    var output: FileAccess
    if report and not folder.is_empty():
        output = FileAccess.open(folder.path_join(str(sd)+".bin"),FileAccess.WRITE)
        output.store_32(plan.form)
        output.store_32(points.size())
        for key in points:
            output.store_pascal_string(key)
            output.store_buffer(PackedVector3Array(points[key][0]).to_byte_array())
    for key in points:
        var p: Vector3 = points[key][0][0]
        var dir: Vector3 = points[key][0][1]
        _require(p.is_finite() and dir.is_normalized(),sd,"invalid pin "+key)
    for item in n.get_children():
        if not item is MeshInstance3D: continue
        parts += 1
        var mesh: ArrayMesh = item.mesh
        var bounds := mesh.get_aabb()
        _require(bounds.is_finite() and bounds.has_volume(),sd,"invalid bounds")
        var data := mesh.surface_get_arrays(0)
        var v: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
        var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
        _require(v.size()==normals.size() and v.size()%3==0,sd,"invalid triangles")
        tris += floori(v.size()/3.0)
        if output:
            output.store_pascal_string(item.name)
            output.store_32(v.size())
            output.store_buffer(v.to_byte_array())
        code = hash([code,item.name,item.transform,data])
    _require(parts<=12 and tris<200000,sd,"mobile limits")
    if report:
        print("HEMATITE OK ",sd," ",plan.form," ",plan.host," ",tris," ",names.keys()," ",code)
    return code
