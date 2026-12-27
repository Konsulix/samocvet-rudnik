## A fault in gravity. The cleavage of a very heavy lead crystal comes
## apart into flight feathers. Each pinion has a solid keel, two unequal
## vanes, narrow polished edges and occasional long splits in one vane.
extends RefCounted

const Surface := preload("res://scripts/astra/galena_mesh.gd")
const Crystal := preload("res://scripts/astra/galena_crystal.gd")
var mesh: Surface
var rng := RandomNumberGenerator.new()
var shoulder: Vector3
var frame: Basis
var span: Vector3
var age: float
var mark: Vector3
var mark_normal: Vector3

func f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _world(q: Vector3) -> Vector3:
    return shoulder+frame*(q*span)

## The root-to-tip coordinate runs through all facets of a quill. Give
## each strip its own optical normal, but do not reset the etch pattern
## at each change of slope.
func _strip(a: PackedVector3Array,b: PackedVector3Array,j: int,light: Color,ends: Vector2,width: float) -> void:
    var i := (j+1)%a.size()
    var n := (b[i]-a[j]).cross(b[j]-a[i])
    if n.length_squared() < 1e-16: return
    n = n.normalized()
    var lengthwise := ((b[i]-a[i]+b[j]-a[j]).slide(n)).normalized()
    var start := mesh.pos.size()
    var s := float(j)/a.size()*width*4.
    var t := float(j+1)/a.size()*width*4.
    mesh.vertex(a[j],n,lengthwise,Vector2(ends.x,s),light)
    mesh.vertex(a[i],n,lengthwise,Vector2(ends.x,t),light)
    mesh.vertex(b[i],n,lengthwise,Vector2(ends.y,t),light)
    mesh.vertex(b[j],n,lengthwise,Vector2(ends.y,s),light)
    mesh.indices.append(start)
    mesh.indices.append(start+2)
    mesh.indices.append(start+1)
    mesh.indices.append(start)
    mesh.indices.append(start+3)
    mesh.indices.append(start+2)

func _blade(a: Vector3,control: Vector3,b: Vector3,r: float,fold: float,rank: int,pin: bool = false) -> void:
    a = _world(a)
    control = _world(control)
    b = _world(b)
    var length := a.distance_to(b)
    var key := rng.randf()
    var turn := f(-.39,.38)
    var lean := f(.38,.77)
    var keel := f(.13,.21)
    var shade := clampf(age*.84+f(-.19,.25),.09,.93)
    var count := clampi(roundi(length*19),9,29)
    var last := PackedVector3Array()
    var x := .0
    var lip := f(.63,.91)
    var broken := rng.randi_range(count>>1,count-1)
    var break_left := rng.randf()<.5
    for i in count+1:
        var t := float(i)/count
        var p := a.bezier_interpolate(a.lerp(control,.76),control.lerp(b,.39),b,t)
        var direction := a.bezier_derivative(a.lerp(control,.76),control.lerp(b,.39),b,t).normalized()
        var along := direction.cross(Vector3.BACK).normalized().rotated(direction,fold+turn*(t-.46))
        var normal := along.cross(direction)
        var weight := (.43+.67*pow(maxf(.0,sin(PI*t)),.71))*(1.0-smoothstep(.71,1.05,t)*.972)
        var w := r*weight
        var side_a := w*lip
        var side_b := w*(2.-lip)
        var offset := lean*w*direction
        if i==broken or (i>1 and i<count-1 and rng.randf()<.09):
            if break_left: side_a *= f(.24,.74)
            else: side_b *= f(.27,.75)
        var left := p-along*side_a+offset*.87
        var right := p+along*side_b+offset
        var h := w*keel
        var body := normal*h
        var ridge := p+body
        var ring := PackedVector3Array([left-body*.34,left,
            p-along*w*.113+body*.77,ridge+body*.46,
            p+along*w*.097+body*.81,right,right-body*.38,
            p+along*w*.17-body*.67,p-body,p-along*w*.17-body*.67])
        if i==0: mesh.patch(ring,-direction,Color(key,shade,.81,.38))
        if i==count: mesh.patch(ring,direction,Color(key,shade,.95,1.0))
        if pin and i==roundi(.76*count):
            mark = ring[3]
            mark_normal = normal
        if i>0:
            var y := (t-.5)*length
            var light := lerpf(.29,1.0,smoothstep(.02,.71,t))
            if rank>0: light = lerpf(light,.92,.16*rank)
            for j in ring.size():
                var edge := (j==0 or j==5)
                var spine := (j==2 or j==3 or j==7 or j==8)
                var c := Color(key,shade,.806,light)
                if edge or spine: c.b = .96
                if j==4 or j==6: c.a *= .73
                _strip(last,ring,j,c,Vector2(x,y),r)
            x = y
        else: x = -length*.5
        last = ring

func _joint(t: float) -> Vector3:
    return Vector3(-.119*sin(t*PI)+.121*t*t,.79*t,-.056*sin(PI*t)+.07*t)

func grow(seed_v: int, root: Vector3, sign_x: float, surface: Surface, weather: float) -> void:
    rng.seed = seed_v ^ 0x7d37d852
    mesh = surface
    age = weather
    shoulder = root
    span = Vector3(sign_x*f(.88,1.13),f(.94,1.113),1.)
    frame = Basis.from_euler(Vector3(f(-.09,.17),f(-.29,.26),sign_x*f(-.146,.21)))
    mesh.place(Vector3.ZERO,Basis.IDENTITY,Vector3.ONE,-2)
    var curl := f(-.08,.246)
    var lift := f(-.091,.119)
    var primaries := rng.randi_range(9,12)
    var widest := f(1.33,1.56)
    var sweep := f(.78,1.07)
    for i in primaries:
        var t := float(i)/(primaries-1)
        var p := _joint(t*.91+.04)
        var reach := widest*sin(t*2.61+.292)
        var q := Vector3(.66*sweep+reach*.55+f(-.067,.064),.17+t*1.52+f(-.055,.052),
            p.z+.11*sin(t*4.29)+f(-.086,.096))
        var h := p.lerp(q,.41)+Vector3(-.19*t,.14-.054*t+lift,curl)
        _blade(p,h,q,f(.099,.132),f(-.44,.35),0,i==primaries-3)
    # Coverts overlap the bare roots on both faces. They are shorter,
    # thicker, and meet the cubic blades projecting through the shoulder.
    for face: float in [1.0,-1.0]:
        var count := rng.randi_range(8,11)
        for i in count:
            var t := float(i)/(count-1)
            var p := _joint(.875*t)
            p.z += face*.041
            var q := p+Vector3(f(.45,.69)+.201*sin(PI*t),.091+.414*t+f(-.068,.068),.196*face)
            var h := p.lerp(q,.46)+Vector3(-.094*t,.21,face*.051)
            _blade(p,h,q,f(.081,.114),f(-.41,.4),1)
    for i in 10:
        var t := float(i)/9.
        var p := _joint(t*.86)
        var q := p+Vector3(f(.196,.463),f(.177,.306),f(.13,.246))
        _blade(p,p.lerp(q,.47)+Vector3(-.069,.102,.069),q,f(.08,.115),f(-.35,.49),2)
    for i in 9:
        var t := float(i)/8.
        var p := _world(_joint(.94*t))
        var axes := frame*Basis.from_euler(Vector3(.19,-sign_x*.29,sign_x*f(-.22,.15)))
        var size := Vector3(.156,.152,.151)*f(.69,1.137)*(1.0-.52*t)
        var joint := Crystal.new(p,axes,size,Crystal.Habit.BLOCK,age,rng.randi())
        joint.grow(mesh)
