## Two late generations. Fixed quartz grains see the exposed window
## of a host face. Living scalenohedra emerge from free rock on the card.
extends RefCounted

const Batch = preload("res://scripts/astra/batch.gd")
const Grains = preload("res://scripts/astra/common/grains.gd")
const Druzy = preload("res://scripts/astra/common/druzy.gd")
const Sprout = preload("res://scripts/astra/common/sprout.gd")
const Crystals = preload("res://scripts/astra/rhodo_crystals.gd")
const Sites = preload("res://scripts/astra/rhodo_sites.gd")
const Bed = preload("res://scripts/astra/rhodo_bed.gd")

var grains := Batch.new()
var blockers := TriangleMesh.new()
var ground: Bed
var texture: Texture2D
var grade: float
var seedlings := []

func vacant(p: Vector3, r: float) -> bool:
    return p.y<ground.bed_at(p.x,p.z)+0.48*r

func visible(p: Vector3) -> bool:
    return blockers.intersect_segment(p*128.0,(p+3.0*Druzy.VIEW)*128.0).is_empty()

func frost(sd: int, bodies: Crystals, bed: Bed, pins: Dictionary) -> Array:
    ground = bed
    blockers.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*128.0)*bodies.glass.positions)
    var windows := {}
    for key in pins: windows[key] = pins[key][0][0]
    var style := {slope=-0.12,front=0.05,scale=1.52,density=-0.178}
    var layer := Druzy.new(sd,grains,bodies.growth_faces,windows,style,vacant,visible)
    if layer.pin.is_empty():
        # A steeply leaning or badly broken hero may hide all upper
        # facets. Retain the same visibility test on the exposed flanks.
        style.slope = -1.0
        style.density = 0.071
        layer = Druzy.new(sd,grains,bodies.growth_faces,{},style,vacant,visible)
    return layer.pin

func finish(root: Node3D, bed: Bed, color: float) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = preload("res://shaders/astra/common/grains.gdshader")
    mat.set_shader_parameter("stone",preload(Bed.SCAN+"diff_1k.jpg"))
    mat.set_shader_parameter("relief",preload(Bed.SCAN+"nor_gl_1k.jpg"))
    mat.set_shader_parameter("strata",Basis.IDENTITY)
    mat.set_shader_parameter("phase",bed.phase.x)
    mat.set_shader_parameter("quartz_tint",Vector3(1.0,0.8,0.71))
    mat.set_shader_parameter("reflected_glass",Vector3(0.94,0.36-0.21*color,0.36-0.17*color))
    mat.set_shader_parameter("quartz_bounce",0.76)
    Grains.finish(root,grains,mat)

func bud(root: Node3D, rng: RandomNumberGenerator, radius: float, length_v: float) -> MeshInstance3D:
    var spear := Crystals.new()
    spear.start(rng.randi(),grade)
    var height := length_v/(2.0*radius)
    var hull := spear.tooth(height,rng.randf_range(0.79,1.08),rng.randf_range(0.25,0.41))
    spear.add(hull,Vector3.UP*length_v*0.5,Basis.IDENTITY,radius)
    spear.finish(root,ground,texture)
    var body := root.get_child(-1) as MeshInstance3D
    body.name = "Bud%d" % seedlings.size()
    body.material_override = body.mesh.surface_get_material(0)
    body.material_override.set_shader_parameter("free_crystal",true)
    body.set_meta("sprout_faces",spear.glass.positions)
    seedlings.append([body,spear.glass.positions])
    return body

func live(root: Node3D, sd: int, sites: Sites, bed: Bed, atlas: Texture2D, color: float) -> Array:
    ground = bed
    texture = atlas
    grade = color
    var tint := Color(0.73,0.144,0.129).lerp(Color(0.47,0.032,0.068),grade)
    var pin := Sprout.grow(root,sd,bud,0.077,tint)
    for pair: Array in seedlings:
        var vertices: PackedVector3Array = pair[0].transform*pair[1]
        var rect := Rect2(Vector2(vertices[0].x,vertices[0].z),Vector2.ZERO)
        for p in vertices: rect = rect.expand(Vector2(p.x,p.z))
        var q := rect.get_center()
        sites.reserve(root,Vector3(q.x,0,q.y),0.5*rect.size.length()+0.003)
    return pin
