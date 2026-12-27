## A last generation of quartz over exposed ore, or cubic galena
## crystallising along a bare seam when the player taps the stone.
extends RefCounted

const Surface := preload("res://scripts/astra/galena_mesh.gd")
const Crystal := preload("res://scripts/astra/galena_crystal.gd")
const Bed := preload("res://scripts/astra/galena_bed.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const Sprout := preload("res://scripts/astra/common/sprout.gd")
const Ground := preload("res://scripts/astra/common/rock_growth.gd")
const FROST := {scale=1.58,density=-.107,slope=-.14,front=.17,
    tint=Vector3(.93,1.04,1.19),bounce=.53}
const VIEW := Vector3(0,.206,.979)
var dust := Batch.new()
var anchor := []
var temper: float
var area: float
var broad: float
var small: float
var span: float

func coat(root: Node3D, sd: int, metal: Surface, bed: Bed, crystals: Array[Crystal], pins: Dictionary, parts: Array) -> void:
    var scene := TriangleMesh.new()
    var faces := PackedVector3Array()
    for part: PackedVector3Array in parts: faces.append_array(part)
    scene.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*32.)*faces)
    var front := func(p: Vector3) -> bool:
        return scene.intersect_segment(p*32.,(p+VIEW*4.)*32.).is_empty()
    var reserved := func(p: Vector3, _r: float) -> bool: return p.y<-.01
    var windows := {}
    for key in pins: windows[key] = pins[key][0][0]
    var deposit := Druzy.new(sd,dust,metal.hosts,windows,FROST,reserved,front)
    anchor = deposit.pin
    if anchor.is_empty(): return
    var cores := PackedVector4Array()
    for gem in crystals:
        var p := gem.origin
        cores.append(Vector4(p.x,p.y,p.z,gem.extent.x))
    var mat := Grains.material(cores,Vector3(.38,.48,.59),FROST,{shine=0.,bounce=0.})
    mat.set_shader_parameter("strata",bed.strike)
    mat.set_shader_parameter("phase",float(sd%717)*.003)
    mat.set_shader_parameter("stone",load("res://assets/textures/rock_04/rock_04_diff_1k.jpg"))
    mat.set_shader_parameter("relief",load("res://assets/textures/rock_04/rock_04_nor_gl_1k.jpg"))
    Grains.finish(root,dust,mat)

func garden(root: Node3D, sd: int, tone: float, coverage: float, nursery: Array) -> Array:
    temper = tone
    area = coverage
    span = root.get_meta("mass").span
    var seats: Array = root.get_meta("life_area")
    var peak := 0.
    for row: Array in nursery: peak = maxf(peak,row[2])
    if peak<=0.: return []
    # The shared module reserves a tall last crystal and up to seven
    # satellites. Keep their entire crowns inside the surveyed columns.
    small = minf(.045*span,peak*.51)
    var options := []
    var best := -INF
    for row: Array in nursery:
        if row[2]<small: continue
        options.append(row)
        var p: Vector3 = row[0]
        var room := minf(span*.095,row[2])
        var score := room*maxf(.1,1.+1.85*p.z+.29*p.y)
        if score>best:
            best = score
            broad = room
    root.set_meta("life_area",options)
    var first := root.get_child_count()
    var point := Sprout.grow(root,sd,_bud,small,Color(.42,.662,.86))
    root.set_meta("life_area",seats)
    for i in range(first,root.get_child_count()):
        var part := root.get_child(i) as MeshInstance3D
        if part and part.has_meta("sprout"):
            var mat: ShaderMaterial = part.material_override
            var r: float = mat.get_shader_parameter("bud_extent").x
            Ground.reserve(root,part.position+part.basis.y*.77*r,broad if r>.06*span else small)
    return point

func _bud(root: Node3D,rng: RandomNumberGenerator,r: float,length: float) -> MeshInstance3D:
    var mesh := Surface.new()
    var hero := r>.06*span
    var room := broad if hero else small
    var unit := minf(r*.91,room*.561)
    var base := Vector3.UP*r*.77
    if not hero: unit *= rng.randf_range(.635,.954)
    var turn := Basis.from_euler(Vector3(rng.randf_range(-.43,.34),rng.randf()*TAU,rng.randf_range(-.47,.37)))
    var count := 3 if hero else rng.randi_range(1,3)
    for i in count:
        var a := unit*(1.-.118*i)
        var p := base+Vector3.UP*unit*(.32+i*1.129)
        if i: p += turn.x*rng.randf_range(-.265,.265)*unit
        var size := Vector3(a,a*clampf(length/(5.*r),.93,1.12),a)
        var habit := Crystal.Habit.OCTA if i==count-1 and rng.randf()<.31 else Crystal.Habit.BLOCK
        var c := Crystal.new(p,turn,size,habit,.09,rng.randi())
        c.grow(mesh)
        turn *= Basis(Vector3.UP,rng.randf_range(-.21,.21))
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/galena.gdshader")
    mat.set_shader_parameter("studio_map",load("res://assets/astra/galena_room.png"))
    mat.set_shader_parameter("slip",load("res://assets/astra/galena_slip.png"))
    mat.set_shader_parameter("metal_tone",temper)
    mat.set_shader_parameter("seed_shift",rng.randf())
    mat.set_shader_parameter("irid_area",area)
    mat.set_shader_parameter("bud_veil",0.)
    mesh.finish(root,"Bud%d"%root.get_child_count(),mat,"crystal")
    var part := root.get_child(-1) as MeshInstance3D
    part.material_override = mat
    part.set_meta("sprout_faces",mesh.triangles())
    return part
