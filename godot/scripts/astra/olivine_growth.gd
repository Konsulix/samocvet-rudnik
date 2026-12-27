## Secondary minerals are separate batches, with the same closed prisms
## for the young generation and the same CPU geometry for the life survey.
extends RefCounted

const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const Sprout := preload("res://scripts/astra/common/sprout.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Plan := preload("res://scripts/astra/olivine_plan.gd")
const Crystal := preload("res://scripts/astra/olivine_crystal.gd")
const Group := preload("res://scripts/astra/olivine_group.gd")
const Lava := preload("res://scripts/astra/olivine_lava.gd")
const GROWTH := preload("res://assets/astra/olivine_growth.png")
static var _young: Shader=load("res://shaders/astra/olivine_bud.gdshader")

var plan: Plan
var young := []
var sprout_volume := 0.0
var optics: Callable
var tint: Vector3
var top := TriangleMesh.new()

func _init(recipe: Plan) -> void:
    plan=recipe
    tint=[Vector3(1.0,0.83,0.32),Vector3(0.65,0.76,0.29),
            Vector3(0.97,0.93,0.44),Vector3(0.57,0.85,0.39)][plan.palette]

# Convert the non-uniform unit prism to the radius convention used by
# the common coat. Only faces surviving the actual break receive grains.
func _facets(gem: Crystal, window: bool) -> Facets:
    var radius := gem.size.x
    var shell := Facets.new(gem.centre,gem.axes,radius)
    for i in gem.crest:
        var poly := gem.solid.faces[i]
        if poly.size()<3: continue
        var n := (gem.solid.planes[i].normal/gem.size).normalized()
        if window and (gem.axes*n).dot(Crystal.VIEW)>0.74: continue
        var face := PackedVector3Array()
        for v in poly: face.append(v*gem.size/radius)
        shell.add(face,n)
    return shell

func _visible(p: Vector3) -> bool:
    var a := p*32.0
    return top.intersect_segment(a,a+Crystal.VIEW*128.0).is_empty()

func coat(root: Node3D, group: Group, glass: Batch, grown: Dictionary) -> Batch:
    var output := Batch.new()
    var sites: Array[Facets]=[]
    var cores := PackedVector4Array()
    var faces := glass.positions.duplicate()
    if group.bed: faces.append_array(group.bed.slab.positions)
    top.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*32.0)*faces)
    var marks := {}
    for key in grown: marks[key]=grown[key][0][0]
    for i in mini(5,group.gems.size()):
        var g := group.gems[i]
        if i>0 and g.size.x<0.18: continue
        sites.append(_facets(g,i==0 and not marks.is_empty()))
        cores.append(Vector4(g.centre.x,g.centre.y,g.centre.z,g.size.x))
    var style := {slope=-0.08,front=-0.03,density=-0.29,scale=1.27}
    var outside := func(_p: Vector3,_r: float) -> bool: return false
    var crust := Druzy.new(plan.sd,output,sites,marks,style,outside,_visible)
    if crust.coverage<20:
        sites[0]=_facets(group.gems[0],false)
        style.slope=-0.68
        style.density=0.07
        crust=Druzy.new(plan.sd+1,output,sites,marks,style,outside,_visible)
    if crust.pin.is_empty(): return output
    grown.druzy=[crust.pin]
    var grains := Grains.material(cores,tint,{tint=Vector3(1.19,1.08,0.77),bounce=0.71},
            {shine=0.0,bounce=0.0})
    grains.set_shader_parameter("stone",Lava.GRIT)
    grains.set_shader_parameter("relief",GROWTH)
    grains.set_shader_parameter("strata",Basis.IDENTITY)
    grains.set_shader_parameter("phase",plan.tint)
    Grains.finish(root,output,grains)
    return output

func sprout(root: Node3D, grown: Dictionary, material: Callable) -> void:
    optics=material
    var mass: Dictionary=root.get_meta("mass")
    var light := Color(tint.x,tint.y,tint.z)*0.45
    var place := Sprout.grow(root,plan.sd,_bud,mass.span*0.039,light)
    if place.is_empty(): return
    grown.sprout=[place]
    mass.min+=sprout_volume*1.47
    mass.units+=sprout_volume*1.47*3.35
    var box := AABB()
    for part in root.get_children():
        if part is MeshInstance3D:
            var b: AABB=part.transform*part.get_aabb()
            box=box.merge(b) if box.has_volume() else b
    mass.span=box.get_longest_axis_size()

func _bud(root: Node3D,r: RandomNumberGenerator,radius: float,length: float) -> MeshInstance3D:
    var batch := Batch.new()
    var size := Vector3(radius,0.5*length,radius*r.randf_range(0.63,0.89))
    var crystal := Crystal.new(r.randi(),Vector3.UP*size.y,Basis.IDENTITY,size,0.23,r.randi_range(0,1))
    var gems: Array[Crystal]=[crystal]
    crystal.emit(batch,0)
    var mat: ShaderMaterial=optics.call(plan,gems,null,_young)
    mat.set_shader_parameter("irid_area",1.0 if root.get_meta("irid_area",0.0)>=0.9999 else 0.0)
    batch.finish(root,"Young"+str(young.size()),mat,"sprout")
    var body := root.get_child(-1) as MeshInstance3D
    body.material_override=mat
    body.set_meta("sprout_faces",batch.positions)
    sprout_volume+=batch.volume()
    young.append(body)
    return body
