## An associated mineral grows on a part of the lip with an open view.
## The whole spray is batched together with the opaque contact minerals.
extends RefCounted

const Druse := preload("res://scripts/astra/fluorite_druse.gd")
const Batch := preload("res://scripts/astra/batch.gd")
enum Form { BARITE = 4, CROCOITE, GOLD }

var rng := RandomNumberGenerator.new()
var crust: Druse
var batch: Batch
var kind: Form
var id: String
var label: String
var pin := Vector3.ZERO
var normal := Vector3.ZERO
var hand := 1.0

func _init(seed_v: int, druse: Druse) -> void:
    rng.seed = seed_v ^ 0x6ab285c1
    crust = druse
    batch = druse.mesh

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func _clearance(p: Vector3) -> float:
    var margin := INF
    for c in crust.cells:
        margin = minf(margin, c.margin(p))
    return margin

func _seat() -> Vector3:
    var best := -INF
    var foot := crust.bed.pin(Vector3.ZERO)
    for i in 86:
        var turn := _f(0.038,0.462)
        var p := crust.bed.pin(crust.bed.radial(turn,_f(0.62,0.92)))
        if not p.is_finite() or p.z < 0.17:
            continue
        var mid := p + Vector3(signf(p.x)*0.084,0.21,0.12)
        var gap := minf(_clearance(p),_clearance(mid))
        gap = minf(gap,_clearance(mid+Vector3(0,0.19,0.056)))
        var score := 2.45*minf(0.22,gap) + 0.47*p.z - 0.32*absf(absf(p.x)-0.53)
        score += 0.13*p.y + _f(0.0,0.046)
        if score > best:
            foot = p
            best = score
    hand = 1.0 if foot.x > 0 else -1.0
    return foot

func grow(chance: float) -> void:
    if chance >= 0.44:
        return
    var foot := _seat()
    crust.bed.shade_root(foot,0.19 if chance < 0.33 else 0.107,0.92)
    if chance < 0.18:
        # Broad blades overhang the foot. A soft penumbra separates
        # the white tips from a light shelf without tinting the blades.
        if crust.bed.pale:
            crust.bed.shade_root(foot,0.34,0.76)
        kind = Form.BARITE
        id = "barite"
        label = "Barite fan"
        _fan(foot,_f(0.40,0.50), _f(-0.15,0.37))
    elif chance < 0.33:
        kind = Form.CROCOITE
        id = "crocoite"
        label = "Crocoite"
        var tilt := _f(0.02,0.45)
        _fan(foot,_f(0.43,0.58), tilt)
        for i in 2:
            var delta := -0.13 if i==0 else 0.097
            var at := crust.bed.pin(foot + Vector3(delta*hand,0,-0.036))
            if at.is_finite() and _clearance(at) > -0.02:
                crust.bed.shade_root(at,0.088,0.82)
                _fan(at,_f(0.18,0.30),tilt+delta*3.4,true)
    else:
        kind = Form.GOLD
        id = "gold"
        label = "Wire gold"
        _twig(foot, _f(0.12,0.48)*hand, _f(0.51,0.66), 0.019, 3)
        _twig(foot, _f(-0.83,-0.56)*hand, _f(0.23,0.34), 0.015, 2)
        _twig(foot, _f(0.83,1.27)*hand, _f(0.25,0.36), 0.016, 2)

# A waist and a bevel below a slightly tilted terminal plane. The local
# coordinate across a facet follows it even on a blade seen edge-on.
func _facet(a: Vector3, b: Vector3, c: Vector3, outward: Vector3, origin: Vector3,
        along: Vector3, across: Vector3, tint: float, cap: float) -> void:
    var n := (b-a).cross(c-a)
    if n.length_squared() < 1e-18:
        return
    n = n.normalized()
    if n.dot(outward) > 0.0:
        var temp := b
        b = c
        c = temp
    else:
        n = -n
    var uv := Vector2(kind, cap)
    for p: Vector3 in [a,b,c]:
        var v := p-origin
        batch.vertex(p,n,Color(tint,clampf(0.5+v.dot(across),0,1),clampf(v.dot(along),0,1)),uv)

func _prism(origin: Vector3, direction: Vector3, span: float, width: float, thick: float, twist: float) -> void:
    var axis := direction.normalized()
    var right := axis.cross(Vector3.BACK).normalized().rotated(axis,twist)
    var north := right.cross(axis)
    var along := axis / span
    var across := right * (0.50 / width)
    var gold := kind == Form.GOLD
    var plate := kind == Form.BARITE
    var indent := _f(0.25,0.53) if plate else _f(0.12,0.24)
    var r := 1.0 - indent
    var coords := [Vector2(-1,-r),Vector2(-r,-1),Vector2(r,-1),Vector2(1,-r),
            Vector2(1,r),Vector2(r,1),Vector2(-r,1),Vector2(-1,r)]
    var slope := _f(-0.83,0.83)
    var tint := _f(0.14,1.0)
    var prev := PackedVector3Array()
    for j in 3:
        var points := PackedVector3Array()
        var taper := 1.0
        if j==0:
            taper = 0.36 if plate else 0.77
        elif j==2:
            taper = 0.43 if plate else 0.69
        var h := -0.07 if j==0 else (1.0 if j==2 else (0.78 if plate else 0.92))
        if gold:
            taper = [0.87,1.0,0.56][j]
            h = [-0.19,0.71,1.16][j]
        var center := origin + h*span*axis
        for pair: Vector2 in coords:
            var x := pair.x*width*taper
            points.append(center+right*x+north*(pair.y*thick*taper)+axis*(x*slope))
        for i in points.size():
            var a := points[i-1]
            var b := points[i]
            if j != 0:
                var c := prev[i-1]
                var d := prev[i]
                var out := ((b+a)*0.5-center).slide(axis)
                _facet(a,b,d,out,origin,along,across,tint,j*0.27)
                _facet(a,d,c,out,origin,along,across,tint,j*0.27)
            if j != 1:
                _facet(a,b,center,axis if j==2 else -axis,origin,along,across,tint,1.0)
        prev = points

func _fan(foot: Vector3, span: float, tilt: float, young := false) -> void:
    var plate := kind == Form.BARITE
    for row in (1 if young else 3):
        var count := rng.randi_range(6,9) if plate else rng.randi_range(13,20)
        if young:
            count = rng.randi_range(6,10)
        var spread := [0.94,1.13,1.33][row] as float
        if not plate:
            spread *= 0.53
        var shift := Vector3.ZERO
        if not plate:
            shift = Vector3(sin(tilt)*0.024,-0.015,0.008)
        for j in count:
            var slope := ((j+_f(0.07,0.95))/count - 0.5)*2.0
            var angle := tilt + spread*slope
            if not plate:
                angle += _f(-0.17,0.17) + 0.21*(row-1)
            var dir := Vector3(sin(angle)*hand, cos(angle), _f(0.15,0.34)+0.40*row).normalized()
            var length := span * (1.0-0.21*row) * (1.0-0.29*absf(slope))
            length *= _f(0.86 if plate else 0.67,1.14)
            var wide := length * (_f(0.114,0.181) if plate else _f(0.014,0.042))
            var thick := wide * (_f(0.19,0.37) if plate else _f(0.77,1.05))
            var start := foot + Vector3(sin(angle)*hand*0.029,-0.013,0.012*row) + shift
            if not plate:
                var location := crust.bed.pin(start + Vector3(_f(-0.074,0.074),0,_f(-0.054,0.054)))
                if location.is_finite() and absf(foot.y-location.y) < 0.085:
                    start = location - Vector3.UP*0.016
            if _clearance(start+dir*length*0.61) < 0.25*wide:
                dir = (dir + Vector3.BACK*0.54).normalized()
            _prism(start,dir,length,wide,thick,_f(-0.73,0.73))
            if not young and row==0 and j==floori(count*0.5):
                pin = start + length*dir
                normal = dir

func _twig(start: Vector3, angle: float, length: float, width: float, level: int) -> void:
    var p := start
    var steps := 4 if level > 0 else 2
    var depth := _f(0.19,0.56)
    var turn := -1.0 if rng.randf() < 0.5 else 1.0
    for i in steps:
        var a := angle + _f(-0.34,0.34)
        var dir := Vector3(sin(a),cos(a),depth).normalized()
        var h := length*_f(0.75,1.23)/steps
        if _clearance(p+dir*h)<width:
            dir = (dir+Vector3.BACK*1.1).normalized()
        var w := width*(1.0-0.46*float(i)/steps)
        _prism(p,dir,h,w,0.69*w,_f(-0.78,0.78))
        p += dir*h
        if i==steps-1 or rng.randf()<0.47:
            var twig := dir.rotated(Vector3.BACK, _f(-0.68,0.68))
            var tip := w*_f(1.13,1.86)
            _prism(p-twig*tip*0.74,twig,tip*1.72,tip,tip*0.87,angle)
        if level==3 and i==2:
            pin = p
            normal = dir
        if level>0 and i<steps-1:
            turn = -turn
            _twig(p,angle+turn*_f(0.72,1.19),length*_f(0.35,0.59),width*0.65,level-1)
        elif level>0:
            _twig(p,angle+turn*_f(0.03,0.62),length*0.26,width*0.52,level-1)
