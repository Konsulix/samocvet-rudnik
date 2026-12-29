## Sweep a mantle along a logarithmic spiral. t runs from the mouth back
## towards the hatchling. The first part may leave the coil and hook over it.
extends RefCounted

const Surface := preload("res://scripts/astra/ammonite_mesh.gd")
var shell := Surface.new()
var rng := RandomNumberGenerator.new()
var pose := Transform3D.IDENTITY
var marks := {}
var speed: float
var girth: float
var plump: float
var relief: float
var sweep: float
var ridges: float
var phase: float
var wear: float
var offset: Vector2
var neck := 0.0
var arc := 0.0
var lead := 0.0
var lobed := false
var spines := false
var small := false
var open_coil := false
var spire := false
var age := 0.0
var scar := 0.0
var loss := 0.0
var cone := 0.0

func _init(sd: int, traits: Dictionary, juvenile := false) -> void:
    rng.seed=sd ^ 0x7d1815
    small=juvenile
    age=[0.0,0.27,0.63,1.0][traits.stage]
    open_coil=traits.form=="open" and not small
    spire=traits.form=="turreted" and not small
    var hook: bool=traits.form=="crozier" and not small
    speed=rng.randf_range(0.099,0.177)
    if hook:
        speed=rng.randf_range(0.12,0.158)
        neck=rng.randf_range(1.34,1.68)
        arc=rng.randf_range(0.92,1.17)
        lead=neck+arc*rng.randf_range(2.84,3.39)
    # Successive outward/inward edges meet when (1-w)/(1+w)=exp(-TAU*k).
    girth=tanh(PI*speed)*1.12
    if open_coil: girth*=0.54
    if spire:
        speed=rng.randf_range(0.083,0.105)
        girth=rng.randf_range(0.36,0.42)
        cone=girth*1.41/(1.0-exp(-TAU*speed))
    plump=rng.randf_range(0.69,0.97)
    lobed=traits.fern and not small
    spines=traits.horns and not small
    relief=rng.randf_range(0.086,0.156) if not lobed else rng.randf_range(0.019,0.055)
    ridges=rng.randf_range(3.92,6.42)
    if spines: ridges=rng.randf_range(3.7,4.76)
    phase=rng.randf_range(0.0,TAU)
    sweep=rng.randf_range(0.16,0.49)
    wear=pow(rng.randf(),0.73)
    offset=Vector2(rng.randf(),rng.randf())
    var roll:=rng.randf_range(-2.39,-0.54)
    if hook: roll=rng.randf_range(-0.02,0.63)
    var flip:=1.0 if rng.randf()<0.5 else -1.0
    var yaw:=rng.randf_range(-0.17,0.19)*flip
    var tilt:=rng.randf_range(-0.26,0.045)
    var orient:=Basis(Vector3.BACK,roll).scaled(Vector3(flip,1,1))
    pose.basis=Basis.from_euler(Vector3(tilt,yaw,0))*orient
    if spire:
        # The axis rises towards the oldest turn. The oblique presentation
        # keeps the mouth and the last two turns separate in projection.
        var slant:=rng.randf_range(0.48,0.92)*flip
        pose.basis=Basis(Vector3.BACK,slant)*Basis(Vector3.RIGHT,-1.27)*orient
    var history:=RandomNumberGenerator.new()
    history.seed=sd ^ 0xa39b4
    scar=history.randf_range(0.62,4.92)
    loss=0.07+0.62*pow(history.randf(),1.72)
    wear=clampf(0.65*wear+0.25*loss+age*0.49,0.0,1.0)
    relief*=1.0-0.39*age

func station(t: float) -> Transform3D:
    var d:=t-lead
    var a: float
    var center: Vector3
    var radius: float
    if d>=0.0:
        a=-d
        var r:=exp(-speed*d)
        center=Vector3(cos(a),sin(a),0)*r
        radius=r*girth
    else:
        var s:=-d
        a=maxf(s-neck,0.0)/arc
        var h:=minf(s,neck)+arc*sin(a)
        var w:=arc*(1.0-cos(a))
        center=Vector3(1.0+speed*h-w,h+speed*w,0)
        radius=girth*(1.0+speed*s/(1.0+0.22*s))
    var radial:=Vector3(cos(a),sin(a),0)
    var back:=Vector3(radial.y,-radial.x,0)
    center.z=radius*(0.059*sin(1.71*t+phase)+0.029*sin(4.2*t))
    if spire:
        center.z+=cone*(1.0-exp(-speed*t))
        back=(back+Vector3.BACK*cone*speed).normalized()
    return Transform3D(Basis(radial*radius,Vector3.BACK*(radius*plump),back*radius),center)

# Scars cut the outer shoulders and damaged lip in the sweep itself.
# A little mineral remains at the bottom of even the oldest wound.
func scar_at(t: float, b: float) -> float:
    if t>7.72: return 0.0
    var edge:=sin(27.29*t+9*b+phase)*0.051+cos(43*t-5*b)*0.034
    var w:=loss+age*0.87
    var bay:=absf(t-scar)+0.47*absf(wrapf(b-1.10-0.34*sin(3.21*t),-PI,PI))
    var lip:=t+0.21*sin(4*b+phase)+0.13*cos(7*b)
    var back:=absf(t-scar-1.49)+0.34*absf(wrapf(b-0.49,-PI,PI))
    var wound:=maxf(w*0.68-bay,age*0.72-0.24-lip)
    wound=maxf(wound,age*0.83-0.38-back)
    return smoothstep(-0.062,0.19,wound+edge)*minf(1.0,0.38+0.73*w)

func rib_at(t: float) -> float:
    return ridges*(0.72*t+1.85*(1.0-exp(-0.15*t)))+0.11*sin(t*4.08+phase)+phase

# Bent primary ribs divide as they run over the outer shoulder.
func mantle(row: Transform3D, t: float, rib: float, b: float, make := true) -> Vector3:
    var x:=cos(b)
    var z:=sin(b)
    var flank:=smoothstep(-1.0,-0.32,x)
    var keel:=smoothstep(0.28,0.98,x)
    var bend:=sweep*(x-0.65*(1.0-x*x))+0.031*sin(4*b+phase+0.9*t)
    var r:=(rib+bend)*TAU
    var line:=0.5+0.5*cos(r+0.21*sin(r*0.49+phase))
    var ridge:=line*line
    var fork:=0.5+0.5*cos(2.0*r+0.28*sin(6.7*t))
    ridge=lerpf(ridge,0.74*fork*fork+0.16*line,keel*0.72)
    var battered:=0.5+0.26*sin(17.2*t+b*3.0)+0.24*cos(t*7.9-b*5.0+phase)
    var lip:=1.0-smoothstep(0.0,0.47,t)
    var size:=1.0+relief*(ridge-0.39)*flank*(1.17-battered*wear*0.72)
    size+=0.016*sin(3.23*t+b*3.0+phase)+0.009*cos(t*8.2-b*2.0)
    size+=0.009*wear*sin(47.0*t+8*b)*sin(13.13*t-4*b)
    size+=lip*(0.034+0.019*sin(8*b+phase))
    var tooth:=0.09*sin(3*b+phase)+0.048*sin(8*b)+0.05*wear*cos(19*b+phase)
    var skew:=lip*(0.22*z+0.035*x+tooth)
    var cut:=scar_at(t,b)
    size*=1.0-cut*(0.175+age*0.28)
    var p:=row*Vector3(x*size,z*size*(1.0+0.092*x),skew)
    if make:
        var shade:=lerpf(0.09,1.0,smoothstep(-1.0,-0.20,x))*(0.68+0.32*ridge)
        shade*=1.0-0.8*smoothstep(0.14,0.96,x)*smoothstep(lead+6.05,lead+6.48,t)
        shade*=1.0-0.53*smoothstep(lead+5.0,lead+24.0,t)
        shell.add(p,Vector2(rib+bend,b/TAU),Vector2(t,-cut),Color(shade*(1.0-0.32*cut),ridge,flank,battered))
    return p

func whole() -> void:
    coil_mesh(0)

func coil_mesh(facets: int) -> void:
    var steps:=PackedFloat32Array()
    var t:=0.0
    var end:=lead+maxf(TAU*3.39,4.21/speed)
    if facets>0: end=lead+TAU*(2.88 if facets>=16 else 2.26)
    while t<end:
        steps.append(t)
        var step:=lerpf(0.019,0.070,smoothstep(3,21,t-lead))
        if facets>0: step=lerpf(0.041,0.228,smoothstep(2.2,11.0,t-lead))
        t+=step*(1.71 if small else 1.0)
    var sides:=facets if facets>0 else (32 if small else 56)
    _sweep(steps,sides,true)

# A broken segment of the body chamber, sealed at both fractures.
func fragment(start: float, arc_length: float, rings: int, sides: int) -> void:
    var steps:=PackedFloat32Array()
    for i in rings+1: steps.append(start+arc_length*i/rings)
    _sweep(steps,sides,false)

func _sweep(steps: PackedFloat32Array, sides: int, complete: bool) -> void:
    var oval:=PackedVector3Array()
    for i in steps.size():
        var t:=steps[i]
        var row:=station(t)
        var rib:=rib_at(t)
        for j in sides+1:
            var p:=mantle(row,t,rib,TAU*j/sides)
            if i==0: oval.append(p)
    if complete and spines: tubercles(steps,sides)
    shell.grid(0,sides+1,false,true)
    var end_row:=station(steps[-1])
    var end_rim:=shell.points.slice(shell.points.size()-sides-1,shell.points.size()-1)
    shell.plug(end_rim,end_row.origin,end_row.basis.z.normalized())
    if not complete:
        mouth(oval,steps[0],true)
        return
    if spire or open_coil:
        nucleus(end_row.basis.x.length()*0.92,end_row.origin)
    else:
        nucleus(Vector2(end_row.origin.x,end_row.origin.y).length()*0.92)
    mouth(oval)
    mark("mineral",minf(1.32,0.33+lead*0.29),1.31)
    if lead>0: mark("atypical",lead-neck-0.48,1.08)
    if open_coil: mark("atypical",2.19,1.37)
    if spire: mark("atypical",6.91,1.18)

func mark(key: String, t: float, b: float) -> void:
    var row:=station(t)
    var p:=mantle(row,t,rib_at(t),b,false)
    marks[key]=[pose*p,(pose.basis*(p-row.origin)).normalized()]

func nucleus(r: float, center := Vector3.ZERO) -> void:
    var first:=shell.points.size()
    for i in 11:
        var latitude:=(i-5)*0.314
        for j in 17:
            var a:=TAU*j/16
            var p:=Vector3(cos(latitude)*cos(a),cos(latitude)*sin(a),0.84*sin(latitude))
            shell.add(center+p*r,Vector2.ZERO,Vector2(0,1),Color(0.47,0,0))
    shell.grid(first,17,false,true)

# A row on either shoulder, rooted in the same ridges that divide at
# the keel. Some points are abraded down to little more than a boss.
func tubercles(steps: PackedFloat32Array, sides: int) -> void:
    var target:=ceilf(rib_at(0.16))+1
    var t:=0.34
    var tallest:=0.0
    var spacing:=rng.randi_range(1,2)
    var flare:=rng.randf_range(0.44,0.78)
    while t<lead+5.94:
        var b:=rng.randf_range(0.38,0.69)
        var bend:=sweep*(cos(b)-0.65*sin(b)*sin(b))
        for j in 4:
            t+=(target-rib_at(t)-bend)/(ridges*0.95)
        if t>=lead+5.98: break
        var length:=flare*rng.randf_range(0.59,1.19)*(1.0-0.39*age)
        if rng.randf()<0.21: length*=0.42
        var index:=steps.bsearch(t)
        if t-steps[index-1]<steps[index]-t: index-=1
        var j:=roundi(b*sides/TAU)
        var crest:=spine(steps,sides,index,j,length)
        spine(steps,sides,index,sides-j,length*rng.randf_range(0.63,1.05))
        if length>tallest and t>0.63:
            marks.horns=[pose*crest,(pose.basis*(crest-station(t).origin)).normalized()]
            tallest=length
        target+=spacing if rng.randf()>0.19 else 2

func spine(steps: PackedFloat32Array, sides: int, index: int, center: int, length: float) -> Vector3:
    # Pull the mantle itself into a taper, before calculating the normals.
    # The curvature, mineral colour and fluting continue through the root.
    var t:=steps[index]
    var row:=station(t)
    var apex:=index*(sides+1)+center
    var foot:=shell.points[apex]
    var radius:=row.basis.x.length()
    var axis:=(foot-row.origin).normalized()
    var along:=row.basis.z.normalized()
    var across:=axis.cross(along).normalized()
    var pitch:=rng.randf_range(-0.43,-0.14)
    var width_v:=rng.randf_range(0.082,0.102)
    var intact:=length/(1.0-0.39*age)
    var exponent:=0.68 if intact>0.39 else rng.randf_range(0.95,1.25)
    for i in range(maxi(0,index-6),index+7):
        var dt:=(steps[i]-t)/width_v
        for j in range(maxi(1,center-3),mini(sides,center+4)):
            var db:=(j-center)/3.64
            var d:=Vector2(dt,db).length()
            if d>=1.0: continue
            var id:=i*(sides+1)+j
            var h:=1.0-pow(smoothstep(0,1,d),exponent)
            var delta:=(shell.points[id]-foot).slide(axis)
            var rise:=axis*h+pitch*h*h*along+0.12*h*h*across
            shell.points[id]+=radius*length*rise-delta*(0.62*h)
            var c:=shell.dyes[id]
            c.r=lerpf(c.r,0.92,h)
            c.g=lerpf(c.g,0.86,h)
            shell.dyes[id]=c
    return shell.points[apex]

func mouth(oval: PackedVector3Array, at := 0.0, fragmentary := false) -> void:
    var start:=shell.points.size()
    var row:=station(at)
    var center:=row.origin+row.basis.z*(0.22+age*0.11)
    var rings:=[1.0,0.977,0.93,0.879,0.84,0.81,0.72,0.6,0.43,0.25,0.09,0.016]
    if fragmentary: rings=[1.0,0.91,0.79,0.48,0.09]
    for scale_v: float in rings:
        for j in oval.size():
            var b:=TAU*j/(oval.size()-1)
            var grain:=0.041*sin(13*b+phase+scale_v*11)+0.029*sin(6*b-7*scale_v)
            var wedge:=scale_v*(1.0-scale_v)*grain
            var p:=center.lerp(oval[j],scale_v+wedge)
            var cove:=smoothstep(0.90,0.78,scale_v)
            p+=row.basis.z*(cove*(0.104+grain)*scale_v-0.042*sin(16.0*(1.0-scale_v))*scale_v)
            shell.add(p,Vector2(b/TAU,scale_v),Vector2(0,1),Color(1.0-0.4*cove,0,0,0))
    shell.grid(start,oval.size(),true,true)
    shell.plug(shell.points.slice(shell.points.size()-oval.size(),shell.points.size()-1),center,-row.basis.z.normalized())
