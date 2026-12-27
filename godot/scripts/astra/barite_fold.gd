## An unbroken plate alternates above and below three crossings.
## The width axis of the warp is the growth axis of the weft.
## Bend data = first crossing, pitch, signed rise, final inclination.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const SHOULDER := 0.175
const END := 2.64
const KNOTS := [SHOULDER,1.0-SHOULDER,1.0+SHOULDER,2.0-SHOULDER,END]


# Piecewise-linear, including the planar land between folds. The
# shader uses the same function and its derivative at each interface.
static func offset(y: float, bend: Vector4) -> float:
    var t := (y-bend.x)/bend.y
    var u := clampf((t-SHOULDER)/(1.0-2.0*SHOULDER),0.0,1.0)
    var v := clampf((t-1.0-SHOULDER)/(1.0-2.0*SHOULDER),0.0,1.0)
    return (1.0-2.0*u+2.0*v)*bend.z+maxf(0.0,(t-END)*bend.y)*bend.w


static func _slice(dst: Batch, poly: PackedVector3Array, bend: Vector4, n: Vector3,
        shade: Color, uv: Vector2) -> void:
    if poly.size()<3:
        return
    var loop := poly.duplicate()
    for i in loop.size():
        loop[i].z += offset(loop[i].y,bend)
    for i in range(2,loop.size()):
        dst.local_tri(loop[0],loop[i-1],loop[i],n,shade,uv)


# Split the existing boundary, never cap the strips. There are no
# internal polygons to catch light across an otherwise continuous vein.
static func emit(dst: Batch, points: PackedVector3Array, bend: Vector4, n: Vector3,
        shade: Color, uv: Vector2) -> void:
    var upper := points
    for q: float in KNOTS:
        if upper.size()<3:
            return
        var level := bend.x+q*bend.y
        var bottom := PackedVector3Array()
        var top := PackedVector3Array()
        var a := upper[-1]
        for b in upper:
            if (a.y-level)*(b.y-level)<0:
                var p := a.lerp(b,(level-a.y)/(b.y-a.y))
                bottom.append(p)
                top.append(p)
            if b.y<=level: bottom.append(b)
            if b.y>=level: top.append(b)
            a = b
        _slice(dst,bottom,bend,n,shade,uv)
        upper = top
    _slice(dst,upper,bend,n,shade,uv)
