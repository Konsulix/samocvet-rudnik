## Vulkan --path godot -s <absolute script> -- output_dir label seed,seed,... [turn] [game] [form seed] [px size]
## Read back actual instances from the card, independent of placement bounds.
extends SceneTree

const Crag := preload("res://scripts/astra/quartz_crag.gd")
const KINDS := ["fronds","flowers","mushrooms"]
var total := 0
var over := 0
var unsupported := 0
var detached := 0
var by_kind := [0,0,0]
var beyond := [0,0,0]
var uneven := 0
var ground_total := 0
var ground_over := 0
var one_side := 0

func _init() -> void:
    run.call_deferred()

# Recover the upper rim from the finished mesh, without the site's radius.
func outline(mesh: Mesh) -> PackedVector2Array:
    # The centre fan omits its degenerate centre-to-centre triangle.
    var num := Crag.ANGLES
    for j in range(1,Crag.TOP):
        num+=2*maxi(1,roundi(float(j)/Crag.TOP*Crag.ANGLES))
    var v: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    var ring := {}
    # Crag._band starts each triangle with its current outer vertex.
    # Keep encounter order, including any notches which double back.
    var prev := roundi(float(Crag.TOP-1)/Crag.TOP*Crag.ANGLES)
    for i in range(3*(num-prev-Crag.ANGLES),3*num,3):
        ring[Vector2(v[i].x,v[i].z)]=true
    assert(ring.size()==Crag.ANGLES)
    return PackedVector2Array(ring.keys())

func measure(v, sd: int) -> void:
    var obj: Node3D = v.live
    var rock := obj.find_child("Lode",true,false) as MeshInstance3D
    if not rock: return
    obj=rock.get_parent()
    var rim := outline(rock.mesh)
    var surface := TriangleMesh.new()
    var faces := rock.mesh.get_faces()
    var built := surface.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*Crag.MAG)*faces)
    assert(built)
    var off := 0
    var floats := 0
    var heights := [0.0,0.0,0.0]
    var count := 0
    var failed := 0
    var gap := 0.0
    var tris := 0
    var moss := 0
    var front := 0
    var back := 0
    for n in obj.get_children():
        var mesh: Mesh
        var copies := 1
        if n is MeshInstance3D: mesh=n.mesh
        elif n is MultiMeshInstance3D:
            mesh=n.multimesh.mesh
            copies=n.multimesh.instance_count
        if not mesh: continue
        for si in mesh.get_surface_count():
            var data := mesh.surface_get_arrays(si)
            var size: int = data[Mesh.ARRAY_INDEX].size() if data[Mesh.ARRAY_INDEX]!=null else data[Mesh.ARRAY_VERTEX].size()
            tris+=copies*(size/3)
            if n.get_meta("gene","")=="moss": moss+=copies*(size/3)
            if n.get_meta("gene","") in ["moss","lichen"]:
                for j in copies:
                    var xf: Transform3D = n.transform
                    if n is MultiMeshInstance3D: xf*=n.multimesh.get_instance_transform(j)
                    var projection := PackedVector2Array()
                    var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
                    for p in xf*points: projection.append(Vector2(p.x,p.z))
                    var hull := Geometry2D.convex_hull(projection)
                    ground_total+=1
                    if not Geometry2D.clip_polygons(hull,rim).is_empty(): ground_over+=1
    print("TRIS ",sd," ",tris," moss=",moss)
    var span: float = obj.get_meta("mass").span
    for row in obj.get_meta("life_area"): gap=maxf(gap,row[2])
    for m in obj.find_children("*","MultiMeshInstance3D",true,false):
        var index := KINDS.find(m.get_meta("gene",""))
        if index<0: continue
        var mm: MultiMesh = m.multimesh
        var points: PackedVector3Array = mm.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
        var bounds := mm.mesh.get_aabb()
        var cut := bounds.position.y+bounds.size.y*0.15
        var feet := PackedVector3Array()
        for vtx in points:
            if (vtx.length()<=0.07 if index==0 else vtx.y<=cut):
                feet.append(vtx)
        assert(not feet.is_empty())
        for i in mm.instance_count:
            var xf: Transform3D = m.transform*mm.get_instance_transform(i)
            var scale_v := xf.basis.get_scale()
            if scale_v[scale_v.max_axis_index()]-scale_v[scale_v.min_axis_index()]>0.00001: uneven+=1
            if xf.origin.z>0: front+=1
            else: back+=1
            var lo := INF
            var hi := -INF
            var projection := PackedVector2Array()
            for p in xf*points:
                projection.append(Vector2(p.x,p.z))
                var y: float = v.studio.cam.unproject_position(obj.global_transform*p).y
                lo=minf(lo,y)
                hi=maxf(hi,y)
            heights[index]=maxf(heights[index],hi-lo)
            count+=1
            by_kind[index]+=1
            var embedded := false
            var base := PackedVector2Array([Vector2(xf.origin.x,xf.origin.z)])
            for p in xf*feet:
                base.append(Vector2(p.x,p.z))
                if not embedded:
                    var ray := p*Crag.MAG
                    var hit := surface.intersect_segment(ray+Vector3.UP*5*Crag.MAG,ray)
                    if not hit.is_empty(): embedded=true
            if not embedded:
                print("DETACHED ",sd," ",KINDS[index]," ",mm.mesh.resource_path.get_file()," ",xf.origin)
                floats+=1
            if not Geometry2D.clip_polygons(Geometry2D.convex_hull(base),rim).is_empty():
                off+=1
            # Include edges across concave notches. Polygon difference
            # also avoids casting a point-in-polygon ray through a corner.
            var hull := Geometry2D.convex_hull(projection)
            if not Geometry2D.clip_polygons(hull,rim).is_empty():
                for point in projection:
                    if not Geometry2D.is_point_in_polygon(point,rim):
                        failed+=1
                        beyond[index]+=1
                        break
    unsupported+=off
    detached+=floats
    total+=count
    over+=failed
    if not front or not back: one_side+=1
    print("RIM %d %s rock=%.3f gap=%.4f off=%d detached=%d over=%d/%d px=%.1f,%.1f,%.1f front=%d back=%d" % [sd,obj.get_meta("rock_share").kind,rock.get_aabb().size.x/span,gap/span,off,floats,failed,count,heights[0],heights[1],heights[2],front,back])

func run() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size()>3 and args[3].is_valid_float(): load("res://scripts/astra/life_plants.gd").flower_scale=float(args[3])
    var view = load("res://scripts/specimen/spec_view.gd")
    var bridge = load("res://scripts/astra/our_life.gd")
    bridge.kinds=["moss","fern","flowers","fungi","lichen","flies"]
    var reference := args.has("game")
    var px := int(args[args.find("px")+1]) if args.has("px") else 512
    var looks = load("res://scripts/specimen/spec_looks.gd")
    var stones = load("res://scripts/core/stones.gd")
    for value in args[2].split(","):
        var sd := int(value)
        var v = view.new(px,false)
        v.size=Vector2(px,px)
        v.still=true
        root.add_child(v)
        var spec := {astra="quartz",seed=sd,sid="quartz",kind="crystal",gi=2,traits=[]}
        if reference:
            var roll := int(args[args.find("form")+1]) if args.has("form") else sd
            spec={seed=sd,sid="quartz",kind=stones.pick_w(looks.kinds("quartz"),Rng32.new(roll*977)),
                gi=2,traits=["moss"],accents=["flowers","mushrooms","fronds","lichen"],
                shroom=sd%8,flora=sd%8,fly_kinds=[bridge.Flight.TYPES[sd%5]]}
        await v.show_spec(spec)
        if not reference:
            var pilot = v.live.find_children("*","Node3D",true,false).filter(func(n): return n.has_method("update_pose"))[0]
            pilot.set_process(false)
            for frame in 600:
                pilot.update_pose(1.0/60)
                if pilot.fly.state==pilot.fly.SIT: break
        for i in 4: await RenderingServer.frame_post_draw
        if not reference: measure(v,sd)
        else:
            var models := []
            for m in v.live.find_children("*","MultiMeshInstance3D",true,false):
                if m.has_meta("stand"): models.append(m.multimesh.mesh.resource_path.get_file())
            print("GAME ",sd," ",spec.kind," ",models)
        var path := args[0].path_join("%s_%d.png" % [args[1],sd])
        var err: int = v.studio.vp.get_texture().get_image().save_png(path)
        assert(err==OK)
        if args.has("turn"):
            v.live.transform=Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)*v.live.transform
            for i in 4: await RenderingServer.frame_post_draw
            err=v.studio.vp.get_texture().get_image().save_png(path.get_basename()+"_back.png")
            assert(err==OK)
        v.free()
    print("FOOT off=",unsupported," detached=",detached,"/",total)
    print("CROWNS ",beyond," / ",by_kind," ",KINDS)
    print("OVERHANG ",args[1]," ",over,"/",total)
    print("GROUND ",ground_over,"/",ground_total," UNEVEN ",uneven," ONE_SIDE ",one_side)
    quit(int(unsupported+detached+uneven+ground_over>0))
