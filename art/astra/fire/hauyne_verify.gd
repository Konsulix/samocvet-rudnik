## Independent checks on the returned scene. Build on a worker. Inspect
## mesh data here after the worker finishes, never in the generator itself.
## --headless --path godot -s <absolute path> -- 1-48 83,128 repeat
extends SceneTree

var generator: GDScript
var errors := 0
var count := 0
var blocked := 0
var labels := 0
var maximum := 0
var tested := {}
var all_badges := {}
var repeat := false
var condition := false
var openness := {}
var slowest := 0

func _init() -> void:
    _run.call_deferred()

func _build(sd: int) -> Node3D:
    return generator.call("build",sd)

func _run() -> void:
    generator = load("res://scripts/astra/hauyne.gd") as GDScript
    var args := OS.get_cmdline_user_args()
    var seeds := PackedInt64Array()
    for arg in args:
        if arg=="sprouts": continue
        if arg=="condition":
            condition = true
        elif arg=="repeat":
            repeat = true
        elif not arg.contains(",") and arg.contains("-") and not arg.begins_with("-"):
            for sd in range(int(arg.get_slice("-",0)),int(arg.get_slice("-",1))+1):
                seeds.append(sd)
        else:
            for sd in arg.split(",",false): seeds.append(int(sd))
    if args.has("sprouts"):
        for sd in range(1,2001):
            if generator.genes(sd).has("sprout"): seeds.append(sd)
    for sd in seeds:
        var start := Time.get_ticks_usec()
        var worker := Thread.new()
        worker.start(_build.bind(sd))
        while worker.is_alive():
            await process_frame
        var piece := worker.wait_to_finish() as Node3D
        slowest = maxi(slowest,(Time.get_ticks_usec()-start)/1000)
        if not piece:
            _error(sd,"build")
            continue
        if repeat:
            var other := _build(sd)
            if not _same(piece,other):
                _error(sd,"repeat failed")
            other.free()
        _inspect(sd,piece)
        if condition:
            var prev := INF
            var last := -1.0
            for value in [100,88,87,70,69,50,49,0]:
                var sample: Node3D = generator.build(sd,{integ=value})
                var units: float = sample.get_meta("mass").units
                var keys: Array = sample.get_meta("astra_genes").keys()
                if keys!=piece.get_meta("astra_genes").keys() or not sample.get_meta("grown").has_all(keys):
                    _error(sd,"changed genes at "+str(value))
                if value==100 and units!=piece.get_meta("mass").units: _error(sd,"default condition")
                if value in [88,70,50,0]:
                    if last!=units: _error(sd,"condition boundary "+str(value))
                elif units>=prev: _error(sd,"volume did not fall at "+str(value))
                prev = units
                last = units
                sample.free()
        count += 1
        piece.free()
    print("VERIFY ",count," builds, repeat=",repeat," failures=",errors,
        " labels=",labels," obstructed=",blocked," max_triangles=",maximum)
    print("LAYOUTS ",tested," slowest worker including dispatch ",slowest)
    for k in openness: print("OPEN ",k," ",openness[k].x/openness[k].y," n=",openness[k].y)
    print("BADGES ",all_badges)
    quit(1 if errors>0 or count==0 else 0)

func _same(a: Node3D,b: Node3D) -> bool:
    if a.get_child_count()!=b.get_child_count(): return false
    for key in a.get_meta_list():
        if key=="life_top": continue # Different CPU acceleration structures
        if a.get_meta(key)!=b.get_meta(key):
            print("META ",key)
            return false
    for j in a.get_child_count():
        var left := a.get_child(j) as MeshInstance3D
        var right := b.get_child(j) as MeshInstance3D
        if left==null and right==null: continue
        if not left or not right: return false
        if left.name!=right.name or left.transform!=right.transform:
            print("TRANSFORM ",left.name," ",right.name)
            return false
        if left.mesh.surface_get_arrays(0)!=right.mesh.surface_get_arrays(0): return false
        var lm := left.mesh.surface_get_material(0) as ShaderMaterial
        var rm := right.mesh.surface_get_material(0) as ShaderMaterial
        if lm.shader!=rm.shader: return false
        for param in lm.shader.get_shader_uniform_list():
            var lhs: Variant = lm.get_shader_parameter(param.name)
            var rhs: Variant = rm.get_shader_parameter(param.name)
            if lhs is Texture: continue
            if lhs!=rhs: return false
    return true

func _error(sd: int,message: String) -> void:
    errors += 1
    print("FAIL ",sd," ",message)

func _inspect(sd: int, piece: Node3D) -> void:
    var genes: Dictionary = piece.get_meta("astra_genes")
    var points: Dictionary = piece.get_meta("grown")
    var form: String = piece.get_meta("composition")
    tested[form] = tested.get(form,0)+1
    if genes.size()>5 or points.size()!=genes.size(): _error(sd,"badge count")
    var fast: Dictionary = generator.genes(sd)
    if fast.has("irid"):
        var area: float = piece.get_meta("irid_area")
        if not (area>0.0 and area<=1.0): _error(sd,"film fraction")
        fast.irid = "Rainbow film %d%%" % roundi(area*100.0)
    if fast!=genes: _error(sd,"fast genes differ")
    var share: Dictionary = generator.rock_share(sd)
    if share!=piece.get_meta("rock_share"): _error(sd,"rock share")
    if share.kind!="none":
        openness[share.kind] = openness.get(share.kind,Vector2.ZERO)+Vector2(piece.get_meta("rock_open"),1.0)
    var mass: Dictionary = piece.get_meta("mass")
    if (mass.rock==0.0)!=genes.has("floater") or mass.units<=0.0 or not piece.has_meta("palette"): _error(sd,"mass or palette")
    if genes.has("sprout")!=piece.has_meta("sprout"): _error(sd,"sprout")
    var model := []
    var triangles := 0
    var full := AABB()
    for part in piece.get_children():
        var child := part as MeshInstance3D
        if not child: continue
        var mesh := child.mesh
        var box := child.transform*mesh.get_aabb()
        full = box if not full.has_volume() else box.merge(full)
        if not box.has_volume(): _error(sd,"bounds")
        if mesh.get_surface_count()!=1: _error(sd,"surface count")
        var data := mesh.surface_get_arrays(0)
        var v: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
        var n: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
        var indices := PackedInt32Array()
        if data[Mesh.ARRAY_INDEX]!=null: indices=data[Mesh.ARRAY_INDEX]
        else:
            indices.resize(v.size())
            for j in v.size(): indices[j]=j
        if v.size()!=n.size() or v.is_empty(): _error(sd,"mesh buffers")
        for j in v.size():
            if not v[j].is_finite() or not n[j].is_finite() or absf(n[j].length_squared()-1)>0.01:
                _error(sd,"vertex or normal in "+child.name+" at "+str(j))
                break
        for id in indices:
            if id<0 or id>=v.size():
                _error(sd,"triangle index")
                break
        triangles += indices.size()
        if not child.has_meta("sprout"):
            model.append([child.name,child.transform*v,indices,box])
    maximum = maxi(maximum,roundi(triangles/3.0))
    if triangles>=600000: _error(sd,"triangle limit")
    var view := Vector3(0,0.085,1).normalized()
    for key in genes:
        all_badges[genes[key]] = all_badges.get(genes[key],0)+1
        labels += 1
        if not points.has(key) or points[key].is_empty():
            _error(sd,"no pin for "+key)
            continue
        var pin: Array = points[key][0]
        var p: Vector3 = pin[0]
        var n: Vector3 = pin[1]
        if not p.is_finite() or not n.is_finite() or absf(n.length_squared()-1.0)>0.001:
            _error(sd,"bad anchor "+key)
        if not full.grow(0.001).has_point(p): _error(sd,"anchor bounds "+key)
        var lens := (view*5.7+full.get_center()-p).normalized()
        var highest := 0.0
        var obstruction := ""
        var near := INF
        for part in model:
            var box: AABB = part[3]
            if box.grow(0.001).intersects_ray(p,lens)==null: continue
            var verts: PackedVector3Array = part[1]
            var order: PackedInt32Array = part[2]
            # A face-centre vertex sits exactly on a fan of triangle edges.
            # A ray alone can miss all those shared edges at float precision.
            if box.grow(0.001).has_point(p):
                for v in verts: near = minf(near,v.distance_squared_to(p))
            for j in range(0,order.size(),3):
                var a := verts[order[j]]
                var b := verts[order[j+1]]
                var c := verts[order[j+2]]
                if p.x>=minf(a.x,minf(b.x,c.x))-0.001 and p.x<=maxf(a.x,maxf(b.x,c.x))+0.001:
                    var probe: Variant = Geometry3D.ray_intersects_triangle(p+0.006*n,-n,a,b,c)
                    if probe!=null:
                        near = minf(near,p.distance_squared_to(probe))
                var hit: Variant = Geometry3D.ray_intersects_triangle(p+0.002*lens,lens,a,b,c)
                if hit!=null:
                    var dz := p.distance_to(hit)
                    if dz>highest:
                        highest = dz
                        obstruction = part[0]
        if near>0.000001: _error(sd,"anchor outside mesh "+key+" "+str(near))
        if highest>0.018:
            print("HIDDEN ",sd," ",genes[key]," by ",obstruction," %.3f"%highest)
            blocked += 1
