## Vulkan --path godot -s <absolute script> -- output_dir label seed,seed,...
## Read back actual instances from the card, independent of placement bounds.
extends SceneTree

const Crag := preload("res://scripts/astra/quartz_crag.gd")
const Plants := preload("res://scripts/astra/life_plants.gd")
const KINDS := ["fronds","flowers","mushrooms"]
var total := 0
var over := 0

func _init() -> void:
    run.call_deferred()

# The outer ring is shared by the cap and the first band of the wall.
func outline(mesh: Mesh) -> PackedVector2Array:
    # The centre fan omits its degenerate centre-to-centre triangle.
    var num := Crag.ANGLES
    for j in range(1,Crag.TOP):
        num+=2*maxi(1,roundi(float(j)/Crag.TOP*Crag.ANGLES))
    var v: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    var cap := {}
    for i in range(3*num): cap[v[i]]=true
    var ring := {}
    for i in range(3*num,3*num+6*Crag.ANGLES):
        if cap.has(v[i]): ring[Vector2(v[i].x,v[i].z)]=true
    assert(ring.size()==Crag.ANGLES)
    var points := ring.keys()
    points.sort_custom(func(a: Vector2,b: Vector2): return a.angle()<b.angle())
    return PackedVector2Array(points)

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
            var outside := false
            for p in xf*points:
                if not outside and not Geometry2D.is_point_in_polygon(Vector2(p.x,p.z),rim):
                    outside=true
                var y: float = v.studio.cam.unproject_position(obj.global_transform*p).y
                lo=minf(lo,y)
                hi=maxf(hi,y)
            heights[index]=maxf(heights[index],hi-lo)
            count+=1
            if outside: failed+=1
    total+=count
    over+=failed
    print("RIM %d %s rock=%.3f gap=%.4f over=%d/%d px=%.1f,%.1f,%.1f" % [sd,obj.get_meta("rock_share").kind,rock.get_aabb().size.x/span,gap/span,failed,count,heights[0],heights[1],heights[2]])

func run() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size()>3: Plants.flower_scale=float(args[3])
    var view = load("res://scripts/specimen/spec_view.gd")
    var bridge = load("res://scripts/astra/our_life.gd")
    bridge.kinds=["moss","fern","flowers","fungi","lichen","flies"]
    for value in args[2].split(","):
        var sd := int(value)
        var v = view.new(512,false)
        v.size=Vector2(512,512)
        v.still=true
        root.add_child(v)
        await v.show_spec({astra="quartz",seed=sd,sid="quartz",kind="crystal",gi=2,traits=[]})
        var pilot = v.live.find_children("*","Node3D",true,false).filter(func(n): return n.has_method("update_pose"))[0]
        pilot.set_process(false)
        for frame in 600:
            pilot.update_pose(1.0/60)
            if pilot.fly.state==pilot.fly.SIT: break
        for i in 4: await RenderingServer.frame_post_draw
        measure(v,sd)
        var path := args[0].path_join("%s_%d.png" % [args[1],sd])
        var err: int = v.studio.vp.get_texture().get_image().save_png(path)
        assert(err==OK)
        v.free()
    print("OVERHANG ",args[1]," ",over,"/",total)
    quit()
