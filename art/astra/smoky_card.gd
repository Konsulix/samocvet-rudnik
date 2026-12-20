## Photograph the game card during its ordinary turn. This test observes the
## pose only. No changes to the game camera, transform, zoom, GUI or artwork.
## Use the same game arguments as shot.ps1 plus frames=<prefix> arc=-20,0,20.
extends SceneTree

var specimen: Node3D
var prefix := ""
var angles := PackedStringArray()
var timeline := false

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("frames="): prefix = arg.trim_prefix("frames=")
        if arg.begins_with("arc="): angles = arg.trim_prefix("arc=").split(",")
        if arg=="timeline": timeline = true
    if prefix=="" or (angles.is_empty() and not timeline):
        quit(2)
        return
    node_added.connect(_observe)
    _run.call_deferred()

func _observe(node: Node) -> void:
    if node is Node3D and node.name=="Smoky Quartz" and node.has_meta("astra_genes"):
        specimen = node

func _run() -> void:
    var main: String = ProjectSettings.get_setting("application/run/main_scene")
    var err := change_scene_to_file(main)
    if err!=OK:
        print("CARD scene ",error_string(err))
        quit(1)
        return
    var started := Time.get_ticks_msec()
    while not is_instance_valid(specimen):
        if Time.get_ticks_msec()-started>60000:
            print("CARD timeout")
            quit(2)
            return
        await process_frame
    var birth := Time.get_ticks_msec()
    var tick := -1
    while is_instance_valid(specimen):
        await RenderingServer.frame_post_draw
        var forward := specimen.global_transform.basis.orthonormalized().z
        var yaw := rad_to_deg(atan2(forward.x,forward.z))
        var elapsed := (Time.get_ticks_msec()-birth)*0.001
        var second := floori(elapsed)
        if second!=tick:
            tick = second
            print("CARD %2d s yaw %6.2f" % [tick,yaw])
            if timeline and tick>=2 and tick<=20:
                _save(str(tick))
        if elapsed>6.5:
            for i in range(angles.size()-1,-1,-1):
                var a := angles[i]
                if absf(wrapf(yaw-float(a),-180,180))<1.38:
                    _save(a)
                    angles.remove_at(i)
        if (angles.is_empty() and (not timeline or second>=20)) or second>38: break
    if not angles.is_empty(): print("CARD missed angles ",angles)
    quit(int(not angles.is_empty()))

func _save(suffix: String) -> void:
    var picture := root.get_texture().get_image()
    var out := prefix+"_"+suffix+".png"
    var err := picture.save_png(out)
    print("CARD saved ",out," ",picture.get_size()," ",error_string(err))
    if err!=OK: quit(3)
