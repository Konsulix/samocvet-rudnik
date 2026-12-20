## Run the game's actual main scene and photograph one live specimen twice.
## See alex_cards.ps1. The generator alone never reads a viewport.
extends SceneTree

const Alex := preload("res://scripts/astra/alexandrite.gd")

var sample: Node3D
var output := ""
var delay := 10.0
var lamps: Array[Light3D] = []
var colors: Array[Color] = []
var powers := PackedFloat32Array()
var env: Environment
var ambient: Color
var fixed_pose: Transform3D
var lock_pose := false
var mid := false

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("alex_out="): output = arg.trim_prefix("alex_out=")
        if arg.begins_with("settle="): delay = float(arg.trim_prefix("settle="))
        if arg=="blend=1": mid = true
    node_added.connect(_observe)
    RenderingServer.frame_pre_draw.connect(_pose)
    _run.call_deferred()

func _observe(node: Node) -> void:
    if node is Node3D and node.has_meta("alex_glass"):
        sample = node

func _pose() -> void:
    if lock_pose and is_instance_valid(sample):
        sample.global_transform = fixed_pose

func _light(k: float) -> void:
    Alex.set_lamp(sample,k)
    for i in lamps.size():
        var tint := Color("ffbf7e") if i==0 else (Color("ffd4ac") if i%2 else Color("ffa657"))
        lamps[i].light_color = colors[i].lerp(tint,k)
        lamps[i].light_energy = powers[i]*lerpf(1.0,1.14 if i==0 else 0.87,k)
    if env:
        env.ambient_light_color = ambient.lerp(Color("ffbe8e"),k)

func _take(suffix: String) -> void:
    for i in 5:
        await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    var err := image.save_png(output+"_"+suffix+".png")
    print("ALEX_CARD ",suffix," ",error_string(err)," ",image.get_size()," pose ",sample.global_transform.basis.orthonormalized())
    if err!=OK:
        quit(2)

# Graphics preparation can finish later on a cold boot. Check the cream
# card title in the real frame instead of relying on a fixed timeout alone.
func _ready_card() -> bool:
    var image := root.get_texture().get_image()
    if image.get_size()!=Vector2i(390,844):
        return false
    var letters := 0
    for y in range(160,188,2):
        for x in range(44,220,2):
            var c := image.get_pixel(x,y)
            if c.r>0.88 and c.g>0.83 and c.b>0.65:
                letters += 1
    if letters<100:
        return false
    # The occasional award ribbon spans the width of the value bar.
    # Its gilt horizontal edge crosses both the left and right buttons.
    for y in range(580,636):
        var edge := 0
        for x in range(58,335,3):
            var pixel := image.get_pixel(x,y)
            if pixel.r>0.56 and pixel.g>0.40 and pixel.b<0.56 and pixel.r>pixel.b*1.25:
                edge += 1
        if edge>86:
            return false
    return true

func _run() -> void:
    var scene: String = ProjectSettings.get_setting("application/run/main_scene")
    if change_scene_to_file(scene)!=OK or output.is_empty():
        quit(2)
        return
    var start := Time.get_ticks_msec()
    while not is_instance_valid(sample):
        if Time.get_ticks_msec()-start>60000:
            print("ALEX_CARD missing live specimen")
            quit(2)
            return
        await process_frame
    await create_timer(delay).timeout
    if not is_instance_valid(sample):
        quit(2)
        return
    await RenderingServer.frame_post_draw
    while not _ready_card():
        if Time.get_ticks_msec()-start>76000:
            print("ALEX_CARD title still covered")
            quit(2)
            return
        await create_timer(0.35).timeout
        await RenderingServer.frame_post_draw
    await create_timer(0.79).timeout
    var window := sample.get_viewport()
    for item in window.find_children("*","Light3D",true,false):
        var source := item as Light3D
        if source.get_viewport()!=window:
            continue
        lamps.append(source)
        colors.append(source.light_color)
        powers.append(source.light_energy)
    var camera := window.get_camera_3d()
    env = camera.environment if camera else null
    if not env:
        env = sample.get_world_3d().environment
    if env:
        ambient = env.ambient_light_color
    print("ALEX_CARD ",sample.get_meta("composition")," ",sample.get_meta("rock_share")," ",
        sample.get_meta("astra_genes")," studio ",window.size," ",colors," ",powers," ambient ",ambient)
    if lamps.is_empty():
        print("ALEX_CARD no studio lights")
        quit(2)
        return
    fixed_pose = sample.global_transform
    lock_pose = true
    _light(0.0)
    await _take("day")
    for step in range(1,21):
        _light(step/20.0)
        await RenderingServer.frame_post_draw
        if mid and step==10:
            await _take("half")
    await _take("lamp")
    if mid:
        _light(0.0)
        await _take("return")
    quit()
