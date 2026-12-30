## Photograph the game reward screen, keeping poses steady as if held
## by a finger. Run in one short session with a separate test save.
## -- save=astra_proval_siderite quiet area=0 astra=siderite reveal=...
##    shot=user://siderite_warm.png after=3600 dest=... cards=7,2,11
## Each entry is seed[:yaw:pitch[:integrity[:settling_seconds]]].
## Start with a whole stone, as the first entry uses the boot reveal.
extends SceneTree

var stone: Node3D
var dest := ""
var cards := PackedStringArray()
var hold := false
var pose := Vector3.ZERO

func _init() -> void:
    var test := false
    for part in OS.get_cmdline_user_args():
        if part=="save=astra_proval_siderite": test=true
        if part.begins_with("dest="): dest=part.trim_prefix("dest=")
        if part.begins_with("cards="): cards=part.trim_prefix("cards=").split(",",false)
    if not test or cards.is_empty() or dest.is_empty():
        quit(1)
        return
    node_added.connect(_observe)
    RenderingServer.frame_pre_draw.connect(_pose)
    _run.call_deferred()

func _observe(child: Node) -> void:
    if child is Node3D and child.name=="Siderite" and child.has_meta("astra_genes"):
        stone = child

func _pose() -> void:
    if not hold or not is_instance_valid(stone): return
    var pivot := stone.get_parent() as Node3D
    if pivot: pivot.rotation=pose

func _ready_card() -> bool:
    var time := Time.get_ticks_msec()
    while Time.get_ticks_msec()-time<90000:
        await RenderingServer.frame_post_draw
        if not is_instance_valid(stone): continue
        var check := root.get_texture().get_image()
        var lit := 0
        for y in range(148,221,2):
            for x in range(38,183,2):
                if check.get_pixel(x,y).r>.72: lit+=1
        if lit>60: return true
    return false

func _wake(sd: int) -> void:
    # Trigger the real card response. Capture the exposed buds while
    # their common animation is still active, before they recede.
    for down: bool in [true,false]:
        var tap := InputEventMouseButton.new()
        tap.button_index=MOUSE_BUTTON_LEFT
        tap.pressed=down
        tap.position=Vector2(193,361)
        tap.global_position=tap.position
        root.push_input(tap,true)
        await process_frame
    await create_timer(5.62).timeout
    var active := 0
    var count := 0
    for part in stone.get_children():
        if part.has_meta("sprout"):
            count+=1
            if part.material_override.get_shader_parameter("grow_h")>-999.: active+=1
    print("GROWTH ",sd," ",active,"/",count)

func _perch(sd: int) -> void:
    # The card advances the whole flock. Wait for a natural landing.
    var visitors := []
    for part in stone.get_children():
        if String(part.get_meta("gene","")).begins_with("fly_") and part.has_method("update_pose"):
            visitors.append(part.get("fly"))
    if visitors.is_empty(): return
    for i in 300:
        for fly in visitors:
            if fly.state==fly.SIT:
                print("PERCH ",sd," ",fly.kind," ",fly.spot[2])
                return
        await process_frame

func _run() -> void:
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    var helper := load(get_script().resource_path.get_base_dir().path_join("siderite_reveal.gd"))
    var sheet := Image.create_empty(390*cards.size(),844,false,Image.FORMAT_RGB8)
    for i in cards.size():
        var values := cards[i].split(":")
        var sd := int(values[0])
        var integ := int(values[3]) if values.size()>3 else 100
        var seconds := float(values[4]) if values.size()>4 else 4.1
        if i==0 and integ!=100:
            quit(5)
            return
        pose = Vector3(deg_to_rad(float(values[2]) if values.size()>2 else 9.),
                deg_to_rad(float(values[1]) if values.size()>1 else 4.),.0)
        if i>0:
            hold = false
            helper.call("close")
            await create_timer(.76).timeout
            stone = null
            helper.call("show_card",sd,integ)
        hold = true
        if not await _ready_card():
            push_error("Siderite card timed out "+str(sd))
            quit(2)
            return
        await create_timer((5.3 if i==0 else .0)+seconds).timeout
        if stone.has_meta("sprout"): await _wake(sd)
        if OS.get_cmdline_user_args().has("land"): await _perch(sd)
        for j in 4: await RenderingServer.frame_post_draw
        var pic := root.get_texture().get_image()
        if pic.get_size()!=Vector2i(390,844):
            quit(3)
            return
        pic.convert(Image.FORMAT_RGB8)
        sheet.blit_rect(pic,Rect2i(0,0,390,844),Vector2i(390*i,0))
        var file := dest.path_join(str(sd)+("_"+str(integ) if values.size()>3 else "")+".png")
        var err := pic.save_png(file)
        print("CARD ",sd,"/",integ," ",stone.get_meta("composition")," ",stone.get_meta("siderite_palette"),
                " ",stone.get_meta("siderite_host")," ",stone.get_meta("astra_genes")," ",error_string(err))
        if err!=OK:
            quit(4)
            return
    quit(sheet.save_png(dest.path_join("sheet.png")))
