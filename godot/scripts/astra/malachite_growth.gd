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
        strike := 0.0, frame := Basis.IDENTITY) -> Vector3:
    var bias := f(0.06,0.94)
    var salt := rng.randf()
    var rate := f(0.71,1.53)
    var phase := f(0,TAU)
    var lumps := f(0.029,0.092) if mode!=Habit.ORB else f(0.013,0.043)
    var lean := f(-0.15,0.15)
    var section := (frame.transposed()*Vector3(hand*f(0.44,0.94),f(0.48,0.91),f(0.48,0.79))).normalized()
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
                var depth := q.dot(section)-1.0+strike*0.56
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
    return section

# Secondary growth breaks up the line where a large kidney joins its
# neighbours. Smaller buds start inside the shoulder of their parent.
func kidney(p: Vector3, radius: float, height: float, sides: int, buds: int, strike := 0.0) -> void:
    var size := Vector3(radius*f(0.91,1.14),radius*height,radius*f(0.85,1.09))
    var center := p+Vector3.UP*size.y*f(0.05,0.28)
    var section := nodule(center,size,sides,f(0.16,0.57),Habit.CRUST,strike)
    var phase := f(0,TAU)
    for i in buds:
        var a := phase+f(-0.16,0.16)+i*2.39996
        var y := f(-0.19,0.78)
        var r := radius*f(0.108,0.455)
        var v := Vector3(cos(a)*sqrt(1.0-y*y),y,sin(a)*sqrt(1.0-y*y))
        v*=f(0.852,0.958)
        # Keep each bud rooted in the remaining shoulder even when a
        # fracture takes away the original support.
        var cut := maxf(0.0,v.dot(section)-0.954+0.56*strike)
        var chip := Vector3(-hand*0.74,-0.01,0.69).normalized()
        v-=section*cut
        v-=chip*maxf(0.0,v.dot(chip)-1.021+0.34*strike)
        var child := center+v*size
        nodule(child,Vector3(r,r*f(0.83,1.35),r),clampi(roundi(sides*0.53),9,20),
                f(0.09,0.51),Habit.CRUST,minf(1.0,cut*5.0))

func carpet(radius: float, count: int, front: float, spread: float) -> void:
    var shift := f(-0.15,0.15)
    for j in count:
        var x := f(-spread,spread)
        var z := front+shift*x+f(-0.27,0.19)
        var y := f(0.0,0.065)
        var r := radius*f(0.34,1.04)*(1.0-0.33*absf(x))
        var p := base(x,z)+Vector3.UP*minf(0.26*r,y)
        kidney(p,r,f(0.64,1.34),12 if r<0.09 else 16,rng.randi_range(0,3))

func crust() -> void:
    var w := f(0.345,0.51)
    var h := f(1.22,1.67)
    var middle := base(-hand*f(0.11,0.34),f(-0.29,-0.13))
    var lift := minf(f(0.17,0.31),w*h*0.63)
    kidney(middle+Vector3.UP*lift,w,h,46,11,injury)
    focus=middle+Vector3(0,lift+0.57*w*h,0.76*w)
    var step := f(0.68,1.06)
    for j in 7:
        var a := 0.42+TAU*j/7.0+f(-0.32,0.32)
        var x := hand*(cos(a)*0.52-0.046)
        var z := sin(a)*0.34-0.064
        var r := f(0.20,0.365)
        var high := maxf(-x*hand,0.0)*0.17+maxf(-z,0.0)*0.15
        kidney(base(x,z)+Vector3.UP*minf(high+0.046,r*0.32),r,f(0.79,1.28)*step,29,rng.randi_range(4,8),injury*f(0.39,1.0))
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
        var a := f(-2.64,-0.49) if j==0 else f(-PI,PI)
        var scale_v := [1.0,0.84,0.61,0.45,0.42,0.31][j] as float
        scars.append(Vector3(a,0.065+injury*f(0.22,0.52),scale_v*(f(0.013,0.062)+injury*0.51)))
    var radii := PackedFloat32Array()
    var losses := PackedFloat32Array()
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
            lost=maxf(lost,scar.z*clampf(1.17-t,0,1.0)*f(0.76,1.09))
        radii.append(rad)
        losses.append(lost)
    # At a tangent a projecting lobe can disappear in a single sample.
    # Roll its shoulder into the next one before cutting the sharp chips.
    var contour := PackedVector3Array()
    for i in STEPS:
        var r := radii[i]
        var left := radii[(i+STEPS-1)%STEPS]
        var right := radii[(i+1)%STEPS]
        var weight := 0.095+0.192*smoothstep(0.026,0.107,maxf(absf(r-left),absf(r-right)))
        var radial := r+weight*(left+right-2.0*r)
        var v := Vector2.from_angle(-TAU*i/STEPS)*radial
        contour.append(Vector3(v.x,v.y,losses[i]))
    var previous := PackedInt32Array()
    for j in 23:
        var ring := PackedInt32Array()
        var phi := minf(1.0,float(j)/15.0)*PI*0.68
        var radial := sin(phi)
        var depth := -cos(phi)
        if j>=15:
            radial=[0.842,0.834,0.817,0.788,0.734,0.642,0.48,0.0][j-15]
            depth=[0.538,0.586,0.606,0.606,0.606,0.606,0.606,0.606][j-15]
        for i in (1 if j==0 or j==22 else STEPS):
            var point := contour[i]
            var xy := Vector2(point.x,point.y)
            var cut := smoothstep(0.004,0.14,point.z)
            var w := 1.0-smoothstep(13.0,17.0,j)
            var q := Vector3(xy.x*radial,xy.y*radial,depth)
            var noise := grit.get_noise_3dv(q+Vector3.ONE*bias)
            # A missing crescent through the thickness, then a short
            # rough ramp up to the sound part of the waxed face.
            var recess := point.z*(0.66+0.34*smoothstep(4.0,15.0,j))
            q.x*=1.0+noise*w*0.079-recess
            q.y*=1.0+noise*w*0.079-recess
            var wound := smoothstep(8.0,15.0,j)*(1.0-smoothstep(16.0,20.0,j))
            q.z+=w*noise*0.11-(0.60+0.42*noise)*wound*recess
            var p := center+frame*(q*size)
            var chip := cut*smoothstep(2.0,9.0,j)*(1.0-smoothstep(16.0,20.0,j))
            var buff := smoothstep(14.2,17.0,j)*(1.0-0.93*chip)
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

# A succession of outward and inward rings closes around either a rounded
# cap or the inside of a broken conduit. No transparent hole in the cap.
func _stalagmite(foot: Vector3, axis: Vector3, height: float, radius: float, sides: int,
        bore: bool, shock: float) -> Vector3:
    var phase := f(0,TAU)
    var bias := f(0.13,0.82)
    var salt := rng.randf()
    var vector := Basis(Quaternion(Vector3.UP,axis.normalized()))
    var curve := f(-0.49,0.49)
    var wind := f(-0.21,0.31)
    var flutes := rng.randi_range(4,8)
    var bulb := f(0.76,1.19)
    var taper := f(0.19,0.49)
    var broken := shock>0.24 or (not bore and salt<0.24)
    var aspect := f(0.78,1.09)
    var course := maxi(11,roundi(height/radius*4.4))
    course=mini(37,course)
    # The cap and lip become shallower as a fracture cuts down the side.
    height*=1.0-shock*f(0.21,0.46)
    var taper_end := 1.0-taper
    var lip := f(-0.54,0.32)
    var tip := foot
    var score := -INF
    var previous := PackedInt32Array()
    var closure := PackedVector2Array()
    if bore:
        closure=PackedVector2Array([Vector2(1.0,0.09),Vector2(0.94,0.132),Vector2(0.69,0.16),
                Vector2(0.595,0.10),Vector2(0.56,-0.05),Vector2(0.47,-0.67),
                Vector2(0.34,-1.23),Vector2(0.16,-1.47),Vector2(0.0,-1.53)])
    elif broken:
        closure=PackedVector2Array([Vector2(0.98,0.08),Vector2(0.89,0.12),Vector2(0.62,0.13),
                Vector2(0.25,0.11),Vector2(0.0,0.17)])
    else:
        for i in 8:
            var a := PI*0.5*(i+1)/8.0
            closure.append(Vector2(cos(a),sin(a)*0.81))
    for j in course+1+closure.size():
        var ring := PackedInt32Array()
        var t := clampf((j-1.0)/(course-1),0.0,1.0)
        var collar := maxf(0.0,1.0-2.8*t)
        var spread := (1.0-0.7*taper*t if bore else 1.0-taper*t)
        var rise := height*t-radius*0.34*(1.0-t)
        var edge := j-course
        var cap := Vector2(1.0,0)
        if edge>0:
            cap=closure[edge-1]
            rise+=cap.y*radius*taper_end
        var crown := smoothstep(0.56,0.98,t)
        var profile := spread*(1.0+collar*0.41)*(1.0+0.078*sin(14.5*t+phase)+0.029*cos(31.3*t))
        profile*=1.0+(0.36 if bore else bulb-1.0)*crown
        var pole := j==0 or edge==closure.size()
        if j==0: rise-=radius*0.11
        for i in (1 if pole else sides):
            var a := TAU*i/sides
            var wave := sin(flutes*a+phase+t*1.35)
            var twist := 0.26*sin(3.0*a-t+phase)+0.18*cos(9.0*a+t)
            var flute := 1.0+0.091*wave+0.29*twist
            var radial := 0.0 if pole else profile*flute*cap.x
            var q := Vector3(cos(a)*radial,t,sin(a)*radial)
            var noise := grit.get_noise_3dv(Vector3(q.x,2.4*t+salt,q.z))
            q.x*=1.0+0.083*noise
            q.z*=1.0+0.083*noise
            var chip := smoothstep(0.0,0.62,shock)*smoothstep(0.52,0.92,t)
            var hit := pow(maxf(0.0,sin(a+0.59*hand)),5.0)
            var lost := shock*hit*minf(1.0,cap.x*1.9)
            var y := rise+radius*(q.x*lip-q.z*(0.62 if bore else 0.24)+twist*cap.x*0.47-1.16*lost)*crown
            y+=noise*radius*(0.068+0.23*chip)
            q.y=y/height
            var shift := Vector3(curve*sin(3.77*t),0,wind*sin(t*4.51))*radius
            var position := foot+vector*(Vector3(q.x*radius,y,q.z*radius*aspect)+shift)
            var finish := 0.24+0.32*salt+0.12*crown
            var fresh := chip*hit*0.87
            if edge>0 and (broken or bore):
                finish=0.63 if edge<5 else 0.11
                fresh=(0.26+0.54*chip) if edge<5 else 0.0
            if bore and edge>3: bias=clampf(bias,0.0,0.29)
            ring.append(shell.vertex(position,Color(bias,finish,fresh,salt),q,Habit.BORE if bore else Habit.COLUMN))
            var value := position.y+position.z*0.68
            if value>score:
                score=value
                tip=position
        shell.bridge(previous,ring)
        previous=ring
    shell.seal()
    return tip

func spires(hollow: bool) -> void:
    var main := f(1.21,1.71)
    var thick := f(0.215,0.317) if hollow else f(0.154,0.256)
    var yaw := f(-0.19,0.19)
    var separate := f(0.31,0.55)
    var shift := f(0.059,0.279)
    var count := rng.randi_range(3,5) if hollow else rng.randi_range(5,9)
    for i in count:
        var a := i*2.399963+yaw
        var x := -hand*shift if i==0 else f(0.33,0.64)*cos(a)*hand
        var z := -0.164 if i==0 else 0.31*sin(a)-0.055
        var at := base(x,z)
        var axis := Vector3(x*separate+yaw,1.0,z*0.47+f(-0.11,0.13))
        if hollow: axis.z+=f(0.21,0.34)
        var r := thick if i==0 else thick*f(0.51,0.89)
        var high := main if i==0 else main*f(0.31,0.79)*(0.94-z*0.45)
        var tip := _stalagmite(at,axis,high,r,36 if i==0 else 27,hollow,injury*f(0.72,1.00))
        if i==0: focus=tip
        kidney(at,r*1.17,f(0.71,1.21),16,rng.randi_range(2,6))
        if not hollow:
            for j in rng.randi_range(1,3):
                var angle := a+2.4*j
                var delta := Vector3(cos(angle),0,sin(angle))
                var offset := delta*r*f(0.46,0.82)
                var root := at+offset+axis*high*f(0.0,0.19)
                _stalagmite(root,axis+delta*f(0.04,0.21),high*f(0.25,0.69),
                        r*f(0.27,0.63),13,false,injury*rng.randf())
    carpet(f(0.158,0.232),rng.randi_range(15,23),0.21,0.70)
