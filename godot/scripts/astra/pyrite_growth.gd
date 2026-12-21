## Two small-scale forms of the same mineral. Free crystals at the contact
## and the dense, radial lamellae of a pyrite sun share a metal batch.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Crystal := preload("res://scripts/astra/pyrite_crystal.gd")
const Bed := preload("res://scripts/astra/pyrite_bed.gd")
const Ground := preload("res://scripts/astra/common/rock_growth.gd")
var mesh: Batch
var rng := RandomNumberGenerator.new()
var bed: Bed
var age: float
var basis: Basis
var origin: Vector3
var scale: float
var color: Color
var offset: float
var ratio: float
var radial := false

func _init(seed_v: int, batch: Batch, host: Bed, wear: float) -> void:
    mesh = batch
    bed = host
    age = wear
    rng.seed = seed_v ^ 0x32fb5767

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _tri(a: Vector3, b: Vector3, c: Vector3, axis: Vector3, out: Vector3) -> void:
    var n := (b-a).cross(c-a)
    if n.length_squared()<1e-14:
        return
    n = n.normalized()
    var flip := n.dot(out)<0.0
    if flip:
        n = -n
    var u := axis.slide(n)
    if u.length_squared()<0.0001:
        u = n.cross(Crystal.AXES[n.abs().min_axis_index()])
    u = u.normalized()
    var v := n.cross(u)
    var normal := basis*n
    var cross_axis := basis*u
    for p: Vector3 in ([a,b,c] if flip else [a,c,b]):
        var uv := Vector2(p.dot(u),p.dot(v))*ratio
        Crystal.vertex(mesh,origin+basis*p,normal,color,uv,cross_axis,10 if radial else 9,0.27,scale,1.0,offset)

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,axis: Vector3,out: Vector3) -> void:
    _tri(a,b,c,axis,out)
    _tri(a,c,d,axis,out)

func _cube(p: Vector3, orient: Basis, size: float) -> void:
    origin = p
    basis = orient
    scale = size
    ratio = 0.79/size
    color = Color(rng.randf(),age,0.0,_f(0.65,0.94))
    for k in 3:
        var u: Vector3 = Crystal.AXES[(k+1)%3]
        var v: Vector3 = Crystal.AXES[(k+2)%3]
        for s: float in [-1.0,1.0]:
            var n: Vector3 = Crystal.AXES[k]*s
            offset = rng.randf()
            _quad((n-u-v)*size,(n+u-v)*size,(n+u+v)*size,(n-u+v)*size,u,n)

# Pick real top triangles close to a root. A few coherent islands, most
# of the rock stays quiet. Even the tiny cubes have different orientations.
func collar(crystals: Array, spray: Vector4) -> void:
    var deposit := Vector3(spray.x,spray.y,spray.z)
    var spots := PackedVector3Array()
    for i in rng.randi_range(2,6):
        var best := INF
        var root := Vector3.ZERO
        var orient := Basis.IDENTITY
        for j in 35:
            var k := 3*rng.randi_range(0,floori(bed.top_count/3.0)-1)
            var p := (bed.rock.positions[k]+bed.rock.positions[k+1]+bed.rock.positions[k+2])/3.0
            if p.distance_to(deposit)<spray.w or bed.rock.normals[k].dot(bed.frame.y)<0.43:
                continue
            var d := INF
            var frame := Basis.IDENTITY
            for gem: Crystal in crystals:
                var gap := gem.distance_to(p)
                if gap<d:
                    d = gap
                    frame = gem.frame
            if d<0.018:
                continue
            var score := absf(d-0.085)+_f(0.0,0.07)-0.055*p.z
            for spot in spots:
                score += 1.0-smoothstep(0.0,0.38,spot.distance_to(p))
            if score<best:
                root = p
                best = score
                orient = frame
        if best>0.38:
            continue
        spots.append(root)
        var r := _f(0.042,0.083)
        bed.pockets.append(Vector4(root.x,root.y,root.z,r))
        var b := orient*Basis.from_euler(Vector3(_f(-0.4,0.4),_f(-0.7,0.7),_f(-0.5,0.5)))
        _cube(root,b,r)
        for j in rng.randi_range(3,10):
            var axis: Vector3 = Crystal.AXES[rng.randi_range(0,2)]
            var p := Vector3(_f(-1,1),_f(-1,1),_f(-1,1))
            p = p.slide(axis)+axis*(1.0 if rng.randf()>0.5 else -1.0)
            var angle := Basis.from_euler(Vector3(_f(-0.41,0.41),_f(-0.36,0.36),_f(-0.45,0.45)))
            _cube(root+b*p*r,b*angle,r*_f(0.27,0.64))

# A dense secondary generation on free rock. Follow the orientation of
# the closest parent in each patch, with smaller, looser cubes at its rim.
func crust(root: Node3D, gems: Array[Crystal], pin: Callable, front: Callable) -> Array:
    var span: float = root.get_meta("mass").span
    var anchor := []
    for island in 3:
        var best := 0.0
        var center := Vector3.ZERO
        var r := 0.0
        var host := Basis.IDENTITY
        for row: Array in root.get_meta("life_area"):
            var p: Vector3 = row[0]
            var room := minf(row[2],span*(0.092 if not island else 0.066))
            if room<span*(0.044 if not island else 0.028): continue
            var nearest := INF
            var orient := Basis.IDENTITY
            for gem in gems:
                var gap := gem.distance_to(p)
                if gap<nearest:
                    nearest=gap
                    orient=gem.frame
            if nearest>room+0.07*span: continue
            var score: float = room*(1.0+p.z+0.35*row[1].z)/(1.0+absf(nearest-room)*5.0)
            if score>best and front.call(p+row[1]*0.01):
                best=score
                center=p
                r=room
                host=orient
        if r==0.0: break
        Ground.reserve(root,center,r)
        bed.shade_root(center,r,0.61)
        var turn := _f(0.0,TAU)
        var count := rng.randi_range(38,59)
        for i in count:
            var t := sqrt(float(i)/count)
            var delta := Vector2.from_angle(2.399963*i)*t
            delta.y *= 0.68+0.16*sin(delta.x*6.0)
            delta = delta.rotated(turn)*r*0.86
            var foot: Vector3 = pin.call(Vector2(center.x,center.z)+delta)
            if not foot.is_finite(): continue
            # Even the far corner of a rotated cube stays in its disk.
            var half := minf((r-delta.length())*0.56,r*_f(0.105,0.205)*(1.0-0.42*t))
            var tilt := Basis.from_euler(Vector3(_f(-0.4,0.4),_f(-0.7,0.7),_f(-0.4,0.4)))
            _cube(foot+Vector3.UP*half*_f(0.24,0.67),host*tilt,half)
            if anchor.is_empty(): anchor=[origin,Vector3.BACK]
    return anchor

# A younger, parallel growth clings to one exposed shoulder at a time.
# Its cubes are mostly sunk into the parent. Only the broken lips and a
# few complete tips interrupt the long vertical faces of the spire.
func terraces(gems: Array) -> void:
    var eye := Vector3(0,0.21,1).normalized()
    for tier in [0,1,2,3]:
        if tier!=2 and rng.randf()<0.26:
            continue
        var gem: Crystal = gems[tier]
        var dir := gem.frame.transposed()*eye
        var front := Vector3.BACK*signf(dir.z)
        var side := Vector3.RIGHT*signf(dir.x)
        if absf(dir.x)>absf(dir.z):
            var swap := front
            front = side
            side = swap
        var step := _f(0.289,0.442)
        var sense := -1.0 if rng.randf()<0.49 else 1.0
        var line := _f(-0.76,0.14)
        var lateral := _f(0.82,0.99)
        var delta := _f(-0.27,0.248)
        var stain := _f(0.035,0.134)
        for k in rng.randi_range(3,6):
            var s := step*_f(0.84,1.09)
            var lean := gem.frame*Basis.from_euler(Vector3(delta*0.52,delta,-delta*0.43))
            var x := side*(sense*lateral)
            var p := gem.center+gem.frame*(front*(1.0-0.41*s)+x+Vector3.UP*line)*gem.radius
            # A broken corner can retreat farther than the smallest cube.
            # Plant its centre back on the actual parent in that case.
            if gem.distance_to(p)>0.12*s*gem.radius:
                p = p.lerp(gem.center,0.12)
            if k==0 or s>0.229:
                var piece := Crystal.new(p,lean,s*gem.radius,Crystal.Habit.CUBE,minf(1.0,age+stain),rng.randi())
                piece.emit(mesh,9)
            else:
                _cube(p,lean,s*gem.radius)
            line += s*_f(0.74,1.37)
            if line>0.93: break
            lateral = clampf(lateral-s*_f(-0.19,0.38),0.73,0.98)
            delta += _f(-0.021,0.076)
            step *= _f(0.68,0.94)

# A thin fan is a pair of roof planes over a buried tapered foot.
# The long edges and slight variations in slope split the reflected
# window into radial filaments, interrupted by notches between bundles.
var sun_frame: Basis

func _blade(a: float, width: float, reach: float, rise: float, mid: Vector3, upper: bool) -> void:
    var direction := Vector3(cos(a),0,sin(a))
    var transverse := direction.cross(Vector3.UP)
    basis = sun_frame*Basis(transverse,Vector3.UP,-direction)
    origin = sun_frame*mid
    scale = 0.18
    ratio = 2.45
    offset = rng.randf()
    color = Color(_f(0.06,0.95),age,0.0,_f(0.76,1.0))
    var root := _f(0.069,0.19) if upper else _f(0.12,0.274)
    var tip := reach*width*_f(0.61,1.18)
    var tail := root*width*0.94
    var skew := _f(-0.018,0.019)
    var near_y := _f(0.089,0.121)+rise
    var far_y := _f(0.017,0.046)+rise
    if upper:
        near_y += 0.049
        far_y += 0.067
    var peak := _f(0.03,0.29)
    var a1 := Vector3(-tail,near_y,-root)
    var b1 := Vector3(tail,near_y+0.001,-root)
    var c1 := Vector3(tip+skew,far_y,-reach+_f(0.0,0.039))
    var d1 := Vector3(-tip+skew,far_y,-reach)
    var e1 := Vector3(_f(-0.55,0.55)*tail,near_y+tail*peak,-root)
    var f1 := Vector3(_f(-0.59,0.59)*tip+skew,far_y+tip*peak,-reach-_f(0.0,0.027))
    var u := Vector3.RIGHT
    _quad(a1,e1,f1,d1,u,Vector3.UP)
    _quad(e1,b1,c1,f1,u,Vector3.UP)
    color.a *= 0.67
    var low := -0.039
    var a2 := Vector3(a1.x,low,a1.z)
    var b2 := Vector3(b1.x,low,b1.z)
    var c2 := Vector3(c1.x,low,c1.z)
    var d2 := Vector3(d1.x,low,d1.z)
    _quad(a1,d1,d2,a2,Vector3.UP,-u)
    _quad(b1,c1,c2,b2,Vector3.UP,u)
    _quad(d1,c1,c2,d2,u,Vector3.FORWARD)
    _tri(d1,c1,f1,u,Vector3.FORWARD)
    _quad(a1,b1,b2,a2,u,Vector3.BACK)
    _tri(a1,b1,e1,u,Vector3.BACK)
    _quad(a2,b2,c2,d2,u,Vector3.DOWN)

func sun(mid: Vector3, radius: float, integ: int, surface := Basis.IDENTITY) -> Array:
    sun_frame = bed.frame if bed else surface
    radial = true
    # Embedded suns are only a few dozen pixels wide on the card.
    var count := rng.randi_range(27,39) if bed else rng.randi_range(21,27)
    var f := _f(0.0,TAU)
    var first := mesh.positions.size()
    if bed: bed.first_ray = f
    var overlap := _f(0.48,0.71)
    for i in count:
        var a := f+TAU*i/count
        var num := rng.randi_range(4,10) if bed else rng.randi_range(2,4)
        var w := TAU/(count*num)
        var spread := 0.93+0.075*sin(3*a+f)+0.052*sin(5*a-f)+_f(-0.091,0.079)
        if rng.randf()<0.16:
            spread -= _f(0.038,0.29)
        # A strike on a sun shears a sector of both tiers. Keep the
        # original random draws and shorten the contact shadow with it.
        var loss := 0.0
        if integ<88:
            var gap := absf(wrapf(a+1.02,-PI,PI))
            var width := 0.19 if integ>=70 else (0.36 if integ>=50 else 0.66)
            var depth := 0.16 if integ>=70 else (0.43 if integ>=50 else 0.76)
            loss = depth*(1.0-smoothstep(width*0.58,width,gap))
            spread = lerpf(spread,0.32,loss)
        if bed: bed.reaches.append(radius*spread)
        var step := _f(-0.016,0.021)
        var ring := overlap+0.067*sin(2*a-f)+_f(-0.081,0.069)
        var outer := rng.randf()>0.13
        for j in num:
            var r := radius*(spread+_f(-0.077,0.043))
            if loss>0.0:
                r = maxf(r,0.34)
            _blade(a+j*w,w,r,step,mid,false)
            if outer or rng.randf()<0.42:
                var short := minf(0.92*r,radius*(ring+_f(-0.041,0.072)))
                _blade(a+(j+0.43)*w,w,short,0.45*step,mid,true)
    # A few brass seeds emerge from the young inner lamellae.
    radial = false
    for j in rng.randi_range(5,13):
        var alpha := _f(0,TAU)
        var p := Vector3(cos(alpha),0.0,sin(alpha))*_f(0.17,0.289)
        var b := sun_frame*Basis.from_euler(Vector3(_f(-0.51,0.43),alpha,_f(-0.91,0.71)))
        _cube(sun_frame*(mid+p+Vector3.UP*0.129),b,_f(0.024,0.067))
    var best := -INF
    var spot := []
    for i in range(first,mesh.positions.size(),3):
        var p := (mesh.positions[i]+mesh.positions[i+1]+mesh.positions[i+2])/3.0
        var q := sun_frame.transposed()*p-mid
        var score := mesh.normals[i].dot(sun_frame.y)-q.distance_to(Vector3(-0.39,0.07,0.28))
        if score>best:
            best = score
            spot = [p,mesh.normals[i]]
    return spot
