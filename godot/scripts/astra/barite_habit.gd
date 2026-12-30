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


func _init(recipe: Plan, external_sites := false) -> void:
    plan = recipe
    rng = recipe.dice(0x482743e)
    cuts = recipe.dice(0xb4e1f12)
    if external_sites: return
    match recipe.form:
        Plan.Form.TABLET: _tablet()
        Plan.Form.CREST: _crest()
        Plan.Form.ROSE: _rose()
        Plan.Form.ANTIPODES: _antipodes()
        Plan.Form.VEINS: _window()
        Plan.Form.SHEAF: _sheaf()
        Plan.Form.FLOATER:
            Plan.Free.grow(rng,_floating_plate,_range(1.76,2.1),_range(0.35,0.56),rng.randi_range(2,6))
    place_pins()


func place_pins() -> void:
    var habit: String = Plan.HABITS[plan.form]
    var color: String = Plan.COLORS[plan.color]
    if plan.badges.has(habit):
        match plan.form:
            Plan.Form.ANTIPODES: grown[habit] = [plates[1].pin(0.0,0.64)]
            Plan.Form.VEINS: grown[habit] = [plates[0].pin(0.0,-0.17)]
            Plan.Form.FLOATER: grown[habit] = [plates[0].pin(0.12,-0.79)]
            _: grown[habit] = [plates[0].pin(0.0,0.78)]
    if plan.zone != Plan.Zone.NONE:
        var level := 0.71 if plan.zone==Plan.Zone.IRON else 0.265
        grown["zoned"] = [plates[0].pin(0.13,level)]
    if plan.badges.has("phantom"):
        grown["phantom"] = [plates[0].pin(0.0,0.54)]
    if plan.badges.has("iris_veil"):
        grown["iris_veil"] = [plates[0].pin(0.0,0.08)]
    if plan.badges.has(color):
        if plan.form == Plan.Form.VEINS:
            grown[color] = [plates[0].pin(-0.46*plan.mirror,0.56)]
        elif plan.zone != Plan.Zone.NONE:
            grown[color] = [plates[0].pin(-0.41,-0.13)]
        else:
            grown[color] = [plates[0].pin(-0.15,0.27)]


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
func _window() -> void:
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


# A free, double-ended tablet. The shared radial offshoots originate
# within the thin, orthorhombic section of the mother crystal.
func _floating_plate(foot: Vector3, axis: Vector3, length: float, radius: float,
        roll: float, _double_ended: bool) -> void:
    var main := plates.is_empty()
    var x := axis.cross(Vector3.BACK if absf(axis.z)<0.93 else Vector3.UP).normalized()
    x = x.rotated(axis,sin(roll)*(0.51 if main else 1.17))
    var frame_f := Basis(x,axis,x.cross(axis))
    var root := foot
    if not main:
        var parent := plates[0]
        var local := parent.axes.transposed()*foot
        local.z = clampf(local.z,-0.72*parent.half.z,0.72*parent.half.z)
        # Remain inside the lowest possible fracture in a damaged find.
        var limit := 0.15-0.20*absf(local.x)/parent.half.x-0.13*absf(local.z)/parent.half.z
        local.y = minf(local.y,limit*parent.half.y)
        root = parent.axes*local
    var thick := radius*_range(0.29,0.48)
    _blade(root,frame_f,Vector3(radius,length*0.5,thick),_range(0.38,0.81),_range(34.0,53.0))


# Divergent sheaves part at both ends of a short neck. A set of late,
# upright tablets joins that neck to the rock, clear of the two fans.
func _sheaf() -> void:
    var s := plan.mirror
    var base := frame(s*_range(-15.0,15.0),_range(-9.0,4.0),_range(-17.0,17.0))
    var neck := Vector3(0,0.46,0)
    var cut := _range(0.57,0.94)
    var tilt := _range(31.0,51.0)
    var spread := _range(28.0,43.0)
    var axis := _range(65.0,79.0)
    var count := rng.randi_range(8,12)
    var wide := _range(0.13,0.23)
    for j in 2:
        var factor := 1.0 if j==0 else _range(0.68,0.93)
        for i in count:
            var u := 2.0*i/(count-1)-1.0
            var b := base*frame(s*(axis+spread*u+_range(-2.0,2.0)),
                    _range(-7.0,7.0)+9.0*u,s*(_range(28.0,48.0)-u*21.0))
            var h := factor*_range(0.47,0.65)*(1.0-0.18*u*u)
            var foot := neck-b.y*0.13+base.z*(0.092*u+_range(-0.033,0.033))
            _blade(foot,b,Vector3(wide*_range(0.73,1.21),h,_range(0.044,0.082)),cut,tilt)
        s = -s
        count = rng.randi_range(6,10)
    for i in 5:
        var b := frame(_range(-24,24),_range(-14,17),_range(-66,65))
        var at := neck+Vector3(_range(-0.11,0.11),0,_range(-0.09,0.13))
        _blade(at-b.y*0.60,b,Vector3(_range(0.094,0.164),_range(0.34,0.40),0.076),cut,tilt,0.16)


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


# Random draws and all primary/secondary roots are unchanged between
# grades. Damage in Antipodes follows the mirror just like natural wear.
func damage(stage: int) -> void:
    var paired := plan.form==Plan.Form.ANTIPODES
    for i in plates.size():
        var p := plates[i]
        if p.role==2.0 or p.half.y<0.145: continue
        var partner := paired and p.tint>0.5
        var index := i-1 if partner else i
        var dice := plan.dice(0x514701+index*19731)
        var sample := dice.randf()
        if index>0 and sample>[0.0,0.19,0.52,0.81][stage]: continue
        # The lower tablets are the support for the narrow waist.
        var limit := stage
        if plan.form==Plan.Form.SHEAF and i>=plates.size()-5:
            limit = mini(2,stage)
        p.fracture(limit,dice,-1.0 if partner else 1.0)
    place_pins()
