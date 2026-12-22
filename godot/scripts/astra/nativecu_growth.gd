## Growth on an open fracture. Most of the dendrite lies on one {111}
## plane, with secondary fans breaking through it at a different angle.
extends RefCounted

const Ore := preload("res://scripts/astra/nativecu_ore.gd")
const Bed := preload("res://scripts/astra/nativecu_bed.gd")
var metal: Ore
var bed: Bed
var rng := RandomNumberGenerator.new()
var hand: float
var main: Vector3
var habit: float
var tiny: bool
var lattice: Basis
var limit: int
var fans := []

func _init(sd: int,batch: Ore,rock: Bed,small := false) -> void:
    rng.seed = sd ^ 0x7d941fa7
    metal=batch
    bed=rock
    hand = -1.0 if rng.randf()<0.5 else 1.0
    habit=rng.randf()
    lattice=Basis.from_euler(Vector3(_f(0.23,0.88),_f(-0.88,0.78),_f(-0.83,0.62)))
    tiny=small
    limit=17400 if tiny else 92000
    main = Vector3.ZERO if tiny else bed.foot(-hand*_f(0.04,0.24),_f(-0.29,0.01))
    metal.foot=main
    if not tiny: bed.shade(main,0.32)

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _bud(p: Vector3,r: float,t: float,age: float,cube := false) -> void:
    var axes := lattice*Basis.from_euler(Vector3(_f(-0.21,0.21),_f(-0.25,0.25),_f(-0.24,0.24)))
    var size := Vector3(_f(0.76,1.12),_f(0.79,1.28),_f(0.68,1.07))*r
    if cube and not tiny:
        metal.crystal(p,axes,size*0.81,_f(1.48,2.38),t)
    else:
        metal.bud(p,axes,size,_f(0.084,0.389),t,age)

# The stream is independent of the host rock. The same miniature tree
# can grow from the root of a calcite, or from the arm of a larger tree.
func tree() -> void:
    metal.hinge=main.y+0.12
    var planar := habit<0.44
    var gnarled := habit>0.76
    var width := _f(0.081,0.121) if planar else _f(0.103,0.157)
    var length := _f(1.39,1.72) if gnarled else _f(1.63,2.04)
    var angle := hand*(_f(0.26,0.67) if planar else _f(-0.19,0.37))
    var yaw := _f(-0.46,0.48)
    var normal := Vector3(0,_f(-0.17,0.32),1).normalized().rotated(Vector3.UP,yaw)
    var stem := Vector3(sin(angle),cos(angle),_f(-0.17,0.17)).normalized()
    var total := rng.randi_range(10,14) if not tiny else 8
    var spine := _shoot(main-Vector3.UP*0.051,stem,normal,length,width,total,0,1.0,gnarled)
    metal.tip=spine[-1]
    metal.focus=spine[floori(total*0.57)]
    var fan := _f(0.74,1.09)
    var amount := rng.randi_range(9,13) if not tiny else 5
    var fork := 1.0 if rng.randf()<0.5 else -1.0
    for i in amount:
        if metal.positions.size()>=limit: break
        var fraction := (i+_f(0.21,0.78))/amount
        var k := clampi(roundi((0.07+0.78*fraction)*total),1,total-1)
        var side := fork if i%2==0 else -fork
        var across := normal.rotated(stem,_f(-0.22,0.22) if planar else _f(-0.85,0.85))
        var local := stem.rotated(across,side*(fan+_f(-0.19,0.09)))
        if not planar: local = local.rotated(normal,-side*0.21)
        var size := (0.41+0.56*sin(fraction*PI+0.51))*_f(0.61,1.0)
        if i==0 or (i==1 and not planar): size=_f(0.91,1.24)
        if local.y<0.15: local=(local+Vector3.UP*0.14).normalized()
        var r := width*_f(0.43,0.64)*(1.0-fraction*0.61)
        var parts := maxi(3,roundi(size*8.0))
        var t := float(k)/total
        var branch := _shoot(spine[k],local,across,length*0.52*size,r,parts,t,0.97,gnarled)
        if not tiny and i==0: metal.focus=branch[1].lerp(metal.focus,0.63)
        var twigs := mini(parts-1,2 if tiny else rng.randi_range(3,6))
        for j in twigs:
            if metal.positions.size()>=limit: break
            var start := clampi(roundi((j+0.78)*parts/(twigs+0.49)),1,parts-1)
            var twist := -side if j%2==0 else side
            var lean := local.rotated(across,twist*(fan+_f(-0.15,0.13)))
            var dir := (lean+across*_f(-0.37,0.37)).normalized()
            var span := length*size*_f(0.089,0.225)
            var radius := r*_f(0.28,0.67)
            if tiny:
                _bud(branch[start],radius*2.7,t+0.1,0.42)
            else:
                _shoot(branch[start],dir,across,span,radius,rng.randi_range(2,5),
                    lerpf(t,0.92,float(start)/parts),1,false)
    if not tiny:
        var back := stem.rotated(normal,-hand*_f(0.51,0.94))
        var axis := normal.rotated(Vector3.UP,hand*0.95)
        var root := spine[1]
        if habit<0.36: root=spine[3]
        var offshoot := _shoot(root,back,axis,length*_f(0.42,0.72),width*0.68,8,0.08,0.88,true)
        for k in range(2,7):
            var reach := back.rotated(axis,_f(0.54,0.88)*(1 if k%2 else -1))
            _shoot(offshoot[k],reach,axis,_f(0.18,0.51),width*0.33,4,k*0.07,0.94,true)
        _root(main,width*1.52)
    _fringe()

func _shoot(start: Vector3,heading: Vector3,normal: Vector3,length: float,radius: float,
        count: int,t0: float,t1: float,crooked: bool) -> PackedVector3Array:
    var path := PackedVector3Array([start])
    var sizes := PackedFloat32Array([radius])
    var angle := _f(0,TAU)
    var step := length/count
    var scale_v := 1.0 if crooked else 0.53
    var lean := _f(-0.39,0.39)
    var age := _f(0.37,0.79)
    var stop := rng.randi_range(1,count)
    for i in range(1,count+1):
        var t := float(i)/count
        var turn := 0.32*sin(angle+4.0*t)+lean*t
        if i>=stop: turn+=lean*0.95
        var dir := heading.rotated(normal,turn*scale_v+_f(-0.23,0.23))
        dir=(dir+normal*scale_v*_f(-0.24,0.24)).normalized()
        path.append(path[-1]+dir*step*_f(0.76,1.22))
        var r := radius*(1-0.77*t)*_f(0.83,1.16)
        sizes.append(r)
        var grade := lerpf(t0,t1,t)
        var size := maxf(r*_f(1.03,1.97),radius*0.59)
        if i==count: size=maxf(size,radius*_f(0.64,1.11))
        var grand := not tiny and (i==count or size>0.095) and rng.randf()<0.32
        _bud(path[i],size,grade,age*0.62,grand)
        if not tiny and r>0.031:
            var offset := dir.cross(normal)*r*_f(-0.88,0.87)
            _bud(path[i].lerp(path[i-1],0.47)+offset,r*_f(0.85,1.38),grade,age)
    metal.strand(path,sizes,normal,_f(0.54,0.92),_f(-1.72,1.35),5 if count<=5 else 8,age,t0,t1)
    fans.append([path,sizes,normal,t0,t1])
    return path

# Small lamellae advance in rows of flattened octahedra. Vary their
# density by shoot, so a clear patch can alternate with silver-fine tips.
func _fringe() -> void:
    var budget := 230 if tiny else rng.randi_range(755,1286)
    var plume := _f(0.6,1.21) if habit>0.45 else _f(1.0,1.49)
    var plane := _f(0.72,1.19)
    for data: Array in fans:
        var path: PackedVector3Array = data[0]
        var radii: PackedFloat32Array = data[1]
        var axis: Vector3 = data[2]
        var supply := _f(0.71,1.05)
        if rng.randf()<0.18: supply*=0.31
        var pitch := _f(-0.47,0.47)
        for i in range(1,path.size()):
            if budget<=0: return
            var f := float(i)/(path.size()-1)
            var grade := lerpf(data[3],data[4],f)
            var along := (path[i]-path[i-1]).normalized()
            var n := axis.rotated(along,pitch+_f(-0.14,0.14))
            var r := clampf(radii[i]*0.79+0.013,0.018,0.059)
            var spacing := 0.042 if not tiny else 0.066
            var count := clampi(ceili(path[i].distance_to(path[i-1])/spacing),1,4)
            for j in count:
                var start := path[i-1].lerp(path[i],(j+_f(0.1,0.9))/count)
                for flank: float in [-1,1]:
                    if rng.randf()>supply: continue
                    var extent := _f(0.84,1.51)*plume
                    var parts := clampi(roundi(extent*2.9),2,6)
                    var dir := along.rotated(n,flank*(plane+_f(-0.25,0.16))).normalized()
                    var b := dir.cross(n).normalized()
                    var c := dir.cross(b).normalized()
                    var p := start
                    for k in parts:
                        var rate := 1.0-0.44*k/parts
                        var step := r*_f(0.76,1.24)*rate
                        var mid := p+dir*step*0.67
                        p+=dir*step*1.16+b*r*_f(-0.22,0.22)
                        var lens := Basis(dir,b,c)
                        var size := Vector3(step*1.08,r*rate*_f(0.52,0.97),r*rate*_f(0.24,0.66))
                        if k==parts-1 and rng.randf()<0.26:
                            metal.bud(mid,lens,size*1.32,_f(0.16,0.39),grade,0.29)
                        else:
                            _flake(mid,lens,size,grade)
                        budget-=1

func _flake(p: Vector3,axes: Basis,r: Vector3,t: float) -> void:
    var a := axes.x*r.x
    var b := axes.y*r.y
    var c := axes.z*r.z
    var col := Color(_f(0.11,0.57),_f(0.81,1.0),t,0.)
    for s: float in [-1,1]:
        var tip := p+c*s
        metal.triangle(tip,p+a,p+b,c*s,col)
        metal.triangle(tip,p+b,p-a,c*s,col)
        metal.triangle(tip,p-a,p-b,c*s,col)
        metal.triangle(tip,p-b,p+a,c*s,col)

func wire() -> void:
    metal.hinge=main.y+0.19
    var count := rng.randi_range(3,6)
    var angle := hand*_f(0.10,0.59)
    for j in count:
        var foot := main if j<2 else bed.foot(_f(-0.46,0.45),_f(-0.18,0.13))
        var size := _f(1.52,1.91) if j==0 else _f(0.78,1.55)
        var radius := _f(0.083,0.124) if j==0 else _f(0.032,0.071)
        var dir := angle if j==0 else _f(-0.86,0.83)
        if j==1: dir=-hand*_f(0.33,0.76)
        var normal := Vector3(_f(-0.41,0.44),_f(-0.29,0.41),1).normalized()
        var path := _coil(foot-Vector3.UP*0.032,Vector3(sin(dir),cos(dir),_f(-0.13,0.13)).normalized(),
            normal,size,radius,rng.randi_range(35,47),hand if j%2==0 else -hand,0)
        if j==0:
            metal.tip=path[-1]
            metal.focus=path[floori(path.size()*0.49)]
        for k in rng.randi_range(1,3):
            var idx := rng.randi_range(5,path.size()-10)
            var side := hand if k%2 else -hand
            var heading := (path[idx+1]-path[idx-1]).normalized().rotated(normal,side*_f(0.42,1.03))
            var child := _coil(path[idx],heading,normal.rotated(heading,_f(-0.9,0.9)),
                _f(0.34,0.78),radius*_f(0.24,0.56),22,side,0.41)
            _bud(child[-1],radius*_f(0.5,1.03),1,0.24)
        _root(foot,radius*1.71)
    _filaments()

# Occasionally a finer strand peels from the flattened side of a wire
# and curls away from the core. Tiny octahedra line their common root.
func _filaments() -> void:
    var close := habit>0.63
    for data: Array in fans:
        var path: PackedVector3Array = data[0]
        var sizes: PackedFloat32Array = data[1]
        var axis: Vector3 = data[2]
        var count := rng.randi_range(1,2) if habit<0.44 else rng.randi_range(2,4)
        for i in count:
            var n := rng.randi_range(6,13)
            var start := rng.randi_range(1,path.size()-n-2)
            var side := 1. if i%2 else -1.
            var angle := _f(0.,TAU)
            var turn := _f(1.71,4.84)
            var span := _f(0.076,0.216) if close else _f(0.038,0.112)
            var radius := clampf(sizes[start]*_f(0.23,0.48),0.011,0.031)
            var positions := PackedVector3Array([path[start]])
            var radii := PackedFloat32Array([radius])
            var t0 := float(start)/path.size()
            var t1 := float(start+n)/path.size()
            for j in range(1,n+1):
                var k := j+start
                var t := float(j)/n
                var along := (path[k+1]-path[k-1]).normalized()
                var tangent := along.cross(axis).normalized().rotated(along,angle+side*turn*t)
                var reach := span*(1.-cos(PI*(1.61 if close else 2.)*t))*0.5
                var p := path[k]+tangent*reach
                var width := radius*(1.-0.61*t)
                positions.append(p)
                radii.append(width)
                if j==n or rng.randf()<0.18+0.52*habit:
                    _bud(p,width*_f(1.38,2.68),lerpf(t0,t1,t),0.37)
                if j==1 or (t<0.61 and habit>0.36):
                    _bud(path[k],maxf(width*1.19,sizes[k]*_f(0.93,1.66)),lerpf(t0,t1,t),0.31)
            metal.strand(positions,radii,axis,0.57,turn,7,0.43,t0,t1)

func _coil(p: Vector3,dir: Vector3,n: Vector3,length: float,r: float,steps: int,
        sign_v: float,t0: float) -> PackedVector3Array:
    var path := PackedVector3Array([p])
    var sizes := PackedFloat32Array([r])
    var bend := _f(0.38,1.03)
    var phase := _f(-1.47,1.49)
    var curl := _f(2.64,7.51)
    var turn := _f(0.34,0.72)
    var twist := _f(-4.15,3.98)
    var split := _f(0.34,0.76)
    for i in range(1,steps+1):
        var t := float(i)/steps
        var theta := bend*sin(t*8.3+phase)+0.21*sin(17.5*t+phase)
        theta+=sign_v*(0.54*smoothstep(split,split+0.09,t)+curl*pow(maxf(0,(t-turn)/(1.-turn)),1.64))
        var axis := dir.rotated(n,theta)
        var jump := 0.57*sin(7.6*t+phase)+0.1*cos(18.9*t)
        var local := (axis+n*jump).normalized()
        var gain := (1.45-0.93*t)*_f(0.85,1.16)
        path.append(path[-1]+length*gain*local/steps*1.47)
        sizes.append(r*(1.0-0.72*t)*(1.0+0.24*cos(t*18.7+phase))*_f(0.87,1.14))
    metal.strand(path,sizes,n,_f(0.38,0.81),twist,11 if r>0.04 else 7,_f(0.38,0.73),t0,1)
    if t0==0: fans.append([path,sizes,n])
    _bud(path[-1],r*0.63,1,0.17)
    for k in maxi(1,steps/8):
        var j := rng.randi_range(3,steps-2)
        _bud(path[j],sizes[j]*_f(1.3,1.97),lerpf(t0,1.0,float(j)/steps),0.42)
    return path

func _root(p: Vector3,r: float) -> void:
    bed.shade(p,r*1.42)
    metal.crystal(p+Vector3.UP*r*0.2,lattice,Vector3(r*1.19,r*1.24,r),_f(1.41,2.21),0.03)
    for i in rng.randi_range(5,9):
        var q := p+Vector3(_f(-0.89,0.91),_f(-0.19,0.91),_f(-0.53,0.68))*r
        _bud(q,r*_f(0.44,0.92),0.12,0.78)

# A point of attachment in the joint, with a much larger, rotated
# terminal. Successive {111} faces inherit the same crystal lattice.
func crystals(twin: bool) -> void:
    var axis := Vector3(hand*_f(0.11,0.61),1,_f(-0.3,0.19)).normalized()
    var side := Vector3(1,-axis.x/axis.y,0).normalized()
    var chief := main+axis*_f(0.62,0.91)
    var scale_v := _f(0.46,0.64)
    var base := main.lerp(chief,0.33)
    var degree := _f(1.22,1.98)
    var shape := Vector3(_f(0.87,1.03),_f(0.95,1.14),_f(0.74,0.98))*scale_v
    metal.crystal(base,lattice,shape*0.87,degree,0.26,1)
    if twin:
        # A spinel-law intergrowth is reflected *through* one octahedral
        # plane. Keep that cross section common, including at the notch.
        var normal := Vector3(1,1,1).normalized()
        var tang := Vector3(-2,1,1).normalized()
        var local := Basis(normal,tang,normal.cross(tang))
        var joint := (side+Vector3.BACK*_f(-0.27,0.26)).normalized()
        var along := axis.slide(joint).normalized().rotated(joint,_f(-0.29,0.37))
        var wings := Basis(joint,along,joint.cross(along))
        var plane := wings*local.transposed()
        var stretch := _f(0.86,1.16)
        var lens := wings.scaled_local(Vector3(stretch,_f(1.02,1.29),_f(0.78,1.04)))*wings.transposed()
        var r := Vector3.ONE*scale_v*1.17
        var degree_v := _f(1.06,1.46)
        var join := _f(0.274,0.674)
        metal.crystal(chief,lens*plane,r,degree_v,0.72,rng.randi_range(1,3),join)
        lattice=plane
        if habit<0.56:
            var seat := chief-along*scale_v*0.24+joint*hand*scale_v*0.74
            metal.crystal(seat,plane,r*_f(0.32,0.59),1.25,0.47,1)
        metal.tip=chief+along*r.y*0.89-joint*hand*scale_v*0.68
        metal.focus=chief+along*r.y*0.27
    else:
        metal.crystal(chief,lattice,shape,degree,0.68,rng.randi_range(1,4))
        var high := chief+axis*shape.y*0.74+side*hand*shape.x*0.17
        var cap := shape*_f(0.54,0.91)
        if habit<0.7:
            metal.crystal(high,lattice,cap,degree-0.09,0.91,rng.randi_range(1,3))
        metal.focus=chief
        metal.tip=high
    for i in rng.randi_range(7,13):
        var v := _f(-0.78,0.78)
        var p := bed.foot(v,_f(-0.35,0.21))
        var dir := (axis+side*v+Vector3.BACK*_f(-0.12,0.6)).normalized()
        var k := _f(0.23,0.59)*(1.0-0.43*absf(v))
        var r := scale_v*k
        var axes := lattice*Basis.from_euler(Vector3(_f(-0.26,0.24),_f(-0.15,0.12),_f(-0.29,0.31)))
        metal.crystal(p+dir*r*0.46,axes,Vector3(r,r*_f(1.07,1.36),r),degree,0.21,rng.randi_range(0,1))
        if i%2==0:
            metal.crystal(p+dir*r*1.19,axes,Vector3.ONE*r*0.76,degree,0.38,1)
        bed.shade(p,r*1.24)
    _root(main,scale_v*0.52)

# Hopper growth. Each corner has its own {111} truncation. All three
# adjoining terrace rims meet the same small triangular face.
func skeleton() -> void:
    metal.hinge=main.y-0.075
    var frame := Basis.from_euler(Vector3(_f(0.18,0.61),_f(-0.56,0.49),_f(0.27,0.82)*hand))
    var size := Vector3(_f(0.44,0.63),_f(0.49,0.66),_f(0.37,0.51))
    var lens := frame.scaled_local(size)
    var trunc := PackedFloat32Array()
    var low := Vector3.UP*8
    var top := -low
    var scale_v := _f(0.22,0.58)
    for i in 8:
        var c := Vector3(1 if i&1 else -1,1 if i&2 else -1,1 if i&4 else -1)
        trunc.append(scale_v*_f(0.46,1.28))
        for axis: Vector3 in Ore.AXES:
            var p := lens*(c-c*axis*trunc[i])
            if p.y<low.y: low=p
            if p.y>top.y: top=p
    var center := main-low-Vector3.UP*0.105
    lattice=frame
    metal.focus=center+frame*(size*Vector3(0,1,1))
    metal.tip=center+top
    _hopper(center,lens,frame,trunc,_f(0.38,0.53))
    # A short, rotated companion hopper can overgrow one lower corner.
    if habit>0.69:
        var side := Vector3(-hand*0.97,-0.23,0.98)
        var seat := center+lens*side
        var turn := frame*Basis.from_euler(Vector3(_f(-0.35,0.34),0.29*hand,_f(-0.45,0.57)))
        _hopper(seat,turn.scaled_local(size*_f(0.32,0.57)),turn,trunc,0.47,true)
    var foot_size := _f(0.21,0.32)
    _root(main,foot_size)
    for i in rng.randi_range(3,6):
        var seat := main+Vector3(_f(-0.78,0.85),_f(0.16,0.72),_f(-0.85,0.91))*foot_size
        metal.crystal(seat,lattice,Vector3.ONE*foot_size*_f(0.48,1.06),_f(1.37,2.52),0.17,2)

func _hopper(center: Vector3,lens: Basis,frame: Basis,trunc: PackedFloat32Array,
        core: float,child := false) -> void:
    var crust := rng.randi_range(0,7)
    var flank := crust ^ (1<<rng.randi_range(0,2))
    for i in 8:
        var c := Vector3(1 if i&1 else -1,1 if i&2 else -1,1 if i&4 else -1)
        var points := PackedVector3Array()
        for axis: Vector3 in Ore.AXES: points.append(lens*(c-c*axis*trunc[i]))
        var facing := frame*c
        metal.triangle(center+points[0],center+points[1],center+points[2],facing,
            Color(_f(0.18,0.58),1,0.92,0),Vector2(0,Ore.Finish.FACET))
        metal.triangle(center+points[0]*core,center+points[1]*core,center+points[2]*core,-facing,
            Color(0.8,0.46,0.35,0),Vector2(0,Ore.Finish.FACET))
        if not child and (i==crust or (i==flank and rng.randf()<0.64)):
            var root := center+(points[0]+points[1]+points[2])/3.
            var size := _f(0.086,0.201)
            var turn := frame*Basis.from_euler(Vector3(_f(-0.19,0.19),0.07,_f(-0.14,0.19)))
            metal.crystal(root,turn,Vector3.ONE*size,_f(1.51,2.31),0.88,1)
            for k in rng.randi_range(5,9):
                var p := points[k%3].lerp(points[(k+1)%3],_f(0.12,0.92))
                _bud(center+p,size*_f(0.27,0.62),0.91,0.55)
    for i in 6:
        var n: Vector3 = Ore.AXES[i%3]*(1 if i<3 else -1)
        var a := Vector3(n.z,n.x,n.y)
        var b := n.cross(a)
        var corners := PackedVector3Array([a+b,b-a,-a-b,a-b])
        var octagon := PackedVector3Array()
        for j in 4:
            var c := n+corners[j]
            var code := int(c.x>0)+2*int(c.y>0)+4*int(c.z>0)
            octagon.append(corners[j].lerp(corners[j-1],trunc[code]*0.5))
            octagon.append(corners[j].lerp(corners[(j+1)%4],trunc[code]*0.5))
        var d := a*_f(-0.134,0.127)+b*_f(-0.147,0.139)
        var depth := _f(0.60,0.78)
        var aperture := _f(0.276,minf(0.526,depth-0.17))
        var count := rng.randi_range(3,6) if not child else 3
        var h := 0.
        var row := PackedVector3Array()
        var ns := PackedVector3Array()
        for j in 2*count+2:
            var before := h
            var last := j==2*count+1
            if j%2==1: h=minf(1.,(ceilf(j*0.5)+(_f(-0.29,0.23) if j<2*count-1 else 0.))/count)
            var outer := j==0
            var q := core if last else lerpf(1.,aperture,h)
            var z := core if last else lerpf(1.,depth,before)
            var old := row
            row=PackedVector3Array()
            ns=PackedVector3Array()
            var face := frame*n
            for v in octagon:
                row.append(center+lens*(n*z+v*q+(Vector3.ZERO if last else d*h)))
                var norm := face if j%2==1 else -(frame*v).normalized()
                ns.append(-face if last else norm)
            if outer: continue
            var col := Color(_f(0.18,0.64),1.0-0.39*h,0.89-0.48*h,0)
            metal.band(old,row,ns,ns,col,Ore.Finish.FACET,0.99,0.24,0.53)
        if child: continue
        if rng.randf()>0.44: continue
        var side := 1 if rng.randf()<0.5 else -1
        var size := _f(0.052,0.139)
        var origin := _f(-0.16,0.16)
        for j in rng.randi_range(2,6):
            var v := a*clampf(origin+j*0.047,-0.24,0.24)+b*side
            _bud(center+lens*(n+v),size*_f(0.32,1.04),0.76,0.32,j==0)

func seam() -> void:
    # Copper leaks out along the same crack as the green alteration halo.
    var side := 1.0 if rng.randf()<0.5 else -1.0
    var count := rng.randi_range(2,5)
    for j in count:
        var dx := (-0.65+1.3*(j+0.5)/count)*bed.width*side
        var dz := _f(-0.08,0.09)
        var p := Vector3.ZERO
        var reach := bed.width*_f(0.18,0.48)
        var size := _f(0.042,0.083)
        for i in 12:
            var x := dx+reach*(i/11.0-0.5)
            var z := bed.strike*x+0.045*sin(8.7*x+bed.phase)+dz
            var aim := bed.frame*Vector3(x,0,z)
            var q := bed.pin(Vector2(aim.x,aim.z))
            if not q.is_finite(): break
            var r := size*_f(0.45,1.13)
            if i>0 and p.distance_to(q)<0.18:
                var strand_axis := (q-p).normalized()
                if absf(strand_axis.dot(Vector3.UP))<0.96:
                    var line := PackedVector3Array([p,p.lerp(q,0.5)+Vector3.UP*r*_f(-0.52,0.13),q])
                    metal.strand(line,PackedFloat32Array([r*0.36,r*0.41,r*0.3]),Vector3.UP,
                        0.73,0.34,6,0.74,0,0.02)
            p=q
            if rng.randf()<0.73:
                metal.bud(p,lattice,Vector3(r*1.61,r*_f(0.52,1.22),r),_f(0.12,0.43),0.05,0.72)
        side=-side
