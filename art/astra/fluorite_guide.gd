## Optional studio annotation layer. This never travels with a specimen.
## At an oblique angle only visible markers are drawn. A vertical view
## shows all of them, including the full radius of the companion clearing.
extends Control

const MINT := Color("78ffe1")
const GOLD := Color("ffce72")
const INK := Color("0c1220")
const TEXT := Color("e6ebf7")
const MUTED := Color("a6b0c5")
var camera: Camera3D
var specimen: Node3D
var label: String
var overhead := false
var hooks := false
var solid := TriangleMesh.new()

func setup(lens: Camera3D, sample: Node3D, id: String, options: PackedStringArray) -> void:
    camera = lens
    specimen = sample
    label = id
    overhead = options.has("overhead")
    hooks = options.has("hooks")
    size = Vector2.ONE*get_viewport_rect().size.x
    if hooks and not overhead:
        var faces := PackedVector3Array()
        for item in specimen.get_children():
            if item is MeshInstance3D:
                faces.append_array(item.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
        solid.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*32.0)*faces)
    queue_redraw()

func visible_from_camera(p: Vector3) -> bool:
    if overhead: return true
    var eye := specimen.to_local(camera.global_position)
    return solid.intersect_segment(eye*32.0,p.lerp(eye,0.0007)*32.0).is_empty()

func project(p: Vector3) -> Vector2:
    return camera.unproject_position(specimen.to_global(p))

func caption(pos: Vector2, value: String, px: float, color: Color, right: bool = false) -> void:
    var font := ThemeDB.fallback_font
    var height := roundi(size.x*px)
    var at := pos*size.x
    if right: at.x -= font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,height).x
    draw_string(font,at.round(),value,HORIZONTAL_ALIGNMENT_LEFT,-1,height,color)

func ring(at: Vector2, radius: float, color: Color) -> void:
    draw_circle(at,radius*1.31,INK,true,-1,true)
    draw_circle(at,radius,color,true,-1,true)
    draw_circle(at,radius*0.36,INK,true,-1,true)

func pin(p: Vector3, n: Vector3, radius: float) -> void:
    if not visible_from_camera(p): return
    var foot := project(p)
    var end := project(p+n*0.052)
    if overhead: end = foot
    if foot.distance_to(end)>radius*0.89:
        draw_line(foot,end,INK,0.78*radius,true)
        draw_line(foot,end,MINT,0.35*radius,true)
    ring(end,radius,MINT)

func seat(slot: Dictionary, radius: float) -> void:
    var p: Vector3 = slot.pos
    var n: Vector3 = slot.normal
    if not visible_from_camera(p): return
    var rim := PackedVector2Array()
    for i in 65:
        var d := Vector2.from_angle(i*TAU/64.0)*float(slot.size)
        rim.append(project(p+Vector3(d.x,0,d.y)))
    draw_colored_polygon(rim.slice(0,64),Color(GOLD,0.19))
    draw_polyline(rim,INK,0.94*radius,true)
    draw_polyline(rim,GOLD,0.49*radius,true)
    var center := project(p)
    var top := center if overhead else project(p+n*0.088)
    if not overhead:
        draw_line(center,top,INK,0.91*radius,true)
        draw_line(center,top,GOLD,0.51*radius,true)
    ring(top,1.32*radius,GOLD)
    for axis: Vector2 in [Vector2.RIGHT,Vector2.DOWN]:
        draw_line(top-1.08*radius*axis,top+1.08*radius*axis,INK,0.38*radius,true)

func _draw() -> void:
    if not is_instance_valid(specimen): return
    var w := size.x
    var fields := label.split("_")
    var r := w*0.0077
    var pad := 0.053
    var title := "FLUORITE    /    "+fields[0]
    caption(Vector2(pad,0.071),title,0.025,MUTED)
    draw_line(Vector2(pad,0.095)*w,Vector2(1.0-pad,0.095)*w,Color(TEXT,0.22),1.0,true)
    draw_line(Vector2(pad,0.884)*w,Vector2(1.0-pad,0.884)*w,Color(TEXT,0.22),1.0,true)
    if hooks:
        caption(Vector2(1.0-pad,0.071),"TOP VIEW" if overhead else "OBLIQUE",0.025,MUTED,true)
        var spots: Array = specimen.get_meta("life_spots")
        var slot: Dictionary = specimen.get_meta("companion_slot")
        for spot in spots: pin(spot[0],spot[1],r)
        seat(slot,r)
        ring(Vector2(0.063,0.939)*w,r,MINT)
        caption(Vector2(0.088,0.95),"life_spots   %d" % spots.size(),0.029,TEXT)
        ring(Vector2(0.536,0.939)*w,r*1.13,GOLD)
        caption(Vector2(1.0-pad,0.95),"companion_slot   r %.3f" % slot.size,0.029,TEXT,true)
    else:
        var integ := int(fields[1])
        var state := "Pristine" if integ>=88 else ("Fine" if integ>=70 else ("Chipped" if integ>=50 else "Damaged"))
        caption(Vector2(1.0-pad,0.071),"CONDITION",0.025,MUTED,true)
        caption(Vector2(pad,0.956),state,0.046,TEXT)
        caption(Vector2(1.0-pad,0.954),"integ   %d" % integ,0.035,GOLD,true)
    draw_line(Vector2(w-1,0),Vector2(w-1,w),Color(MUTED,0.16),1.0)
