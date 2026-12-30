## Run headless in the game project. Pass a list of seed numbers after --.
## Inspect detached results on the main thread. The generator itself never
## reads a mesh or texture back from the rendering server.
extends SceneTree

const Galena := preload("res://scripts/astra/galena.gd")
const DEFAULTS := [0,1,2,5,6,9,12,13,16,24,27,39,40,58,60,66,77,83,92,96,102,130,154,156,163,187,218,305,528,1027,-1,2147483647]
var errors := 0
var checked := 0
var total_triangles := 0
var max_maps := 0
var seen := {}

func _init() -> void:
    _run.call_deferred()

func _test(ok: bool, sd: int, reason: String) -> void:
    if ok: return
    print("FAIL ",sd," ",reason)
    errors += 1

func _mesh(sd: int, label: String, data: Array) -> int:
    var positions: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
    var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
    var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
    var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
    var finite := true
    for i in positions.size():
        if not (positions[i].is_finite() and normals[i].is_normalized() and uv[i].is_finite()):
            finite = false
            break
        if not is_finite(colors[i].r+colors[i].g+colors[i].b+colors[i].a):
            finite = false
            break
    _test(finite,sd,label+" nonfinite coordinates or nonunit normal")
    for slot: int in [Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM1]:
        if data[slot]==null: continue
        for value: float in data[slot]:
            if not is_finite(value):
                _test(false,sd,label+" nonfinite custom attribute")
                break
    if data[Mesh.ARRAY_INDEX]==null:
        _test(positions.size()%3==0,sd,label+" triangle list")
        return int(positions.size()/3.)
    var ids: PackedInt32Array = data[Mesh.ARRAY_INDEX]
    _test(ids.size()%3==0,sd,label+" index count")
    for index in ids:
        if index<0 or index>=positions.size():
            _test(false,sd,label+" invalid index")
            return 0
    var reversed := 0
    var flat := 0
    var area := .0
    for i in range(0,ids.size(),3):
        var p := positions[ids[i]]
        var plane := (positions[ids[i+1]]-p).cross(positions[ids[i+2]]-p)
        if plane.length_squared()<1e-22: flat += 1
        var dot := plane.dot(normals[ids[i]])
        if dot>1e-11:
            reversed += 1
            area += dot*.5
    if flat or reversed:
        print("FACETS ",sd," ",label," small ",flat," reverse ",reversed," area ",area)
    _test(reversed==0,sd,label+" inconsistent winding")
    return int(ids.size()/3.)

func _compare(sd: int, a: Node3D, b: Node3D) -> void:
    _test(a.name==Galena.TITLE and not a.is_inside_tree(),sd,"root")
    _test(a.get_child_count()==b.get_child_count() and a.get_child_count()>0,sd,"mesh count")
    for key in ["composition","matrix","astra_genes","grown","face","face_at","sway","glow","palette","astra_palette","mass","rock_share","irid_area","life_spots","life_area"]:
        _test(a.has_meta(key) and a.get_meta(key)==b.get_meta(key),sd,"metadata "+key)
    var genes: Dictionary = a.get_meta("astra_genes")
    var points: Dictionary = a.get_meta("grown")
    _test(genes==Galena.genes(sd),sd,"seed-only prediction")
    _test(a.get_meta("rock_share")==Galena.rock_share(sd),sd,"rock roll")
    var maps := {}
    var triangles := 0
    var bounds := AABB()
    for i in a.get_child_count():
        if not a.get_child(i) is MeshInstance3D: continue
        var left: MeshInstance3D = a.get_child(i)
        var right: MeshInstance3D = b.get_child(i)
        _test(left.name==right.name and left.transform==right.transform,sd,"object")
        bounds = bounds.merge(left.transform*left.get_aabb())
        var data := left.mesh.surface_get_arrays(0)
        var other := right.mesh.surface_get_arrays(0)
        _test(data==other,sd,"geometry "+str(left.name))
        triangles += _mesh(sd,str(left.name),data)
        var mat: ShaderMaterial = left.mesh.surface_get_material(0)
        var again: ShaderMaterial = right.mesh.surface_get_material(0)
        _test(mat.shader==again.shader and mat.shader.resource_path.begins_with("res://shaders/astra/"),sd,"shader")
        for item in mat.get_property_list():
            var prop: String = item.name
            if not prop.begins_with("shader_parameter/"): continue
            var value: Variant = mat.get(prop)
            if value is Texture2D:
                var size: Vector2 = value.get_size()
                maps[value] = true
                _test(maxf(size.x,size.y)<=1024. and minf(size.x,size.y)>0.,sd,prop+" map size")
                _test(again.get(prop).get_size()==size,sd,prop+" repeated size")
            else:
                _test(value==again.get(prop),sd,prop+" differs")
    _test(genes.size()==points.size() and genes.size()<=5,sd,"gene count")
    for key in genes:
        seen[key] = true
        var p: Vector3 = points[key][0][0]
        var n: Vector3 = points[key][0][1]
        _test(p.is_finite() and n.is_normalized() and bounds.grow(.001).has_point(p),sd,"anchor "+key)
    _test(triangles>0 and triangles<200000,sd,"triangle count")
    _test(maps.size()<=7 and maps.size()>0,sd,"shared maps")
    max_maps = maxi(max_maps,maps.size())
    total_triangles += triangles
    checked += 1
    print("CHECK ",sd," ",a.get_meta("matrix")," ",triangles," triangles ",maps.size()," maps ",genes.keys())

func _run() -> void:
    var seeds := []
    for arg in OS.get_cmdline_user_args(): seeds.append(int(arg))
    if seeds.is_empty(): seeds = DEFAULTS
    for sd: int in seeds:
        var worker := Thread.new()
        if worker.start(Galena.build.bind(sd))!=OK:
            quit(2)
            return
        while worker.is_alive(): await process_frame
        var item: Node3D = worker.wait_to_finish()
        var again := Galena.build(sd,{integ=88})
        _compare(sd,item,again)
        item.free()
        again.free()
        await process_frame
    print("RESULT ",checked," seeds, ",seen.size()," genes, max ",max_maps," maps, ",total_triangles," triangles in total. Failures ",errors)
    quit(1 if errors or checked!=seeds.size() else 0)
