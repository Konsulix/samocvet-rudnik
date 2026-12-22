## Positions below are in the rock's growth plane. A right-handed frame
## tips that plane toward the card. Only the rock grows on wider shelves.
extends RefCounted

const Blades := preload("res://scripts/astra/azurite_blades.gd")
const Matrix := preload("res://scripts/astra/azurite_matrix.gd")

var rng := RandomNumberGenerator.new()
var bed: Matrix
var blades: Blades
var frame: Basis
var hand: float
var pockets := PackedVector4Array()
var shape: String

func _init(sd: int, habit: String, share: Dictionary, gems: Blades) -> void:
    rng.seed = sd ^ 0x7d67523
    blades=gems
    shape=habit
    hand = -1.0 if rng.randf()<0.5 else 1.0
    var pitch := _f(0.10,0.31)
    var tilt := _f(-0.31,0.29)
    var size := Vector3(_f(0.91,1.08),_f(0.49,0.72),_f(0.63,0.77))
    match habit:
        "sheaf":
            size=Vector3(_f(0.84,1.01),_f(0.49,0.67),0.64)
        "books":
            pitch = _f(0.12,0.36)
            tilt = _f(-0.12,0.36)*hand
            size=Vector3(0.991,_f(0.47,0.68),0.66)
        "pocket":
            pitch=_f(0.34,0.57)
            tilt=_f(0.31,0.72)*hand
            size=Vector3(1.044,_f(0.46,0.67),0.664)
        "rosettes":
            pitch=_f(0.29,0.72)
            size=Vector3(1.036,_f(0.48,0.64),0.742)
        "sun":
            pitch=_f(0.94,1.18)
            size=Vector3(1.15,_f(0.31,0.52),1.02)
        "spindle":
            pitch=_f(0.015,0.14)
            tilt=_f(-0.19,0.2)
            size=Vector3(0.79,_f(0.38,0.53),0.66)
        "fork":
            pitch=_f(0.055,0.16)
            size=Vector3(0.85,_f(0.45,0.66),0.67)
    if share.kind=="wide":
        size*=Vector3(1.346,1.02,1.49)
    elif share.kind=="medium":
        size*=Vector3(1.17,1.0,1.26)
    frame=Basis(Vector3.BACK,tilt)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.UP,_f(-0.16,0.16))
    bed=Matrix.new(sd,frame,size,habit=="sun")
    match habit:
        "lode": _lode()
        "sheaf": _sheaf()
        "books": _books()
        "pocket": _pocket()
        "fork": _fork()
        "rosettes": _roses()
        "sun": _sun()
        "spindle": _spindle()
    for piece in blades.bodies: bed.print_foot(blades.mesh,piece.start,piece.end)

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func _base(x: float, z: float) -> Vector3:
    for attempt in 12:
        var p := bed.point(x*hand,z)
        if p.is_finite(): return p
        x*=0.86
        z*=0.86
    return frame.transposed()*bed.mesh.positions[0]

func _piece(x: float, z: float, h: float, w: float, d: float,
        rotation: Vector3, impact := 0.0) -> Blades.Body:
    var basis := frame*Basis.from_euler(rotation*Vector3(1,hand,hand))
    var sink := clampf(0.67*w+0.12*d,0.042,0.224)
    var pos := frame*_base(x,z)-basis.y*sink
    return blades.tablet(pos,basis,h+sink,w,d,impact)

func _patch(x: float,z: float,r: float,density: float) -> void:
    pockets.append(Vector4(x*hand,z,r,density))

func _companion(x: float, z: float, size: float) -> void:
    var turn := _f(-0.58,0.65)
    for i in rng.randi_range(3,6):
        var a := i*2.39
        var offset := Vector2.from_angle(a)*sqrt(float(i))*size*0.49
        var w := size*_f(0.29,0.56)
        var h := size*(1.71-i*0.178)*_f(0.79,1.22)
        _piece(x+offset.x,z+offset.y,h,w,w*_f(0.43,0.92),
            Vector3(_f(-0.19,0.49),turn+_f(-0.44,0.39),_f(-0.52,0.64)))
    _patch(x,z,1.66*size,0.75)

# Tall oblique tablet with three smaller, not quite parallel generations.
func _lode() -> void:
    var h := _f(1.37,1.81)
    var w := _f(0.334,0.49)
    var turn := _f(-0.41,0.34)
    var lean := _f(-0.13,0.30)
    var x := _f(-0.255,-0.072)
    var depth := _f(0.149,0.291)
    var pitch := _f(-0.21,0.12)
    _piece(x,-0.117,h,w,depth,Vector3(pitch,turn,lean),1.0)
    _piece(0.269,_f(-0.24,0.084),_f(0.72,0.91)*h,_f(0.204,0.342),0.174,
        Vector3(_f(-0.32,0.21),turn+_f(0.19,0.86),_f(-0.54,-0.13)),0.63)
    _piece(-0.437,0.05,h*_f(0.36,0.70),0.195,0.147,
        Vector3(_f(0.04,0.36),turn-_f(0.29,0.69),_f(0.16,0.69)),0.37)
    _piece(-0.06,0.205,_f(0.48,0.89),_f(0.17,0.28),_f(0.12,0.18),
        Vector3(_f(0.07,0.37),_f(-0.64,0.61),lean+_f(-0.57,0.28)),0.28)
    if rng.randf()<0.69:
        _piece(-0.26,-0.29,h*_f(0.51,0.93),0.24,0.15,Vector3(-0.36,turn,lean+0.18))
    _companion(0.51,0.12,_f(0.19,0.296))
    _companion(-0.52,0.20,_f(0.143,0.245))
    _patch(-0.043,0.29,0.32,0.96)
    # A second period of growth leaves projecting shelves on one
    # margin of the parent plate. Some crystals retain the whole face.
    if rng.randf()<0.76:
        var side := -1.0 if rng.randf()<0.71 else 1.0
        var count := rng.randi_range(2,5)
        var az := turn+_f(-0.27,0.21)
        for i in count:
            var t := float(i)/count
            var dx := w*side*(0.49+0.67*t)
            var dz := depth*(0.81-0.77*t)
            var root := Vector2(dx,dz).rotated(-turn)
            var width := w*_f(0.19,0.46)
            var axis := Vector3(pitch+0.057*t,az+_f(-0.14,0.11),lean-side*_f(0.00,0.09))
            _piece(x+root.x,root.y-0.117,h*(_f(0.79,1.04)-0.37*t),width,
                    depth*_f(0.24,0.57),axis,1.0-0.24*t)

func _sheaf() -> void:
    var sweep := _f(-0.19,0.22)
    var yaw := _f(-0.47,0.37)
    var count := rng.randi_range(4,6)
    var spread := _f(0.53,1.17)
    var length := _f(1.23,1.61)
    for i in count:
        var k := float(ceili(i*0.5))*(-1.0 if i%2 else 1.0)
        var t := 2.0*k/count
        var tilt := t*spread+sweep+_f(-0.113,0.113)
        var w := (0.26-0.115*absf(t))*_f(0.64,1.29)
        _piece(-0.11*t,0.027*absf(k)-0.055,length*(1.0-0.28*absf(t))*_f(0.90,1.15),w,w*_f(0.43,0.83),
            Vector3(_f(-0.31,0.19),yaw+_f(-0.65,0.57),tilt),1.0-absf(t)*0.46)
    for i in 6:
        var v := _f(-0.95,0.95)
        var w := _f(0.103,0.196)
        _piece(0.18*v,_f(0.11,0.24),length*_f(0.29,0.61),w,w*_f(0.34,0.79),
            Vector3(_f(0.26,0.54),_f(-0.73,0.73),sweep-0.91*v))
    _companion(-0.46,0.07,_f(0.134,0.238))
    _patch(0.32,0.15,0.33,1.11)
    _patch(-0.09,0.10,0.42,1.2)

# A prominent lens seen almost edge-on, with thin offset tablets.
func _books() -> void:
    var lean := _f(-0.684,-0.206)
    var yaw := _f(0.181,0.593)
    var h := _f(1.21,1.68)
    var w := _f(0.524,0.714)
    _piece(-0.287,-0.081,h,w,_f(0.127,0.184),Vector3(-0.22,yaw,lean),1.0)
    for i in 4:
        var t := (i+1)*0.25
        _piece(-0.295-t*0.11,0.051+t*0.227,h*(0.974-0.59*t)*_f(0.91,1.01),w*(1.0-0.38*t),_f(0.058,0.106),
            Vector3(-0.237+t*0.34,yaw+_f(-0.11,0.12),lean+t*0.12),0.72-t*0.48)
    _piece(0.305,-0.12,h*_f(0.70,0.88),0.33,0.18,Vector3(0.03,-0.51,lean*1.41),0.71)
    _piece(0.464,0.091,_f(0.44,0.72),0.221,0.141,Vector3(0.34,-0.81,-0.53))
    _companion(-0.687,0.025,_f(0.14,0.275))
    _companion(0.204,0.253,_f(0.13,0.218))
    _patch(0.58,-0.06,0.29,0.94)

# Three drusy centres along the diagonal split in a taller piece of rock.
func _pocket() -> void:
    var offset := _f(-0.15,0.18)
    var pitch := _f(-0.23,0.13)
    for j in 3:
        var x := [0.23,-0.46,0.75][j] as float
        var z := offset*x
        var size := [1.0,0.81,0.51][j] as float
        var mass := _f(0.88,1.19)*size
        var turn := _f(-0.64,0.76)
        _piece(x,z,mass,0.403*size,0.301*size,Vector3(pitch,turn,_f(-0.41,0.43)),size)
        for i in rng.randi_range(5,8):
            var a := i*2.39
            var y := sin(a)
            var k := cos(a)
            var w := _f(0.152,0.26)*size
            _piece(x+k*0.328*size,z+y*0.267*size,mass*_f(0.41,0.94),w,w*_f(0.48,0.86),
                Vector3(pitch+y*0.77,turn+_f(-0.73,0.82),-k*0.54),size*0.43)
        _patch(x,z,0.54*size,1.3)
    _patch(-0.75,-0.03,0.22,0.73)
    _patch(-0.16,0.24,0.28,1.05)

# Skeletal growth. Only the two lips of an oblique tablet survive the
# deep central cleft. Thin shelves turn down into the hollow. A clay
# seam at the root separates two unequal generations of the same blade.
func _fork() -> void:
    var split := _f(0.13,0.28)
    var tilt := _f(-0.31,0.09)
    var h := _f(1.48,1.96)
    var yaw := _f(-0.29,0.34)
    var floor_v := _f(0.23,0.38)
    var heel := _f(-0.144,0.08)
    for side: float in [-1,1]:
        var leg := h if side<0.0 else h*_f(0.56,0.76)
        var flare := split if side<0.0 else _f(0.41,0.70)
        var n := rng.randi_range(5,8)
        var breadth := _f(0.19,0.268) if side<0.0 else _f(0.163,0.208)
        var lean := _f(-0.18,0.06)
        var turn := yaw+side*_f(0.16,0.42)
        var join := tilt-side*flare
        var position := 0.181*side+heel
        _piece(position,-0.096,leg,breadth,0.183,Vector3(lean,turn,join),leg/h)
        for i in n:
            var t := (i+_f(0.44,0.88))/n
            var w := breadth*_f(0.27,0.59)*(1.0-0.3*t)
            var k := lerpf(leg,h*floor_v,pow(t,1.29))
            var x := position-side*(0.092+0.037*t)
            var dir := join+side*(0.044+t*flare*1.17)
            var azimuth := turn-side*(0.22+0.59*t)
            _piece(x,-0.023+t*0.136,k,w,_f(0.098,0.195),
                Vector3(lean+0.13+0.17*t,azimuth+_f(-0.065,0.065),dir),k/h*0.87)
        # A flake from the outer wall, tilted across the cleavage.
        _piece(position+side*breadth*0.76,0.04,leg*_f(0.48,0.83),breadth*0.65,0.072,
            Vector3(lean+0.17,turn+0.64*side,join-side*0.04),0.44)
    _piece(heel,0.10,h*floor_v,0.36,0.153,Vector3(0.11,yaw,tilt))
    _companion(0.45,0.12,0.179)
    _companion(-0.37,0.15,0.223)
    _patch(-0.075,0.33,0.31,1.23)

# Frame of a radiating plate, broad face toward the crystal's pole.
static func radial(axis: Vector3, pole: Vector3, twist: float) -> Basis:
    var y := axis.normalized()
    var x := y.cross(pole).normalized()
    return Basis(x,y,x.cross(y))*Basis(Vector3.UP,twist)

func _roses() -> void:
    var r := _f(0.756,0.977)
    _rose(-0.204,-0.085,r,1.0)
    _rose(0.536,0.066,r*_f(0.41,0.72),0.44)
    if rng.randf()<0.52:
        _rose(-0.53,0.313,r*_f(0.26,0.37),0.19)
    _patch(-0.38,0.08,0.54,1.2)
    _patch(0.34,0.21,0.49,0.93)

func _rose(x: float, z: float, r: float, impact: float) -> void:
    var home := frame*_base(x,z)
    var pole := (frame*Vector3(_f(-0.38,0.29),1.0,_f(0.39,0.93))).normalized()
    var u := pole.cross(frame.x).normalized()
    var v := pole.cross(u)
    var start := _f(-PI,PI)
    var twist := _f(0.24,0.89)*hand
    var bud := home+frame.y*0.223*r
    for ring in 3:
        var count := int([5,10,16][ring]) if impact>0.6 else int([3,6,9][ring])
        for i in count:
            var a := start+ring*0.52+TAU*(i+_f(-0.17,0.17))/count
            var outward := u*cos(a)+v*sin(a)
            var angle := 0.27+0.564*ring+_f(-0.16,0.14)
            var axis := outward*sin(angle)+pole*cos(angle)
            var basis := radial(axis,pole,twist+_f(-0.39,0.43))
            var h := r*_f(0.79,1.15)*(0.862+0.076*ring)
            var w := r*_f(0.184,0.307)
            var blow := impact*(0.47+0.53*cos(a-start))
            blades.tablet(bud-axis*0.205*r,basis,h+0.19*r,w,w*_f(0.272,0.55),blow)
    bed.press(home,r*0.76)

# A sun is a colony of competing radial fans. Most of the plate is a
# darker, nearly flat layer. Subsequent sheets climb over it in ripples
# and fracture in groups at the rim. Only the broad faces take a film.
var rays: Array = []

func _sun() -> void:
    var r := _f(0.843,1.027)
    var moon := bed.width>1.3 and rng.randf()<0.63
    var x := _f(-0.31,-0.17) if moon else _f(-0.18,0.12)
    var z := _f(-0.11,0.13)
    var p := _base(x,z)
    _disc(p,r,true)
    if moon:
        var by := Vector2.from_angle(_f(-0.61,0.58))
        var child := r*_f(0.27,0.51)
        var at := Vector2(x,z)+by*(r+0.38*child)
        _disc(_base(at.x,at.y),child,false)

func _disc(p: Vector3, r: float, main: bool) -> void:
    var pole := frame.y
    var center := frame*p+pole*(0.058*r)
    var start := _f(-PI,PI)
    var lean := _f(-0.46,0.57)
    var wear := _f(0.43,0.74)
    var n := rng.randi_range(49,62) if main else rng.randi_range(27,36)
    var crown := _f(0.058,0.123)
    var gap := _f(0.025,0.29)
    for i in n:
        var a := start+TAU*(i+_f(-0.36,0.36))/n
        var v := frame*Vector3(cos(a),0,sin(a))
        var break_v := smoothstep(0.46,0.97,cos(a-start))
        var outline := 0.96+0.082*sin(3.0*a+start)+0.048*cos(7.0*a)+0.022*sin(18.0*a)
        var length := r*(outline-gap*break_v)*_f(0.91,1.03)
        var fold := sin(a*9.0+start)
        var axis := (v+pole*(_f(-0.022,0.062)+0.039*fold)).normalized()
        var basis := radial(axis,pole,lean+0.34*fold+_f(-0.4,0.31))
        var w := r*_f(0.029,0.063)
        var d := r*_f(0.024,0.053)
        var foot := center-axis*r*0.066
        if main:
            blades.tablet(foot,basis,length+0.066*r,w,d,break_v)
        else:
            rays.append([foot,basis,length+0.066*r,w,d,0.05])
        var surviving := length*(1.0-blades.cut*break_v*wear)
        bed.press(center+axis*surviving*0.76,0.102*r)
        # Interleaved lower growth never covers the raised lip.
        for j in (3 if main else 2):
            var dir := (v+basis.x*_f(-0.072,0.082)+pole*_f(-0.026,0.073)).normalized()
            var turn := radial(dir,pole,lean+_f(-0.74,0.76))
            var base := center-pole*r*0.033
            rays.append([base,turn,surviving*_f(0.88,1.10),r*_f(0.024,0.051),r*_f(0.017,0.034),-0.18])
        # Every split edge emerges from inside a parent lamella.
        for j in (4 if main else 2):
            var tilt := _f(0.082,0.24)+crown*(1.0+fold)
            var aim := (v+basis.x*_f(-0.15,0.15)+pole*tilt).normalized()
            var turn := radial(aim,pole,lean+_f(-0.88,0.91))
            var t := _f(0.04,0.71)
            var base := center+axis*t*surviving
            var h := minf(0.48,(1.08-t))*surviving*_f(0.28,1.0)
            var size := r*_f(0.010,0.039)
            rays.append([base,turn,h,size,size*_f(0.44,0.91),-0.091])
    # A granular centre instead of a knot where all the rays meet.
    for i in (97 if main else 37):
        var a := 2.39*i
        var v := frame*Vector3(cos(a),0,sin(a))
        var axis := (v*_f(0.29,1.0)+pole*_f(0.13,0.86)).normalized()
        var h := r*_f(0.125,0.317)
        var foot := center+v*r*_f(0.0,0.106)-pole*r*0.067
        var w := r*_f(0.015,0.062)
        rays.append([foot,radial(axis,pole,_f(-1.22,1.23)),h,w,w*_f(0.34,0.76),0.061])
    bed.press(center,r*0.78)

# Two continuous, tightening helices of oblique tablets. Each new blade
# starts in the previous one and overtakes it at a different angle.
func _spindle() -> void:
    var pitch := _f(1.035,1.48)
    var waist := _f(0.293,0.412)
    var depth := _f(1.57,1.84)
    var start := _f(-0.73,0.65)
    var steps := rng.randi_range(15,21)
    var tilt := _f(-0.14,0.22)
    for strand in 2:
        var path := PackedVector3Array()
        for i in range(steps+1):
            var t := float(i)/steps
            var a := start+PI*strand+TAU*t*pitch*hand
            var radius := 0.055+waist*pow(maxf(0.0,sin(t*PI)),0.85)
            path.append(frame*Vector3(cos(a)*radius+t*tilt,t*depth-0.028,sin(a)*radius))
        for i in steps:
            var t := (float(i)+0.5)/steps
            var a := start+PI*strand+TAU*t*pitch*hand
            var pole := frame*Vector3(cos(a),0,sin(a))
            var dir := path[i+1]-path[i]
            var basis := radial(dir,pole,hand*_f(0.18,0.57))
            var width := _f(0.15,0.205)*(0.63+0.37*sin(PI*t))
            blades.tablet(path[i]-dir*0.74,basis,dir.length()*2.68,width,width*_f(0.39,0.72),t*t*0.49)
    blades.tablet(frame*Vector3(tilt,depth-0.29,0),frame*Basis.from_euler(Vector3(-0.13,start,-tilt*1.6)),
        _f(0.53,0.72),0.185,0.112,1.0)
    _companion(-0.274,0.0,0.221)
    _companion(0.306,0.063,0.198)
    _patch(0,0.16,0.38,1.35)

# Attached drusy groups mark the transition from the rock to the large
# crystals. Keep their colour variation and density spatially correlated.
func velvet(sd: int) -> void:
    for ray: Array in rays:
        blades.grain(ray[0],ray[1],ray[2],ray[3],ray[4],ray[5])
    rays.clear()
    var grains := RandomNumberGenerator.new()
    grains.seed=sd ^ 0x5c147fd
    for spot in pockets:
        var count := roundi(grains.randf_range(31.0,69.0)*spot.w)
        var a := grains.randf_range(-1.0,1.0)
        var tilt := Vector3(grains.randf_range(-0.28,0.30),0,grains.randf_range(-0.31,0.21))
        var mass := grains.randf_range(0.74,1.21)
        for i in count:
            var v := Vector2.from_angle(grains.randf_range(-PI,PI))*sqrt(grains.randf())
            var p := (v*Vector2(1.0,0.69)).rotated(a)*spot.z
            var base := bed.point(spot.x+p.x,spot.y+p.y)
            if not base.is_finite(): continue
            var size := (1.1-0.61*v.length())*mass
            var w := (0.023+0.091*pow(grains.randf(),2.87))*size
            var h := w*grains.randf_range(1.27,3.54)
            var d := w*grains.randf_range(0.43,0.93)
            var rot := tilt+Vector3(v.y*0.59+grains.randf_range(-0.29,0.28),grains.randf_range(-1.46,1.46),
                -v.x*0.52+grains.randf_range(-0.31,0.27))
            var axis := frame*Basis.from_euler(rot)
            var home := frame*base
            blades.grain(home-axis.y*h*0.27,axis,h,w,d)
            bed.press(home,w*1.14)
    # Keep a much finer velvety fringe around one side of each colony.
    # These are also real, rooted crystals, never a texture on the rock.
    for spot in pockets:
        var a := grains.randf_range(-0.15,PI+0.15)
        var n := grains.randi_range(2,5)
        for i in n:
            var along := Vector2.from_angle(a+0.44*i)
            var patch := Vector2(spot.x,spot.y)+along*spot.z*grains.randf_range(0.55,0.96)
            var scale := grains.randf_range(0.67,1.3)
            var tilt := Vector3(along.y*0.31,grains.randf_range(-1.0,1.0),-along.x*0.31)
            for j in grains.randi_range(13,25):
                var radius := sqrt(grains.randf())
                var v := Vector2.from_angle(j*2.39)*radius
                var p := patch+(along*0.068*v.x+along.orthogonal()*0.119*v.y)*scale
                var at := bed.point(p.x,p.y)
                if not at.is_finite(): continue
                var axis := frame*Basis.from_euler(tilt+Vector3(v.y*0.7,j*0.48,-v.x*0.7))
                var w := grains.randf_range(0.009,0.036)*scale*(1.0-0.31*radius)
                var h := grains.randf_range(0.058,0.147)*scale*(1.0-0.72*radius)
                var home := frame*at
                blades.grain(home-axis.y*h*0.24,axis,h,w,w*grains.randf_range(0.39,0.87),0.19)
                bed.press(home,w*1.26)
