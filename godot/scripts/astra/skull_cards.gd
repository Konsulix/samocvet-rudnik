## Development scene. Reuse one window for a list of real reveal cards.
extends "res://scripts/main.gd"

func _ready() -> void:
    super._ready()
    await get_tree().process_frame
    var folder := ProjectSettings.globalize_path("res://../art/astra/.skull_tmp")
    DirAccess.make_dir_recursive_absolute(folder)
    for job in String(args.cards).split(","):
        var id := job.get_slice(":",0)
        var sd := int(job.get_slice(":",1))
        var st := Stones.roll(sd, Save.area(), 0.8, 1)
        st.astra = "skull_"+id
        if id not in ["human","wolf","deer","triceratops","raven"] or job.count(":")>1:
            st.astra = "skull_preview"
            var preview := load("res://scripts/astra/skull_preview.gd") as GDScript
            var opts := {beast="" if id=="human" else id}
            if job.count(":")>1: opts.integ = int(job.get_slice(":",2))
            preview.set("options",opts)
        st.traits = []
        st.legend = false
        st.erase("fx")
        st.integ = int(job.get_slice(":",2)) if job.count(":")>1 else preload("res://scripts/astra/skull.gd").genes(sd).integ
        st.name_as = "Skull"
        Reveal.new().show_stone(st)
        await get_tree().create_timer(float(args.get("delay","1.45"))).timeout
        await RenderingServer.frame_post_draw
        var img := get_viewport().get_texture().get_image()
        var path := folder.path_join(job.replace(":","_")+".png")
        print("Saved ",job," ",img.save_png(path))
        Ov.close(false)
        await get_tree().process_frame
    get_tree().quit()
