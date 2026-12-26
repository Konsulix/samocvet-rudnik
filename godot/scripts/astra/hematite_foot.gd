## Iron scales in the seam. Centres are sampled on the actual chipped
## surface of the block. Each cluster shares one local bedding direction.
extends RefCounted

const Cut := preload("res://scripts/astra/hematite_cut.gd")
const Roll := preload("res://scripts/astra/hematite_plan.gd")
const Host := preload("res://scripts/astra/hematite_host.gd")

var cut: Cut
var bed: Host
var rng := RandomNumberGenerator.new()

func _init(sd: int, shape: Cut, block: Host) -> void:
    cut = shape
    bed = block
    rng.seed = sd ^ 0x32772ae4

func f(lo: float, hi: float) -> float:
    return rng.randf_range(lo,hi)

func grow() -> void:
    var direction := cut.roll.hand
    var vein := bed.axes.x.rotated(bed.axes.y,f(-0.49,0.46))
    var top := Vector3(0,bed.level,0.0)
    var center := top+bed.axes.x*direction*f(-0.21,0.08)
    var count := rng.randi_range(5,9)
    # Thick, steep iron in the crevice under the large plates.
    for i in count:
        var p := center+vein*f(-0.32,0.31)+bed.axes.z*f(-0.31,0.098)
        var r := f(0.113,0.27)
        var frame := Cut.facing(bed.axes.z.rotated(vein,f(-1.27,0.3)),vein)
        frame = frame.rotated(frame.z,f(-0.44,1.02))
        cut.plate(p,frame,r*f(0.58,0.85),r,r*f(0.19,0.48),Cut.Shape.TABULAR,1,0,0,f(0.48,0.77))
    # A run of nuclei tapering out on one or both exposed shoulders.
    var seams := rng.randi_range(3,6)
    for i in seams:
        var u := (float(i)+f(-0.19,0.19))/(seams-1)-0.5
        var hint := top+bed.axes.x*u*bed.width*1.52+bed.axes.z*bed.depth*f(0.45,0.83)
        var place := bed.seat(hint)
        var r := f(0.052,0.107)
        if i==0 or i==seams-1: r *= f(0.57,0.93)
        _scales(place[0],place[1],r)
    for i in rng.randi_range(1,3):
        var hint := top+bed.axes.x*f(-0.63,0.61)-bed.axes.z*bed.depth*f(0.56,0.96)
        var place := bed.seat(hint)
        _scales(place[0],place[1],f(0.043,0.094))

func _scales(p: Vector3, n: Vector3, radius: float) -> void:
    var bedding := Cut.facing(n,bed.axes.x)
    var normal := n.rotated(bedding.x,f(-0.86,0.86))
    var count := rng.randi_range(6,13)
    for i in count:
        var t := (float(i)+0.4)/count
        var scale := radius*(1.0-0.65*t)*f(0.64,1.23)
        var dir := Vector2.from_angle(2.4*i+f(-0.3,0.3))
        var drift := (bedding.y*dir.x+bedding.x*dir.y*0.67)*radius*t*1.31
        var q := p+drift-n*scale*f(-0.12,0.19)
        var axis := normal.rotated(bedding.x,f(-0.67,0.65)).rotated(bedding.y,f(-0.66,0.73))
        var frame := Cut.facing(axis,bedding.x).rotated(axis,f(-0.69,0.81))
        cut.plate(q,frame,scale*f(0.48,0.98),scale,scale*f(0.13,0.52),Cut.Shape.SCALE,0,
                0.19 if cut.roll.sanguine and i%3==0 else 0.0,0.0,f(0.29,0.66))
