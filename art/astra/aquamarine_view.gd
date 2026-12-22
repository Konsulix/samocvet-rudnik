## Offscreen checks using the game's own studio. Arguments after --
## folder pixels seed[,seed...] [columns] [yaw] [pitch]. Prefix a seed
## with life for all six layers, roll for game rolls, or append -integ.
extends SceneTree

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args:=OS.get_cmdline_user_args()
    var px:=int(args[1])
    var list:=args[2].split(",",false)
    var columns:=int(args[3]) if args.size()>3 else mini(list.size(),4)
    var rows:=ceili(float(list.size())/columns)
    var view:=load("res://scripts/specimen/spec_view.gd") as GDScript
    var life:=load("res://scripts/astra/our_life.gd") as GDScript
    var sheet:=Image.create_empty(columns*px,rows*px,false,Image.FORMAT_RGBA8)
    sheet.fill(Color("191521"))
    for j in list.size():
        var key:=list[j]
        var spec:=key.trim_prefix("life").trim_prefix("roll").split("-")
        var sd:=int(spec[0])
        life.forced=not key.begins_with("roll")
        if life.forced:
            life.kinds=["moss","fern","flowers","fungi","lichen","flies"] if key.begins_with("life") else []
        var v=view.new(px,false)
        v.size=Vector2(px,px)
        v.still=true
        root.add_child(v)
        await v.show_spec({astra="aquamarine",seed=sd,sid="aquamarine",kind="crystal",gi=2,traits=[],
            integ=int(spec[1]) if spec.size()>1 else 100})
        v.studio.vp.size=Vector2i(px,px)
        if args.size()>4: v.live.rotation.y=float(args[4])
        if args.size()>5: v.live.rotation.x=float(args[5])
        for frame in 5: await RenderingServer.frame_post_draw
        var img: Image=v.studio.vp.get_texture().get_image()
        if img.get_format()!=Image.FORMAT_RGBA8: img.convert(Image.FORMAT_RGBA8)
        var location:=Vector2i((j%columns)*px,floori(float(j)/columns)*px)
        sheet.blend_rect(img,Rect2i(0,0,px,px),location)
        var filename:=args[0].path_join(key+".png")
        print("VIEW ",key," ",v.live.get_meta("composition","")," ",v.live.get_meta("astra_genes")," ",error_string(img.save_png(filename)))
        v.free()
    print("SHEET ",error_string(sheet.save_png(args[0].path_join("preview.png"))))
    quit()
