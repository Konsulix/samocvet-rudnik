## Late silica in a crescent along a conchoidal scar. The common grower
## works on planes. Project its fronts onto the actual chipped glass,
## moving each closed grain rigidly with its own local normal.
extends RefCounted

const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const Tuff := preload("res://scripts/astra/obsidian_tuff.gd")
const Shell := preload("res://scripts/astra/obsidian_shell.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const EYE := Vector3(0.06,0.12,1.0)
const PER_GRAIN := 6*4*3

var grains := Batch.new()
var _glass: TriangleMesh
var _tuff: TriangleMesh
var _view := EYE.normalized()
var _origin: Vector3
var _placements: Array[Transform3D]=[]

static func occurs(sd: int) -> bool:
    var rng := RandomNumberGenerator.new()
    rng.seed=sd ^ 0x19CDA5
    var u := rng.randf()
    return u>=0.833 and u<0.95

func _reserve(p: Vector3, _radius: float) -> bool:
    _origin=p
    return false

func _land(_tip: Vector3) -> bool:
    var from := _origin+_view*4.0
    var hit := _glass.intersect_ray(from,-_view)
    if hit.is_empty() or hit.normal.dot(_view)<0.29: return false
    if _tuff and not _tuff.intersect_segment(from,hit.position).is_empty(): return false
    var turn := Basis(Quaternion(_view,hit.normal))
    _placements.append(Transform3D(turn,hit.position-turn*_origin))
    return true

func _front(center: Vector3, roll: float, length: float, width: float) -> Facets:
    var plate := Facets.new(center,Basis.IDENTITY,0.63)
    var u := Vector3.UP.cross(_view).normalized().rotated(_view,roll)
    var v := _view.cross(u)
    var rim := PackedVector3Array()
    for i in 28:
        var a := TAU*i/28.0
        var x := cos(a)
        var y := width*sin(a)*(0.88+0.36*x)-0.145*x*x
        rim.append((u*length*x+v*y)/plate.radius)
    plate.add(rim,_view)
    return plate

func grow(root: Node3D, sd: int, shell: Shell, bed: Tuff, target: Vector3, marks: Dictionary) -> Array:
    _glass=shell.surface()
    if not bed.mesh.faces.is_empty(): _tuff=bed.mesh.surface()
    var rng := RandomNumberGenerator.new()
    rng.seed=sd ^ 0x537F9
    var tilt := rng.randf_range(-1.3,1.3)
    var angle := Vector2.from_angle(tilt)
    var off := Vector3(-angle.y,angle.x,0)
    var sign_y := -1.0 if rng.randf()<0.5 else 1.0
    var center: Vector3=shell.pin(target+off*sign_y*0.32)[0]
    var plates: Array[Facets]=[_front(center,tilt,rng.randf_range(0.34,0.58),rng.randf_range(0.11,0.18))]
    var second: Vector3=shell.pin(target-off*sign_y*0.39)[0]
    if second.distance_to(center)>0.42: plates.append(_front(second,tilt+0.36,0.22,0.086))
    var windows := {}
    for gene in marks: windows[gene]=marks[gene][0][0]
    var style := {slope=-1.0,front=0.1,density=0.17,scale=1.28}
    var coat := Druzy.new(sd,grains,plates,windows,style,_reserve,_land)
    assert(grains.positions.size()==PER_GRAIN*_placements.size())
    var lead := -INF
    var pin := []
    for i in _placements.size():
        var pose := _placements[i]
        var start := PER_GRAIN*i
        for j in range(start,start+PER_GRAIN):
            grains.positions[j]=pose*grains.positions[j]
            grains.normals[j]=pose.basis*grains.normals[j]
        # A cap can disappear behind the next ridge after bending.
        for j in range(start+9,start+PER_GRAIN,12):
            var n := grains.normals[j]
            if n.dot(_view)<0.47: continue
            var p := (grains.positions[j]+grains.positions[j+1]+grains.positions[j+2])/3.0
            var score := p.dot(_view)+0.23*p.y-0.18*p.distance_to(center)
            if score>lead:
                lead=score
                pin=[p,n]
    if coat.coverage==0: return []
    var tone := Vector3(0.73,0.92,1.19) if bed.kind!=1 else Vector3(1.30,1.01,0.71)
    var mat := Grains.material(PackedVector4Array(),Vector3(0.16,0.20,0.27),
        {tint=tone,bounce=0.24},{shine=0.0,bounce=0.0})
    mat.set_shader_parameter("strata",Basis.IDENTITY)
    mat.set_shader_parameter("stone",load(Tuff.ASH+"diff_1k.jpg"))
    mat.set_shader_parameter("relief",load(Tuff.ASH+"nor_gl_1k.jpg"))
    Grains.finish(root,grains,mat)
    return pin
