## PC viewport benchmark, no image capture. Use the Mobile renderer.
## --path godot --disable-vsync --script <absolute path> -- 34,1521 390,1170 180
extends SceneTree

const Calcite := preload("res://scripts/astra/calcite.gd")
const WARMUP := 36
var stage: SubViewport
var spin: Node3D
var camera: Camera3D

func _init() -> void:
    run.call_deferred()

func lamp(position: Vector3,tone: Color,energy: float) -> void:
    var light := DirectionalLight3D.new()
    stage.add_child(light)
    light.light_color = tone
    light.light_energy = energy
    light.look_at_from_position(position,Vector3.ZERO)

func setup() -> void:
    stage = SubViewport.new()
    stage.own_world_3d = true
    stage.msaa_3d = Viewport.MSAA_4X
    stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(stage)
    RenderingServer.viewport_set_measure_render_time(stage.get_viewport_rid(),true)
    camera = Camera3D.new()
    camera.fov = 22
    stage.add_child(camera)
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("101123")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("c2cef3")
    env.ambient_light_energy = 0.53
    env.tonemap_mode = Environment.TONE_MAPPER_ACES
    camera.environment = env
    lamp(Vector3(-3.2,4.9,3.8),Color(1.0,0.92,0.86),1.65)
    lamp(Vector3(4.0,1.2,2.5),Color(0.71,0.83,1.0),0.82)
    lamp(Vector3(2.0,3.0,-4.1),Color(0.96,0.82,1.0),2.0)
    spin = Node3D.new()
    stage.add_child(spin)

func place(node: Node3D) -> void:
    spin.add_child(node)
    var box := AABB()
    for part in node.get_children():
        var mesh := part as MeshInstance3D
        var piece := mesh.transform*mesh.get_aabb()
        box = box.merge(piece) if box.has_volume() else piece
    node.position = -box.get_center()
    var distance := box.size[box.size.max_axis_index()]*2.96
    camera.look_at_from_position(Vector3(0,0.205,1).normalized()*distance,Vector3.ZERO)

func turn(label: String,count: int) -> bool:
    var samples := PackedFloat64Array()
    var viewport := stage.get_viewport_rid()
    for i in range(-WARMUP,count):
        spin.rotation.y = TAU*i/count
        await RenderingServer.frame_post_draw
        if i>=0:
            samples.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
    samples.sort()
    print("CALCITE GPU %dpx %s median %.3f p95 %.3f max %.3f ms" % [
            stage.size.x,label,samples[floori(count*0.50)],samples[floori(count*0.95)],samples[-1]])
    return samples[0]>0

func run() -> void:
    var options := OS.get_cmdline_user_args()
    var seeds := options[0].split(",")
    var sizes := options[1].split(",")
    var count := int(options[2])
    setup()
    print("CALCITE GPU ",RenderingServer.get_video_adapter_name()," ",count," frames per turn")
    for size in sizes:
        stage.size = Vector2i.ONE*int(size)
        if not await turn("empty",count):
            print("CALCITE no positive GPU timings")
            quit(2)
            return
        for sd in seeds:
            var specimen := Calcite.build(int(sd))
            place(specimen)
            if not await turn(sd,count):
                print("CALCITE invalid GPU timings")
                quit(3)
                return
            specimen.free()
    quit()
