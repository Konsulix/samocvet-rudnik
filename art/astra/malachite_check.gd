## Godot --headless --path godot -s <absolute path> -- census <json>
## ... -- check 1 48 [integrity] [open]  or ... -- check 1,3,7 0 [integrity]
## ... -- contract   or   ... -- garden 1 2000
extends SceneTree

const Stone := preload("res://scripts/astra/malachite.gd")
var errors := 0

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    if args[0]=="census":
        census(args[1])
    elif args[0]=="contract":
        contract()
    elif args[0]=="garden":
        # The real life bridge needs the game's shader autoloads.
        garden.call_deferred(int(args[1]),int(args[2]))
        return
    else:
        var seeds := []
        if args[1].contains(","):
            for key in args[1].split(","): seeds.append(int(key))
        else:
            seeds=range(int(args[1]),int(args[2])+1)
        for sd: int in seeds:
            check(sd,int(args[3]) if args.size()>3 else 100)
    print("MALACHITE errors ",errors)
    quit(int(errors>0))

func contract() -> void:
    for sd in [1,3,6,10,15,28,37,48,74,84,143,230,467,1514,1851]:
        var pristine := Stone.build(sd)
        for integ in [100,88,87,70,69,50,49,0]:
            var stone := Stone.build(sd,{integ=integ})
            var form: String = stone.get_meta("composition")
            require(stone.get_meta("astra_genes")==Stone.genes(sd),sd,"integrity changed genes")
            require(form==pristine.get_meta("composition"),sd,"integrity changed form")
            var m: Dictionary = stone.get_meta("mass")
            var ref: Dictionary = pristine.get_meta("mass")
            require(m.rock==ref.rock and m.units>0.0,sd,"rock or ore")
            if integ>=88:
                require(stone.get_meta("life_geometry")==pristine.get_meta("life_geometry"),sd,"determinism")
                require(m==ref,sd,"pristine mass")
            elif integ==0:
                require(m.units<ref.units,sd,"no volume lost")
            require(not stone.get_meta("life_spots").is_empty(),sd,"no seats")
            stone.free()
        pristine.free()
    var maximum := 0.0
    for sd in range(1,65):
        var small := Stone.companion_piece(sd,0.12)
        var large := Stone.companion_piece(sd,0.36)
        var a: MeshInstance3D = small.get_child(0)
        var b: MeshInstance3D = large.get_child(0)
        var box := a.get_aabb()
        require(small.get_child_count()==1 and a.has_meta("crystal"),sd,"small cluster")
        require(box.position.y<0 and box.end.y>0.07,sd,"base plane")
        require((3.0*box.size).is_equal_approx(b.get_aabb().size),sd,"scale")
        for p in a.mesh.get_faces():
            maximum=maxf(maximum,Vector2(p.x,p.z).length()/0.12)
        small.free()
        large.free()
    require(maximum<=1.0,0,"companion exceeds slot")
    print("CONTRACT 15 seeds x 8 boundaries, 64 companion pairs. Max radial extent / size ",maximum)

# In the game the bridge decides what can actually take root after
# the specimen roll. Count those chips separately, including the pilot.
func _triangles(obj: Node) -> int:
    var n := 0
    var mesh: Mesh
    var copies := 1
    if obj is MeshInstance3D: mesh=obj.mesh
    if obj is MultiMeshInstance3D:
        mesh=obj.multimesh.mesh
        copies=obj.multimesh.instance_count
    if mesh:
        for i in mesh.get_surface_count():
            var elements: int
            if mesh is ArrayMesh:
                elements=mesh.surface_get_array_index_len(i)
                if elements<=0: elements=mesh.surface_get_array_len(i)
            else:
                var data := mesh.surface_get_arrays(i)
                elements=len(data[Mesh.ARRAY_VERTEX] if data[Mesh.ARRAY_INDEX]==null else data[Mesh.ARRAY_INDEX])
            n+=(elements/3)*copies
    for part in obj.get_children():
        n+=_triangles(part)
    return n

func garden(first: int, last: int) -> void:
    var bridge: GDScript = load("res://scripts/astra/our_life.gd")
    var realized := {}
    var requests := {}
    for sd in range(first,last+1):
        for kind in bridge.call("roll",sd):
            requests[kind]=requests.get(kind,0)+1
        var start := Time.get_ticks_usec()
        var obj := Stone.build(sd)
        var middle := Time.get_ticks_usec()
        bridge.call("grow_rolled",obj,sd)
        var end := Time.get_ticks_usec()
        var chips: Dictionary = obj.get_meta("astra_genes")
        var marks: Dictionary = obj.get_meta("grown")
        var count := _triangles(obj)
        require(count<200000,sd,"budget with life")
        require(obj.has_meta("astra_life_applied"),sd,"no bridge")
        require(chips.has_all(Stone.genes(sd).keys()),sd,"lost mineral gene")
        var plants := []
        for key: String in chips:
            if key.begins_with("life_"):
                realized[key]=realized.get(key,0)+1
                require(marks.has(key) and marks[key][0][0].is_finite(),sd,"life pin")
                plants.append(key)
        print("GARDEN ",sd," ",(middle-start)*0.001," ",(end-middle)*0.001," ",count," ",plants)
        obj.free()
    print("GARDENS ",first,"-",last," requested ",requests," realized ",realized)
    print("MALACHITE errors ",errors)
    quit(int(errors>0))

func census(path: String) -> void:
    var rolls := []
    var counts := {}
    var duration := 0
    for sd in range(1,2001):
        var start := Time.get_ticks_usec()
        var badges := Stone.genes(sd)
        duration+=Time.get_ticks_usec()-start
        var shape: String = Stone.roll(sd).form
        var share := Stone.rock_share(sd)
        for key in [shape,share.kind]+badges.keys(): counts[key]=counts.get(key,0)+1
        rolls.append({seed=sd,form=shape,rock=share.kind,genes=badges})
    var f := FileAccess.open(path,FileAccess.WRITE)
    f.store_string(JSON.stringify(rolls))
    f.close()
    print("CENSUS 2000 seeds ",counts," genes() ",duration*0.001," ms")

func require(flag: bool, sd: int, issue: String) -> void:
    if flag: return
    print("FAIL ",sd," ",issue)
    errors+=1

func check(sd: int, integ: int) -> void:
    var t := Time.get_ticks_usec()
    var obj := Stone.build(sd,{integ=integ})
    var ms := (Time.get_ticks_usec()-t)*0.001
    var names := Stone.genes(sd)
    var marks: Dictionary = obj.get_meta("grown")
    var mass: Dictionary = obj.get_meta("mass")
    var dense: Array = obj.get_meta("life_area")
    var sites: Array = obj.get_meta("life_spots")
    var slot: Dictionary = obj.get_meta("companion_slot")
    require(names==obj.get_meta("astra_genes") and names.size()<=5,sd,"catalog")
    require(marks.keys()==names.keys(),sd,"mark keys")
    for key in marks:
        require(not marks[key].is_empty(),sd,"missing pin "+key)
        for mark in marks[key]:
            require(mark.size()==2 and mark[0].is_finite() and mark[1].is_normalized(),sd,"pin "+key)
    require(obj.get_meta("rock_share")==Stone.rock_share(sd),sd,"share")
    require(not dense.is_empty() and not sites.is_empty() and not slot.is_empty(),sd,"empty survey")
    if not slot.is_empty(): verify_roots(obj,sd,dense,sites,slot)
    require(mass.rock>0 and mass.min>0 and mass.units>0 and mass.span>0,sd,"mass")
    var tris := 0
    var ore := 0.0
    var rock := 0.0
    for part in obj.get_children():
        if not part is MeshInstance3D: continue
        var mesh: Mesh = part.mesh
        var vertices := mesh.get_faces()
        tris+=vertices.size()/3
        if not part.has_meta("base") and not part.has_meta("crystal"): continue
        var six := 0.0
        for i in range(0,vertices.size(),3):
            six+=vertices[i].dot(vertices[i+1].cross(vertices[i+2]))
        if part.has_meta("base"): rock+=absf(six)/6
        else: ore+=absf(six)/6
    require(absf(mass.units-ore)<0.00015 and absf(rock*1.47-mass.rock)<0.00015,sd,"volume")
    require(tris<200000,sd,"triangle budget")
    print("CHECK ",sd," ",obj.get_meta("composition")," ",ms," ms ",tris," triangles ",
        sites.size()," ",dense.size()," ",slot.get("size",0)," ",mass.units," ",names.keys())
    obj.free()

# Independent of the polygon tests used at build time. Cast to the actual
# triangles from each root and the reserve, in the same frame as the card.
func verify_roots(obj: Node3D, sd: int, dense: Array, sparse: Array, slot: Dictionary) -> void:
    var geometry: Array = obj.get_meta("life_geometry")
    var bed: Array = obj.get_meta("life_top")
    var ore := PackedVector3Array()
    for j in geometry.size():
        if j!=1: ore.append_array(geometry[j])
    var tm := TriangleMesh.new()
    var scale_v := 256.0
    tm.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*scale_v)*ore)
    if OS.get_cmdline_user_args().has("open"):
        exposed(obj,sd,tm,bed)
        var guest: String = Stone.roll(sd).guest
        if not guest.is_empty():
            var host: PackedVector3Array = geometry[0]+geometry[1]
            if geometry.size()>3: host.append_array(geometry[3])
            var index := TriangleMesh.new()
            index.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*scale_v)*host)
            var aim: Vector3 = obj.get_meta("grown")[guest][0][0]
            var hit := index.intersect_segment(Vector3(0,1.58,6.6)*scale_v,aim*scale_v)
            require(hit.is_empty(),sd,"occluded companion")
    for row: Array in dense+sparse+[[slot.pos,slot.normal,slot.size]]:
        var p: Vector3 = row[0]
        require(p.is_finite() and row[1].is_normalized() and row[2]>0,sd,"invalid root")
        var hit: Dictionary = bed[0].intersect_segment((p+Vector3.UP)*bed[1],(p-Vector3.UP)*bed[1])
        require(not hit.is_empty() and hit.position.distance_to(p*bed[1])<0.00005*bed[1],sd,"rock contact")
        var sky := tm.intersect_segment(p*scale_v,(p+Vector3.UP*5)*scale_v)
        require(sky.is_empty(),sd,"covered root")

# Orthographic top view before life. Exclude subvertical walls and test
# visibility from the actual ledge instead of counting buried roots.
func exposed(obj: Node3D, sd: int, tm: TriangleMesh, bed: Array) -> void:
    var support := 0
    var clear := 0
    var box: AABB = obj.get_node("Matrix").get_aabb()
    for i in 32:
        for j in 28:
            var x := box.position.x+(i+0.5)*box.size.x/32.0
            var z := box.position.z+(j+0.5)*box.size.z/28.0
            var hit: Dictionary = bed[0].intersect_segment(Vector3(x,4,z)*bed[1],Vector3(x,-4,z)*bed[1])
            if hit.is_empty() or hit.normal.y<0.24: continue
            support+=1
            if tm.intersect_segment(hit.position*256.0/bed[1],Vector3(x,4,z)*256.0).is_empty():
                clear+=1
    print("EXPOSED ",sd," ",obj.get_meta("rock_share").kind," ",float(clear)/maxi(1,support))
