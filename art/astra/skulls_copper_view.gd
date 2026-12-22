## --path godot --fixed-fps 30 -s <absolute path> -- folder px ore/beast:seed[:integ:yaw:pitch:zoom:x:y],... [columns]
## "roll" uses no overrides. Optional + prefix applies the game's own life.
## Lens centre is specified on the original image as a fraction of its width/height.
extends SceneTree

const Skull := preload("res://scripts/astra/skull.gd")
const OLD := "roll:10,roll:12,roll:40,roll:60,roll:105"

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var target := ProjectSettings.globalize_path("res://../art/astra/.copper_skull/"+args[0])
    DirAccess.make_dir_recursive_absolute(target)
    var px := int(args[1])
    var list := (args[2] if args.size()>2 else OLD).split(",")
    var cols := int(args[3]) if args.size()>3 else 0
    var plate: Image
    if cols: plate=Image.create_empty(px*cols,px*ceili(float(list.size())/cols),false,Image.FORMAT_RGBA8)
    var rig = load("res://scripts/specimen/spec_studio.gd")
    var studio = rig.make(px)
    var holder := Node.new()
    holder.add_user_signal("tapped")
    root.add_child(holder)
    holder.add_child(studio.vp)
    var bridge = load("res://scripts/astra/our_life.gd")
    var camera: Camera3D=studio.cam
    var pose := camera.transform
    var fov := camera.fov
    var j := 0
    for job in list:
        var spec := job.trim_prefix("+").split(":")
        var sd := int(spec[1])
        var opts := {}
        if spec[0]!="roll":
            var parts := spec[0].split("/")
            opts.mineral=parts[0]
            opts.beast="" if parts[1]=="human" else parts[1]
        if spec.size()>2 and spec[2]!="": opts.integ=int(spec[2])
        var yaw := float(spec[3]) if spec.size()>3 else 0.0
        var pitch := float(spec[4]) if spec.size()>4 else 6.0
        var zoom := float(spec[5]) if spec.size()>5 else 1.0
        var start := Time.get_ticks_usec()
        var obj := Skull.build(sd,opts)
        if not obj:
            push_error("Could not build "+job)
            quit(1)
            return
        if job.begins_with("+"): bridge.grow_rolled(obj,sd)
        var ms := (Time.get_ticks_usec()-start)*0.001
        obj.set_meta("astra_frame",true)
        var pivot: Node3D=rig.seat(obj)
        studio.stage.add_child(pivot)
        studio.set_glow(pivot.get_meta("glow"))
        pivot.basis=Basis(Vector3.RIGHT,deg_to_rad(pitch))*Basis(Vector3.UP,deg_to_rad(yaw))
        camera.transform=pose
        camera.fov=fov
        if spec.size()>7:
            var aim := Vector2(float(spec[6]),float(spec[7]))*px
            camera.look_at(camera.position+camera.project_ray_normal(aim))
        camera.fov=fov/zoom
        for frame in (7 if j==0 else 4): await RenderingServer.frame_post_draw
        var image: Image=studio.vp.get_texture().get_image()
        if cols:
            if image.get_format()!=plate.get_format(): image.convert(plate.get_format())
            plate.blit_rect(image,Rect2i(0,0,px,px),Vector2i(j%cols,j/cols)*px)
        var path := target.path_join(job.replace("/","_").replace(":","_")+".png")
        var err := image.save_png(path)
        assert(err==OK)
        var g: Dictionary=obj.get_meta("skull_genes")
        print("VIEW ",job," ",g.mineral," ",g.beast," ",g.show," ",obj.get_meta("palette","old")," ",
            obj.get_meta("astra_genes")," ",snappedf(ms,0.1)," ms ",FileAccess.get_sha256(path).left(12))
        j+=1
        pivot.free()
    if cols: plate.save_png(target.path_join("preview.png"))
    quit()
