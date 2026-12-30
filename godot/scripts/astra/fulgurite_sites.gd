## Survey the final rock and every solid above it in root coordinates.
## Project small consecutive triangle groups into an exclusion grid.
## A filled cell is forbidden at *every* height, including overhangs.
extends RefCounted

const Survey := preload("res://scripts/astra/life_survey.gd")
const Bubbles := preload("res://scripts/astra/common/bubbles.gd")
const Bed := preload("res://scripts/astra/fulgurite_bed.gd")
const Shell := preload("res://scripts/astra/fulgurite_shell.gd")
const Stroke := preload("res://scripts/astra/fulgurite_stroke.gd")
const Crust := preload("res://scripts/astra/fulgurite_druzy.gd")
const SIDE := 96
const SCALE := 64.0

var origin: Vector2
var step: float
var mask := Image.create_empty(SIDE,SIDE,false,Image.FORMAT_L8)
var ground := TriangleMesh.new()
var distance := PackedInt32Array()
var rows := []
var patches := []
var outlines := []
var fraction := 0.0

static func publish(root: Node3D, sd: int, shell: Shell, bed: Bed, metal: PackedVector3Array,
        strike: Stroke) -> Array:
    root.set_meta("life_spots",[])
    root.set_meta("life_area",[])
    var beads := strike.badges.has("bubbles")
    if not bed and not Survey.enabled and not strike.badges.has("druzy"): return []
    var pose := Transform3D(bed.frame if bed else Basis.IDENTITY,Vector3.ZERO)
    var vertices := pose*shell.verts if bed and bed.broad else shell.verts
    var glass := PackedVector3Array()
    glass.resize(shell.indices.size())
    for i in glass.size(): glass[i] = vertices[shell.indices[i]]
    var parts := []
    var rock := PackedVector3Array()
    if bed:
        var xf := (root.get_node("Impact") as MeshInstance3D).transform
        rock = xf*bed.piece.positions
    parts.append(rock)
    if not metal.is_empty(): parts.append(pose*metal)
    if strike.badges.has("druzy"):
        var space := 196000-(glass.size()+metal.size()+rock.size())/3-(14080 if beads else 0)
        var coat := Crust.new().grow(root,sd,strike,shell,pose,glass,space)
        if not coat.is_empty(): parts.append(coat)
    Survey.publish(root,glass,parts)
    if not bed: return []
    var chart = new()
    var bounds: AABB = (root.get_node("Impact") as MeshInstance3D).transform*root.get_node("Impact").mesh.get_aabb()
    chart.step = maxf(bounds.size.x,bounds.size.z)/(SIDE-4)
    var center := bounds.get_center()
    chart.origin = Vector2(center.x,center.z)-Vector2.ONE*(chart.step*SIDE*0.5)
    chart.block(glass)
    for i in range(1,parts.size()): chart.block(parts[i])
    chart.scan(rock)
    root.set_meta("life_open",chart.fraction)
    root.set_meta("life_spots",chart.rows)
    root.set_meta("life_area",chart.patches)
    if Survey.ground: root.set_meta("life_top",[chart.ground,SCALE])
    if Survey.crowns: root.set_meta("life_field",{"outlines":chart.outlines})
    if not beads: return []
    return Bubbles.place(root,sd,root.get_meta("mass").span)

func block(faces: PackedVector3Array) -> void:
    var xf := Transform3D(Basis.IDENTITY,Vector3(-origin.x,0,-origin.y)).scaled(Vector3.ONE/step)
    var ps := xf*faces
    # Keep whole triangles. Break a run at a jump between two rings,
    # between grains or at the start of another branch.
    var i := 0
    var domain := Rect2i(0,0,SIDE,SIDE)
    while i<ps.size():
        var a := ps[i]
        var b := a
        var end := mini(i+24,ps.size())
        while i<end:
            a = a.min(ps[i]).min(ps[i+1]).min(ps[i+2])
            b = b.max(ps[i]).max(ps[i+1]).max(ps[i+2])
            i += 3
            if i>=end or b.x-a.x>2.9 or b.z-a.z>2.9 or ps[i].distance_squared_to(ps[i-1])>9.0: break
        var lo := Vector2i(floori(a.x),floori(a.z))
        var hi := Vector2i(floori(b.x)+1,floori(b.z)+1)
        var rect := Rect2i(lo,hi-lo).intersection(domain)
        if rect.has_area(): mask.fill_rect(rect,Color.WHITE)

# Provide the same keep-out areas to the shared crown and moss tests.
func strips(occupied: PackedByteArray) -> void:
    for y in SIDE:
        var x := 0
        while x<SIDE:
            if occupied[y*SIDE+x]==0:
                x+=1
                continue
            var start := x
            while x<SIDE and occupied[y*SIDE+x]>0: x+=1
            var a := origin+Vector2(start,y)*step
            var b := origin+Vector2(x,y+1)*step
            outlines.append(PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]))

func scan(rock: PackedVector3Array) -> void:
    ground.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*rock)
    var occupied := mask.get_data()
    if Survey.crowns: strips(occupied)
    distance.resize(SIDE*SIDE)
    var candidates := []
    var cells := 0
    var dy := Vector3.UP*3.0*SCALE
    for y in range(1,SIDE-1):
        for x in range(1,SIDE-1):
            var q := origin+Vector2(x+0.5,y+0.5)*step
            var p := Vector3(q.x,0,q.y)*SCALE
            var hit := ground.intersect_segment(p+dy,p-dy)
            if hit.is_empty() or hit.normal.y<0.37: continue
            cells+=1
            var i := y*SIDE+x
            if occupied[i]!=0: continue
            candidates.append([hit.position/SCALE,hit.normal,i])
            distance[i] = 1+mini(mini(distance[i-1],distance[i-SIDE]),mini(distance[i-SIDE-1],distance[i-SIDE+1]))
    fraction = float(candidates.size())/maxi(1,cells)
    # The Chebyshev transform gives a conservative inscribed disk.
    for j in range(candidates.size()-1,-1,-1):
        var row: Array = candidates[j]
        var i: int = row[2]
        var d := mini(mini(distance[i+1],distance[i+SIDE]),mini(distance[i+SIDE-1],distance[i+SIDE+1]))
        distance[i] = mini(distance[i],d+1)
        row[2] = (distance[i]-0.73)*step
    var count := mini(580,candidates.size())
    for i in count:
        patches.append(candidates[i*candidates.size()/count])
    var best := patches.duplicate()
    best.sort_custom(func(a: Array,b: Array) -> bool: return a[2]>b[2])
    var spacing := 3.8*step
    for row: Array in best:
        var clear := true
        for other: Array in rows:
            if (row[0] as Vector3).distance_squared_to(other[0])<spacing*spacing:
                clear = false
                break
        if clear: rows.append(row)
        if rows.size()>=52: break
