## Capture multiple unmodified rewards during one short boot of the game.
## The first card is opened by reveal=<first> astra=fulgurite.
## -- cards=1,2_80,21_life,+3 dest=<absolute_path_to_@.png>
## Start with a whole bare specimen. _life uses the bridge's own roll.
extends SceneTree

var stone: Node3D
var dest := ""
var cards := PackedStringArray()
var delay := 4.65

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("cards="): cards = arg.trim_prefix("cards=").split(",",false)
        if arg.begins_with("dest="): dest = arg.trim_prefix("dest=")
        if arg.begins_with("delay="): delay = float(arg.trim_prefix("delay="))
    node_added.connect(added)
    go.call_deferred()

func added(n: Node) -> void:
    if n is Node3D and n.name=="Fulgurite" and n.has_meta("astra_genes"):
        stone = n

func go() -> void:
    # Use bare specimens for the print. Random visitors are independent
    # of the mineral and can cover a vent in a still photograph.
    var visitors = load("res://scripts/astra/our_life.gd")
    visitors.forced = true
    visitors.kinds = []
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    var here: String = get_script().resource_path.get_base_dir()
    var bridge := load(here.path_join("fulgurite_reveal.gd")) as GDScript
    var generator := load("res://scripts/astra/fulgurite.gd") as GDScript
    for i in cards.size():
        var key := cards[i]
        var args := key.trim_prefix("+").split("_")
        var sd := int(args[0])
        var life := args.has("life")
        var condition := int(args[1]) if args.size()>1 and not life else 100
        if i>0:
            bridge.call("close")
            await create_timer(0.65).timeout
            stone = null
            visitors.kinds = visitors.roll(sd) if life else []
            bridge.call("show",sd,key.begins_with("+"),condition)
        var start := Time.get_ticks_msec()
        while not is_instance_valid(stone):
            if Time.get_ticks_msec()-start>60000:
                push_error("No Fulgurite node for "+key)
                quit(2)
                return
            await process_frame
        var badges: Dictionary = stone.get_meta("astra_genes")
        var expected: Dictionary = generator.call("genes",sd)
        for k in expected:
            if not str(badges.get(k,"")).begins_with(expected[k]):
                push_error("Wrong seed for card "+key+" "+str(badges))
                quit(3)
                return
        print("CARD ",key," ",badges," ",stone.get_meta("mass"))
        if i==0:
            while not root.find_children("*","Boot",true,false).is_empty(): await process_frame
        if i>0: Engine.time_scale = 2.25
        await create_timer(delay+2.25 if i==0 else delay).timeout
        var facing := stone.global_basis.z.normalized()
        for tick in 520:
            if facing.z>0.997 or key.begins_with("+"): break
            await process_frame
            facing = stone.global_basis.z.normalized()
        print("FACING ",key," ",facing)
        await RenderingServer.frame_post_draw
        var img := root.get_texture().get_image()
        var err := img.save_png(dest.replace("@",key))
        print("CAPTURE ",key," ",badges," ",img.get_size()," ",error_string(err))
        if err!=OK or img.get_size()!=Vector2i(390,844):
            quit(4)
            return
    quit()
