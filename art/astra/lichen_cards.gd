## Godot --path godot -s <absolute path> -- before8|finish8|time [name:seed,...]
extends SceneTree

# Pitch, yaw in radians. Same studio and pose on both passes.
const VIEWS := {
    "skull:28": [0.65,0.18], "skull:95": [1.12,-0.25],
    "skull:130": [0.86,0.47], "skull:199": [0.76,0.35],
    "skull:6": [0.1,-0.96], "skull:22": [0.07,0.16],
    "quartz:122": [1.0,0.31], "garnet:199": [0.81,0.43], "pyrite:28": [0.8,0.33],
}
# Aim a fresh render through these pixels of the full 800 px studio.
const DETAIL := {"skull:28":Vector2(244,346),"quartz:122":Vector2(297,614)}

func _init() -> void:
    run.call_deferred()

func faces(obj: Node) -> int:
    var count := 0
    for part in obj.find_children("*","GeometryInstance3D",true,false):
        var mesh: Mesh
        var n := 1
        if part is MeshInstance3D: mesh=part.mesh
        elif part is MultiMeshInstance3D and part.multimesh:
            mesh=part.multimesh.mesh
            n=part.multimesh.instance_count
        if mesh==null: continue
        if not mesh is ArrayMesh:
            count+=mesh.get_faces().size()/3*n
            continue
        for j in mesh.get_surface_count():
            var index: int = mesh.surface_get_array_index_len(j)
            count+=n*((index if index else mesh.surface_get_array_len(j))/3)
    return count

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var target := ProjectSettings.globalize_path("res://../art/astra/.skull_tmp/"+args[0])
    var studio
    var rig = load("res://scripts/specimen/spec_studio.gd")
    var bridge = load("res://scripts/astra/our_life.gd")
    if args[0]!="time":
        DirAccess.make_dir_recursive_absolute(target)
        studio=rig.make(800)
        var holder := Node.new()
        holder.add_user_signal("tapped")
        root.add_child(holder)
        holder.add_child(studio.vp)
    bridge.kinds=bridge.ROLL.keys()
    for key in (args[1] if args.size()>1 else ",".join(VIEWS.keys())).split(","):
        var id := key.get_slice(":",0)
        var sd := int(key.get_slice(":",1))
        var script := load("res://scripts/astra/"+id+".gd") as GDScript
        var obj: Node3D=script.build(sd)
        var base := faces(obj)
        var start := Time.get_ticks_usec()
        bridge.grow_rolled(obj,sd)
        var ms := (Time.get_ticks_usec()-start)*0.001
        var total := faces(obj)
        var grown: Dictionary=obj.get_meta("grown",{})
        print("MEASURE ",key," ",ms," ",total-base," ",total," ",grown.has("life_lichen"))
        if not studio or not grown.has("life_lichen"):
            obj.free()
            continue
        obj.set_meta("astra_frame",true)
        var pivot = rig.seat(obj)
        studio.stage.add_child(pivot)
        studio.set_glow(pivot.get_meta("glow"))
        if key in ["skull:95","skull:28"]:
            obj.get_node("SkullLamp").call("toggle")
            await create_timer(1.0).timeout
        var pose: Array=VIEWS[key]
        pivot.basis=Basis(Vector3.RIGHT,pose[0])*Basis(Vector3.UP,pose[1])
        var path := target.path_join(key.replace(":","_"))
        await capture(studio.vp,path+".png")
        if DETAIL.has(key):
            var camera: Camera3D=studio.cam
            var original := camera.transform
            var fov := camera.fov
            camera.look_at(camera.position+camera.project_ray_normal(DETAIL[key]))
            camera.fov=fov/6.0
            await capture(studio.vp,path+"_detail.png")
            camera.transform=original
            camera.fov=fov
        pivot.free()
    quit()

func capture(vp: SubViewport, path: String) -> void:
    for i in 3: await RenderingServer.frame_post_draw
    var image := vp.get_texture().get_image()
    var result := image.save_png(path)
    assert(result==OK)
