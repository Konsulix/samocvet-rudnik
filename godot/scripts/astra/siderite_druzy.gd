## A late generation of pale grains along the shoulders of the saddles.
## Let common/druzy choose spacing, grouping, ageing and terminations on
## a projected facet. Then seat *every* grain on its real curved parent.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Habit := preload("res://scripts/astra/siderite_habit.gd")
const Host := preload("res://scripts/astra/siderite_host.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const STYLE := {scale=1.23,density=-.128,slope=-.2,front=.04,
        tint=Vector3(1.,.815,.581),bounce=.34}
const SCALE := 24.
const GRAIN_VERTS := 72 # Six sides, four triangles per side.

var normal := Druzy.VIEW.normalized()
var chart := Basis(Vector3.RIGHT,normal.cross(Vector3.RIGHT),normal)
var survey := TriangleMesh.new()
var shield := TriangleMesh.new()
var covered := false
var pending: Transform3D
var seats: Array[Transform3D] = []
var pin := []
var coat := Batch.new()

func _occupied(p: Vector3, radius: float) -> bool:
    var start := (p+normal*3.)*SCALE
    var hit := survey.intersect_ray(start,-normal)
    if hit.is_empty() or hit.normal.dot(normal)<.234: return true
    if covered and not shield.intersect_segment(start,hit.position).is_empty(): return true
    var turn := Basis(Quaternion(normal,hit.normal))
    pending = Transform3D(turn,hit.position/SCALE-turn*p-hit.normal*(.038*radius))
    return false

func _visible(_p: Vector3) -> bool:
    # Called once after all shared keepouts have accepted this grain.
    seats.append(pending)
    return true

func _window(body: Habit, side: float) -> Facets:
    var r := body.size.y
    var facet := Facets.new(body.center,chart,r)
    var points := PackedVector2Array()
    for x: float in [-.944,.931]:
        for y: float in [-.933,.93]:
            for z: float in [-.86,.877]:
                var q := (chart.transposed()*(body.point(Vector3(x,y,z))-body.center))/r
                points.append(Vector2(q.x,q.y))
    var rim := Geometry2D.convex_hull(points)
    var face := PackedVector3Array()
    var bias := Vector2(.51*side,1.)
    for j in range(1,rim.size()):
        var a := rim[j-1]
        var b := rim[j]
        var ha := a.dot(bias)-.108
        var hb := b.dot(bias)-.108
        if ha*hb<.0:
            var q := a.lerp(b,ha/(ha-hb))
            face.append(Vector3(q.x,q.y,.0))
        if hb>=.0: face.append(Vector3(b.x,b.y,.0))
    facet.add(face,Vector3.BACK)
    return facet

func grow(sd: int, bodies: Batch, large: Array[Habit], sites: Dictionary, rest: PackedVector3Array) -> void:
    survey.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*bodies.positions)
    if not rest.is_empty():
        covered=shield.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*rest)
    var windows := {}
    for key in sites: windows[key]=sites[key][0][0]
    var facets: Array[Facets] = []
    var side := 1. if sd%2 else -1.
    for body in large:
        if body.size.y<.168: continue
        facets.append(_window(body,side))
        side = -side
    var fresh := Druzy.new(sd,coat,facets,windows,STYLE,_occupied,_visible)
    if fresh.pin.is_empty():
        # A steep, heavily broken shoulder can disappear behind a
        # neighbour. Try the opposite exposure of the actual cut.
        facets.clear()
        for body in large: facets.append(_window(body,-side))
        fresh = Druzy.new(sd+1,coat,facets,{},STYLE,_occupied,_visible)
    assert(coat.positions.size()==GRAIN_VERTS*seats.size())
    var best := -INF
    for j in seats.size():
        var pose := seats[j]
        for i in range(j*GRAIN_VERTS,(j+1)*GRAIN_VERTS):
            var p := pose*coat.positions[i]
            var n := pose.basis*coat.normals[i]
            coat.positions[i] = p
            coat.normals[i] = n
            if i%12!=11 or n.dot(normal)<.21: continue
            var score := .53*p.y+p.dot(normal)+.13*n.dot(normal)
            if score>best:
                best = score
                pin = [(p+coat.positions[i-1]+coat.positions[i-2])/3.,n]

func finish(root: Node3D, phase: float, color: Vector3) -> void:
    var mat := Grains.material(PackedVector4Array(),color,STYLE,{shine=.0,bounce=.0})
    mat.set_shader_parameter("strata",Basis.IDENTITY)
    mat.set_shader_parameter("phase",phase)
    mat.set_shader_parameter("stone",Host.WALL)
    mat.set_shader_parameter("relief",Host.NORMALS)
    Grains.finish(root,coat,mat)
