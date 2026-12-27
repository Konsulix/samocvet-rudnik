## Composition is specified in root space. Basal faces, side facets
## and the contact with the ore have independent orientations.
extends RefCounted

const Table := preload("res://scripts/astra/barite_table.gd")
const Plan := preload("res://scripts/astra/barite_plan.gd")

var plan: Plan
var rng: RandomNumberGenerator
var cuts: RandomNumberGenerator
var plates: Array[Table] = []
var grown := {}


func _init(recipe: Plan) -> void:
    plan = recipe
    rng = recipe.dice(0x482743e)
    cuts = recipe.dice(0xb4e1f12)
    match recipe.form:
        Plan.Form.TABLET: _tablet()
        Plan.Form.CREST: _crest()
        Plan.Form.ROSE: _rose()
        Plan.Form.ANTIPODES: _antipodes()
        Plan.Form.LOOM: _loom()
        Plan.Form.QUILL: _quill()
    place_pins()


func place_pins() -> void:
    grown[Plan.HABITS[plan.form]] = [plates[0].pin(0.0,0.87)]
    grown[Plan.COLORS[plan.color]] = [plates[0].pin(-0.15,0.27)]
    if plan.zone != Plan.Zone.NONE:
        var level := 0.71 if plan.zone==Plan.Zone.IRON else 0.265
        grown[Plan.STRATA[plan.zone]] = [plates[0].pin(0.13,level)]
        grown[Plan.COLORS[plan.color]] = [plates[0].pin(-0.41,-0.13)]
    if plan.form == Plan.Form.ANTIPODES:
        grown[Plan.HABITS[plan.form]] = [plates[1].pin(0.0,0.64)]
    if plan.form == Plan.Form.QUILL:
        grown[Plan.HABITS[plan.form]] = [plates[0].pin(0.16*plan.mirror,0.12)]
        grown[Plan.COLORS[plan.color]] = [plates[0].pin(-0.46*plan.mirror,0.56)]
    if plan.form == Plan.Form.LOOM:
        var face := plates[2]
        var t := face.bend.x+face.bend.y*1.5
        grown[Plan.HABITS[plan.form]] = [face.pin(0,t/face.half.y)]
        grown[Plan.COLORS[plan.color]] = [plates[0].pin(0,0.84)]


func _range(a: float,b: float) -> float:
    return rng.randf_range(a,b)


static func frame(lean: float, lift: float, swivel: float) -> Basis:
    return Basis(Vector3.BACK,-deg_to_rad(lean))*Basis(Vector3.RIGHT,deg_to_rad(lift)) \
        *Basis(Vector3.UP,deg_to_rad(swivel))


func _blade(foot: Vector3, axes: Basis, size: Vector3, shape: float, angle: float,
        milk := 0.0) -> Table:
    var p := Table.new(foot + axes.y*size.y, axes, size, cuts, shape, angle,
        plan.haze + milk, plan.erosion)
    plates.append(p)
    return p


# A single, doubly terminated window with a few narrow side tables.
# Keep the middle of both broad cleavage faces open to the light.
func _quill() -> void:
    var s := plan.mirror
    var a := frame(s*_range(17.0,39.0),_range(-18.0,-3.0),_range(-18.0,15.0))
    var size := Vector3(_range(0.52,0.65),1.0,_range(0.198,0.284))
    var cut := _range(0.31,0.67)
    var angle := _range(33.0,53.0)
    var host := Table.new(Vector3.ZERO,a,size,cuts,cut,angle,plan.haze,plan.erosion)
    plates.append(host)
    # Stagger the heels. The main plate remains visible from both
    # sides while the lateral blades step down from one long edge.
    var side := -s if rng.randf()<0.5 else s
    var upper := _range(0.52,0.84)
    var rear := _range(0.25,0.73)
    var extent := _range(0.19,0.31)
    for j in 2:
        var n := rng.randi_range(3,5) if j==0 else rng.randi_range(0,2)
        var highest := upper if j==0 else _range(-0.09,0.31)
        var edge := _range(-0.96,-0.63)
        var depth := -rear if j==0 else _range(-0.54,0.17)
        var shoulder := _range(0.43,0.78)
        for i in n:
            var u := float(i+1)/n
            var top := highest-u*_range(0.39,0.86)
            var low := edge+_range(-0.087,0.07)
            var h := maxf(0.16,(top-low)*0.5)
            var w := _range(0.20,0.28)*(1.0-0.39*u)
            var margin := extent if j==0 else extent*0.43
            var x := side*(size.x-w*0.86+margin*u)
            var p := a*Vector3(x,low+h,(depth+u*_range(-0.42,0.19))*size.z)
            var b := a*frame(side*_range(-5.0,22.0)*u,_range(-8.0,8.0),_range(-28.0,24.0))
            plates.append(Table.new(p,b,Vector3(w,h,_range(0.075,0.136)),cuts,
                shoulder,angle,plan.haze+0.29,plan.erosion+0.21))
        side = -side


# A flat braid, not a twisting bundle. Each outer plate crosses the
# middle one, then the opposite edge crosses it from the other side.
func _loom() -> void:
    var lean := plan.mirror*_range(3.0,14.0)
    var a := frame(lean,_range(-15.0,4.0),_range(-12.0,12.0))
    var origin := Vector3(-plan.mirror*0.17,0.031,0.0)
    var swaps := rng.randi_range(3,4)
    var step := _range(1.08,1.37)/swaps
    var lane := _range(0.34,0.41)
    var gap := _range(0.197,0.245)
    var bias := _range(-0.027,0.062)
    var floor_y := -0.25
    var light := rng.randi_range(0,2)
    var leader := rng.randi_range(-1,1)
    var caps := []
    var drift := plan.dice(0xa32ba54)
    for i in 3:
        var path := PackedVector2Array()
        var column := i-1
        for j in swaps+1:
            var x := column*lane*_range(1.0,1.12) + bias*j
            var z := column*gap*(-1 if j%2==0 else 1)
            path.append(Vector2(x,z))
            if j<swaps:
                if j%2==0 and column<1:
                    column = -1-column
                elif j%2==1 and column> -1:
                    column = 1-column
        var tail := _range(0.73,0.95) if column==leader else _range(0.41,0.70)
        var tip := Vector2(column*_range(0.28,0.66)+_range(-0.18,0.18),_range(-0.36,0.35))
        var size := Vector3(lane*_range(0.433,0.485),(swaps*step+tail-floor_y)*0.5,
            gap*_range(0.38,0.468))
        var p := _blade(origin+a.y*floor_y,a,size,_range(0.43,0.89),_range(24.0,42.0))
        p.role = 4.0 if i==light else 3.0
        var first := step*drift.randf_range(-0.102,0.102)
        var rise_step := step-first/swaps
        p.bend = Vector4(first-floor_y-size.y,rise_step,swaps,i*Table.Fold.SLOTS)
        for j in path.size():
            var point := path[j]
            var rise := (path[j+1]-point)/rise_step if j<swaps else tip
            p.links.append(Vector4(point.x,point.y,rise.x,rise.y))
        var top := origin + a*Vector3(path[-1].x,swaps*step,path[-1].y)
        var along := Vector3(tip.x,1,tip.y)
        var grow := a*Basis(Quaternion(Vector3.UP,along.normalized()))
        if column==leader or rng.randf()<0.46:
            caps.append([top,grow,tail*along.length(),p])
    for cap in caps:
        _crown(cap[0],cap[1],cap[2],cap[3])
    for j in rng.randi_range(4,7):
        var sign_x := -1.0 if j%2==0 else 1.0
        var h := _range(0.20,0.45)
        var foot := origin + Vector3(sign_x*_range(0.19,0.42),-0.16,_range(0.21,0.34))
        _blade(foot,frame(lean+sign_x*_range(21.0,50.0),_range(-6.0,20.0),_range(-54.0,45.0)),
            Vector3(h*_range(0.32,0.72),h,h*_range(0.14,0.34)),_range(0.41,0.89),42.0)
    _elbows(drift)


# A few short tablets bud at exposed elbows. Their roots are points
# inside the parent's section at that knot, well clear of the crossing.
func _elbows(drift: RandomNumberGenerator) -> void:
    var count := drift.randi_range(1,3)
    var candidates := []
    for i in 3:
        var p := plates[i]
        for j in range(1,p.links.size()-1):
            if absf(p.links[j].x)>0.26:
                candidates.append([p,j])
    for step in mini(count,candidates.size()):
        var pair: Array = candidates.pop_at(drift.randi_range(0,candidates.size()-1))
        var p: Table = pair[0]
        var j: int = pair[1]
        var link := p.links[j]
        var side := signf(link.x)
        var largest := _range(0.11,0.21)
        var n := rng.randi_range(1,3)
        var at := Vector3(link.x,p.bend.x+j*p.bend.y,link.y)
        var angle := _range(-34.0,41.0)
        var shape := _range(0.42,0.81)
        for k in n:
            var u := float(k+1)/n
            var start := at+Vector3(side*(0.32+0.39*u)*p.half.x,0,(0.77-1.42*u)*p.half.z)
            var h := largest*(1.15-u*0.49)
            var b := p.axes*frame(side*(7.0+30*u),_range(-24,17),angle+_range(-8,8))
            var spur := _blade(p.center+p.axes*start-b.y*h*0.45,b,
                Vector3(h*_range(0.34,0.64),h,h*_range(0.18,0.31)),shape,43,0.16)
            spur.role = 1.0


func _crown(at: Vector3, b: Basis, reach: float, stalk: Table) -> void:
    var wide := stalk.half.x
    var deep := stalk.half.z
    var shoulder := _range(0.47,0.82)
    var angle := _range(34.0,53.0)
    var layers := rng.randi_range(1,3)
    var side := plan.mirror if rng.randf()<0.5 else -plan.mirror
    for i in layers:
        var s := float(i+1)/layers
        var root := at+b*Vector3(wide*side*_range(0.62,0.84),0.024,deep*_range(-0.55,0.28))
        var dir := b*frame(side*_range(2.0,18.0)*s,_range(-6.0,8.0),_range(-22.0,21.0))
        var h := reach*(0.93-_range(0.13,0.48)*s)
        _blade(root,dir,Vector3(wide*_range(0.56,0.84),h*0.5,deep*0.59),shoulder,angle)


# One structure with two chemistries. The replication includes the
# nicks of each crystal, even on the surface hidden from the camera.
func _pair(foot: Vector3, axes: Basis, size: Vector3, cut: float, angle: float) -> void:
    var snapshot := cuts.state
    var p := _blade(plan.joint*foot,plan.joint*axes,size,cut,angle)
    var normal := plan.joint.y
    var other := Basis(p.axes.x.bounce(normal),p.axes.y.bounce(normal),-p.axes.z.bounce(normal))
    cuts.state = snapshot
    var q := Table.new(p.center.bounce(normal),other,size,cuts,cut,angle,plan.haze,plan.erosion)
    q.flip_back()
    q.tint = 1.0
    plates.append(q)


func _antipodes() -> void:
    var n := rng.randi_range(5,8)
    var wide := _range(0.16,0.46)
    var swing := _range(28.0,46.0)
    var cut := _range(0.47,0.88)
    var angle := _range(33.0,54.0)
    var center := _range(-0.45,0.34)
    var drift := _range(-10.0,10.0)
    var swivel := _range(24.0,56.0)*plan.mirror
    var peak := 0
    var highest := 0.0
    for i in n:
        var t := 2.0*i/(n-1)-1.0
        var strength := exp(-2.11*(t-center)*(t-center))
        var h := (0.32+0.29*strength)*_range(0.84,1.15)
        var r := Vector3(h*_range(0.37,0.68),h,_range(0.067,0.116))
        var axes := frame(t*swing+drift+_range(-7.0,7.0),_range(-11.0,11.0),
                swivel+_range(-17.0,20.0))
        var foot := Vector3(t*wide,0.0,t*_range(-0.12,0.13)-0.055)
        if h*axes.y.y>highest:
            highest = h*axes.y.y
            peak = plates.size()
        _pair(foot,axes,r,cut,angle)
    for i in 2:
        var first := plates[i]
        plates[i] = plates[peak+i]
        plates[peak+i] = first
    var count := rng.randi_range(4,8)
    for i in count:
        var t := 2.0*i/(count-1)-1.0
        var h := _range(0.12,0.28)
        _pair(Vector3(0.49*t,0.0,_range(0.12,0.22)),
            frame(39.0*t+_range(-21.0,9.0),_range(4.0,22.0),-swivel+_range(-12.0,12.0)),
            Vector3(h*_range(0.41,0.83),h,h*_range(0.19,0.35)),cut,angle)


# A long, heavy table and its shorter, later generation. The second
# group crosses the principal cleavage instead of lining up with it.
func _tablet() -> void:
    var s := plan.mirror
    var lean := s*_range(6.0,25.0)
    var tilt := _range(-19.0,4.0)
    var swivel := s*_range(8.0,33.0)
    var a := frame(lean,tilt,swivel)
    var size := Vector3(_range(0.42,0.66),_range(0.78,1.00),_range(0.15,0.245))
    var foot := Vector3(-s*_range(0.0,0.18),-0.18,-0.01)
    var shape := _range(0.30,0.69)
    var angle := _range(40.0,57.0)
    var main := _blade(foot,a,size,shape,angle)
    var pair := rng.randf() < 0.62
    var count := rng.randi_range(1,3)
    for i in count:
        var w := float(i+1)/count
        var v := 1.0-w*_range(0.24,0.54)
        var at := foot-a.x*s*size.x*(0.39+0.38*w) - a.z*size.z*(0.45+1.42*w)
        _blade(at,frame(lean-s*_range(4.0,18.0)*w,tilt+_range(-7.0,8.0),swivel+s*9.0*w),
            Vector3(size.x*_range(0.49,0.84),size.y*v,size.z*0.57),shape,angle,0.04)
    if pair:
        var side := Vector3(-0.39*s,-0.15,0.16)
        var swing := -s*_range(14.0,43.0)
        _blade(side,frame(swing,_range(1.0,17.0),s*_range(-44.0,-11.0)),
            Vector3(_range(0.24,0.35),size.y*_range(0.42,0.70),size.z*0.74),shape,angle)
    var n := rng.randi_range(2,5)
    for i in n:
        var q := float(i)/(n-1)
        var at := foot + a.x*s*size.x*_range(0.16,0.76) + Vector3(0,0.015,_range(0.22,0.40))
        var h := (0.18+0.15*q)*_range(0.79,1.27)
        _blade(at,frame(s*(19.0+42.0*q),_range(-4.0,23.0),_range(-57.0,44.0)),
            Vector3(h*_range(0.45,0.86),h,h*_range(0.15,0.38)),shape,angle,0.20)
    main.mist *= 0.81


# Divergent books, viewed obliquely to the long, parallel sides.
func _crest() -> void:
    var s := plan.mirror
    var count := rng.randi_range(6,10)
    var sweep := _range(31.0,55.0)
    var lift := _range(-14.0,-2.0)
    var turn := _range(39.0,68.0)
    var spread := _range(0.17,0.43)
    var peak := _range(-0.46,0.29)
    var shape := _range(0.55,0.92)
    var angle := _range(36.0,51.0)
    var high := 0.0
    var hero := 0
    for i in count:
        var t := 2.0*i/(count-1)-1.0
        var h := (0.46+0.33*exp(-1.85*(t-peak)*(t-peak)))*_range(0.83,1.17)
        var a := frame(s*(sweep*t+_range(-5.0,7.0)),lift+_range(-8.0,11.0),
                s*(turn+_range(-12.0,12.0)-11.0*t))
        var foot := Vector3(s*t*spread,-0.17, -0.02-t*0.17)
        var p := _blade(foot,a,Vector3(h*_range(0.34,0.62),h,_range(0.062,0.125)),shape,angle)
        if p.center.y + h > high:
            high = p.center.y + h
            hero = i
    var leading := plates[hero]
    plates.remove_at(hero)
    plates.push_front(leading)
    var off := Vector3(s*_range(-0.34,0.25),-0.12,0.28)
    var n := rng.randi_range(3,6)
    for i in n:
        var t := float(i)/(n-1)
        var h := _range(0.22,0.38)+t*0.11
        _blade(off+Vector3(s*(t-0.54)*0.46,0.0,0.07*t),
                frame(s*(t*62.0-42.0),_range(8.0,28.0),-s*turn*_range(0.53,0.97)),
                Vector3(h*_range(0.48,0.77),h,h*0.19),shape,angle,0.09)


# A rosette is built in ranks. Smaller blades close the heart.
# The opposing tiers turn away, so the back has its own flower.
func _rose() -> void:
    var body := frame(_range(-35.0,35.0),_range(-28.0,2.0),_range(-19.0,19.0))
    var counts := [rng.randi_range(5,6),rng.randi_range(7,9),rng.randi_range(8,11),
        rng.randi_range(6,9),rng.randi_range(4,6)]
    var sharp := _range(0.39,0.74)
    var openness := _range(-7.0,7.0)
    var full := _range(0.86,1.10)
    var offset := Vector3(_range(-0.06,0.06),_range(-0.06,0.06),0.0)
    for row in 5:
        var facing := 1.0 if row<3 else -1.0
        var lean: float = [56.0,29.0,0.0,-32.0,-58.0][row]+openness*facing
        var length: float = [0.287,0.410,0.535,0.413,0.289][row]
        var width: float = [0.197,0.294,0.366,0.328,0.229][row]*full
        var phase := _range(0.0,90.0)
        var slant := _range(-16.0,16.0)
        var count: int = counts[row]
        for j in count:
            var phi := phase+360.0*(j+_range(-0.13,0.13))/count
            var a := body*frame(phi,lean+_range(-6.0,7.0),slant+_range(-11.0,11.0))
            var h := length*_range(0.89,1.08)
            var w := width*_range(0.82,1.17)
            var axial: float = [0.091,0.032,0.0,-0.047,-0.081][row]
            var heart := body*(offset*axial*8.0+Vector3.BACK*(axial+_range(-0.026,0.025)))
            var foot := heart+a.y*_range(-0.057,0.018)
            _blade(foot,a,Vector3(w,h,h*_range(0.101,0.189)),
                sharp,_range(34.0,49.0),0.09)
    # A few much shorter tables rise out of the junction at the centre.
    var n := rng.randi_range(3,5)
    var at := _range(0.0,120.0)
    for j in n:
        var phi := at+360.0*j/n+_range(-11,11)
        var a := body*frame(phi,_range(43,65),_range(-15,15))
        _blade(body*(Vector3.BACK*0.20+offset*0.74),a,
            Vector3(_range(0.087,0.115),_range(0.142,0.188),_range(0.022,0.048)),
            sharp,_range(31,54),0.28)
    var hero: Table = plates[counts[0]]
    plates[counts[0]] = plates[0]
    plates[0] = hero
