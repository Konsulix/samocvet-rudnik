## Development scene. Reuse one window for a list of real reveal cards.
extends "res://scripts/main.gd"

func _ready() -> void:
    super._ready()
    await get_tree().process_frame
    var folder := ProjectSettings.globalize_path("res://../art/astra/.skull_tmp")
    DirAccess.make_dir_recursive_absolute(folder)
    for job in String(args.cards).split(","):
        # Optional species/beast and day/lamp suffix for comparison shots.
        var shot := job.get_slice("@",0)
        var id := shot.get_slice(":",0)
        var mineral := id.get_slice("/",0) if "/" in id else ""
        if mineral!="": id = id.get_slice("/",1)
        var sd := int(shot.get_slice(":",1))
        var st := Stones.roll(sd, Save.area(), 0.8, 1)
        st.astra = "skull_"+id
        var opts := {} if id=="roll" else {beast="" if id=="human" else id}
        if mineral!="" or id not in ["human","wolf","deer","triceratops","raven"] or shot.count(":")>1:
            st.astra = "skull_preview"
            var preview := load("res://scripts/astra/skull_preview.gd") as GDScript
            if mineral!="": opts.mineral = mineral
            if shot.count(":")>1: opts.integ = int(shot.get_slice(":",2))
            # mineral/beast:seed:integrity:skin:share or roll:seed without overrides.
            if shot.count(":")>3 and shot.get_slice(":",3) in preload("res://scripts/astra/skull.gd").SKINS:
                opts.skin = shot.get_slice(":",3)
                opts.skin_k = float(shot.get_slice(":",4))
            elif shot.count(":")>2:
                opts.skin = "feathers"
                opts.feather_k = float(shot.get_slice(":",3))
                if shot.count(":")>3: opts.feather_pal = int(shot.get_slice(":",4))
            preview.set("options",opts)
        st.traits = []
        st.legend = false
        st.erase("fx")
        st.integ = int(shot.get_slice(":",2)) if shot.count(":")>1 else preload("res://scripts/astra/skull.gd").genes(sd).integ
        st.name_as = preload("res://scripts/astra/skull.gd").title(sd,opts)
        var reveal := Reveal.new()
        reveal.show_stone(st)
        await get_tree().create_timer(float(args.get("delay","1.45"))).timeout
        if job.ends_with("@lamp") or job.ends_with("@tap"):
            var lamp := get_tree().root.find_child("SkullLamp",true,false)
            assert(lamp!=null)
            var viewer := lamp.get_viewport().get_parent()
            if job.ends_with("@tap"): viewer.emit_signal("tapped")
            else: lamp.call("toggle")
            await get_tree().create_timer(0.95).timeout
            print("Lamp level ",lamp.get("level"))
        elif job.ends_with("@day"):
            await get_tree().create_timer(0.95).timeout
        elif job.ends_with("@land"):
            # Advance the actual controller up to its first rest. Never
            # choose the perch or override the butterfly's transform.
            for pilot in get_tree().root.find_children("*","Node3D",true,false):
                if not pilot.has_method("update_pose") or not pilot.has_meta("our_life"): continue
                for i in 1800:
                    if pilot.fly.state==pilot.fly.SIT: break
                    pilot.update_pose(1.0/60)
                print("Rest ",job," ",pilot.fly.spot)
                break
        # Test the root metadata on the actual mesh without changing Reveal.
        var found := false
        for model in get_tree().root.find_children("*","Node3D",true,false):
            if model.has_meta("astra_title"):
                Reveal._name_l.text = model.get_meta("astra_title")
                found = Reveal._name_l.text==st.name_as
                break
        if not found: push_error("Missing or incorrect skull title for "+job)
        _settle_skull_badges(reveal)
        await get_tree().process_frame
        await get_tree().process_frame
        await RenderingServer.frame_post_draw
        var img := get_viewport().get_texture().get_image()
        var path := folder.path_join(job.replace(":","_").replace("/","_")+".png")
        print("Saved ",job," ",img.save_png(path))
        Ov.close(false)
        await get_tree().process_frame
    get_tree().quit()

# A rolled placeholder sometimes starts with no traits. In that case
# Reveal appends its new flow after the buttons when the async mesh lands.
# Work only in this test scene, on this card, after the old labels leave.
func _settle_skull_badges(reveal: Reveal) -> void:
    var row := reveal._btn_row
    var stack := row.get_parent()
    var seen := {}
    for flow in stack.get_children():
        if not flow is HFlowContainer: continue
        for badge in flow.get_children():
            if not badge.has_meta("chip") or not badge.visible: continue
            if seen.has(badge.text): badge.queue_free()
            else: seen[badge.text] = true
    stack.move_child(row,-1)
    print("Badges ",seen.keys())
