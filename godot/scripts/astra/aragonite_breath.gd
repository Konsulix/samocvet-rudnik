## Three axial sectors leave a common stump and meet again at the
## same broken crown. Only the continuous lamellae between them flex.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Prism := preload("res://scripts/astra/aragonite_prisms.gd")
const Bed := preload("res://scripts/astra/aragonite_bed.gd")
const STEPS := 24
var silk := Batch.new()
var spurs: Prism
var paths: Array[PackedVector3Array] = []
var joints := PackedVector4Array()
var rng := RandomNumberGenerator.new()
var fork: Vector3
var peak: Vector3
var axis: Vector3
var span: float
var vanes := PackedVector4Array()

func _r(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _init(sd: int,growth: Prism,bed: Bed,hand: float) -> void:
    rng.seed=sd ^ 0x5173630
    spurs=Prism.new(sd ^ 0x1ac037)
    spurs.grade=growth.grade
    spurs.damage=growth.damage
    var foot := bed.seat(0.13*hand,_r(-0.15,0.12),0.60)
    axis=Vector3(-hand*_r(0.06,0.29),1.0,_r(-0.10,0.09)).normalized()
    span=_r(1.82,2.24)
    fork=foot+axis*_r(0.22,0.37)
    var head := fork+axis*span
    var spin := _r(0,TAU)
    var length_v := _r(0.51,0.84)
    var r := _r(0.31,0.41)
    growth.structural=true
    growth.grow(foot-axis*0.36,axis,0.56+foot.distance_to(fork),r*1.14,spin,Prism.TWIN)
    growth.grow(head-axis*0.10,axis,length_v,r,spin,Prism.TWIN)
    growth.structural=false
    peak=head+axis*(length_v-0.18)
    var frame := Prism.basis(axis,_r(-0.21,0.21))
    var size := _r(0.63,0.78)
    for k in 3:
        var a := TAU*k/3.0-PI/2.0
        var side := frame.x*cos(a)+frame.z*sin(a)
        var breadth := size*_r(0.88,1.14)
        var lag := _r(-0.28,0.28)+k*0.55
        vanes.append(Vector4(side.x,side.y,side.z,lag))
        _arch(k,side,side.cross(axis),breadth)
    for k in 3:
        _outgrowth(k)
    for k in 3:
        var trail := paths[k]
        # The recurved bundles shade the fixed ends of the parent.
        growth.shade_link(trail[0],trail[4],0.158)
        growth.shade_link(trail[20],trail[24],0.151)
    # Both ends of the opening dissolve into clusters of real triplets.
    for end in 2:
        var base := foot-axis*0.19 if end==0 else head-axis*0.10
        var radius := 0.37 if end==0 else r
        for i in rng.randi_range(10,17):
            var a := _r(0,TAU)
            var across := frame.x*cos(a)+frame.z*sin(a)
            var root := base+across*radius*_r(0.46,0.76)
            var dir := (axis+across*_r(0.21,1.27 if end==0 else 0.47)).normalized()
            var h := _r(0.39,0.92) if end==0 else length_v*_r(0.34,0.95)
            var width := _r(0.062,0.191) if end==0 else _r(0.041,0.136)
            growth.grow(root,dir,h,width,spin+_r(-0.12,0.14),Prism.TWIN if i%5==1 else Prism.SPAR)
            for j in rng.randi_range(2,7):
                var p := root+across*width*_r(0.36,0.74)+axis*_r(0.014,0.079)
                var out := (dir+across*_r(0.037,0.41)).normalized()
                growth.grow(p,out,h*_r(0.38,1.17),width*_r(0.28,0.57),spin,Prism.SPAR,0.65)
            if end==1:
                var under := root+axis*_r(0.059,0.19)
                var down := (-axis+across*_r(0.09,0.63)).normalized()
                growth.grow(under,down,_r(0.19,0.38),width*0.95,spin,Prism.SPAR,0.14)
    # Small, oblique colonies at either side of the main root.
    for j in 3:
        var s := hand if j==0 else -hand
        var p := bed.seat(s*_r(0.39,0.71),_r(-0.33,0.26),0.18)
        for i in rng.randi_range(10,24):
            var dir := Vector3(s*_r(0.11,1.64),1.0,_r(-0.79,0.36)).normalized()
            var h := _r(0.24,0.69)
            growth.grow(p-axis*0.08,bed.emerging(p,dir,h),h,h*_r(0.067,0.21),spin,Prism.SPAR,0.51)

func _arch(k: int,side: Vector3,cross_v: Vector3,breadth: float) -> void:
    var lean := _r(-0.54,0.58)
    var twist := _r(-0.24,0.24)
    var girth := _r(0.112,0.174)
    var phase := _r(0.0,TAU)
    var count := rng.randi_range(14,20)
    for i in count:
        var a := phase+i*2.39
        var drift := _r(0.63,1.04) if i else 0.0
        var ridge := girth*(1.0 if i==0 else _r(0.137,0.53))
        var reach := breadth+drift*girth*cos(a)*1.41
        var lateral := twist+drift*girth*sin(a)*1.19
        var path := _column(k,side,cross_v,reach,lateral,lean,girth,ridge,phase+_r(-0.33,0.38))
        if i==0: paths.append(path)

# The daughter clusters begin at actual cross sections of the thick
# central lamella. Several beds of plates grow against the main axis.
func _outgrowth(k: int) -> void:
    var trail := paths[k]
    var side := Vector3(vanes[k].x,vanes[k].y,vanes[k].z)
    var lateral := side.cross(axis)
    var accent := rng.randi_range(7,15)
    var joint_start := joints.size()
    for i in rng.randi_range(7,12):
        var start := spurs.glass.positions.size()
        var j := accent if i==0 else rng.randi_range(3,21)
        var shift := -1 if j>14 and rng.randf()<0.73 else 1
        var along := (trail[j+shift]-trail[j-shift]).normalized()
        var fan := _r(-1.27,1.27)
        var out := side*cos(fan)+lateral*sin(fan)
        var socket := trail[j]+out*_r(0.01,0.043)
        var d := (along+out*_r(0.55,1.36)).normalized()
        var length_v := _r(0.42,0.79) if i==0 else _r(0.23,0.56)
        var width := length_v*_r(0.123,0.245)
        var spin := _r(0,TAU)
        if i<9:
            var shade := socket+d*length_v*0.48
            joints.append(Vector4(shade.x,shade.y,shade.z,maxf(width*1.12,length_v*0.24)))
        spurs.grow(socket,d,length_v,width,spin,Prism.TWIN if width>0.073 else Prism.SPAR,0.18)
        var f := Prism.basis(d,spin)
        for m in rng.randi_range(4,11):
            var a := _r(0,TAU)
            var edge := f.x*cos(a)+f.z*sin(a)
            var root := socket+edge*width*_r(0.36,0.69)
            var dir := (d+edge*_r(0.09,0.53)).normalized()
            var h := length_v*_r(0.43,1.35)
            var r := width*_r(0.18,0.65)
            spurs.grow(root,dir,h,r,spin,Prism.LANCE if m%3==2 else Prism.SPAR,0.54)
        _weld(start,k,j)
    joints.resize(joint_start+9)
    # Short lap joints on both shoulders; the split tips expose the
    # longitudinal faces as well as a few glints across the grain.
    for i in 13:
        var start := spurs.glass.positions.size()
        var step := 1 if i%2==0 else -1
        var j := rng.randi_range(2,9)
        if step<0: j=STEPS-j
        var p := trail[j]
        var d := (trail[j+step*4]-p).normalized()
        var angle := _r(-2.87,2.87)
        var radial := side*cos(angle)+lateral*sin(angle)
        var turn := _r(0,TAU)
        for m in rng.randi_range(2,5):
            var base := p+radial*_r(0.022,0.046)
            var dir := (d+radial*_r(0.084,0.34)+lateral*_r(-0.15,0.14)).normalized()
            spurs.grow(base,dir,_r(0.26,0.63),_r(0.023,0.063),turn,Prism.SPAR,0.19)
        _weld(start,k,j)

# One joint per tuft, including every small offshoot of its mother.
# All of their basal offsets rotate together about the central column.
func _weld(start: int,k: int,j: int) -> void:
    var joint := (k*(STEPS+1)+j)/255.0
    for i in range(start,spurs.glass.positions.size()):
        spurs.glass.tints[i].a=joint

static func _knee(u: float) -> float:
    var t := minf(u,1.0-u)
    return 0.33*sin(u*PI)+0.67*minf(2.94*t,0.77+0.46*t)

# A column is built as a single watertight prism. Cross sections stay
# parallel so all six sides share their edges even at the sharpest bow.
func _column(k: int,side: Vector3,cross_v: Vector3,reach: float,lateral: float,
        lean: float,girth: float,radius: float,spin: float) -> PackedVector3Array:
    var path := PackedVector3Array()
    var last := PackedVector3Array()
    var base := _r(0.08,0.177)
    var seed_v := _r(0,1)
    var pitch := _r(-0.023,0.023)
    var size := radius/girth
    var sides := 6
    var slope := 0.0
    var t_last := 0.0
    for j in STEPS+1:
        var t := float(j)/STEPS
        var u := t+lean*t*(1.0-t)
        var arc := _knee(u)
        var r := radius*(0.66+arc*0.33+0.083*sin(u*6.28+spin))
        var drift := lateral*arc+pitch*sin(2.0*u*PI)
        var centre := fork+axis*t*span+side*(base+arc*reach)+cross_v*drift
        path.append(centre)
        var row := PackedVector3Array()
        for i in sides:
            var a := spin+TAU*i/sides
            row.append(centre+(cos(a)*side+sin(a)*cross_v)*r)
        var tangent := (_knee(u+0.01)-_knee(u-0.01))*50.0*reach*(1.0+lean*(1.0-2.0*t))/span
        var colour := Color(seed_v,size,0.0,1.0)
        if j==0 or j==STEPS:
            var n := -axis if j==0 else axis
            for i in sides:
                silk.triangle(centre,row[i-1],row[i],n,colour,Vector2(0,t))
                for v in 3: silk.film.append(Vector2(tangent,k))
        if j>0:
            for i in sides:
                var a := spin+TAU*(i-0.5)/sides
                var out := side*cos(a)+cross_v*sin(a)
                var n := (row[i-1]-last[i-1]).cross(row[i]-row[i-1]).normalized()
                var u0 := float(i)/sides
                var u1 := float(i+1)/sides
                colour.b=clampf(0.5+0.5*out.dot(side),0.0,1.0)
                _vertex(last[i-1],n,colour,u0,t_last,slope,k)
                _vertex(row[i],n,colour,u1,t,tangent,k)
                _vertex(row[i-1],n,colour,u0,t,tangent,k)
                _vertex(last[i-1],n,colour,u0,t_last,slope,k)
                _vertex(last[i],n,colour,u1,t_last,slope,k)
                _vertex(row[i],n,colour,u1,t,tangent,k)
        last=row
        slope=tangent
        t_last=t
    return path

func _vertex(pos: Vector3,n: Vector3,c: Color,u: float,t: float,slope: float,k: int) -> void:
    silk.vertex(pos,n,c,Vector2(u,t))
    silk.film.append(Vector2(slope,k))

func finish(stone: Node3D,mat: ShaderMaterial) -> void:
    var skin := ShaderMaterial.new()
    skin.shader=load("res://shaders/astra/aragonite_breath.gdshader")
    for key in ["striae","cloud","phase","dye","pearl","core_tint","wear"]:
        skin.set_shader_parameter(key,mat.get_shader_parameter(key))
    skin.set_shader_parameter("vanes",vanes)
    skin.set_shader_parameter("joints",joints)
    skin.set_shader_parameter("axis",axis)
    skin.set_shader_parameter("span",span)
    silk.finish(stone,"Lamellae",skin,"crystal")
    (stone.get_node("Lamellae") as MeshInstance3D).extra_cull_margin=0.15
    var crystal := ShaderMaterial.new()
    crystal.shader=load("res://shaders/astra/aragonite_spurs.gdshader")
    for key in ["striae","cloud","phase","dye","pearl","core_tint","vanes"]:
        crystal.set_shader_parameter(key,skin.get_shader_parameter(key))
    crystal.set_shader_parameter("bend_axis",axis)
    crystal.set_shader_parameter("bend_span",span)
    var welds := PackedVector4Array()
    for path in paths:
        for i in path.size():
            var p := path[i]
            welds.append(Vector4(p.x,p.y,p.z,float(i)/STEPS))
    crystal.set_shader_parameter("welds",welds)
    spurs.bind(crystal)
    spurs.glass.finish(stone,"Spurs",crystal,"crystal")
    (stone.get_node("Spurs") as MeshInstance3D).extra_cull_margin=0.34
