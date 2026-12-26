## Orthographic depth ranges of the actual matrix. Made entirely on
## the worker, used for planting, burial, shade and bent exit rays.
extends RefCounted

const N := 112
const EMPTY := -2.0
const COVER := 3.2

var extent: Vector2
var step: Vector2
var data := PackedFloat32Array()

func _init(size: Vector3) -> void:
    extent = Vector2(size.x, size.z) * COVER
    step = Vector2.ONE*N/extent
    data.resize(2*N*N)
    for i in N*N:
        data[2*i] = EMPTY
        data[2*i+1] = -EMPTY

func sample_y(p: Vector3, lower := false) -> float:
    var ix := floori(p.x*step.x+N*0.5)
    var iz := floori(p.z*step.y+N*0.5)
    if ix < 0 or ix >= N or iz < 0 or iz >= N:
        return -EMPTY if lower else EMPTY
    return data[(iz*N+ix)*2+int(lower)]

func raster(points: PackedVector3Array, start := 0) -> void:
    var ox := 0.5*(N-1)
    for k in range(start,points.size(),3):
        var a := points[k]
        var b := points[k+1]
        var c := points[k+2]
        var p := Vector2(a.x*step.x+ox,a.z*step.y+ox)
        var q := Vector2(b.x*step.x+ox,b.z*step.y+ox)
        var t := Vector2(c.x*step.x+ox,c.z*step.y+ox)
        var x0 := maxi(0,ceili(minf(p.x,minf(q.x,t.x))))
        var x1 := mini(N-1,floori(maxf(p.x,maxf(q.x,t.x))))
        if x1 < x0:
            continue
        var z0 := maxi(0,ceili(minf(p.y,minf(q.y,t.y))))
        var z1 := mini(N-1,floori(maxf(p.y,maxf(q.y,t.y))))
        if z1 < z0:
            continue
        q -= p
        t -= p
        var area := q.cross(t)
        if absf(area) < 0.0000001:
            continue
        var inv := 1.0/area
        for iz in range(z0,z1+1):
            for ix in range(x0,x1+1):
                var delta := Vector2(ix,iz)-p
                var u := delta.cross(t)*inv
                var v := q.cross(delta)*inv
                if u >= -0.00001 and v >= -0.00001 and u+v <= 1.00001:
                    var y := a.y + u*(b.y-a.y) + v*(c.y-a.y)
                    var slot := 2*(N*iz+ix)
                    data[slot] = maxf(y,data[slot])
                    data[slot+1] = minf(y,data[slot+1])

func texture() -> ImageTexture:
    var image := Image.create_from_data(N,N,false,Image.FORMAT_RGF,data.to_byte_array())
    image.convert(Image.FORMAT_RGH)
    return ImageTexture.create_from_image(image)
