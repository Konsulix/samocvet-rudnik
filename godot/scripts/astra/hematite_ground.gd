## Build the game's planting map in root space on the worker. Vertical
## rays see the final eroded rock. The footprint includes every crystal,
## chip and grain above it, including the volume swept by the stream.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")
const SIZE := 56
const SCALE := 32.0
const UP := Vector3.UP
var field := Survey.Field.new()
var gap := PackedInt32Array()
var anchors := PackedVector3Array()
var normals := PackedVector3Array()
var step := 0.0

func publish(root: Node3D, metal: Batch, rock: Batch, grains: Batch, stream: Batch, growing: bool) -> void:
    Floater.publish(root)
    if not rock: return
    var rest := [rock.positions]
    if grains: rest.append(grains.positions)
    if stream: rest.append(stream.positions)
    Survey.publish(root,metal.positions,rest)
    if not Survey.ground and not Survey.crowns and not growing: return
    var ground := TriangleMesh.new()
    ground.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*rock.positions)
    if Survey.ground: root.set_meta("life_top",[ground,SCALE])
    _cover(metal)
    if grains: _cover(grains)
    if stream:
        var sweep := PackedVector2Array()
        for i in 12: sweep.append(Vector2.from_angle(i*TAU/12)*0.51)
        field.add(sweep)
    if Survey.crowns: root.set_meta("life_field",{outlines=field.outlines})
    var box: AABB = root.get_node("Breccia").get_aabb()
    var mask := Survey.Mask.new(field,box.get_center(),box.get_longest_axis_size())
    _probe(root,box,mask,ground)

# Consecutive faces with the same three crystal attributes belong to a
# single tabular body. A separate projected hull retains the gaps between
# adjacent tablets. No leaf can reach an untested interior point.
func _cover(batch: Batch) -> void:
    var v := batch.positions
    var colors := batch.tints
    var start := 0
    var outline := PackedVector2Array()
    for i in range(0,v.size(),3):
        if i>0 and (colors[i].r!=colors[start].r or colors[i].b!=colors[start].b):
            field.add(outline)
            outline.clear()
            start = i
        for j in 3:
            var p := v[i+j]
            outline.append(Vector2(p.x,p.z))
    if not outline.is_empty(): field.add(outline)

func _probe(root: Node3D, box: AABB, mask: Survey.Mask, ground: TriangleMesh) -> void:
    step = box.get_longest_axis_size()/(SIZE-3.0)
    var centre := box.get_center()
    var half := 0.5*(SIZE-1)
    var shift := Vector3(step,0,step)*0.46
    var ray := UP*SCALE*(box.size.y+0.12)
    var on_rock := 0
    var clear := 0
    gap.resize(SIZE*SIZE)
    anchors.resize(SIZE*SIZE)
    normals.resize(SIZE*SIZE)
    for z in range(1,SIZE-1):
        for x in range(1,SIZE-1):
            var p := centre+Vector3(x-half,0,z-half)*step
            if absf(p.z-centre.z)>box.size.z*0.5: continue
            var hit := ground.intersect_segment(p*SCALE+ray,p*SCALE-ray)
            if hit.is_empty(): continue
            on_rock+=1
            if not mask.clear(p-shift,p+shift): continue
            clear+=1
            if hit.normal.y<0.44: continue
            var k := x+z*SIZE
            anchors[k] = hit.position/SCALE
            normals[k] = hit.normal
            gap[k] = SIZE
    # The chessboard distance underestimates the free disk. Count the
    # empty outer border as blocked, so roots never overhang a cliff.
    for i in range(SIZE,SIZE*(SIZE-1)):
        if gap[i]: gap[i] = 1+mini(mini(gap[i-1],gap[i-SIZE-1]),mini(gap[i-SIZE],gap[i-SIZE+1]))
    for i in range(SIZE*(SIZE-1)-1,SIZE-1,-1):
        if gap[i]:
            var nearest := mini(mini(gap[i+1],gap[i+SIZE+1]),mini(gap[i+SIZE],gap[i+SIZE-1]))
            gap[i] = mini(gap[i],1+nearest)
    var dense := []
    var candidates := []
    for i in gap.size():
        if gap[i]<=0: continue
        var row := [anchors[i],normals[i],step*(gap[i]-0.64)]
        dense.append(row)
        if gap[i]>=2: candidates.append(row)
    candidates.sort_custom(func(a: Array,b: Array) -> bool: return a[2]>b[2])
    var sparse := []
    var pitch := step*step*10.0
    for row: Array in candidates:
        var free := true
        for occupied: Array in sparse:
            if row[0].distance_squared_to(occupied[0])<pitch:
                free=false
                break
        if free: sparse.append(row)
        if sparse.size()>=48: break
    var area := []
    var count := mini(dense.size(),540)
    for i in count:
        area.append(dense[floori((i+0.5)*dense.size()/count)])
    root.set_meta("life_area",area)
    root.set_meta("life_spots",sparse)
    root.set_meta("exposed_rock",clear/float(maxi(1,on_rock)))
