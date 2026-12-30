## A single short game window for a series of unaltered reward cards.
## --path godot --resolution 390x844 -s <absolute path> -- save=astra_fern
## quiet area=0 cards=5,31,pins45,11_35,live54 dest=<absolute path with @ for seed>
extends SceneTree

var stone: Node3D
var dest := ""
var jobs := PackedStringArray()

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("dest="): dest = arg.trim_prefix("dest=")
        if arg.begins_with("cards="): jobs = arg.trim_prefix("cards=").split(",", false)
    node_added.connect(_observe)
    _run.call_deferred()

func _observe(node: Node) -> void:
    if node is Node3D and node.name == "Fern" and node.has_meta("astra_genes"):
        stone = node

func _run() -> void:
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    await create_timer(2.6).timeout
    var folder: String = get_script().resource_path.get_base_dir()
    var adapter := load(folder.path_join("reveal.gd")) as GDScript
    var life := load("res://scripts/astra/our_life.gd") as GDScript
    for job in jobs:
        var key := job.trim_prefix("pins").trim_prefix("live")
        var sd := int(key.get_slice("_",0))
        var integ := int(key.get_slice("_",1)) if key.contains("_") else 100
        var bare := not job.begins_with("live")
        if job==jobs[0] or life.forced!=bare:
            life.forced = bare
            life.kinds = [] if bare else life.ROLL.keys()
        stone = null
        var opened := Time.get_ticks_msec()
        adapter.call("show", sd, job.begins_with("pins"), integ)
        while not is_instance_valid(stone):
            if Time.get_ticks_msec() - opened > 25000:
                push_error("Could not find fern on card " + job)
                quit(2)
                return
            await process_frame
        await create_timer(3.20).timeout
        for attempt in 42:
            await RenderingServer.frame_post_draw
            var pic := root.get_texture().get_image()
            var hits := 0
            for y in range(150,205,2):
                for x in range(41,207,2):
                    if pic.get_pixel(x,y).r > 0.72:
                        hits += 1
            if hits > 72 and stone.global_basis.orthonormalized().z.z > 0.78:
                break
            if attempt == 41:
                pic.save_png(dest.replace("@","miss_"+job))
                print("FRAME ",hits," ",stone.global_basis.orthonormalized().z.z)
                push_error("No open card for " + job)
                quit(3)
                return
            await create_timer(0.28).timeout
        await create_timer(1.28 if job.begins_with("pins") else 0.82).timeout
        await RenderingServer.frame_post_draw
        var shot := root.get_texture().get_image()
        var path := dest.replace("@", job)
        print("CARD ", job, " ", stone.get_meta("mass",{}), " ", stone.get_meta("astra_genes"), " ", shot.get_size(), " ", error_string(shot.save_png(path)))
        adapter.call("close")
        await create_timer(0.45).timeout
    quit()
