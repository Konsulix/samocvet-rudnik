## Build the weight and both life maps from worker-local geometry.
## The bridge consumes the maps later. It owns the species and the flight.
extends RefCounted

const Batch := preload("res://scripts/astra/hauyne_mesh.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const GRID := 43
const SCALE := 64.0

var obstacles := []
var hulls: Array[PackedVector2Array] = []
var bounds: AABB
var mineral := 0.0
var rock := 0.0
var surface_index: TriangleMesh
var gem_index: TriangleMesh

static func volume(faces: PackedVector3Array) -> float:
    var six := 0.0
    for i in range(0,faces.size(),3):
        six += faces[i].dot(faces[i+1].cross(faces[i+2]))
    return absf(six)/6.0

func _outline(points: PackedVector3Array, first: int, end: int) -> void:
    var plane := PackedVector2Array()
    plane.resize(end-first)
    for i in range(first,end):
        plane[i-first] = Vector2(points[i].x,points[i].z)
    hulls.append(Geometry2D.convex_hull(plane))

func extra(faces: PackedVector3Array, stride := 0) -> void:
    if faces.is_empty(): return
    obstacles.append(faces)
    if stride<=0: stride = faces.size()
    for i in range(0,faces.size(),stride):
        _outline(faces,i,mini(i+stride,faces.size()))

func publish(root: Node3D, gems: Batch, host: Batch, living: bool) -> void:
    var faces := gems.faces()
    var ground := host.faces() if host else PackedVector3Array()
    mineral = volume(faces)
    rock = volume(ground)
    for item in root.get_children():
        if item is MeshInstance3D:
            var box: AABB = item.transform*item.get_aabb()
            if item.has_meta("gene"): continue
            bounds = box if not bounds.has_volume() else bounds.merge(box)
    var span := bounds.size[bounds.size.max_axis_index()]
    root.set_meta("mass",{rock=rock*1.47,min=mineral*2.45,units=mineral,span=span})
    root.set_meta("companion_slot",{})
    Survey.publish(root,faces,[ground]+obstacles)
    if not host: return
    # Keep one convex footprint per crystal. A single convex hull of
    # the whole assembly would fill all the gaps between grains.
    var first := 0
    for i in range(1,gems.positions.size()):
        if gems.traits[i].x!=gems.traits[first].x:
            _outline(gems.positions,first,i)
            first = i
    _outline(gems.positions,first,gems.positions.size())
    root.set_meta("life_field",{outlines=hulls})
    var top := TriangleMesh.new()
    surface_index = top
    if living:
        gem_index = TriangleMesh.new()
        gem_index.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*faces)
    top.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*ground)
    root.set_meta("life_top",[top,SCALE])
    _seats(root,top,host.box)

func _seats(root: Node3D, top: TriangleMesh, box: AABB) -> void:
    var field := Survey.Field.new()
    for poly in hulls: field.add(poly)
    var width := maxf(box.size.x,box.size.z)
    var mask := Survey.Mask.new(field,box.get_center(),width)
    var pitch := width/(GRID-3)
    var start := box.get_center()-Vector3(1,0,1)*pitch*((GRID-1)*0.5)
    var pad := Vector3(1,0,1)*pitch*0.501
    var seats := {}
    var steps := PackedInt32Array()
    steps.resize(GRID*GRID)
    var surface := 0
    var open := 0
    for j in range(1,GRID-1):
        for i in range(1,GRID-1):
            var p := start+Vector3(i,0,j)*pitch
            var above := Vector3(p.x,box.end.y+0.01,p.z)
            var below := Vector3(p.x,box.position.y-0.01,p.z)
            var hit := top.intersect_segment(above*SCALE,below*SCALE)
            if hit.is_empty(): continue
            surface += 1
            if not mask.clear(p-pad,p+pad): continue
            open += 1
            var k := i+j*GRID
            var n: Vector3 = hit.normal
            steps[k] = 1+mini(mini(steps[k-1],steps[k-GRID]),mini(steps[k-GRID-1],steps[k-GRID+1]))
            if n.y>0.42: seats[k] = [hit.position/SCALE,n]
    # Two distance sweeps fit an empty square, hence also the inscribed
    # disk. The bridge checks a real scan's foot again when it overhangs.
    for k in range(GRID*(GRID-1)-2,GRID,-1):
        if not steps[k]: continue
        var near := mini(mini(steps[k+1],steps[k+GRID]),mini(steps[k+GRID-1],steps[k+GRID+1]))
        steps[k] = mini(steps[k],near+1)
    var area := []
    var spaced := []
    for k: int in seats:
        var row: Array = seats[k]
        row.append((steps[k]-0.51)*pitch)
        area.append(row)
        if (k%GRID)%3==0 and (k/GRID)%3==0: spaced.append(row)
    root.set_meta("life_area",area)
    root.set_meta("life_spots",spaced)
    root.set_meta("rock_open",float(open)/maxi(1,surface))

# Only the visual callout changes. All original sites stay reserved by
# the bridge, even if a different shoot is easier to see from the front.
func exposed(p: Vector3) -> bool:
    if not surface_index: return true
    var eye := bounds.get_center()+Vector3(0,0.085,1).normalized()*5.7
    var start := (p+(eye-p).normalized()*0.017)*SCALE
    if not surface_index.intersect_segment(start,eye*SCALE).is_empty(): return false
    return not gem_index or gem_index.intersect_segment(start,eye*SCALE).is_empty()

func sprout_pin(root: Node3D, original: Array) -> Array:
    var best := -INF
    var answer := original
    for part in root.get_children():
        if not part.has_meta("sprout"): continue
        var radius: float = part.get_meta("socket_radius")
        part.remove_meta("socket_radius")
        var up: Vector3 = part.basis.y
        var p: Vector3 = part.position+up*radius*0.77
        var score := radius*(1.0+0.38*p.z)
        if score>best and exposed(p):
            best = score
            answer = [p,up]
    return answer
