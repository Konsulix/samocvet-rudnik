## Vulkan --path godot -s <absolute script> -- output_dir label seed,seed,...
## Read back actual instances from the card, independent of placement bounds.
extends SceneTree

const Crag := preload("res://scripts/astra/quartz_crag.gd")
const KINDS := ["fronds","flowers","mushrooms"]
var total := 0
var over := 0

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
    var heights := [0.0,0.0,0.0]
    var count := 0
    var failed := 0
    var gap := 0.0
    var tris := 0
    var moss := 0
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
    print("TRIS ",sd," ",tris," moss=",moss)
    var span: float = obj.get_meta("mass").span
    for row in obj.get_meta("life_area"): gap=maxf(gap,row[2])
    for m in obj.find_children("*","MultiMeshInstance3D",true,false):
        var index := KINDS.find(m.get_meta("gene",""))
        if index<0: continue
        var mm: MultiMesh = m.multimesh
        var points: PackedVector3Array = mm.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
        for i in mm.instance_count:
            var xf: Transform3D = m.transform*mm.get_instance_transform(i)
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
            # Include edges across concave notches. Polygon difference
            # also avoids casting a point-in-polygon ray through a corner.
            var hull := Geometry2D.convex_hull(projection)
            if not Geometry2D.clip_polygons(hull,rim).is_empty(): failed+=1
    total+=count
    over+=failed
    print("RIM %d %s rock=%.3f gap=%.4f over=%d/%d px=%.1f,%.1f,%.1f" % [sd,obj.get_meta("rock_share").kind,rock.get_aabb().size.x/span,gap/span,failed,count,heights[0],heights[1],heights[2]])

func run() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size()>3 and args[3].is_valid_float(): load("res://scripts/astra/life_plants.gd").flower_scale=float(args[3])
    var view = load("res://scripts/specimen/spec_view.gd")
    var bridge = load("res://scripts/astra/our_life.gd")
    bridge.kinds=["moss","fern","flowers","fungi","lichen","flies"]
    var reference := args.has("game")
    var looks = load("res://scripts/specimen/spec_looks.gd")
    var stones = load("res://scripts/core/stones.gd")
    for value in args[2].split(","):
        var sd := int(value)
        var v = view.new(512,false)
        v.size=Vector2(512,512)
        v.still=true
        root.add_child(v)
        var spec := {astra="quartz",seed=sd,sid="quartz",kind="crystal",gi=2,traits=[]}
        if reference:
            spec={seed=sd,sid="quartz",kind=stones.pick_w(looks.kinds("quartz"),Rng32.new(sd*977)),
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
        var path := args[0].path_join("%s_%d.png" % [args[1],sd])
        var err: int = v.studio.vp.get_texture().get_image().save_png(path)
        assert(err==OK)
        if args.has("turn"):
            v.live.transform=Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)*v.live.transform
            for i in 4: await RenderingServer.frame_post_draw
            err=v.studio.vp.get_texture().get_image().save_png(path.get_basename()+"_back.png")
            assert(err==OK)
        v.free()
    print("OVERHANG ",args[1]," ",over,"/",total)
    quit()
