## Run the game's actual reveal in one short-lived 390×844 window.
## -- save=astra_olivine quiet area=0 reveal=<first> astra=olivine
##    dest=<directory> cards=seed[:yaw[:pitch[:integ[:wait]]]],... [life]
## Save whole frames. In life mode also sample the next few wingbeats.
extends SceneTree

const Generator := preload("res://scripts/astra/olivine.gd")
const SIZE := Vector2i(390,844)
var living := false
var cards := PackedStringArray()
var dest: String
var view: Variant
var stone: Node3D
var reveal: GDScript

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg=="life": living=true
        if arg.begins_with("cards="): cards=arg.trim_prefix("cards=").split(",",false)
        if arg.begins_with("dest="): dest=arg.trim_prefix("dest=")
    node_added.connect(_observe)
    _run.call_deferred()

func _observe(node: Node) -> void:
    if node is Node3D and node.name==Generator.TITLE and node.has_meta("astra_genes"):
        var parent := node.get_parent()
        while parent and not parent.has_method("show_spec"): parent=parent.get_parent()
        if parent:
            view=parent
            stone=node

func _run() -> void:
    if cards.is_empty() or dest.is_empty():
        quit(2)
        return
    reveal=load(get_script().resource_path.get_base_dir().path_join("olivine_reveal.gd"))
    if not living: reveal.mineral_only()
    DirAccess.make_dir_recursive_absolute(dest)
    var sheet := Image.create_empty(SIZE.x*cards.size(),SIZE.y,false,Image.FORMAT_RGBA8)
    for i in cards.size():
        view=null
        stone=null
        var parts := cards[i].split(":")
        var sd := int(parts[0])
        var grade := int(parts[3]) if parts.size()>3 else 100
        if i==0: change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
        else: reveal.show_card(sd,grade)
        var frame := await _capture(parts,i==0)
        var match_genes := true
        if frame:
            var mineral: Dictionary=stone.get_meta("astra_genes").duplicate()
            for key: String in mineral.keys():
                if key.begins_with("life_"): mineral.erase(key)
            match_genes=mineral==Generator.genes(sd)
        if not frame or frame.get_size()!=SIZE or not match_genes:
            push_error("Could not verify card "+cards[i])
            quit(2)
            return
        if frame.get_format()!=sheet.get_format(): frame.convert(sheet.get_format())
        sheet.blit_rect(frame,Rect2i(Vector2i.ZERO,SIZE),Vector2i(i*SIZE.x,0))
        var label := str(sd) if parts.size()<=3 else str(sd)+"_"+str(grade)
        var saved := frame.save_png(dest.path_join(label+".png"))
        print("CARD ",cards[i]," ",stone.get_meta("astra_genes")," ",error_string(saved))
        if living:
            for t in 12:
                await create_timer(0.31).timeout
                await RenderingServer.frame_post_draw
                var wing := root.get_texture().get_image()
                if wing.save_png(dest.path_join("%d_t%d.png" % [sd,t]))!=OK:
                    quit(2)
                    return
        reveal.close()
        await create_timer(0.40).timeout
    var err := sheet.save_png(dest.path_join("preview.png"))
    print("SHEET ",sheet.get_size()," ",error_string(err))
    quit(err)

func _capture(parts: PackedStringArray,first: bool) -> Image:
    var start := Time.get_ticks_msec()
    while not is_instance_valid(stone) or not is_instance_valid(view) or not is_instance_valid(view.live):
        if Time.get_ticks_msec()-start>45000: return null
        await process_frame
    var live: Node3D=view.live
    view.still=not stone.has_meta("sprout")
    var yaw := float(parts[1]) if parts.size()>1 else 0.0
    var pitch := float(parts[2]) if parts.size()>2 else 0.13
    live.rotation=Vector3(pitch,yaw,0)
    live.position=Vector3.ZERO
    await create_timer(2.5 if first else 1.05).timeout
    if stone.has_meta("sprout"):
        # Run the reveal's normal growth animation. Wait for the hero
        # crystal, which the card opens after the peripheral group.
        var tip := stone.get_node("GrowthLight").get("crown") as MeshInstance3D
        view.call("_sprout")
        for j in 86:
            var pos: float=tip.material_override.get_shader_parameter("grow_h")
            if pos>=tip.get_aabb().end.y*0.98: break
            await create_timer(0.12).timeout
        await create_timer(0.44).timeout
        view.still=true
        live.rotation=Vector3(pitch,yaw,0)
    if parts.size()>4: await create_timer(float(parts[4])).timeout
    for attempt in 72:
        await RenderingServer.frame_post_draw
        var frame := root.get_texture().get_image()
        if frame.get_size()!=SIZE: return null
        var title := 0
        for y in range(150,191,2):
            for x in range(41,143,2):
                if frame.get_pixel(x,y).r>0.71: title+=1
        if title>=55 and not reveal.busy():
            await create_timer(0.68 if first else 0.21).timeout
            await RenderingServer.frame_post_draw
            return root.get_texture().get_image()
        await create_timer(0.24).timeout
    return null
