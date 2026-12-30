## A clear, rising crystal separates into satin spar at its upper ledge.
## Each bundle issues from inside that ledge and crystallises back into
## a downward-pointing transparent blade, with its own terminal steps.
extends "res://scripts/astra/selenite_satin.gd"

const Blade := preload("res://scripts/astra/selenite_blade.gd")
const PENDANT := 4
const MAX_BUNDLES := 8
var tips: Array[Blade] = []
var roots := PackedVector4Array()
var shoots := PackedVector4Array()
var count: int
var rng := RandomNumberGenerator.new()
var start: Vector3
var shoulder: Vector3
var lip: Vector3
var end: Vector3
var width: float
var thick: float

func roll(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func build(sd: int,hand: float,head: Blade,haze: float,age: float) -> void:
    rng.seed = sd ^ 0x5FA11
    var crown := head.site(0.0,1.0-absf(head.rake)/head.high,0.0)
    var frame := Basis(Vector3.BACK,PI+hand*roll(-0.30,0.48))
    frame *= Basis(Vector3.RIGHT,roll(-0.34,0.27))*Basis(Vector3.UP,hand*roll(-0.54,0.46))
    var size := roll(0.48,0.72)
    var depth := roll(0.39,0.60)
    var origin := crown+Vector3(hand*roll(0.74,1.20),-roll(0.24,0.86),roll(-0.40,0.56))
    var length := maxf(1.21,origin.y+roll(0.11,0.44))
    var rake := hand*roll(0.66,1.16)*(-1.0 if rng.randf()<0.57 else 1.0)
    var tip := Blade.new(origin,frame,size,length,depth,rake,rng,haze,age)
    tip.kind=PENDANT
    tips.append(tip)
    # A few shoulders on the returning sword, with different terminations.
    for j in rng.randi_range(4,7):
        var side := -1.0 if j%2 else 1.0
        var pos := tip.site(side*roll(0.63,0.93),roll(0.01,0.23),roll(-0.75,0.71))
        var bevel := frame*Basis(Vector3.UP,roll(-0.29,0.25))*Basis(Vector3.BACK,-side*roll(0,0.14))
        var leaf := Blade.new(pos,bevel,size*roll(0.22,0.48),length*roll(0.40,0.76),
                depth*roll(0.95,1.41),rake*roll(0.60,1.16),rng,haze+0.12,age)
        leaf.kind=PENDANT
        tips.append(leaf)
    count = rng.randi_range(5,MAX_BUNDLES)
    roots.resize(2*MAX_BUNDLES)
    shoots.resize(2*MAX_BUNDLES)
    var peak := roll(0.36,1.03)
    var trail := roll(-0.45,0.48)
    for i in count:
        var u := i/float(count-1)
        var flank := hand*lerpf(0.72,-0.57,u)
        var roof := head.high-absf(head.rake)+head.rake*flank
        var root_z := roll(-0.47,0.42)
        start = head.site(flank,(roof-1.10+0.38*u)/head.high,root_z)
        var z := (0.39 if i%2 else -0.39)+roll(-0.11,0.14)
        end = tip.site(hand*lerpf(0.72,-0.72,u),roll(0.15,0.32),z)
        var lift := peak*(u*0.68+0.38*smoothstep(0.44,0.67,u))
        shoulder = start+head.frame.y*(0.23+1.14*lift)
        shoulder.x += hand*roll(0.02,0.25)
        lip = end-frame.y*(maxf(0.17,start.y-end.y)+0.07+lift)
        lip.z += trail*(u-0.42)
        width = size*roll(0.069,0.136)
        thick = size*depth*roll(0.14,0.34)
        # Record the actual buried ends in each sword's ray coordinates.
        joint(i,head,start,course(0.34))
        joint(i+MAX_BUNDLES,tip,end,course(0.67))
        # Keep a solid core as the narrower bundles fan out and rejoin.
        bundle(Vector2.ZERO,Vector2(1.0,1.0),0.0,36)
        for j in rng.randi_range(5,9):
            var front := 1.0 if j%3 else -1.0
            var lane := Vector2(roll(-1.06,1.07),front*roll(0.75,1.14))
            var section := Vector2(roll(0.09,0.34),roll(0.16,0.39))
            bundle(lane,section,roll(-1.31,1.29),32)
        if i==count-2: pin = [course(0.57),Vector3.BACK]

func course(u: float) -> Vector3:
    return start.bezier_interpolate(shoulder,lip,end,u)

func joint(i: int,blade: Blade,p: Vector3,outside: Vector3) -> void:
    var inv := blade.frame.transposed()
    var foot := inv*(p-blade.foot)/blade.radius
    var delta := inv*(outside-p)/blade.radius
    var axis := delta.normalized()
    var radius := 1.15*sqrt(width*thick)/blade.radius
    roots[i]=Vector4(foot.x,foot.y,foot.z,radius)
    shoots[i]=Vector4(axis.x,axis.y,axis.z,delta.length())

func bind(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("bundle_count",count)
    mat.set_shader_parameter("germs",roots)
    mat.set_shader_parameter("bundles",shoots)

func bundle(lane: Vector2,section: Vector2,bow: float,steps: int) -> void:
    var phase := roll(0.0,TAU)
    var color := Color(rng.randf(),0.42,section.x*0.38)
    var v := PackedVector3Array()
    var normal := PackedVector3Array()
    var tangents := PackedVector3Array()
    var uv := PackedVector2Array()
    var light := PackedFloat32Array()
    for j in steps+1:
        var t := j/float(steps)
        var along := (course(t+0.001)-course(t-0.001)).normalized()
        var x := along.cross(Vector3.BACK).normalized()
        x = x.rotated(along,0.53*sin(phase+t*5.2))
        var z := x.cross(along)
        var f := sin(PI*t)
        var offset := lane+Vector2(bow+0.21*sin(phase+t*6.28),0.66*sin(phase+5.0*t))*f
        var merge := smoothstep(0.0,0.53,f)
        var center := course(t)+(x*(offset.x*width)+z*(offset.y*thick))*(0.28+0.68*merge+0.16*f)
        var r := Vector2(width,thick)*section*(0.15+0.77*merge+0.17*f+0.047*sin(12.0*t+phase))
        tangents.append(along)
        for k in 8:
            var corner: Vector2 = SECTION[k]
            var delta: Vector2 = SECTION[(k+1)%8]-corner
            var n := (x*(delta.y/r.x)-z*(delta.x/r.y)).normalized()
            var d := corner*r
            v.append(center+x*d.x+z*d.y)
            normal.append(n)
            uv.append(Vector2(phase+0.087*(corner.x+0.51*corner.y)*section.x,t))
            var ao := 0.46+0.39*n.dot(center-course(t))/width+0.36*f
            light.append(clampf(ao,0.1,1.0))
    for j in steps:
        for i in 8:
            var a := j*8+i
            var b := j*8+(i+1)%8
            var edge := 0.0 if i==0 or i==4 else 1.0
            for k in [a,b,b+8,a,b+8,a+8]:
                var row := j if k<8*(j+1) else j+1
                color.g = light[8*row+i]
                add_vertex(v[k],normal[8*row+i],tangents[row],uv[k],color,edge)
    for j in [0,steps]:
        var base: int = j*8
        var n := tangents[j] if j>0 else -tangents[j]
        for i in range(2,8):
            var indices := [0,i-1,i] if j>0 else [0,i,i-1]
            for k in indices:
                add_vertex(v[base+k],n,tangents[j],uv[base+k],color,2.0)
