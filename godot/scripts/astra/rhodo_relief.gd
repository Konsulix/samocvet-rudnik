## A small, orthographic CPU impression of this particular find.
## R = bare bed, G = bed including gangue, B = kind / facet value,
## A = lowest point of the large carbonates. No viewport dependency.
extends RefCounted

const SIDE := 160
const SPAN := 3.2
const STEP := SIDE/SPAN
const CENTER := (SIDE-1)*0.5
var data := PackedFloat32Array()

func _init() -> void:
    data.resize(SIDE*SIDE*4)
    for i in range(0,data.size(),4):
        data[i] = -2.0
        data[i+1] = -2.0
        data[i+3] = 3.0

func sample(x: float, z: float) -> Vector4:
    var u := roundi(CENTER+STEP*x)
    var v := roundi(CENTER+STEP*z)
    if u<0 or u>=SIDE or v<0 or v>=SIDE: return Vector4(-2,-2,0,3)
    var i := (u+SIDE*v)*4
    return Vector4(data[i],data[i+1],data[i+2],data[i+3])

func stamp(batch: RefCounted, channel: int, start := 0) -> void:
    var verts: PackedVector3Array = batch.positions
    var norms: PackedVector3Array = batch.normals
    var tints: PackedColorArray = batch.tints
    for i in range(start,verts.size(),3):
        var n := norms[i]
        if (n.y>0.0)==(channel==3): continue
        var p := verts[i]
        var q := verts[i+1]
        var r := verts[i+2]
        var a := Vector2(p.x,p.z)*STEP+Vector2(CENTER,CENTER)
        var b := Vector2(q.x,q.z)*STEP+Vector2(CENTER,CENTER)
        var c := Vector2(r.x,r.z)*STEP+Vector2(CENTER,CENTER)
        var x0 := maxi(0,ceili(minf(a.x,minf(b.x,c.x))))
        var x1 := mini(SIDE-1,floori(maxf(a.x,maxf(b.x,c.x))))
        var y0 := maxi(0,ceili(minf(a.y,minf(b.y,c.y))))
        var y1 := mini(SIDE-1,floori(maxf(a.y,maxf(b.y,c.y))))
        if x1<x0 or y1<y0: continue
        var d := b-a
        var e := c-a
        var det := d.cross(e)
        if absf(det)<0.000001: continue
        var s := Vector2(e.y,-e.x)/det
        var t := Vector2(-d.y,d.x)/det
        var l := clampf(0.52+0.38*n.y-0.31*n.x+0.15*n.z,0.07,1.0)
        if channel==0: l = -l
        elif channel==1 or channel==2:
            l *= 0.53+0.47*tints[i].r
            if channel==1: l += 1.0
        for y in range(y0,y1+1):
            var base := (y*SIDE)*4
            var off := Vector2(x0,y)-a
            var u := s.dot(off)
            var v := t.dot(off)
            for x in range(x0,x1+1):
                if u>=-0.0001 and v>=-0.0001 and u+v<=1.0001:
                    var h := p.y+(q.y-p.y)*u+(r.y-p.y)*v
                    var k := base+x*4
                    if channel==3:
                        data[k+3] = minf(h,data[k+3])
                    elif h>data[k+1]:
                        if channel==0: data[k] = h
                        data[k+1] = h
                        data[k+2] = l
                u += s.x
                v += t.x

func texture() -> ImageTexture:
    var image := Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_RGBAF,data.to_byte_array())
    image.convert(Image.FORMAT_RGBAH)
    return ImageTexture.create_from_image(image)
