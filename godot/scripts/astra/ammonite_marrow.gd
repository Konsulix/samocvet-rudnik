## The siphuncle, a tube through the septa, still takes a tide. A section
## of the flank has weathered away in arches, down to the opal cast.
extends "res://scripts/astra/ammonite_whorl.gd"

const SIDES := 40
var canal:=Surface.new()
var arches:=PackedVector4Array()
var first: float
var last: float
var opening: float

func whole() -> void:
    first=rng.randf_range(0.56,0.78)
    last=lead+rng.randf_range(5.47,6.27)
    opening=rng.randf_range(0.86,1.12)
    var t:=first+rng.randf_range(0.84,1.13)
    while t<last-0.56:
        var span:=rng.randf_range(0.057,0.127)
        var bow:=rng.randf_range(-0.13,0.15)
        # A few broken partitions have only their roots left.
        var nick:=0.0
        if not arches.is_empty() and arches[-1].w==0.0 and rng.randf()<0.39:
            nick=rng.randf_range(0.46,0.93)
        arches.append(Vector4(t,span,bow,nick))
        t+=rng.randf_range(0.58,0.96)
    super.whole()
    siphuncle()
    if lead>0:
        # Spread the three callouts over the crown, stem and young coil.
        var crown:=lead-neck-1.52*arc
        var bridge:=arches[0]
        for arch in arches:
            if arch.w==0 and absf(arch.x-crown)<absf(bridge.x-crown): bridge=arch
        mark("atypical",bridge.x+arch_bend(bridge,1.41),1.41)
        mark("mineral",lead+TAU+1.9,1.51)
    else:
        mark("mineral",arches[0].x+arch_bend(arches[0],1.41),1.41)

func arch_bend(arch: Vector4, b: float) -> float:
    return arch.z*(cos(b)+0.25*sin(3*b+phase))+0.029*sin(4*b+phase+arch.x)

# Distance into the eroded area, measured in local tube radii.
func exposure(t: float, b: float) -> float:
    var mid:=1.41+0.12*sin(2.42*t+phase)
    var gap:=opening+0.135*sin(4.29*t)+0.089*cos(t*8.15+phase)
    var d:=gap-absf(wrapf(b-mid,-PI,PI))
    var bow:=cos(b)+0.25*sin(3*b+phase)
    d=minf(d,minf(t-first+0.078*bow,last-t+0.11*bow)/girth)
    for arch in arches:
        if absf(t-arch.x)>0.59: continue
        var side:=(absf(t-arch.x-arch_bend(arch,b))-arch.y)/girth
        side-=0.192*bow*bow
        if arch.w>0.0: side=maxf(side,arch.w-absf(b-mid))
        d=minf(d,side)
    d+=0.051*sin(27.5*t+6*b)+0.031*sin(47*t-9*b+phase)
    return d

func mantle(row: Transform3D, t: float, rib: float, b: float, make := true) -> Vector3:
    var p:=super.mantle(row,t,rib,b,make)
    if t<first-0.22 or t>last+0.28: return p
    var edge:=exposure(t,b)
    var depth:=smoothstep(-0.098,0.224,edge)
    if depth<=0.0: return p
    p=p.lerp(row.origin,depth*0.78)
    if make:
        var c:=shell.dyes[-1]
        c.r*=1.0-0.87*depth
        shell.dyes[-1]=c
        shell.points[-1]=p
        shell.layer[-1]=Vector2(t,-depth*1.52)
    return p

func siphuncle() -> void:
    var t:=first-0.218
    var length:=0.0
    var pin:=0
    var target:=lead-0.56*neck if lead>0 else 0.5*(first+arches[0].x)
    var nearest:=INF
    var step:=0.031
    while t<last+0.42:
        var row:=station(t)
        var angle:=lead-t if t>=lead else maxf(lead-t-neck,0.0)/arc
        var necking:=smoothstep(-0.27,0.69,exposure(t,1.48))
        var width:=0.495+0.139*necking+0.041*sin(4*t+phase)
        var drift:=0.073*sin(2.9*t+phase)
        var r:=row.basis.x.length()*width
        if necking>0.81 and absf(target-t)<nearest:
            nearest=absf(target-t)
            pin=canal.points.size()+SIDES/4
        for j in SIDES+1:
            var b:=TAU*j/SIDES
            var x:=cos(b)
            var z:=sin(b)
            var uneven:=0.024*sin(7*b+phase+6*t)+0.017*sin(11*t-4*b)
            var point:=row*Vector3(x*(width+uneven)+drift,z*(width+uneven)+0.064,0)
            var ao:=0.067+0.933*smoothstep(-0.06,0.82,exposure(t,b))
            canal.add(point,Vector2(length,b),Vector2(angle,r),Color(ao,necking,0))
        length+=step*(exp(-speed*maxf(0,t-lead))/r)
        t+=step
    canal.grid(0,SIDES+1,false,true)
    marks.living_tide=[pose*canal.points[pin],(pose.basis*canal.normals[pin]).normalized()]
