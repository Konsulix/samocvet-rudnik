## --path godot -s <absolute script> -- output_dir reference|astra|mixed seed,seed,...
extends SceneTree

func _init() -> void:
    run.call_deferred()

func limits(camera: Camera3D, xf: Transform3D, mesh: Mesh) -> Vector2:
    var extent := Vector2(INF,-INF)
    for s in mesh.get_surface_count():
        var points: PackedVector3Array = mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
        for p in points:
            var y := camera.unproject_position(xf*p).y
            extent.x=minf(extent.x,y)
            extent.y=maxf(extent.y,y)
    return extent

func measure(v, label: String, kind: String) -> void:
    var body := Vector2(INF,-INF)
    var tallest := 0.0
    var which := ""
    for child in v.live.find_children("*","MeshInstance3D",true,false):
        var m := child as MeshInstance3D
        if not m.mesh or not m.is_visible_in_tree() or m.has_meta("our_life"): continue
        var e := limits(v.studio.cam,m.global_transform,m.mesh)
        body.x=minf(body.x,e.x)
        body.y=maxf(body.y,e.y)
    for child in v.live.find_children("*","MultiMeshInstance3D",true,false):
        var m := child as MultiMeshInstance3D
        var mm := m.multimesh
        if not mm or not mm.mesh or not m.is_visible_in_tree(): continue
        if kind=="fronds":
            if mm.mesh not in load("res://scripts/specimen/spec_plants.gd").meshes("fern") and m.get_meta("gene","")!=kind: continue
        elif not m.has_meta("stand") and m.get_meta("gene","")!=kind: continue
        for i in mm.instance_count:
            var e := limits(v.studio.cam,m.global_transform*mm.get_instance_transform(i),mm.mesh)
            if e.y-e.x>tallest:
                tallest=e.y-e.x
                which=mm.mesh.resource_path
    print("SIZE %s %s %.1f %.1f %.2f%% %s" % [label,kind,body.y-body.x,tallest,100*tallest/(body.y-body.x),which])

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var view = load("res://scripts/specimen/spec_view.gd")
    var looks = load("res://scripts/specimen/spec_looks.gd")
    var stones = load("res://scripts/core/stones.gd")
    var bridge = load("res://scripts/astra/our_life.gd")
    for kind in (["mixed"] if args[1]=="mixed" else ["mushrooms","flowers","fronds"]):
        bridge.kinds=["moss","fern","flowers","fungi","flies"] if kind=="mixed" else [kind]
        var index := 0
        for value in args[2].split(","):
            var sd := int(value)
            var spec := {astra="quartz",seed=sd,sid="quartz",kind="crystal",gi=2,traits=[]}
            if args[1]=="reference":
                var sid := "quartz" if index<2 else "amethyst"
                spec={seed=sd,sid=sid,kind=stones.pick_w(looks.kinds(sid),Rng32.new(sd*977)),
                    gi=2+index%2,traits=[],accents=[kind],shroom=1,flora=1}
            var v = view.new(512,false)
            v.size=Vector2(512,512)
            v.still=true
            root.add_child(v)
            await v.show_spec(spec)
            var label := "%s_%s_%d" % [args[1],kind,sd]
            if kind=="mixed":
                var pilot = v.live.find_children("*","Node3D",true,false).filter(func(n): return n.has_method("update_pose"))[0]
                pilot.set_process(false)
                var landing := 0
                for i in pilot.sites.size():
                    if pilot.sites[i][2]=="moss":
                        landing=i
                        break
                for frame in 600*(landing+1):
                    pilot.update_pose(1.0/60)
                    if pilot.next==landing and pilot.clock>pilot.duration+0.6: break
                assert(pilot.next==landing and pilot.fly.state==pilot.fly.SIT)
                print("POSE ",sd," ",pilot.fly.spot[2])
            for i in 4: await RenderingServer.frame_post_draw
            if kind!="mixed": measure(v,label,kind)
            v.studio.vp.get_texture().get_image().save_png(args[0].path_join(label+".png"))
            v.free()
            index+=1
    quit()
