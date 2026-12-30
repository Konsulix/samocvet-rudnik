## The material coordinate system is continuous from the fresh plane
## through the etched fossils, down the exposed laminae and onto the back.
extends RefCounted

const Frond = preload("res://scripts/astra/fern_frond.gd")
var tilt: Vector2
var fault: Vector2
var phase: Vector2
var widths := PackedVector2Array()
var specimens: Array[Frond] = []
var pockets: Array[Vector3] = []
var damage := 0
var habit := 0
var odd := false
var twin := false
var reprise := false
var hinge := Vector2.ZERO
var fold := 0.0
var face_sign := 1.0
var guide := Vector2.DOWN
var opening := 0.0
var shore := Vector2.ZERO
var offset := Vector2.ZERO
var crop := 1.0
var scar := Vector2.RIGHT
var roll: RandomNumberGenerator

func _init(rng: RandomNumberGenerator) -> void:
    tilt = Vector2(rng.randf_range(0.14, 0.345) * (-1 if rng.randi() & 1 else 1),
        rng.randf_range(-0.095, 0.10))
    fault = Vector2.from_angle(rng.randf_range(0.0, TAU))
    phase = Vector2(rng.randf() * TAU, rng.randf() * TAU)

func _f(a: float, b: float) -> float:
    return roll.randf_range(a,b)

func _side() -> float:
    return -1.0 if roll.randi()&1 else 1.0

func _choose(names: Array) -> String:
    return names[roll.randi_range(0,names.size()-1)]

func _lay(tag: String, mid: Vector2, along: Vector2, length: float, across: float) -> void:
    var press := Frond.new(tag,mid,along,length,across)
    for p in press.samples:
        # The matrix ends before the fossil does. Secondary bits of litter
        # can disappear almost completely into an adjacent break.
        var limit := crop if specimens.is_empty() else crop*0.84
        var q := offset + (p-offset)*limit
        if not specimens.is_empty() and q.length()>1.04: continue
        widths.append(q)
    specimens.append(press)

func lay_out(recipe: Dictionary, rng: RandomNumberGenerator, share: Dictionary) -> void:
    roll = rng
    habit = recipe.plan.x
    reprise = recipe.reprise
    twin = recipe.twin
    odd = recipe.odd
    opening = share.open
    var hand := _side()
    var turn := _f(-0.72,0.72)
    if twin or reprise: turn *= 0.44
    guide = Vector2.DOWN.rotated(turn)
    shore = guide.orthogonal()*hand
    offset = shore*_f(-0.16,0.16)+guide*_f(-0.23,0.24)
    crop = _f(0.71,0.94) + opening*0.080
    if reprise: crop = 1.02
    var wide := lerpf(0.43,0.69,opening)
    for j in 17:
        var a := TAU*j/17.0
        widths.append(offset*0.56 + (guide*cos(a)*0.77 + shore*sin(a)*wide)*_f(0.82,1.08))
    var s := _f(0.92,1.12)*hand
    var tag := _choose(["fern","fern","eremopteris","frond_a","frond_b"])
    if reprise:
        _lay(_choose(["frond_a","frond_b"]),Vector2.ZERO,guide,1.97,hand*0.77)
    else:
        match habit:
            0: # Plume, sometimes only one side of the pinna survives.
                _lay(tag,Vector2.ZERO,guide,_f(2.07,2.58),s)
            1: # Fronds fallen at different angles, no common root.
                _lay(tag,shore*_f(-0.33,-0.06),guide,_f(1.69,2.31),s*0.86)
                var twig := _choose(["redwood","frond_a","fern","redwood","frond_b"])
                if twig==tag: twig = "redwood"
                var cross := guide.rotated(_side()*_f(0.42,2.76))
                _lay(twig,shore*_f(0.19,0.40)+guide*_f(-0.46,0.38),cross,_f(1.38,2.26),-s*0.88)
            2: # A scan of a woolly shoot and a separate mature impression.
                var young := _choose(["bracken_c","bracken_a","bracken_b","bracken_a"])
                var mid := -shore*_f(0.06,0.23)-guide*0.06
                _lay(young,mid,guide,_f(1.81,2.14),s*_f(0.94,1.20))
                # Keep the coiled tips. Let the cut take the stem instead.
                for p in specimens[0].samples:
                    if p.dot(guide)>0.42: widths.append(p*1.02)
                var cross := guide.rotated(hand*_f(-0.68,0.74))
                var other := _choose(["redwood","fern","frond_b","eremopteris","curl_a","curl_b"])
                var at := shore*_f(0.22,0.48)-guide*_f(0.13,0.61)
                var extent := _f(1.42,2.11)
                if other.begins_with("curl"): extent *= 0.63
                _lay(other,at,cross,extent,-s*0.86)
            3:
                _lay("maidenhair",Vector2.ZERO,guide,_f(1.98,2.40),s)
            4: # The petiole enters from the top of the original scan.
                _lay("ginkgo",Vector2.ZERO,-shore,_f(1.59,1.87),s*0.92)
            5:
                _lay("redwood",-shore*0.11,guide,_f(2.06,2.51),s*_f(1.05,1.41))
                _lay("redwood",shore*_f(0.30,0.53)+guide*_f(-0.77,0.65),
                    guide.rotated(_side()*_f(0.18,1.18)),_f(1.12,1.72),-s)
            6:
                _lay("calamites",Vector2.ZERO,-guide,_f(2.25,2.75),s*_f(0.97,1.21))
            7:
                _lay("palm",Vector2.ZERO,shore,_f(2.11,2.41),s)
            8:
                _lay("annul2",-shore*0.06,guide,_f(2.31,2.98),s*1.14)
                if roll.randf()<0.67:
                    _lay("annul2",shore*0.49-guide*_f(0.33,0.93),guide.rotated(_f(-1.40,1.41)),1.57,-s)
            9:
                _lay("lepido",Vector2.ZERO,guide,_f(2.25,2.84),s*_f(1.56,2.06))
    if odd:
        hinge = guide.rotated(_side()*_f(0.62,1.42))
        fold = _f(0.82,1.12)
    scar = guide.rotated(_side()*_f(0.10,1.07))*_side()

func reserve(site: Vector2, radius: float) -> void:
    pockets.append(Vector3(site.x,site.y,radius))
    for j in 16:
        widths.append(site + Vector2.from_angle(TAU*j/16.0)*radius)

func density(p: Vector2) -> float:
    var d := specimens[0].density(p)
    if specimens.size()>1: d = maxf(d,0.85*specimens[1].density(p))
    return d

func height(p: Vector2) -> float:
    var z := (p.dot(tilt) + 0.036 * absf(p.dot(fault) - 0.17)
        + 0.012 * sin(p.x * 4.6 + p.y * 1.7 + phase.x) * sin(p.y * 5.2 + phase.y)
        + 0.004 * sin(p.x * 7.5 - p.y * 8.3 + phase.x))
    if odd:
        # Kink bands of compressed shale. The whole bed, even its
        # weathered back, has been folded after the plant was buried.
        var u := p.dot(hinge)+0.085*sin(p.dot(guide)*2.1+phase.y)
        z += fold*(0.15-absf(u+0.10)+0.86*absf(u-0.37)+0.76*absf(u+0.57))
    return z

func at(p: Vector2, z := 0.0) -> Vector3:
    return Vector3(p.x,p.y,face_sign*height(p)+z)

func normal(p: Vector2) -> Vector3:
    var h := height(p)
    return Vector3((h-height(p+Vector2(0.012,0)))*face_sign,
        (h-height(p+Vector2(0,0.012)))*face_sign,0.012).normalized()

func anchor() -> Vector2:
    var result := Vector2.ZERO
    var best := -INF
    for p in specimens[0].samples:
        var score := density(p) - p.length_squared()*0.76 - 0.93*maxf(0.0,p.dot(scar))
        if score>best:
            best = score
            result = p
    return result
