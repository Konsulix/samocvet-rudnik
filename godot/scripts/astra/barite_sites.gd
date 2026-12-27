## Reuse the host's contact survey for planting. A cell is usable only
## when the entire vertical column clears each actual crystal silhouette.
extends RefCounted

const Survey := preload("res://scripts/astra/life_survey.gd")
const Bed := preload("res://scripts/astra/barite_bed.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Free := preload("res://scripts/astra/common/floater.gd")
const STEP := Bed.SPAN.x/Bed.ROWS.x
const SIDE := Survey.Mask.SIDE
const START := (SIDE-Bed.ROWS.x)/2 + SIDE*((SIDE-Bed.ROWS.y)/2)


static func _project(field: Survey.Field, batch: Batch, grain := false) -> void:
    var points := PackedVector2Array()
    for i in batch.positions.size():
        # Each common druzy crystal is a closed group of 24 triangles.
        # Keep each tablet separate, even when the normals coincide.
        if i>0 and i%3==0:
            var split := i%72==0 if grain else batch.optical[4*i+3]!=batch.optical[4*i-1]
            if split:
                field.add(points)
                points.clear()
        var v := batch.positions[i]
        points.append(Vector2(v.x,v.z))
    if not points.is_empty(): field.add(points)


# Chebyshev distance to a forbidden cell bounds the radius of a clear
# disk from below. Subtract the half cell at the occupied boundary.
static func _clearances(rock: Bed, field: Survey.Field) -> PackedInt32Array:
    var mask := Survey.Mask.new(field,Vector3.ZERO,SIDE*STEP/1.30)
    var free := PackedInt32Array()
    free.resize(Bed.ROWS.x*Bed.ROWS.y)
    var w := Bed.ROWS.x
    for z in range(1,Bed.ROWS.y-1):
        for x in range(1,w-1):
            var i := z*w+x
            if rock.ground[i].y<0.42 or mask.occupied[START+z*SIDE+x]!=0: continue
            free[i] = 1+mini(mini(free[i-1],free[i-w]),mini(free[i-w-1],free[i-w+1]))
    for i in range(free.size()-w-1,w,-1):
        if free[i]==0: continue
        free[i] = mini(free[i],1+mini(mini(free[i+1],free[i+w]),mini(free[i+w-1],free[i+w+1])))
    return free


static func publish(root: Node3D, spar: Batch, rock: Bed, grains: Batch, guests: Batch) -> void:
    var other := [rock.batch.positions if rock else PackedVector3Array()]
    if grains: other.append(grains.positions)
    if guests: other.append(guests.positions)
    Survey.publish(root,spar.positions,other)
    if not rock:
        Free.publish(root)
        return
    var field := Survey.Field.new()
    _project(field,spar)
    if grains: _project(field,grains,true)
    if guests:
        var patch := PackedVector2Array()
        for v in guests.positions: patch.append(Vector2(v.x,v.z))
        field.add(patch)
    if Survey.crowns:
        root.set_meta("life_field",{"outlines":field.outlines})
    if Survey.ground:
        root.set_meta("life_top",[rock.survey,Bed.RAY_SCALE])
    _sites(root,rock,field)


static func _sites(root: Node3D, rock: Bed, field: Survey.Field) -> void:
    var room := _clearances(rock,field)
    var dense := []
    var sparse := {}
    for i in room.size():
        if room[i]==0: continue
        var sample := rock.ground[i]
        var x := i%Bed.ROWS.x
        var z := i/Bed.ROWS.x
        var p := Vector3((x+0.5)*STEP-Bed.SPAN.x*0.5,sample.w,(z+0.5)*STEP-Bed.SPAN.y*0.5)
        var row := [p,Vector3(sample.x,sample.y,sample.z),(room[i]-0.54)*STEP]
        var key := Vector2i(x/7,z/7)
        if not sparse.has(key) or sparse[key][2]<row[2]:
            sparse[key] = row
        dense.append(row)
    var pool := []
    var count := mini(580,dense.size())
    for i in count:
        pool.append(dense[floori((i+0.5)*dense.size()/count)])
    root.set_meta("life_area",pool)
    root.set_meta("life_spots",sparse.values())
    root.set_meta("companion_slot",{})


# Common sprout reserves the roots. Also protect each entire, tilted
# comb of blades at full extension before the game places its plants.
static func cover_buds(root: Node3D, rock: Bed) -> void:
    if not root.has_meta("life_field"): return
    var child_maps: Array = root.get_meta("life_geometry")
    var field := Survey.Field.new()
    var outlines: Array = root.get_meta("life_field").outlines
    for polygon: PackedVector2Array in outlines: field.add(polygon)
    var index := child_maps.size()
    for part in root.get_children():
        if not part.has_meta("sprout"): continue
        index -= 1
        var footprint := PackedVector2Array()
        for v: Vector3 in child_maps[index]: footprint.append(Vector2(v.x,v.z))
        field.add(footprint)
    root.set_meta("life_field",{"outlines":field.outlines})
    _sites(root,rock,field)
