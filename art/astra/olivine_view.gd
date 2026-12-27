## Development only. Render the adapter's public show_spec() at several
## sizes/angles, in one small window. Arguments after -- are:
## destination size seed[:yaw[:pitch[:integ]]],... [columns].
extends SceneTree

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    if args.has("plain"):
        var reveal: GDScript=load(get_script().resource_path.get_base_dir().path_join("olivine_reveal.gd"))
        reveal.mineral_only()
    # Keep the studio's glow mip chain even on compact contact sheets.
    var px := maxi(400,int(args[1]))
    var list := args[2].split(",",false)
    var cols := int(args[3]) if args.size()>3 else mini(list.size(),4)
    var rows := ceili(float(list.size())/cols)
    var view := load("res://scripts/specimen/spec_view.gd") as GDScript
    var folder := args[0]
    DirAccess.make_dir_recursive_absolute(folder)
    var sheet := Image.create_empty(cols*px,rows*px,false,Image.FORMAT_RGBA8)
    sheet.fill(Color("1d1922"))
    for j in list.size():
        var spec := list[j].split(":")
        var sd := int(spec[0])
        var v = view.new(px,false)
        v.size = Vector2(px,px)
        v.still = true
        root.add_child(v)
        var grade := int(spec[3]) if spec.size()>3 else 100
        await v.show_spec({astra="olivine",seed=sd,sid="olivine",kind="crystal",gi=2,traits=[],integ=grade})
        if not is_instance_valid(v.live):
            quit(2)
            return
        v.studio.vp.size = Vector2i(px,px)
        if spec.size()>1: v.live.rotation.y = float(spec[1])
        if spec.size()>2: v.live.rotation.x = float(spec[2])
        if spec.size()>4: await create_timer(float(spec[4])).timeout
        for frame in 4: await RenderingServer.frame_post_draw
        var img: Image = v.studio.vp.get_texture().get_image()
        if img.get_format()!=Image.FORMAT_RGBA8: img.convert(Image.FORMAT_RGBA8)
        var at := Vector2i((j%cols)*px,floori(float(j)/cols)*px)
        sheet.blend_rect(img,Rect2i(0,0,px,px),at)
        var target := folder.path_join(list[j].replace(":","_")+".png")
        print("OLIVINE ",list[j]," ",v.live.get_meta("composition","")," ",
                v.live.get_meta("astra_genes",{})," ",error_string(img.save_png(target)))
        v.free()
    print("SHEET ",error_string(sheet.save_png(folder.path_join("preview.png"))))
    if args.has("small"):
        sheet.resize(cols*226,rows*226,Image.INTERPOLATE_LANCZOS)
        sheet.save_png(folder.path_join("study.png"))
    quit()
