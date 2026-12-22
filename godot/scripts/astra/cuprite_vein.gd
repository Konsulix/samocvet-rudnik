## Native copper, malachite and red tufts share the exposed ledge.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Bed := preload("res://scripts/astra/cuprite_ironstone.gd")
const Sites := preload("res://scripts/astra/cuprite_sites.gd")
const Tufts := preload("res://scripts/astra/common/tufts.gd")
const ITEMS := ["nativecu","malachite",Tufts.KEY]
const LABELS := ["NativeCopper","Malachite"]
const SCALE := Bed.SCALE
const Malachite := preload("res://scripts/astra/malachite.gd")
const Piece := preload("res://scripts/astra/copper_piece.gd")

var rng := RandomNumberGenerator.new()
var bed: Bed
var avoid := PackedVector4Array()
var cover := TriangleMesh.new()
var tilt: Basis
var home: Vector3

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func grow(root: Node3D, sd: int, badges: Dictionary, matrix: Bed, gems: Batch) -> Dictionary:
    var pieces := {}
    bed = matrix
    for i in ITEMS.size():
        var key: String = ITEMS[i]
        if not key in badges: continue
        if pieces.is_empty():
            cover.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*gems.positions)
        rng.seed = sd ^ (0x4ab1cd+99181*i)
        var span := _f(0.188,0.255)
        if key==Tufts.KEY: span *= 1.15
        home = _spot(span)
        tilt = bed.frame*Basis(Vector3.UP,_f(-0.49,0.5))
        if key==Tufts.KEY:
            pieces[key] = _tufts(root,sd,span)
            continue
        # Native copper measures the full length of its tree. Malachite
        # takes the radius available to its basal ring of buds.
        var size := span*(2.32 if key=="nativecu" else 1.29)
        # Copper also hosts cuprite. Resolve this direction only on demand.
        var builder: GDScript = load("res://scripts/astra/nativecu.gd") if key=="nativecu" else Malachite
        var piece := Piece.new(builder,sd,size,Transform3D(tilt,home))
        if key=="nativecu": _open_fan(piece)
        bed.shade(home,span*1.14)
        avoid.append(Vector4(home.x,home.y,home.z,span))
        pieces[key] = piece.facets()
        piece.finish(root,LABELS[i],key,false)
    return pieces

# The wire can turn edge-on, or lean back into a red crystal. Turn
# about the same foot, favouring a broad, exposed crown on the card.
func _open_fan(piece: Piece) -> void:
    var points := piece.batch.positions
    var best := -INF
    var chosen := Transform3D.IDENTITY
    for i in 8:
        var turn := Basis(tilt.x,0.22)*Basis(tilt.y,i*TAU/8.0)
        var pose := Transform3D(turn,home-turn*home)
        var score := 0.0
        for j in range(0,points.size(),213):
            var p := pose*points[j]
            if not cover.intersect_segment(p*SCALE,Sites.EYE*SCALE).is_empty(): continue
            if not bed.ground.intersect_segment(p*SCALE,Sites.EYE*SCALE).is_empty(): continue
            score+=0.19+absf(p.x-home.x)+maxf(0,p.y-home.y)*0.46
        if score>best:
            chosen=pose
            best=score
    piece.pose=chosen*piece.pose
    piece.batch.positions=chosen*points

# Prefer the visible flank of the same ledge, away from prior arrivals.
# Leave the back of the rock open to the common plant survey.
func _spot(radius: float) -> Vector3:
    var best := -INF
    var choice := bed.ledge(0.0,bed.size.z*0.68)
    for i in 78:
        var angle := _f(-0.31,PI+0.31)
        var depth := _f(0.56,0.83)
        var p := bed.ledge(bed.size.x*cos(angle)*depth,bed.size.z*sin(angle)*depth)
        var tip := p+bed.frame.y*radius*0.94
        var score := p.z*0.76+p.y*0.21+_f(0.0,0.39)+0.23*sin(angle)
        for neighbor in avoid:
            var delta := p.distance_to(Vector3(neighbor.x,neighbor.y,neighbor.z))
            score -= 4.1*(1.0-smoothstep(0.0,1.3*(radius+neighbor.w),delta))
        for test: Vector3 in [tip,tip+bed.frame.x*radius*0.65,tip-bed.frame.x*radius*0.65,p+bed.frame.y*0.042]:
            if cover.intersect_segment(test*SCALE,Sites.EYE*SCALE).is_empty() and bed.ground.intersect_segment(test*SCALE,Sites.EYE*SCALE).is_empty():
                score += 1.24
            else:
                score -= 0.48
        if not cover.intersect_segment(p*SCALE,(p+bed.frame.y*(radius*2.2))*SCALE).is_empty(): score -= 1.73
        if score>best:
            best = score
            choice = p
    return choice

func _on_rock(delta: Vector3) -> Vector3:
    var q := bed.project(home+tilt*delta,bed.frame.y)
    return q if q.is_finite() else home

# Survey in ledge coordinates so needles grow out of the inclined seam.
# The complete growth is included in the later life survey and pin tests.
func _tufts(root: Node3D, sd: int, span: float) -> Batch:
    var fibres := Tufts.new()
    var style := {forms=[Tufts.Form.NEEDLES],tones=[Tufts.Tone.RUST],count=3,radius=span*0.74}
    var ledges := []
    for side: float in [0.,-1.,1.]:
        var foot := _on_rock(Vector3(side*span*1.08,0,0))
        ledges.append([tilt.transposed()*(foot-home),Vector3.UP,span*(0.74 if side==0. else 0.43)])
    root.set_meta("life_area",ledges)
    var pin := func(xz: Vector2) -> Vector3:
        return tilt.transposed()*(_on_rock(Vector3(xz.x,0,xz.y))-home)
    fibres.grow(root,sd,style,pin)
    root.remove_meta("life_area")
    var tuft := fibres.batch
    for i in tuft.positions.size():
        tuft.positions[i] = home+tilt*tuft.positions[i]
        tuft.normals[i] = tilt*tuft.normals[i]
        # Shift the common rust palette to cochineal while keeping its variation.
        tuft.tints[i] *= Color(1.14,0.32,0.54)
    bed.shade(home,span*1.14)
    fibres.finish(root)
    return tuft
