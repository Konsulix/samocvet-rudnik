## Secondary growth. Colonies originate in the seams, on crystal faces
## or at the roots of filaments. Small grains never scatter in empty space.
extends RefCounted

const Grain := preload("res://scripts/astra/sphalerite_grain.gd")
const Host := preload("res://scripts/astra/sphalerite_host.gd")
const Poly := preload("res://scripts/astra/alex_poly.gd")

var rng := RandomNumberGenerator.new()
var young: Array[Grain] = []
var pin: Array
var layers := 0
var avoid := Vector3(0.,-9.,0.)

func _init(seed_v: int) -> void:
    rng.seed=seed_v ^ 0x574ac03

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func _bud(p: Vector3, direction: Vector3, radius: float, spin: float) -> void:
    var g := Grain.new(rng.randi(),p,Grain.orient(direction,spin),radius,
            _f(.68,1.39),_f(.38,.93),_f(.34,.82),_f(.41,1.0),true)
    young.append(g)

func _exposed(point: Vector3, gems: Array[Grain], parent: Grain) -> bool:
    for g in gems:
        if parent==g: continue
        if g.gap(point)<-.006: return false
    return true

# Choose by projected face area, among actual surviving unclipped faces.
# Successively smaller copies track all the original corner truncations.
func terraces(gems: Array[Grain]) -> void:
    var maximum := -1.
    var anchor := Vector3.ZERO
    var outward := Vector3.UP
    var mother: Grain
    for i in mini(6,gems.size()):
        var g := gems[i]
        for j in g.original:
            var poly := g.crystal.faces[j]
            if poly.size()<3: continue
            var n := (g.frame*g.inverse(g.crystal.planes[j].normal)).normalized()
            var cos_a := n.dot(Grain.EYE)
            if cos_a<.23: continue
            var p := g.world(Poly.mean(poly))
            var area := 0.
            for k in poly.size():
                area+=(g.world(poly[k-1])-p).cross(g.world(poly[k])-p).length()
            var score := area*cos_a*(1.+.42*p.z)
            if not _exposed(p,gems,g): score*=.039
            if score>maximum:
                mother=g
                anchor=p
                outward=n
                maximum=score
    var steps := rng.randi_range(3,5)
    var tangent := outward.cross(Vector3.UP).normalized()
    var height := 0.
    var unit := clampf(sqrt(maximum),.31,1.35)
    var shift := (tangent*_f(-.187,.187)+outward.cross(tangent)*_f(-.156,.136))*unit
    for i in steps:
        var k := float(i+1)/steps
        var fraction := 1.-k*.69+_f(-.045,.044)
        height+=unit*_f(.008,.021)
        var center := mother.center.lerp(anchor+shift,1.-fraction)+outward*height
        var child := Grain.new(mother.source,center,mother.frame,mother.scale*1.48*fraction,
                mother.stretch,mother.habit,mother.age,_f(.32,.68))
        child.salt=fmod(mother.salt+k*.24,1.)
        gems.append(child)
        layers+=1
        pin=[anchor+outward*height+shift*(1.-fraction),outward]

# Use a broken edge as the nucleation site. A colony can straddle two
# facets, but the centre of every small grain is set beneath its parent.
func _ridge(g: Grain, p: Vector3) -> Vector3:
    var best := INF
    var chosen := p
    for face in g.crystal.faces:
        for i in face.size():
            var a := g.world(face[i-1])
            var b := g.world(face[i])
            if a.distance_to(b)<.053: continue
            var q := Geometry3D.get_closest_point_to_segment(p,a,b)
            var error := p.distance_squared_to(q)-.012*minf(.6,a.distance_to(b))
            if error<best:
                best=error
                chosen=q
    return chosen

func shoulder(g: Grain, ray: Vector3, length: float, radius: float, count: int) -> void:
    var twist := _f(.0,TAU)
    var cross_axis := ray.cross(Vector3.BACK).normalized()
    for i in count:
        var t := (float(i)+_f(-.32,.32))/count
        var lateral := cross_axis*_f(-.166,.166)
        var axis := (ray.lerp(Vector3.UP,length*t)+lateral).normalized()
        var point := g.center+axis*g.reach(axis)
        var seam := _ridge(g,point)
        var r := radius*_f(.22,1.16)*(1.-.31*t)
        point=point.lerp(seam,.67+.24*cos(7.*i+twist))
        axis=(point-g.center).normalized()
        var p := g.center+axis*g.reach(axis)
        var d := axis+Vector3(_f(-.2,.2),_f(-.34,.31),_f(-.22,.19))
        _bud(p-axis*r*(.226+.088*sin(12.*t)),d,r,twist+_f(-.46,.63))

func strings(points: PackedVector3Array, hand: float) -> void:
    for i in points.size():
        if rng.randf()>.72: continue
        var normal := Vector3(hand*(1. if i%2==0 else -1.),.61,.39)
        _bud(points[i],normal,_f(.027,.073),_f(0.,TAU))

# A short seam emerging from a larger foot. The exposed islands vary in
# length and density. Save contact shadows in the same 96x96 surface map.
func pockets(rock: Host, gems: Array[Grain]) -> void:
    for group in rng.randi_range(2,5):
        var start := Vector3.ZERO
        var accepted := false
        for attempt in 26:
            var a := _f(-1.39,1.39) if group<2 else _f(.0,TAU)
            var xz := Vector2(sin(a),cos(a))*rock.size*_f(.55,.893)
            var p := rock.footing(xz)
            if p.distance_to(avoid)<.32: continue
            if p.y<-.148 or not _exposed(p,gems,null): continue
            start=p
            accepted=true
            break
        if not accepted: continue
        var drift := Vector2(_f(-1.,1.),_f(-.64,.64)).normalized()
        var radius := _f(.082,.154)
        var tilt := Vector3(_f(-.62,.62),.97,_f(.05,.46))
        var spin := _f(.0,TAU)
        for i in rng.randi_range(9,24):
            var k := _f(-.99,1.)
            var xz := Vector2(start.x,start.z)+drift*k*.25
            xz+=Vector2(_f(-.078,.078),_f(-.068,.068))
            var p := rock.footing(xz)
            if p.distance_to(avoid)<.239: continue
            if p.y<-.167 or absf(p.y-start.y)>.19: continue
            var r := maxf(.024,radius*_f(.28,1.21)*(1.-.63*absf(k)))
            if i==0:
                p=start
                r=radius
            if not _exposed(p+Vector3.UP*r*.53,gems,null): continue
            var axis := tilt+Vector3(_f(-.36,.36),0.,_f(-.38,.38))
            _bud(p+Vector3.UP*r*.154,axis,r,spin+_f(-.86,.86))
            rock.shadow(p,r*1.055)
