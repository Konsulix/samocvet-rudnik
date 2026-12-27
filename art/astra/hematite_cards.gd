## Capture intact 390x844 reward cards in a single short game session.
## --path godot --resolution 390x844 -s <absolute>/hematite_cards.gd --
## save=astra_hematite_gallery quiet area=0 reveal=7 astra=hematite
## dest=<directory> cards=7,18:12,labels99,labels34:-9:6 prefix=card [sheet=<path>]
## Entries are seed[_integ][:yaw[:pitch[:seconds]]] in degrees. "labels" opens
## the callouts and "life" shows the natural game roll in a bare series.
extends SceneTree

var dest := ""
var prefix := "card"
var sheet := ""
var queue := PackedStringArray()
var stone: Node3D
var lock := false
var pose := Vector3.ZERO

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    for arg in args:
        if arg.begins_with("dest="): dest = arg.trim_prefix("dest=")
        if arg.begins_with("cards="): queue = arg.trim_prefix("cards=").split(",",false)
        if arg.begins_with("prefix="): prefix = arg.trim_prefix("prefix=")
        if arg.begins_with("sheet="): sheet = arg.trim_prefix("sheet=")
    if not args.has("save=astra_hematite_gallery") or dest=="" or queue.is_empty():
        push_error("Use the gallery save and supply dest and cards.")
        quit(1)
        return
    node_added.connect(_observe)
    RenderingServer.frame_pre_draw.connect(_hold)
    _run.call_deferred()

func _observe(child: Node) -> void:
    if child is Node3D and child.name=="Hematite" and child.has_meta("astra_genes"):
        stone = child

# Only the same rotation that the player controls with a finger.
func _hold() -> void:
    if lock and is_instance_valid(stone):
        var pivot := stone.get_parent() as Node3D
        if pivot: pivot.rotation = pose

func _ready_card() -> bool:
    var start := Time.get_ticks_msec()
    while Time.get_ticks_msec()-start < 38000:
        await RenderingServer.frame_post_draw
        if not is_instance_valid(stone): continue
        var check := root.get_texture().get_image()
        if check.get_size()!=Vector2i(390,844): return false
        var lit := 0
        for y in range(153,196,2):
            for x in range(35,169,2):
                if check.get_pixel(x,y).r>0.71: lit+=1
        if lit>60: return true
    return false

func _run() -> void:
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    if not await _ready_card():
        push_error("Warm-up did not open")
        quit(1)
        return
    var replay := load(get_script().resource_path.get_base_dir().path_join("hematite_reveal.gd")) as GDScript
    var bridge := load("res://scripts/astra/our_life.gd") as GDScript
    var bare := OS.get_cmdline_user_args().has("bare")
    var mineral := load("res://scripts/astra/hematite.gd") as GDScript
    await create_timer(2.2).timeout
    var strip: Image
    var column := 0
    for tag in queue:
        lock = false
        replay.call("close")
        await create_timer(0.61).timeout
        stone = null
        var fields := tag.split(":")
        var request := fields[0].trim_prefix("labels").trim_prefix("life").split("_")
        var sd := int(request[0])
        var integ := int(request[1]) if request.size()>1 else 100
        if bare:
            bridge.set("forced",not fields[0].begins_with("life"))
            bridge.set("kinds",["moss","lichen","fern","flowers","fungi","flies"] if fields[0].begins_with("life") else [])
        var labels := fields[0].begins_with("labels")
        pose.y = deg_to_rad(float(fields[1])) if fields.size()>1 else 0.0
        pose.x = deg_to_rad(float(fields[2])) if fields.size()>2 else 0.0
        lock = true
        replay.call("reveal",sd,labels,integ)
        if not await _ready_card():
            push_error("Card not revealed "+tag)
            quit(2)
            return
        var hold := 3.1 if labels else 1.92
        var tap := stone.has_meta("sprout")
        if tap:
            await create_timer(hold).timeout
            for down: bool in [true,false]:
                var event := InputEventMouseButton.new()
                event.button_index = MOUSE_BUTTON_LEFT
                event.pressed = down
                event.position = Vector2(193,361)
                event.global_position = event.position
                root.push_input(event,true)
            hold = 5.65
        if fields.size()>3: hold = float(fields[3])
        await create_timer(hold).timeout
        for j in 3: await RenderingServer.frame_post_draw
        if tap:
            var stages := []
            for part in stone.get_children():
                if part.has_meta("sprout"):
                    stages.append(part.material_override.get_shader_parameter("grow_h"))
            print("GROWTH ",sd," ",stages)
        var expected: Dictionary = mineral.call("genes",sd)
        var actual: Dictionary = stone.get_meta("astra_genes")
        # A normal reveal can append independent fauna after generation.
        if not actual.has_all(expected.keys()) or not stone.get_meta("grown").has_all(expected.keys()):
            print("HEMATITE MISMATCH ",tag," expected=",expected," actual=",stone.get_meta("astra_genes")," pins=",stone.get_meta("grown").keys())
            push_error("Unexpected specimen or badge on "+tag)
            quit(3)
            return
        var image := root.get_texture().get_image()
        if not sheet.is_empty():
            if not strip:
                strip = Image.create_empty(queue.size()*390,844,false,image.get_format())
            strip.blit_rect(image,Rect2i(Vector2i.ZERO,image.get_size()),Vector2i(column*390,0))
            column += 1
        var path := dest.path_join(prefix+"_"+fields[0]+".png")
        var err := image.save_png(path)
        print("HEMATITE CARD ",tag," ",image.get_size()," ",actual," ",stone.get_meta("mass",{})," ",error_string(err))
        if err!=OK:
            quit(4)
            return
    if strip:
        var saved := strip.save_png(sheet)
        print("HEMATITE SHEET ",strip.get_size()," ",error_string(saved))
        if saved!=OK:
            quit(5)
            return
    lock = false
    RenderingServer.frame_pre_draw.disconnect(_hold)
    node_added.disconnect(_observe)
    replay.call("close")
    await create_timer(0.7).timeout
    quit()
