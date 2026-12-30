## Young growth has two distinct scales. The common quartz dust grows on
## a facet. The card's living sprouts are actual polar ZnS crystals.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Grain := preload("res://scripts/astra/sphalerite_grain.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const Sprout := preload("res://scripts/astra/common/sprout.gd")

var dust := Batch.new()
var cover := TriangleMesh.new()
var camera: Vector3
var dye: Vector3

func _front(p: Vector3) -> bool:
    return cover.intersect_segment(p*32.,camera*32.).is_empty()

# The centre of a grain can be clear while the tip lies just behind
# the next twin. Resolve the thread on an actual, visible cap triangle.
func _tip(windows: Dictionary, fallback: Array) -> Array:
    var best := -INF
    var pin := fallback
    var others := windows.values()
    for i in range(9,dust.positions.size(),12):
        var n := dust.normals[i]
        if n.dot(Grain.EYE)<.22: continue
        var p := (dust.positions[i]+dust.positions[i+1]+dust.positions[i+2])/3.
        var room := .51
        for q: Vector3 in others:
            room=minf(room,(p-q).cross(Grain.EYE).length())
        var score := .31*p.dot(Grain.EYE)+.19*p.y+.18*n.dot(Grain.EYE)
        score+=smoothstep(.096,.264,room)*1.17+.29*room
        if score>best and _front(p):
            best=score
            pin=[p,n]
    if pin.is_empty(): return pin
    # A neighbouring termination may cross the same line of sight.
    # Keep the thread on the nearest point of the actual coating.
    var sight := camera.direction_to(pin[0])
    var verts := dust.positions
    for i in range(0,verts.size(),3):
        if dust.normals[i].dot(sight)>=0.: continue
        var hit = Geometry3D.ray_intersects_triangle(camera,sight,verts[i],verts[i+1],verts[i+2])
        if hit!=null and camera.distance_squared_to(hit)<camera.distance_squared_to(pin[0]):
            pin=[hit,dust.normals[i]]
    return pin

func deposit(root: Node3D, sd: int, gems: Array[Grain], glass: Batch,
        pins: Dictionary, eye: Vector3, tint: Color) -> Array:
    camera=eye
    cover.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*32.)*glass.positions)
    var windows := {}
    for k in pins:
        if not pins[k].is_empty(): windows[k]=pins[k][0][0]
    var surfaces: Array[Facets]=[]
    var centers := PackedVector4Array()
    for g in gems:
        var face := Facets.new(g.center,g.frame,g.scale)
        for i in g.original:
            var poly := PackedVector3Array()
            for v in g.crystal.faces[i]: poly.append(g.deform(v))
            face.add(poly,g.inverse(g.crystal.planes[i].normal))
        surfaces.append(face)
        centers.append(Vector4(g.center.x,g.center.y,g.center.z,g.scale))
    var style := {slope=-.03,front=.17,density=-.104,scale=1.2,
            tint=Vector3(1.,.91,.73),bounce=.53}
    var blocked := func(p: Vector3, _r: float)->bool:
        return root.has_meta("matrix") and p.y<.09
    var coat := Druzy.new(sd,dust,surfaces,windows,style,blocked,_front)
    if coat.pin.is_empty():
        # A bad break can leave only a steep sliver of an old face.
        style.slope=-.72
        style.front=.02
        coat=Druzy.new(sd,dust,surfaces,{},style,blocked,_front)
    var hue := Vector3(tint.r,tint.g,tint.b)
    var mat := Grains.material(centers,hue,style,{shine=0.,bounce=0.})
    mat.set_shader_parameter("strata",Basis.IDENTITY)
    var blende := glass_material(root)
    mat.set_shader_parameter("stone",blende.get_shader_parameter("stone"))
    mat.set_shader_parameter("relief",blende.get_shader_parameter("skin"))
    Grains.finish(root,dust,mat)
    return _tip(windows,coat.pin)

func glass_material(root: Node3D) -> ShaderMaterial:
    return root.get_node("Blende").get_active_material(0) as ShaderMaterial

func grow(root: Node3D, sd: int, absorption: Vector3, glow: Color) -> Array:
    dye=absorption
    var span: float=root.get_meta("mass").span
    return Sprout.grow(root,sd,_body,span*.039,glow.srgb_to_linear().lightened(.035))

func _body(root: Node3D, rng: RandomNumberGenerator, r: float, length: float) -> MeshInstance3D:
    var frame := Grain.orient(Vector3.UP,rng.randf()*TAU)
    var g := Grain.new(rng.randi(),Vector3.ZERO,frame,r*.98,1.,
            rng.randf_range(.59,.84),.21,rng.randf_range(.32,.68),true)
    g.stretch=length*.84/(g.support(Vector3.UP)+g.support(Vector3.DOWN))
    g.center.y=g.support(Vector3.DOWN)*.91
    var batch := Batch.new()
    g.emit(batch,24,true)
    var mat := ShaderMaterial.new()
    mat.shader=load("res://shaders/astra/sphalerite_sprout.gdshader")
    mat.set_shader_parameter("positive",g.positive)
    mat.set_shader_parameter("negative",g.negative)
    mat.set_shader_parameter("dye",dye*(.69+.41*g.tone))
    mat.set_shader_parameter("flux",glass_material(root).get_shader_parameter("flux"))
    batch.finish(root,"Sprout"+str(root.get_child_count()),mat,"sprout")
    var body := root.get_child(-1) as MeshInstance3D
    body.material_override=mat
    body.set_meta("sprout_faces",batch.positions)
    return body
