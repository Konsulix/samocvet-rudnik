## Inspect consecutive reward cards in one small window. The first is a
## normal command-line reveal. All later reveals use the same game UI.
extends SceneTree

var stone: Node3D
var dest: String
var specs := PackedStringArray()
var tag := "cards"
var angle := 0.
var hold := false

func _init() -> void:
    var isolated := false
    for s in OS.get_cmdline_user_args():
        if s.begins_with("save=astra_sphalerite_"): isolated=true
        if s.begins_with("dest="): dest=s.trim_prefix("dest=")
        if s.begins_with("cards="): specs=s.trim_prefix("cards=").split(",",false)
        if s.begins_with("tag="): tag=s.trim_prefix("tag=")
    if not isolated or dest.is_empty() or specs.is_empty():
        push_error("Use an isolated save, an output directory and a list of cards.")
        quit(2)
        return
    node_added.connect(_observe)
    RenderingServer.frame_pre_draw.connect(_pose)
    _run.call_deferred()

func _observe(child: Node) -> void:
    if child is Node3D and child.name=="Sphalerite" and child.has_meta("astra_genes"):
        stone=child

# Hold the rotating display as a finger would. Leave the lighting,
# framing, artwork, materials, badges and moving inclusions untouched.
func _pose() -> void:
    if not hold or not is_instance_valid(stone): return
    var pivot := stone.get_parent() as Node3D
    if pivot: pivot.rotation=Vector3(0.,angle,0.)

func _visible() -> bool:
    var limit := Time.get_ticks_msec()+45000
    while Time.get_ticks_msec()<limit:
        await RenderingServer.frame_post_draw
        if not is_instance_valid(stone): continue
        var check := root.get_texture().get_image()
        var lit := 0
        for y in range(109,196,2):
            for x in range(43,174,3):
                if check.get_pixel(x,y).r>.73: lit+=1
        if lit>60: return true
    return false

func _run() -> void:
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    var reveal: GDScript
    for i in specs.size():
        var key := specs[i]
        hold=false
        angle=deg_to_rad(key.get_slice("_",1).to_float()) if "_" in key else 0.
        if i>0:
            reveal.call("close")
            await create_timer(.61).timeout
            stone=null
            var grade := key.get_slice("_",2) if key.count("_")>=2 else ""
            reveal.call("show",int(key.get_slice("_",0)),"1" if key.ends_with("_pins") else "",
                    int(grade) if grade.is_valid_int() else 100)
        hold=true
        if not await _visible():
            push_error("Missing Sphalerite card "+key)
            quit(2)
            return
        if i==0:
            reveal=load(get_script().resource_path.get_base_dir().path_join("reveal.gd"))
        var delay := key.get_slice("_",3) if key.count("_")>=3 else ""
        var wait := delay.to_float() if delay.is_valid_float() else (2.39 if i>0 else 3.08)
        await create_timer(wait).timeout
        if stone.has_meta("sprout"):
            # A real tap in the card viewport starts the game's pulse.
            for down in [true,false]:
                var tap := InputEventMouseButton.new()
                tap.button_index=MOUSE_BUTTON_LEFT
                tap.position=Vector2(193,361)
                tap.global_position=tap.position
                tap.pressed=down
                root.push_input(tap,true)
            await create_timer(5.58).timeout
            var heights := PackedFloat32Array()
            for item in stone.get_children():
                if item.has_meta("sprout"):
                    heights.append(item.material_override.get_shader_parameter("grow_h"))
            print("BUD ",key," ",heights)
        if key.ends_with("_land"):
            for pilot in stone.get_children():
                if not pilot.has_method("update_pose") or pilot.sites.is_empty(): continue
                pilot.set_process(false)
                for step in 1800:
                    pilot.update_pose(1./60.)
                    if pilot.fly.state==pilot.fly.SIT and pilot.fly.position.z>0.: break
        for frame in 4: await RenderingServer.frame_post_draw
        var picture := root.get_texture().get_image()
        var path := dest.path_join("%s_%s_0.png" % [tag,key])
        var err := picture.save_png(path)
        print("CARD ",key," ",stone.get_meta("composition")," ",stone.get_meta("astra_genes"),
            " ",picture.get_size()," ",error_string(err)," ",stone.get_meta("mass",{}))
        if err!=OK:
            quit(3)
            return
    quit()
