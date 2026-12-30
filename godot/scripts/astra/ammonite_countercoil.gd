## Two hatchlings meet at their last growth line. Sweep once, from one
## embryonic coil through the inflection to the other, without a lip.
extends "res://scripts/astra/ammonite_whorl.gd"

const SIDES := 42
var ratio: float
var lean: float
var second_speed: float
var second_girth: float

func whole() -> void:
    ratio=rng.randf_range(0.67,0.98)
    second_girth=minf(0.605,girth/sqrt(ratio))
    second_speed=atanh(second_girth/1.12)/PI
    lean=rng.randf_range(-0.19,0.19)
    var diagonal:=rng.randf_range(0.59,1.02)
    if rng.randf()<0.5: diagonal=-diagonal
    var hand:=signf(pose.basis.determinant())
    var tilt:=Vector3(rng.randf_range(-0.19,0.04),rng.randf_range(-0.19,0.19),diagonal)
    pose.basis=Basis.from_euler(tilt).scaled(Vector3(hand,1,1))
    var steps:=PackedFloat32Array([0.0])
    var t:=0.0
    while t<maxf(3.2*TAU,3.98/speed):
        t+=0.019+0.094*smoothstep(3,24,t)
        steps.append(t)
    for i in range(1-steps.size(),steps.size()):
        t=steps[absi(i)]
        grow(t,1.0 if i>=0 else -1.0)
    shell.grid(0,SIDES+1,false,true)
    var mid:=steps.size()-1
    pin("countercoil",mid)
    pin("mineral",mid+steps.bsearch(2.1))

    var last:=shell.points.size()-SIDES-1
    for side: float in [-1.0,1.0]:
        var k:=last if side>0.0 else 0
        var center:=-Vector3.RIGHT*side*(1.0 if side>0 else ratio)
        center.z=side*lean
        var end:=shell.points.slice(k,k+SIDES)
        var at:=(end[0]+end[SIDES/2])*0.5
        shell.plug(end,at,(at-center).cross(Vector3.BACK).normalized())
        nucleus(at.distance_to(center)*0.94,center)

func pin(label: String, row: int) -> void:
    var k:=row*(SIDES+1)+SIDES/4
    marks[label]=[pose*shell.points[k],(pose.basis*shell.normals[k]).normalized()]

func grow(t: float, side: float) -> void:
    var length:=1.0 if side>0.0 else ratio
    var k:=speed if side>0.0 else second_speed
    var width:=girth if side>0.0 else second_girth*ratio
    var center:=(exp(-k*t)*Vector3(cos(t),-sin(t),0)-Vector3.RIGHT)*side*length
    # Ease the frame and the taper through the broadest rib. A raw |t|
    # here produces a small crease across the highlights on the spine.
    var u:=minf(1.0,t/0.55)
    var angle:=t*u*(2.0-u)
    var radial:=Vector3(cos(angle),-sin(angle),0)
    var saddle:=0.5*(girth+ratio*second_girth)
    var radius:=exp(-k*angle)*lerpf(saddle,width,smoothstep(0,1.34,t))
    var s:=side*t
    center.z=side*lean*smoothstep(0.0,3.4,t)+radius*0.062*sin(1.71*s+phase)
    # Let fluting and relief cross the saddle continuously. On the way
    # out the keel and the shaded umbilical margin exchange sides.
    var turn:=side*smoothstep(0,0.93,t)
    var rib:=side*(rib_at(t)-phase)+phase
    for j in SIDES+1:
        var b:=TAU*j/SIDES
        var x:=cos(b)
        var z:=sin(b)
        var outer:=turn*x
        var flank:=smoothstep(-1.0,-0.32,outer)
        var fork:=smoothstep(0.28,0.98,outer)
        var bend:=sweep*(x-turn*0.65*z*z)+0.029*sin(4*b+phase+0.9*s)
        var a:=TAU*(rib+bend)
        var line:=0.5+0.5*cos(a+0.18*sin(a*0.49+phase))
        var split:=0.5+0.5*cos(2*a+0.28*sin(6.7*s))
        var ridge:=lerpf(line*line,0.74*split*split+0.16*line,fork*0.72)
        var worn:=0.5+0.26*sin(17.2*s+b*3.0)+0.24*cos(s*7.9-b*5.0+phase)
        var size:=1.0+relief*(ridge-0.39)*flank*(1.17-worn*wear*0.72)
        size+=0.021*sin(3.23*s+b*3.0+phase)+0.012*cos(s*8.2-b*2.0)
        size+=0.011*wear*sin(47.0*s+8*b)*sin(13.13*s-4*b)
        var cut:=scar_at(t,b) if side>0.0 else scar_at(t,PI-b)
        size*=1.0-cut*(0.12+age*0.32)
        var p:=center+radius*size*(radial*x+Vector3.BACK*z*plump*(1.0+0.092*outer))
        var shade:=(0.09+0.91*flank)*(0.65+0.35*ridge)
        shade*=1.0-0.86*smoothstep(0.45,0.96,absf(x))*(1.0-smoothstep(0,0.66,t))
        shade*=1.0-0.83*smoothstep(0.14,0.96,outer)*smoothstep(5.64,6.46,t)
        shade*=1.0-0.53*smoothstep(5.0,24.0,t)
        shell.add(p,Vector2(rib+bend,b/TAU),Vector2(s+43,-cut),Color(shade*(1.0-0.27*cut),ridge,flank,worn))
