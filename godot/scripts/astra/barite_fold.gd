## Bend data = starting y in the table, interval, number of exchanges,
## index of its knot array. Links contain offsets and slopes in XZ.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const SLOTS := 8


static func state(y: float,bend: Vector4,links: PackedVector4Array) -> Vector4:
    var t := (y-bend.x)/bend.y
    var i := clampi(floori(t),0,int(bend.z))
    var s := links[i]
    var d := maxf(0.0,t-i)*bend.y
    return Vector4(s.x+d*s.z,s.y+d*s.w,s.z,s.w)


static func _slice(dst: Batch, poly: PackedVector3Array, bend: Vector4,
        links: PackedVector4Array,n: Vector3,shade: Color,uv: Vector2) -> void:
    if poly.size()<3:
        return
    var loop := poly.duplicate()
    var mid := 0.0
    for i in loop.size():
        var s := state(loop[i].y,bend,links)
        loop[i].x += s.x
        loop[i].z += s.y
        mid += loop[i].y
    mid /= loop.size()
    if mid > bend.x:
        var s := state(mid,bend,links)
        n.y -= n.x*s.z+n.z*s.w
    for i in range(2,loop.size()):
        dst.local_tri(loop[0],loop[i-1],loop[i],n,shade,uv)


# Split the existing boundary, never cap the strips. There are no
# internal polygons to catch light across an otherwise continuous vein.
static func emit(dst: Batch, points: PackedVector3Array, bend: Vector4,
        links: PackedVector4Array, n: Vector3, shade: Color, uv: Vector2) -> void:
    var upper := points
    for q in links.size():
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
        _slice(dst,bottom,bend,links,n,shade,uv)
        upper = top
    _slice(dst,upper,bend,links,n,shade,uv)
