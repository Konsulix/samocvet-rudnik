## Bands are sampled in coordinates carried through the solid, even on a
## fresh chip. The outside and the sawn face use the same growth history.
extends RefCounted

const Surface := preload("res://scripts/astra/malachite_surface.gd")
const Bed := preload("res://scripts/astra/malachite_bed.gd")
enum Habit { CRUST, COLUMN, LAP, ORB, PSEUDO, CUP, BORE }

var shell := Surface.new()
var bed: Bed
var rng := RandomNumberGenerator.new()
var grit := FastNoiseLite.new()
var hand: float
var injury: float
var focus := Vector3.ZERO
var rim := Vector3.ZERO

func _init(sd: int, host: Bed, severity: float) -> void:
    bed=host
    injury=severity
    rng.seed=sd ^ 0x41b60d97
    hand=-1.0 if rng.randf()<0.5 else 1.0
    grit.seed=rng.randi()
    grit.frequency=4.7
    grit.fractal_octaves=3

func f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func base(x: float,z: float) -> Vector3:
    if bed==null: return Vector3(x,0,z)
    var p := bed.pin(Vector2(x,z))
    if not p.is_finite(): p=bed.pin(Vector2(x,z)*0.82)
    if not p.is_finite(): p=Vector3(x,bed.level(x,z),z)
    return p

# A smoothly bowed shell over a radial fan of fibres. Remove a cap with
# an inclined fracture plane for damaged or naturally open nodules.
func nodule(center: Vector3, size: Vector3, sides: int, finish: float, mode := Habit.CRUST,
        strike := 0.0, frame := Basis.IDENTITY) -> void:
    var bias := f(0.06,0.94)
    var salt := rng.randf()
    var rate := f(0.71,1.53)
    var phase := f(0,TAU)
    var lumps := f(0.029,0.092) if mode!=Habit.ORB else f(0.013,0.043)
    var lean := f(-0.15,0.15)
    var section := (frame.transposed()*Vector3(hand*f(0.21,0.78),f(0.22,0.74),f(0.62,0.96))).normalized()
    var chip := (frame.transposed()*Vector3(-hand*0.74,-0.01,0.69)).normalized()
    var stacks := maxi(5,roundi(sides*0.54))
    var previous := PackedInt32Array()
    for j in stacks+1:
        var t := PI*(float(j)/stacks-0.5)
        var r := cos(t)
        var y := sin(t)
        var ring := PackedInt32Array()
        for i in (1 if j==0 or j==stacks else sides):
            var a := TAU*i/sides
            var q := Vector3(cos(a)*r,y,sin(a)*r)
            var swells := sin(4.0*a+phase+y*rate)*r*r+0.51*sin(7.0*a-1.46*y+phase)*r
            var noise := grit.get_noise_3dv(q+Vector3.ONE*bias)
            q *= 1.0+lumps*(0.46*swells+noise)
            q.x+=lean*y*0.31
            var damage := 0.0
            if strike>0.0:
                var depth := q.dot(section)-1.0+strike*0.49
                if depth>0.0:
                    q-=section*(depth+0.029*noise)
                    damage=smoothstep(0.0,0.036,depth)
                depth=q.dot(chip)-1.08+0.34*strike
                if depth>0.0:
                    q-=chip*(depth+0.043*noise)
                    damage=maxf(damage,smoothstep(0.0,0.037,depth))
            var p := center+frame*(q*size)
            var coat := finish*(1.0-0.78*damage)
            ring.append(shell.vertex(p,Color(bias,coat,damage,salt),q,mode))
        shell.bridge(previous,ring)
        previous=ring
    shell.seal()

# Secondary growth breaks up the line where a large kidney joins its
# neighbours. Smaller buds start inside the shoulder of their parent.
func kidney(p: Vector3, radius: float, height: float, sides: int, buds: int, strike := 0.0) -> void:
    var size := Vector3(radius*f(0.91,1.14),radius*height,radius*f(0.85,1.09))
    var center := p+Vector3.UP*size.y*f(0.05,0.28)
    nodule(center,size,sides,f(0.16,0.57),Habit.CRUST,strike)
    var phase := f(0,TAU)
    for i in buds:
        var a := phase+f(-0.16,0.16)+i*2.39996
        var y := f(-0.19,0.78)
        var r := radius*f(0.108,0.455)
        var v := Vector3(cos(a)*sqrt(1.0-y*y),y,sin(a)*sqrt(1.0-y*y))
        var child := center+v*size*f(0.87,1.0)
        nodule(child,Vector3(r,r*f(0.83,1.35),r),clampi(roundi(sides*0.49),8,16),f(0.09,0.51))

func carpet(radius: float, count: int, front: float, spread: float) -> void:
    var shift := f(-0.15,0.15)
    for j in count:
        var x := f(-spread,spread)
        var z := front+shift*x+f(-0.27,0.19)
        var y := f(0.0,0.065)
        var r := radius*f(0.34,1.04)*(1.0-0.33*absf(x))
        var p := base(x,z)+Vector3.UP*y
        kidney(p,r,f(0.64,1.34),12 if r<0.09 else 16,rng.randi_range(0,3))

func crust() -> void:
    var w := f(0.345,0.51)
    var h := f(1.22,1.67)
    var middle := base(-hand*f(0.11,0.34),f(-0.29,-0.13))
    var lift := f(0.17,0.31)
    kidney(middle+Vector3.UP*lift,w,h,34,11,injury)
    focus=middle+Vector3(0,lift+0.57*w*h,0.76*w)
    var step := f(0.68,1.06)
    for j in 7:
        var a := 0.42+TAU*j/7.0+f(-0.32,0.32)
        var x := hand*(cos(a)*0.52-0.046)
        var z := sin(a)*0.34-0.064
        var r := f(0.20,0.365)
        var high := maxf(-x*hand,0.0)*0.17+maxf(-z,0.0)*0.15
        kidney(base(x,z)+Vector3.UP*(high+0.046),r,f(0.79,1.28)*step,24,rng.randi_range(4,8),injury*f(0.39,1.0))
    carpet(0.164,16,0.288,0.78)

func orb() -> void:
    var r := f(0.62,0.79)
    var center := Vector3(-hand*f(0.0,0.12),r*0.78,-0.07)
    var rot := Basis(Vector3.BACK,f(-0.69,0.69))*Basis(Vector3.RIGHT,f(-0.31,0.43))
    nodule(center,Vector3(r,r*f(0.88,1.09),r*f(0.79,0.96)),76,f(0.73,0.99),Habit.ORB,injury,rot)
    focus=center+Vector3(0,0,r*0.9)
    for j in 9:
        var a := j*TAU/9.0
        var p := base(cos(a)*r*0.77,sin(a)*r*0.61-0.07)
        kidney(p,f(0.083,0.209),f(0.78,1.46),15,rng.randi_range(1,4))

# Section through fused globules. The contour follows the outer arcs of
# several growth centres. Leave the rough, dark back and roll the sawn lip.
func slab(center: Vector3, size: Vector3, frame: Basis, mirror := 1.0) -> void:
    const STEPS := 152
    var phase := f(0,TAU)
    var bias := f(0.21,0.76)
    var salt := rng.randf()
    var lobes := PackedVector3Array()
    for j in rng.randi_range(5,10):
        var a := j*2.399963+phase
        var r := f(0.19,0.53)
        var c := Vector2.from_angle(a)*(f(0.93,1.12)-r)
        lobes.append(Vector3(c.x,c.y,r))
    var scars := PackedVector3Array()
    for j in 6:
        var a := f(-2.87,-0.16) if j==0 else f(-PI,PI)
        var scale_v := [1.0,0.84,0.61,0.45,0.42,0.31][j] as float
        scars.append(Vector3(a,0.047+injury*f(0.131,0.39),scale_v*(f(0.013,0.062)+injury*0.41)))
    var contour := PackedVector3Array()
    for i in STEPS:
        var a := TAU*i/STEPS
        var axis := Vector2(cos(a),-sin(a))
        var rad := 0.83+0.045*sin(a*5+phase)+0.06*cos(a*3+phase)
        for lobe in lobes:
            var u := Vector2(lobe.x,lobe.y)
            var along := axis.dot(u)
            var discriminant := lobe.z*lobe.z-u.length_squared()+along*along
            if discriminant>0: rad=maxf(rad,along+sqrt(discriminant))
        rad+=0.041*sin(a*2.0+phase)+0.029*sin(a*9.0+phase)+f(-0.015,0.015)
        var lost := 0.0
        for scar in scars:
            var t := absf(angle_difference(a,scar.x))/scar.y
            lost=maxf(lost,scar.z*maxf(0.0,1.0-t)*f(0.76,1.17))
        contour.append(Vector3(axis.x*rad,axis.y*rad,lost))
    var previous := PackedInt32Array()
    for j in 20:
        var ring := PackedInt32Array()
        var phi := minf(1.0,float(j)/15.0)*PI*0.68
        var radial := sin(phi)
        var depth := -cos(phi)
        if j>=15:
            radial=[0.842,0.834,0.817,0.788,0.0][j-15]
            depth=[0.538,0.586,0.606,0.606,0.606][j-15]
        for i in (1 if j==0 or j==19 else STEPS):
            var point := contour[i]
            var xy := Vector2(point.x,point.y)
            var cut := smoothstep(0.004,0.14,point.z)
            var w := 1.0-smoothstep(13.0,17.0,j)
            var q := Vector3(xy.x*radial,xy.y*radial,depth)
            var noise := grit.get_noise_3dv(q+Vector3.ONE*bias)
            var recess := point.z*smoothstep(7.0,17.0,j)
            q.x*=1.0+noise*w*0.096-recess
            q.y*=1.0+noise*w*0.096-recess
            q.z+=w*(noise*0.117-1.17*recess)
            var p := center+frame*(q*size)
            var buff := smoothstep(14.2,17.0,j)
            var chip := cut*smoothstep(8.0,13.0,j)*(1.0-buff)
            var tone := Color(bias,0.115+0.87*buff,chip,salt)
            q.x*=mirror
            ring.append(shell.vertex(p,tone,q,Habit.LAP))
            if j==17 and i==int(0.878*STEPS): rim=p
        shell.bridge(previous,ring)
        previous=ring
    shell.seal()
    focus=center+frame.z*size.z*0.606

func sawn() -> void:
    var w := f(0.96,1.22)
    var h := f(0.83,1.15)
    var turn := Basis(Vector3.UP,f(-0.26,0.26))*Basis(Vector3.RIGHT,f(-0.42,-0.19))*Basis(Vector3.BACK,f(-0.47,0.47))
    var center := Vector3(-hand*f(0.0,0.12),h*0.65,-0.084)
    slab(center,Vector3(w,h,f(0.33,0.57)),turn)
    carpet(f(0.11,0.229),rng.randi_range(9,14),0.20,0.77)
