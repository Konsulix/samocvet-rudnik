## Matched macro views. @ is the seed, % is the yaw in degrees.
## --script <absolute path> -- silver|anomaly seeds out_@_%.png width angles [zoom]
extends "garnet_view.gd"

func _legend(feature: String, sd: String, angle: int, branches: bool) -> CanvasLayer:
    var layer := CanvasLayer.new()
    stage.add_child(layer)
    var panel := ColorRect.new()
    panel.color = Color("101321")
    panel.size = Vector2(resolution,resolution*0.104)
    layer.add_child(panel)
    var metal := feature=="silver"
    var tint := Color("bdcfe2") if metal else GOLD
    var line := ColorRect.new()
    line.color = tint.darkened(0.52)
    line.size = Vector2(resolution,2)
    line.position.y = panel.size.y-2.0
    layer.add_child(line)
    var title := "Silver" if metal else ("Dendrites" if branches else "Eclipse")
    var label := ("+" if angle>0 else "")+str(angle)+"°"
    _caption(layer,title,0.043,0.018,0.046,IVORY)
    _caption(layer,"Garnet   #"+sd,0.41,0.029,0.032,tint)
    _caption(layer,label,0.95,0.017,0.046,tint,true)
    return layer

func go() -> void:
    var feature: String = options[0]
    _stage(int(options[3]))
    stage.size.y = roundi(resolution*0.86)
    var zoom := float(options[5]) if options.size()>5 else 1.0
    for sd in options[1].split(","):
        var specimen := Garnet.new()
        var node := specimen._make(int(sd),{})
        if not specimen.grown.has(feature):
            print("TURN missing ",feature," #",sd)
            node.free()
            quit(2)
            return
        spin.add_child(node)
        node.set_process(false)
        var lead := specimen.gems[0]
        var focus := lead.center
        var distance := 5.27*lead.radius*lead.cut*0.5
        if feature=="silver":
            focus = specimen.grown.silver[0][0]
            distance = 1.64
        distance /= zoom
        node.position = -focus
        set_backdrop(node.get_meta("glow"),distance)
        var pitch := deg_to_rad(13.0)
        camera.look_at_from_position(Vector3(0,sin(pitch),cos(pitch))*distance,Vector3.ZERO)
        camera.v_offset = 0.023*distance
        for value in options[4].split(","):
            var yaw := int(value)
            spin.rotation.y = deg_to_rad(yaw)
            var key := _legend(feature,sd,yaw,specimen.branch_axis!=Vector2.ZERO)
            for i in 5:
                await RenderingServer.frame_post_draw
            var pic := stage.get_texture().get_image()
            var path := options[2].replace("@",sd).replace("%",value)
            var err := pic.save_png(path)
            print("TURN ",sd," ",value," ",error_string(err))
            if err!=OK:
                quit(1)
                return
            key.free()
        node.free()
    quit()
