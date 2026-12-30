## The septum turns back on itself. Inside each broad chamber it takes
## the form of a whole new fossil, down to its own tightly curled centre.
extends "res://scripts/astra/ammonite_section.gd"

const SIDES := 24
var echoes:=Surface.new()
var replacement: int

func saw(recipe: Dictionary) -> void:
    replacement=0 if recipe.mineral==0 else 2
    vugs.seed=rng.seed ^ 0x136e7
    pockets=[0,1,2,3,4]
    mineral_at=pockets[-1]+1
    super.saw(recipe)

func chamber_span(index: int) -> int:
    var gap:=super.chamber_span(index)
    if index not in pockets: return gap
    # Match the arc to the thickness of this particular shell. At the
    # broken lip the first curved septum adds some space of its own.
    var span:=2.17*tanh(PI*speed)/STEP
    return roundi(span*(1.12-0.09*index)*vugs.randf_range(0.96,1.05))-(4 if index==0 else 0)

func pocket_depth(edge: float) -> float:
    return 1.0-smoothstep(0.77,0.958,edge)

func fill_pocket(base: int, span: int, width_v: float, large: bool) -> void:
    var start:=echoes.points.size()
    var pin:=start
    var rate:=lerpf(speed,0.125,0.66)
    var breadth:=1.13*tanh(PI*rate)
    var spacing:=vugs.randf_range(3.28,4.36)
    var offset_rib:=vugs.randf_range(0,TAU)
    var lift:=vugs.randf_range(0.91,1.14)
    var spin:=vugs.randf_range(-0.58,0.45)
    var at:=floor_at(base,span*0.47,across*0.48)
    var chord:=floor_at(base,span*0.88,across*0.48)-floor_at(base,span*0.06,across*0.48)
    chord.z=0.0
    var along:=chord.normalized()
    var inward:=along.cross(Vector3.BACK)
    var diameter:=minf(width_v*0.95,chord.length()*1.25)
    var foot:=PackedVector3Array()
    var t:=0.0
    var row:=0
    while t<3.19*TAU:
        if t<2.1: pin=echoes.points.size()+SIDES/4
        var axis:=Vector2.from_angle(t)
        var r:=exp(-rate*t)/(1.0+breadth)
        var neck:=1.0-smoothstep(0,0.93,t)
        var rib:=spacing*t+offset_rib+0.071*sin(2.35*t)-neck*1.72
        for j in SIDES+1:
            var b:=TAU*j/SIDES
            var x:=cos(b)
            var z:=sin(b)
            var wave:=rib+sweep*(x-0.65*z*z)+0.044*sin(3*b+t)
            var flute:=pow(0.5+0.5*cos(TAU*wave),2.0)
            var ridge:=flute*(1.0+0.19*sin(wave*2.7+4*x))
            var h:=1.0+0.146*(ridge-0.42)+0.024*sin(7*t+3*b+phase)
            var q:=axis*r*(1.0+x*h*breadth)-Vector2(0.17,0.134)
            q=q.rotated(spin)*0.48
            if neck>0:
                # The last few ribs flare into the exposed agate wall.
                var lip:=Vector2.from_angle(spin-1.09+0.32*x+0.027*sin(3*b+phase))
                q=q.lerp(lip*0.453,neck)
            # Only the outer turn is squeezed between curved septa.
            # Keep the umbilicus circular in the plane of the cut.
            var u:=clampf(0.47+q.x,0.018,0.98)
            var v:=clampf(0.472+q.y,0.018,0.98)
            var warped:=floor_at(base,span*u,acos(1.0-2.0*v)*across/PI)
            var p:=at+diameter*(along*q.x+inward*q.y)
            p=p.lerp(warped,lerpf(0.53*smoothstep(0.14,0.41,q.length()),1.0,neck))
            var rise:=r*breadth*h*z*lift*0.55
            rise+=0.012*r*sin(1.6*t+phase)
            var sink:=width_v*(0.05+0.184*smoothstep(17.2,19.7,t))
            p.z=lerpf(diameter*rise-sink,warped.z+(-0.046+0.018*z)*width_v,neck)
            var shade:=(0.17+0.83*smoothstep(-1.0,-0.23,x))*(0.71+0.29*flute)
            shade*=0.34+0.66*smoothstep(-0.154,0.048,p.z/width_v)
            shade*=1.0-0.72*smoothstep(0.32,1.0,x)*smoothstep(5.5,6.6,t)
            shade*=1.0-0.73*neck
            if j==SIDES/4 and t<TAU and row%3==0:
                foot.append(Vector3(p.x,p.y,diameter*r*breadth*0.49))
            echoes.add(p,Vector2(wave,b/TAU),Vector2(t,0),Color(shade,flute,1))
        t+=0.041+0.099*smoothstep(2.5,14.4,t)
        row+=1
    echoes.grid(start,SIDES+1,false,true)
    shadow(base,span,width_v,foot)
    if large:
        marks.phantom=[pose*echoes.points[pin],(pose.basis*echoes.normals[pin]).normalized()]

func shadow(base: int, span: int, size: float, foot: PackedVector3Array) -> void:
    # Distance to the footprint of the fluted outer turn, in cut space.
    for k in range(base,base+(span+1)*(across+1)):
        var p:=section.points[k]
        var gap:=size
        for sample in foot:
            var d:=Vector2(p.x-sample.x,p.y-sample.y).length()-sample.z
            gap=minf(gap,d)
        var c:=section.dyes[k]
        c.b=(1.0-smoothstep(-0.024,0.122,gap/size))*(0.21+0.79*section.layer[k].y)
        section.dyes[k]=c
