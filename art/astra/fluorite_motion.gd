## A deterministic extension for the off-card studio. Capture the normal
## running material and physics at 30 Hz without touching the game camera.
## --fixed-fps 30 --script <studio.gd> -- fluorite 258,124,210,613 <dir>/@.rgb 512 0 12 0.96 portrait motion
## Each file holds 240 sequential RGB8 frames for the side-by-side preview.
extends RefCounted

const Enhydro := preload("res://scripts/astra/common/enhydro.gd")
const FPS := 30
const FRAMES := 8*FPS

static func pose(t: float, wet: bool, side: float) -> Basis:
    var s := t*TAU/8.0
    var pitch := 0.105*sin(s*2.0)
    var yaw := side*0.68*sin(s)
    var roll := -side*0.035*sin(s*2.0)
    if wet:
        # Tilt, hold at the stop, reverse. Finish with a shorter roll and
        # release. Only the parent moves. The bubble follows on its own.
        pitch = 0.31*(smoothstep(0.27,0.87,t)-2.0*smoothstep(1.43,1.96,t)
                +smoothstep(2.68,3.39,t))
        roll = side*0.295*(smoothstep(3.84,4.24,t)-2.0*smoothstep(4.93,5.49,t)
                +smoothstep(6.39,6.70,t))
        yaw = 0.11*sin(s)
        if side < 0:
            var swing := pitch
            pitch = -roll*0.94
            roll = -swing*0.78
            yaw = -0.10*sin(s*2.0)
    return Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,roll)

static func label(stage: SubViewport, wet: bool, sd: String, size: int) -> Control:
    var bar := Control.new()
    stage.add_child(bar)
    bar.position = Vector2(0,size*0.919)
    var shadow := Color("080b1afa")
    var plate := ColorRect.new()
    plate.color = shadow
    plate.size = Vector2(size,size*0.081)
    bar.add_child(plate)
    var font := maxi(13,roundi(size*0.032))
    var title := Label.new()
    title.text = "Enhydro" if wet else "Anomaly"
    title.add_theme_font_size_override("font_size",font)
    title.add_theme_color_override("font_color",Color("d4eef5") if wet else Color("f5dcc3"))
    title.position = Vector2(0.046,0.018)*size
    bar.add_child(title)
    var id := Label.new()
    id.text = sd
    id.add_theme_font_size_override("font_size",font)
    id.add_theme_color_override("font_color",Color("b1b8cf"))
    id.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    id.size = Vector2(size*0.3,size*0.043)
    id.position = Vector2(0.65,0.018)*size
    bar.add_child(id)
    return bar

static func capture(tree: SceneTree, stage: SubViewport, spin: Node3D,
        camera: Camera3D, specimen: Node3D, sd: String, out_path: String) -> void:
    var wet := specimen is Enhydro
    var side := 1.0 if (int(sd) & 2) != 0 else -1.0
    var size := stage.size.x
    var bar := label(stage,wet,sd,size)
    var stream := FileAccess.open(out_path,FileAccess.WRITE)
    if stream == null:
        push_error("Could not open "+out_path)
        tree.quit(1)
        return
    spin.basis = Basis.IDENTITY
    if wet:
        var mat := (specimen.get_node("Cleavage") as MeshInstance3D).mesh.surface_get_material(0) as ShaderMaterial
        var lead: int = mat.get_shader_parameter("lead")
        var centers: PackedVector4Array = mat.get_shader_parameter("cores")
        var core := centers[lead]
        var offset: Vector3 = mat.get_shader_parameter("pocket_origin")
        var pocket: Vector4 = mat.get_shader_parameter("cavity")
        # Show a true macro of the host. A wider shot hides the settling
        # movement on the smaller crystals when four views are playing.
        specimen.position = -Vector3(core.x,core.y,core.z)-offset*core.w
        camera.position = camera.position.normalized()*core.w*pocket.x*(8.44 if side>0 else 9.16)
    else:
        camera.position *= 1.074
    camera.v_offset = -camera.position.length()*0.015
    for wait_frame in 30:
        await RenderingServer.frame_post_draw
    for index in FRAMES:
        await tree.process_frame
        var t := float(index)/FPS
        spin.basis = pose(t,wet,side)
        await RenderingServer.frame_post_draw
        var shot := stage.get_texture().get_image()
        shot.convert(Image.FORMAT_RGB8)
        stream.store_buffer(shot.get_data())
        if index in [0,30,65,112,133,173,204,238]:
            var path := out_path.get_basename()+"_%d.png" % index
            var err := shot.save_png(path)
            if err != OK: push_error("Capture failed "+error_string(err))
            if wet:
                var gas := specimen as Enhydro
                print("MOTION ",sd," frame ",index," bubble ",gas.offset)
    stream.close()
    print("MOTION ",sd," captured ",FRAMES," frames")
    bar.free()
    spin.basis = Basis.IDENTITY
    camera.v_offset = 0.0
