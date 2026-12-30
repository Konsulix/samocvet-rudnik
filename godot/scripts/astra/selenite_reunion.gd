## A single sword parts along its perfect cleavage. Each lamella keeps
## both ends of the parent crystal, including its oblique termination.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Blade := preload("res://scripts/astra/selenite_blade.gd")
const STEPS := 54

var plates := Batch.new()
var rng := RandomNumberGenerator.new()
var foot: Vector3
var axis: Basis
var low: float
var high: float
var reach: float
var swing: float
var crest: float
var drift: float
var skew: float
var hand: float
var offset := Vector3.ZERO
var shoulder: float
var pin: Array
var color_pin: Array
var ribbons := PackedVector2Array()
var rest_normals := PackedVector3Array()

func roll(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func build(sd: int,side: float,haze: float,age: float,stage := 0) -> void:
    rng.seed = sd ^ 0xD17E
    hand = side
    var length := roll(2.46,2.94)*(1.0-stage*0.046)
    var width := roll(0.43,0.62)
    var rake := hand*roll(0.66,0.96)
    var lean := hand*roll(-0.22,0.31)
    foot = Vector3(-lean*0.51-hand*0.09,-0.063,0.0)
    axis = Basis(Vector3.BACK,-lean)*Basis(Vector3.RIGHT,roll(-0.15,0.074))
    axis *= Basis(Vector3.UP,hand*roll(-0.28,0.04))
    low = roll(0.25,0.54)
    high = length-width*absf(rake)-roll(0.10,0.29)
    reach = roll(0.75,0.98)
    swing = hand*roll(0.86,1.43)
    crest = roll(-0.34,0.40)
    drift = roll(-0.18,0.21)
    skew = roll(0.04,0.37)
    var count := rng.randi_range(3,5)
    var thickness := roll(0.36,0.48)
    shoulder = roll(1.34,2.10)
    var next := -1.0
    var sprout := RandomNumberGenerator.new()
    sprout.seed = sd ^ 0xEB15
    for i in count:
        var begin := next
        next = (2.0*(i+roll(0.72,1.29))/count-1.0) if i<count-1 else 1.0
        var mid := (begin+next)*0.5
        var pack := mid*thickness*0.5
        var spread := reach*(mid+skew)
        ribbons.append(Vector2(pack,spread))
        var w := width*roll(0.78,1.11)
        # Keep each blade and its steps inside its own cleavage interval.
        var half_slot := (next-begin)*thickness*0.24
        var depth := 2.0*half_slot/w
        var top := length+mid*drift-roll(0,0.14)
        var b := Blade.new(foot,axis,w,top,depth,rake+roll(-0.05,0.05),rng,haze+0.1,age)
        offset = Vector3.ZERO
        lamella(b,pack,spread)
        if i==count-1:
            var y := high+0.013
            pin = [foot+axis*point(Vector3(0,y,0),pack,spread),Vector3.BACK]
            color_pin = [foot+axis*Vector3(0.08*hand,top-0.31,pack),axis.z]
        # Thin steps follow their parent over part of the bend, each
        # with its own cleaved, slanting end and its own path through glass.
        var ledges := 3 if i==0 or i==count-1 else 1
        for j in ledges:
            var outward := hand*signf(mid) if absf(mid)>0.01 else hand
            var size := w*sprout.randf_range(0.29,0.58)
            var a := sprout.randf_range(0.24,0.59) if j!=0 else 0.0
            var span := sprout.randf_range(0.31,0.44) if j!=0 else sprout.randf_range(0.49,0.84)
            var x := outward*w*sprout.randf_range(0.37,0.52)
            if j==2: x *= -0.91
            offset = Vector3(x,a*top,w*depth*sprout.randf_range(-0.50,0.50))
            var b2 := Blade.new(foot,axis,size,span*top,sprout.randf_range(0.22,0.53),
                    rake*sprout.randf_range(0.69,1.28),sprout,haze+0.23,age)
            b2.depth = minf(b2.depth,half_slot*0.82/b2.radius)
            var room := half_slot-b2.depth*b2.radius
            offset.z = clampf(offset.z,-room,room)
            lamella(b2,pack,spread)

# At each height the cross sections are still parallel. The outer
# lamellae travel furthest and the pack closes again before the apex.
func point(p: Vector3,pack: float,spread: float) -> Vector3:
    var t := clampf((p.y-low)/(high-low),0.0,1.0)
    var u := t+crest*t*(1.0-t)
    var lift := pow(maxf(0.0,sin(PI*u)),shoulder)
    var turn := swing*smoothstep(0.0,0.9,sin(PI*t))*0.9
    var depth := p.z+pack+spread*lift*0.26
    var x := p.x*(1.0-lift*0.19)+drift*lift
    var c := cos(turn)
    var s := sin(turn)
    return Vector3(c*x+s*depth+hand*spread*lift,p.y,c*depth-s*x)

# Clip a facet into horizontal courses before bending it. The original
# crystal coordinates travel with the surface for the internal ray.
static func below(poly: PackedVector3Array,y: float,keep_low: bool,coord := 1) -> PackedVector3Array:
    var result := PackedVector3Array()
    var a := poly[-1]
    for b in poly:
        if (a[coord]<y)!=(b[coord]<y):
            result.append(a.lerp(b,(y-a[coord])/(b[coord]-a[coord])))
        if (b[coord]<y)==keep_low: result.append(b)
        a=b
    return result

func lamella(b: Blade,pack: float,spread: float) -> void:
    var planes := b.shape()
    if offset.y==0.0: planes.append(Plane(Vector3.DOWN,0.029/b.radius))
    for k in planes.size():
        var poly := Blade.facet(planes,k,b.high+4.0)
        for x in [-0.5,0.0,0.5,2.0]:
            if poly.size()<3: break
            var section := below(poly,x,true,0)
            if section.size()>=3:
                strip(section,planes[k].normal,b,pack,spread)
            poly=below(poly,x,false,0)

func strip(poly: PackedVector3Array,n: Vector3,b: Blade,pack: float,spread: float) -> void:
    var uv := Vector2(b.depth,b.rake)
    var color := Color(b.slip,b.frost,minf(b.damage,1.0),0)
    # The leaf batch lives outside the optical neighbour list. Use its
    # vacant index for the height of each ledge above the lower weld.
    var uv2 := Vector2(b.radius,offset.y-low)
    var lower := INF
    var upper := -INF
    for p in poly:
        lower=minf(p.y,lower)
        upper=maxf(p.y,upper)
    for j in STEPS+2:
        var y := (lerpf(low,high,j/float(STEPS))-offset.y)/b.radius if j<=STEPS else INF
        if y<lower: continue
        var patch := poly if y>=upper else below(poly,y,true)
        if patch.size()>=3:
            var pos := PackedVector3Array()
            var normals := PackedVector3Array()
            var rest := PackedVector3Array()
            for p in patch:
                var q := p*b.radius+offset
                var center := point(q,pack,spread)
                var dx := (point(q+Vector3.RIGHT*0.01,pack,spread)-center)*100.0
                var dy := (point(q+Vector3.UP*0.0007,pack,spread)-point(q-Vector3.UP*0.0007,pack,spread))/0.0014
                var scale_x := dx.length()
                dx /= scale_x
                var dz := dx.cross(Vector3.UP)
                # Inverse transpose of the local shear, including
                # the twist of the sheet across its width.
                var norm := dx*(n.x/scale_x)+dz*n.z
                norm.y = n.y-norm.dot(dy)
                normals.append(axis*norm.normalized())
                pos.append(foot+axis*center)
                rest.append(q)
            for m in range(2,patch.size()):
                if (patch[m]-patch[0]).cross(patch[m-1]-patch[0]).length_squared()<1e-14: continue
                for idx in [0,m,m-1]:
                    plates.vertex(pos[idx],normals[idx],color,uv)
                    plates.film.append(uv2)
                    var p := patch[idx]
                    var q := rest[idx]
                    rest_normals.append(n)
                    plates.optical.append(p.x)
                    plates.optical.append(p.y)
                    plates.optical.append(p.z)
                    plates.optical.append(b.high)
                    plates.rotations.append(q.x)
                    plates.rotations.append(q.y)
                    plates.rotations.append(q.z)
                    plates.rotations.append(ribbons.size()-1)
        if y>=upper: break
        poly=below(poly,y,false)
        if poly.size()<3: break

# CPU positions are the fully open envelope for culling and weighing.
# CUSTOM1 supplies unbent coordinates and the ribbon index.
func bind(mat: ShaderMaterial) -> void:
    plates.normals=rest_normals
    mat.set_shader_parameter("cleft_span",high-low)
    mat.set_shader_parameter("weld",foot)
    mat.set_shader_parameter("growth_axis",axis)
    mat.set_shader_parameter("cleavage",Vector4(low,crest,shoulder,swing))
    mat.set_shader_parameter("sides",Vector2(hand,drift))
    var values := ribbons.duplicate()
    values.resize(5)
    mat.set_shader_parameter("ribbons",values)
