## --script <absolute path> -- damage|hooks|tilt seeds output_@_%.png width [poses]
## @ is the seed. % is the integrity in damage mode and the angle otherwise.
extends "studio.gd"

const Garnet := preload("res://scripts/astra/garnet.gd")
const CONDITIONS := {100:"Pristine",80:"Fine",60:"Chipped",30:"Damaged"}
const IVORY := Color("f5edda")
const GOLD := Color("e2bc78")
const AQUA := Color("66e5d9")

func _stage(width: int) -> void:
    resolution = width
    stage = SubViewport.new()
    stage.size = Vector2i(width,roundi(width*1.14))
    stage.own_world_3d = true
    stage.msaa_3d = Viewport.MSAA_4X
    stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(stage)
    var studio := WorldEnvironment.new()
    var env := Environment.new()
    studio.environment = env
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("101123")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("c2cef3")
    env.ambient_light_energy = 0.53
    env.tonemap_mode = Environment.TONE_MAPPER_ACES
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_horizon_color = Color("d0c8e8")
    sky_mat.ground_horizon_color = Color("939bb5")
    sky_mat.sky_top_color = Color("858daa")
    sky_mat.ground_bottom_color = Color("161522")
    sky.sky_material = sky_mat
    env.sky = sky
    env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
    stage.add_child(studio)
    lamp(Vector3(-3.2,4.9,3.8),Color(1.0,0.92,0.86),1.65)
    lamp(Vector3(4.0,1.2,2.5),Color(0.71,0.83,1.0),0.82)
    lamp(Vector3(2.0,3.0,-4.1),Color(0.96,0.82,1.0),2.0)
    spin = Node3D.new()
    stage.add_child(spin)
    camera = Camera3D.new()
    camera.fov = 22.0
    stage.add_child(camera)

func _bounds(node: Node3D) -> AABB:
    var box := AABB()
    for part in node.get_children():
        if part is MeshInstance3D:
            var piece := (part as MeshInstance3D).get_aabb()
            box = box.merge(piece) if box.has_volume() else piece
    return box

func _ink(tint: Color) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = tint.darkened(0.54)
    mat.roughness = 0.69
    mat.emission_enabled = true
    mat.emission = tint
    mat.emission_energy_multiplier = 0.49
    return mat

func _marker(parent: Node3D, shape: Mesh, p: Vector3, n: Vector3) -> void:
    var item := MeshInstance3D.new()
    item.mesh = shape
    item.position = p
    item.quaternion = Quaternion(Vector3.UP,n)
    parent.add_child(item)

func _markers(node: Node3D) -> void:
    var tip := SphereMesh.new()
    tip.radius = 0.019
    tip.height = 0.038
    tip.material = _ink(Color("06e5cd"))
    var stalk := CylinderMesh.new()
    stalk.top_radius = 0.006
    stalk.bottom_radius = 0.005
    stalk.height = 0.067
    stalk.material = _ink(Color("218d99"))
    for pair: Array in node.get_meta("life_spots"):
        var p: Vector3 = pair[0]
        var n: Vector3 = pair[1]
        _marker(node,stalk,p+n*0.033,n)
        _marker(node,tip,p+n*0.067,n)
    var slot: Dictionary = node.get_meta("companion_slot")
    var axis: Vector3 = slot.normal
    var base: Vector3 = slot.pos
    var r: float = slot.size
    var ring := TorusMesh.new()
    ring.inner_radius = r-0.009
    ring.outer_radius = r+0.009
    ring.material = _ink(Color("ffa426"))
    _marker(node,ring,base+axis*0.061,axis)
    var shaft := CylinderMesh.new()
    shaft.height = 1.12*r
    shaft.top_radius = 0.012
    shaft.bottom_radius = 0.012
    shaft.material = ring.material
    _marker(node,shaft,base+axis*0.56*r,axis)
    var arrow := CylinderMesh.new()
    arrow.height = 0.39*r
    arrow.bottom_radius = 0.22*r
    arrow.top_radius = 0.0
    arrow.material = ring.material
    _marker(node,arrow,base+axis*1.27*r,axis)

func _caption(layer: CanvasLayer, words: String, x: float, y: float, size: float, tint: Color, right := false) -> void:
    var label := Label.new()
    layer.add_child(label)
    label.text = words
    label.add_theme_font_size_override("font_size",roundi(size*resolution))
    label.add_theme_color_override("font_color",tint)
    label.position = Vector2(x,y)*resolution
    if right:
        label.position.x -= label.get_combined_minimum_size().x

func _labels(mode: String, sd: String, pose: int, specimen: Node3D) -> CanvasLayer:
    var layer := CanvasLayer.new()
    stage.add_child(layer)
    var title := "Garnet"
    var right := "#" + sd
    if mode=="damage":
        title = CONDITIONS.get(pose,"Integrity")
        right = str(pose)+" / 100"
        _caption(layer,"Garnet   ·   #"+sd,0.065,1.033,0.036,Color("c4beae"))
    elif mode=="hooks":
        title = "Habitat"
        _caption(layer,"●  Life spots   × "+str(specimen.get_meta("life_spots").size()),0.055,1.032,0.034,AQUA)
        _caption(layer,"●  Companion",0.94,1.032,0.034,GOLD,true)
    else:
        title = "Enhydro"
        _caption(layer,"Tilt   "+str(pose)+"°",0.06,1.033,0.036,GOLD)
    _caption(layer,title,0.06,0.036,0.057,IVORY)
    _caption(layer,right,0.94,0.054,0.040,GOLD,true)
    return layer

func go() -> void:
    var mode: String = options[0]
    _stage(int(options[3]))
    var poses := options[4].split(",") if options.size()>4 else "100,80,60,30".split(",")
    for sd in options[1].split(","):
        var pristine := Garnet.build(int(sd))
        var bounds := _bounds(pristine)
        var distance := bounds.size[bounds.size.max_axis_index()]*3.29
        set_backdrop(pristine.get_meta("glow"),distance)
        pristine.free()
        for value in poses:
            var pose := int(value)
            var specimen := Garnet.build(int(sd),{"integ":pose if mode=="damage" else 100})
            spin.add_child(specimen)
            # Hold the requested angle for aligned comparisons.
            specimen.set_process(false)
            specimen.position = -bounds.get_center()
            spin.rotation = Vector3.ZERO
            var pitch := deg_to_rad(13.0)
            if mode=="hooks":
                _markers(specimen)
                pitch = deg_to_rad(31.0)
                spin.rotation.y = deg_to_rad(pose)
            if mode=="tilt":
                spin.rotation.z = deg_to_rad(pose)
            camera.look_at_from_position(Vector3(0,sin(pitch),cos(pitch))*distance,Vector3.ZERO)
            var layer := _labels(mode,sd,pose,specimen)
            for i in 5:
                await RenderingServer.frame_post_draw
            var img := stage.get_texture().get_image()
            var path := options[2].replace("@",sd).replace("%",value)
            var err := img.save_png(path)
            print("VIEW ",sd," ",value," ",error_string(err))
            if err!=OK:
                quit(1)
                return
            layer.free()
            specimen.free()
    quit()
