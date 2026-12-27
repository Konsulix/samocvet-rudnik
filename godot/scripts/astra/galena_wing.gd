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
const RIBS := [-1.,-1.,-.113,.0,.097,1.,1.,.17,.0,-.17]

func f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _world(q: Vector3) -> Vector3:
    return shoulder+frame*(q*span)

func _fold(a: Vector3,b: Vector3,c: Vector3,uv_a: Vector2,uv_b: Vector2,uv_c: Vector2,
        along: Vector3,light: Color) -> void:
    var n := (b-a).cross(c-a)
    if n.length_squared()<1e-18: return
    n = n.normalized()
    var u := along.slide(n).normalized()
    var start := mesh.pos.size()
    mesh.vertex(a,n,u,uv_a,light)
    mesh.vertex(b,n,u,uv_b,light)
    mesh.vertex(c,n,u,uv_c,light)
    mesh.indices.append(start)
    mesh.indices.append(start+2)
    mesh.indices.append(start+1)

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
    var s: float = RIBS[j]*width
    var t: float = RIBS[i]*width
    # At a split the projected quad can be concave. Use its interior
    # diagonal or, on a twisted rim, two different optical normals.
    var diag := b[i]-a[j]
    var other := (a[i]-a[j]).cross(diag).dot(n)<=0. or diag.cross(b[j]-a[j]).dot(n)<=0.
    if other and ((a[i]-a[j]).cross(b[j]-a[j]).dot(n)<=0. or (b[i]-a[i]).cross(b[j]-a[i]).dot(n)<=0.):
        var q := Vector2(ends.x,s)
        var v := Vector2(ends.y,t)
        _fold(a[j],a[i],b[i],q,Vector2(ends.x,t),v,lengthwise,light)
        _fold(a[j],b[i],b[j],q,v,Vector2(ends.y,s),lengthwise,light)
        return
    mesh.vertex(a[j],n,lengthwise,Vector2(ends.x,s),light)
    mesh.vertex(a[i],n,lengthwise,Vector2(ends.x,t),light)
    mesh.vertex(b[i],n,lengthwise,Vector2(ends.y,t),light)
    mesh.vertex(b[j],n,lengthwise,Vector2(ends.y,s),light)
    mesh.indices.append(start)
    mesh.indices.append(start+3 if other else start+2)
    mesh.indices.append(start+1)
    mesh.indices.append(start+1 if other else start)
    mesh.indices.append(start+3)
    mesh.indices.append(start+2)

func _cap(center: Vector3, ring: PackedVector3Array, outward: Vector3, color: Color) -> void:
    for i in ring.size():
        var face := (ring[i-1]-center).cross(ring[i]-center)
        if face.length_squared()<1e-16: continue
        if face.dot(outward)<0: face = -face
        mesh.patch(PackedVector3Array([center,ring[i-1],ring[i]]),face.normalized(),color)

## Slits climb the feather obliquely in the same direction as the etch
## lines. The two sides of the split meet again at the central ridge.
func _sections(count: int, rank: int) -> PackedVector3Array:
    var rings := PackedVector3Array()
    var broken := rng.randi_range(count>>1,count-2)
    var tear := rng.randi_range(0,1)
    for i in count+1:
        var t := float(i)/count
        if i==broken or (i>1 and i<count-1 and rng.randf()<(.115 if rank==0 else .046)):
            var side := Vector2.ONE
            side[tear] = f(.25,.68)
            if rng.randf()<.33: tear = 1-tear
            var aperture := f(.157,.382)/count
            rings.append(Vector3(t-aperture,1.,1.))
            rings.append(Vector3(t,side.x,side.y))
            rings.append(Vector3(t+aperture*.72,.972,.972))
        else:
            var tooth := .036 if i>0 and i<count else .0
            rings.append(Vector3(t,1.+tooth*rng.randfn(),1.+tooth*rng.randfn()))
    return rings

func _blade(a: Vector3,control: Vector3,b: Vector3,r: float,fold: float,rank: int,pin: bool = false) -> void:
    mesh.place(Vector3.ZERO,Basis.IDENTITY,Vector3.ONE,-2)
    a = _world(a)
    control = _world(control)
    b = _world(b)
    var length := a.distance_to(b)
    var key := rng.randf()
    var turn := f(-.39,.38)
    var lean := minf(f(.59,.98),.136*length/r)
    var keel := f(.152,.227)
    var shade := clampf(age*.84+f(-.19,.25),.09,.93)
    var count := clampi(roundi(length*19),9,29)
    var last := PackedVector3Array()
    var x := .0
    var lip := f(.63,.91)
    var cuts := _sections(count,rank)
    var nearest := 1.
    for i in cuts.size():
        var t := cuts[i].x
        var p := a.bezier_interpolate(a.lerp(control,.76),control.lerp(b,.39),b,t)
        var direction := a.bezier_derivative(a.lerp(control,.76),control.lerp(b,.39),b,t).normalized()
        var along := direction.cross(Vector3.BACK).normalized().rotated(direction,fold+turn*(t-.46))
        var normal := along.cross(direction)
        var weight := (.38+.74*pow(maxf(.0,sin(PI*t)),.59))*(1.0-smoothstep(.745,1.048,t)*.968)
        var w := r*weight
        var side_a := w*lip*cuts[i].y
        var side_b := w*(2.-lip)*cuts[i].z
        var left := p+(-along+lean*direction)*side_a
        var right := p+(along+lean*direction)*side_b
        var h := w*keel
        var body := normal*h
        var ridge := p+body
        var ring := PackedVector3Array([left-body*.34,left,
            p-along*w*.113+body*.77,ridge+body*.46,
            p+along*w*.097+body*.81,right,right-body*.38,
            p+along*w*.17-body*.67,p-body,p-along*w*.17-body*.67])
        if i==0: _cap(p,ring,-direction,Color(key,shade,.81,.38))
        if i+1==cuts.size(): _cap(p,ring,direction,Color(key,shade,.95,1.0))
        if pin and absf(t-.76)<nearest:
            nearest = absf(t-.76)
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
                if spine:
                    c.b = 1.
                    c.g *= .68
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
    var curl := f(-.08,.246)
    var lift := f(-.091,.119)
    var primaries := rng.randi_range(9,12)
    var widest := f(1.33,1.56)
    var sweep := f(.78,1.07)
    var stretch := f(-.53,1.0)
    for i in primaries:
        var t := float(i)/(primaries-1)
        var p := _joint(t*.91+.04)
        var reach := widest*sin(t*2.61+.292)
        var q := Vector3(.66*sweep+reach*.55+f(-.067,.064),.17+t*1.52+f(-.055,.052),
            p.z+.11*sin(t*4.29)+f(-.086,.096))
        q.x *= 1.-.18*stretch
        q.y += stretch*(.25+.072*sin(PI*t))
        q.z += stretch*(.21-.34*t)
        var h := p.lerp(q,.41)+Vector3(-.204*t,.217-.054*t+lift,curl)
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
