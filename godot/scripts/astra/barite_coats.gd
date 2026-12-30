## Late quartz on exposed barite, and small tabular buds driven by
## the game's living-druse animation. Both use the shared generators.
extends RefCounted

const Table := preload("res://scripts/astra/barite_table.gd")
const Habit := preload("res://scripts/astra/barite_habit.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Bed := preload("res://scripts/astra/barite_bed.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const Sprout := preload("res://scripts/astra/common/sprout.gd")
const VIEW := Vector3(-0.096,0.12,1.0)
const STYLE := {slope=-0.31,front=0.026,density=-0.068,scale=1.28}
# Keep the modules' lazily requested resources resident across workers.
# In particular the first grains shader load can otherwise wait for
# the main thread while it is joining a card worker.
const SHARED := [
    preload("res://shaders/astra/common/grains.gdshader"),
    preload("res://shaders/astra/common/fissures.gdshader"),
    preload("res://shaders/astra/common/ring.gdshader"),
    preload("res://assets/astra/inclusions.png"),
    preload("res://assets/astra/quartz_growth.png"),
]
const BUD := preload("res://shaders/astra/common/bud.gdshader")

var tint: Vector3
var crystals: TriangleMesh
var earth: TriangleMesh
var facets: Array[Facets] = []
var grains: Batch
var survey: TriangleMesh


func _init(group: Habit) -> void:
    var dye := group.plan.dye
    tint = Vector3(exp(-dye.x*0.41),exp(-dye.y*0.41),exp(-dye.z*0.41))
    if not group.plan.badges.has("druzy"): return
    # The grain stream sees undamaged growth polygons. Fracture planes
    # are supplied separately so new chips cannot acquire a fresh coat.
    for p in group.plates:
        var facet := Facets.new(p.center,p.axes,clampf(p.half.y,0.49,0.84))
        if p.role==0.0 and p.half.y>0.17:
            for face in p.outline.faces:
                if face.kind!=0: continue
                var poly := PackedVector3Array()
                for v in face.loop: poly.append(v/facet.radius)
                facet.add(poly,face.n)
        facets.append(facet)


func _reserved(point: Vector3, radius: float) -> bool:
    if not earth: return false
    var a := (point+Vector3.UP*radius*0.28)*Bed.RAY_SCALE
    return not earth.intersect_segment(a,a+VIEW*3.0*Bed.RAY_SCALE).is_empty()


func _exposed(point: Vector3) -> bool:
    return crystals.intersect_segment(point*Bed.RAY_SCALE,(point+VIEW*3.4)*Bed.RAY_SCALE).is_empty()


func dust(root: Node3D, group: Habit, rock: Bed, spar: Batch) -> void:
    if rock:
        crystals = rock.cast
        earth = rock.survey
    else:
        crystals = TriangleMesh.new()
        crystals.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*Bed.RAY_SCALE)*spar.positions)
    var active: Array[Facets] = []
    for i in facets.size():
        var facet := facets[i]
        if facet.intact==0: continue
        for cut in group.plates[i].breaks:
            var plane := Plane(Vector3(cut.x,cut.y,cut.z),cut.w/facet.radius)
            facet.planes.append(plane)
            facet.deepest.append(plane)
        active.append(facet)
    var windows := {}
    for key in group.grown: windows[key] = group.grown[key][0][0]
    grains = Batch.new()
    var frost := Druzy.new(group.plan.sd,grains,active,windows,STYLE,_reserved,_exposed)
    if frost.pin.is_empty(): return
    var bounce := tint.lerp(Vector3.ONE,0.42)*1.24
    var material := Grains.material(PackedVector4Array(),bounce,
        {tint=Vector3(1.09,1.22,1.38),bounce=0.71},{shine=0.0,bounce=0.0})
    material.set_shader_parameter("strata",Basis.IDENTITY)
    Grains.finish(root,grains,material)
    group.grown["druzy"] = [frost.pin]
    survey = TriangleMesh.new()
    survey.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*Bed.RAY_SCALE)*grains.positions)


# Three joined blades on one stem give the silhouette of a little comb
# even when the shared driver rotates the tallest plate edge-on.
func _bud(root: Node3D, rng: RandomNumberGenerator, r: float, length: float) -> MeshInstance3D:
    var batch := Batch.new()
    var slope := rng.randf_range(38.0,51.0)
    var cut := rng.randf_range(0.45,0.74)
    for i in 3:
        var s := float(i-1)
        var at := Vector3(s*r*0.31,0,s*r*0.19)
        var basis := Habit.frame(s*rng.randf_range(8.0,19.0),rng.randf_range(-6.0,6.0),s*49.0)
        var h := length*(0.48 if i==1 else rng.randf_range(0.22,0.37))
        var size := Vector3(r*(0.86 if i==1 else 0.58),h,r*0.29)
        var p := Table.new(at+basis.y*h,basis,size,rng,cut,slope,0.27,0.08)
        p.emit(batch,i)
    var material := ShaderMaterial.new()
    material.shader = BUD
    material.set_shader_parameter("tint",tint*0.42+Vector3(0.08,0.08,0.10))
    if root.get_meta("irid_area",0.0)>=0.9999: material.set_shader_parameter("irid_area",1.0)
    batch.finish(root,"Bud%d" % root.get_child_count(),material,"sprout")
    var body := root.get_child(-1) as MeshInstance3D
    body.material_override = material
    body.set_meta("sprout_faces",batch.positions)
    return body


func bloom(root: Node3D, group: Habit) -> void:
    var hue := Color(tint.x,tint.y,tint.z).lerp(Color(1.0,0.86,0.66),0.38)
    var pin := Sprout.grow(root,group.plan.sd,_bud,0.081,hue)
    if not pin.is_empty(): group.grown["sprout"] = [pin]
