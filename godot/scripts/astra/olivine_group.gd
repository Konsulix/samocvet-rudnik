## Layouts in specimen space. +Z is the front of the reward card.
extends RefCounted

const Plan := preload("res://scripts/astra/olivine_plan.gd")
const Crystal := preload("res://scripts/astra/olivine_crystal.gd")
const Lava := preload("res://scripts/astra/olivine_lava.gd")
const Scar := preload("res://scripts/astra/olivine_scar.gd")

var plan: Plan
var gems: Array[Crystal]=[]
var bed: Lava
var scar: Scar
var r: RandomNumberGenerator
var hand: float

func _init(recipe: Plan) -> void:
    plan=recipe
    hand=plan.hand
    r=plan.stream(0xdeca73)
    match plan.form:
        Plan.Form.SHEAF: _sheaf()
        Plan.Form.BOMB: _bomb()
        Plan.Form.FAULT: _fault()
        Plan.Form.VOLUTE: _volute()
        Plan.Form.SKELETON: _skeleton()
        Plan.Form.FREE: _free()
        _: _rift()
    if plan.form in [Plan.Form.RIFT,Plan.Form.SHEAF,Plan.Form.SKELETON]: _seeds()

    if plan.damage>0: _wear()

func _wear() -> void:
    var chips := plan.stream(0x7d025b)
    for i in mini(gems.size(),Crystal.MAJOR):
        var g := gems[i]
        var side := 1.0
        var grade := plan.damage
        var keep := 0.0
        match plan.form:
            Plan.Form.FAULT:
                if i>1: break
                if i==1: side=-1.0
                keep=0.50
            Plan.Form.VOLUTE:
                if i==0: side=-1.0
                else: grade=mini(grade,2)
                keep=0.47
            Plan.Form.SKELETON:
                keep=0.75 if i==0 else 0.60
            Plan.Form.FREE:
                if i==0: keep=0.41
            _:
                if i>0 and (g.size.x<0.145 or (i>1 and chips.randf()<0.33)): continue
        g.weather(chips,grade,side,keep)

func _habit(tilt: float, lean: float, azimuth: float) -> Basis:
    return Basis(Vector3.BACK,-hand*tilt)*Basis(Vector3.RIGHT,lean)*Basis(Vector3.UP,hand*azimuth)

func _rise(x: float, z: float, size: Vector3, angles: Vector3, shape: int,
        exposed: float, wear := 1.0) -> void:
    var at := bed.root_at(hand*x,z)
    if at.y< -1.65*bed.size.y:
        at=bed.root_at(at.x*0.69,at.z*0.69)
    var axes := _habit(angles.x,angles.y,angles.z)
    var centre := bed.axes*at+axes.y*size.y*exposed
    gems.append(Crystal.new(r.randi(),centre,axes,size,plan.wear*wear,shape))

func _rift() -> void:
    var slant := r.randf_range(-0.31,0.34)*hand
    var bed_axes := Basis(Vector3.BACK,slant)*Basis(Vector3.RIGHT,r.randf_range(0.12,0.37))
    bed=Lava.new(plan,Vector3(r.randf_range(0.86,1.19),r.randf_range(0.45,0.70),0.79),bed_axes)
    var half_height := r.randf_range(0.83,1.03)
    var width := r.randf_range(0.51,0.71)
    var angles := Vector3(r.randf_range(0.18,0.61),r.randf_range(-0.13,0.22),r.randf_range(-0.46,0.43))
    var size := Vector3(width,half_height,r.randf_range(0.36,0.56))
    var style := r.randi_range(0,2)
    if plan.heart=="hidden_horizon":
        style=2
        angles.z*=0.58
        angles.y*=0.54
        size.x=maxf(size.x,0.59)
    elif plan.heart=="ol_bloom":
        style=2
        angles.z*=0.49
        angles.y*=0.66
        size.x=0.68+0.59*(size.x-0.51)
        size.z=maxf(size.z,0.43)
    _rise(-0.18,-0.05,size,angles,style,0.49)
    var root := r.randf_range(0.38,0.58)*(-1 if r.randf()<0.54 else 1)
    var side := r.randf_range(0.12,0.38)
    for i in r.randi_range(0,4):
        var x := root+r.randf_range(-0.18,0.17)
        var a := Vector3(signf(x)*r.randf_range(0.23,1.27),r.randf_range(0.12,1.31),r.randf_range(-0.78,1.11))
        var s := r.randf_range(0.14,0.26)*pow(0.79,i)
        _rise(x,side+r.randf_range(-0.11,0.14),Vector3(s,s*r.randf_range(1.14,1.70),s*0.80),
                a,r.randi_range(0,2),0.28,1.22)

func _sheaf() -> void:
    var slant := r.randf_range(-0.31,0.19)*hand
    bed=Lava.new(plan,Vector3(1.33,r.randf_range(0.42,0.60),0.73),
            Basis(Vector3.BACK,slant)*Basis(Vector3.RIGHT,r.randf_range(0.10,0.27)))
    var bend := r.randf_range(-0.22,0.38)
    var habit := plan.stream(0x197ea)
    var open := habit.randf_range(0.48,1.28)
    var major := Vector3(r.randf_range(0.35,0.51),r.randf_range(0.92,1.16),r.randf_range(0.31,0.39))
    _rise(0.04,-0.11,major,Vector3(0.17+bend,0.018,r.randf_range(-0.48,0.42)),1,0.60)
    _rise(-0.41,0.02,major*r.randf_range(0.57,0.92),Vector3(-0.71*open+bend,0.14,r.randf_range(0.18,0.73)),0,0.55)
    _rise(0.49,0.10,major*r.randf_range(0.32,0.74),Vector3(0.88*open+bend,0.22,-0.24),1,0.48)
    _rise(-0.08,0.23,major*habit.randf_range(0.28,0.54),Vector3(-0.29+bend,habit.randf_range(0.40,1.24),-0.27),2,0.27)
    for i in r.randi_range(3,6):
        var x := r.randf_range(-0.91,0.91)
        var s := r.randf_range(0.11,0.21)
        var a := Vector3(x*1.21+bend,r.randf_range(0.26,1.39),r.randf_range(-0.72,0.72))
        _rise(x,r.randf_range(0.23,0.42),Vector3(s,s*1.4,s*0.83),a,0,0.27,1.16)

# A free, double-terminated grain. Shorter generations intersect the
# central belt and leave the two ends of the parent exposed.
func _free() -> void:
    var length := r.randf_range(1.81,2.38)
    var width := length*r.randf_range(0.212,0.348)
    Plan.Floater.grow(r,_free_body,length,width,r.randi_range(1,5))

func _free_body(foot: Vector3,axis: Vector3,length: float,radius: float,roll: float,_two_ends: bool) -> void:
    var x := axis.cross(Vector3.BACK).normalized()
    var frame := Basis(x,axis,x.cross(axis))*Basis(Vector3.UP,0.56*sin(roll))
    var size := Vector3(radius,0.5*length,radius*r.randf_range(0.68,0.96))
    var at := foot+axis*(0.5*length)
    var shape := r.randi_range(0,1)
    if not gems.is_empty():
        shape=r.randi_range(0,2)
        size*=Vector3(1.18,0.71,1.15)
        at=foot*0.94+axis*length*0.29
    var crystal := Crystal.new(r.randi(),at,frame,size,plan.wear,shape)
    if not gems.is_empty():
        # Leave at least one full cross section seated in the parent.
        var body := gems[0]
        var seat := foot+0.04*length*axis
        if not body.solid.inside(body.to_unit(seat)):
            crystal.centre-=0.31*foot+axis*0.12*length
    gems.append(crystal)

# Skeletal growth from a rapidly chilled melt. Diverging ribs outrun
# their centres. Preserve voids between the long blades and the short,
# half-filled steps on one edge of each blade.
func _skeleton() -> void:
    bed=Lava.new(plan,Vector3(1.12,r.randf_range(0.36,0.54),0.72),
            Basis(Vector3.BACK,hand*r.randf_range(-0.15,0.17))*Basis(Vector3.RIGHT,0.23))
    var tilt := r.randf_range(0.19,0.63)
    var length := r.randf_range(1.01,1.31)
    var angle := Vector3(tilt,r.randf_range(-0.14,0.20),r.randf_range(-0.39,0.29))
    _rise(-0.36,0.0,Vector3(0.19,length,0.17),angle,1,0.73)
    var stem := gems[0]
    var open := r.randf_range(0.62,1.06)
    var rise := r.randf_range(0.07,0.26)
    var drift := r.randf_range(-0.23,0.19)
    for side: float in [-1.0,1.0]:
        var count := r.randi_range(3,6)
        var pitch := open*side+r.randf_range(-0.19,0.23)
        var lean := r.randf_range(-0.33,0.35)
        var reach := length*r.randf_range(0.87,1.33)
        for j in count:
            var age := float(j)/count
            var y := -0.57+1.37*age+r.randf_range(-0.056,0.044)
            var seat := stem.world(Vector3(side*0.61,y,r.randf_range(-0.59,0.59)))
            var frame := stem.axes*Basis(Vector3.BACK,-pitch+drift*age+r.randf_range(-0.078,0.054))
            frame*=Basis(Vector3.RIGHT,lean+rise*age+r.randf_range(-0.10,0.18))
            var span := reach*(1.0-0.63*age)*r.randf_range(0.75,1.11)
            var wide := r.randf_range(0.098,0.185)*(1.0-0.46*age)
            var size := Vector3(wide,span*0.57,wide*r.randf_range(0.73,1.18))
            var rib := Crystal.new(r.randi(),seat+frame.y*span*0.38,frame,size,plan.wear,1)
            rib.fleck=lerpf(gems[0].fleck,0.5+0.31*side,0.53)
            gems.append(rib)
            var fill := r.randi_range(1,3)
            for i in fill:
                var h := r.randf_range(0.21,0.76)
                var base := rib.world(Vector3(-0.56*side,h*2.0-1.0,r.randf_range(-0.51,0.71)))
                var other := stem.axes*Basis(Vector3.BACK,drift+r.randf_range(-0.13,0.17))
                other*=Basis(Vector3.RIGHT,lean+r.randf_range(-0.25,0.34))
                var s := r.randf_range(0.29,0.57)*wide
                var reach2 := minf(0.30,r.randf_range(0.05,0.27)*span)
                var child := Crystal.new(r.randi(),base+other.y*reach2*0.61,other,
                    Vector3(s,reach2,s*0.71),plan.wear,0)
                child.fleck=lerpf(child.fleck,rib.fleck,0.79)
                gems.append(child)

func covered(p: Vector3, clearance: float) -> bool:
    for gem in gems:
        var local := gem.axes.transposed()*(p-gem.centre)
        var q := local/(gem.size+Vector3.ONE*clearance)
        if q.length_squared()<3.0 and gem.solid.inside(q): return true
    return false

# Pockets cool along the break, with widely separated large seeds and
# tight runs of progressively smaller grains in the intervening gaps.
func _seeds() -> void:
    var small := plan.stream(0xad14f)
    var original := gems.size()
    var groups := small.randi_range(1,5)
    var limit := mini(original+small.randi_range(11,31),Crystal.MAX_GEMS)
    for j in groups:
        var delta := small.randf_range(-0.89,0.89)
        var base := Vector2(delta,small.randf_range(0.24,0.71) if j<3 else small.randf_range(-0.55,0.6))
        var track := Vector2.from_angle(small.randf_range(-1.16,0.89))
        var count := small.randi_range(4,12)
        var s := small.randf_range(0.055,0.116)
        for i in count:
            if gems.size()>=limit: return
            var span := small.randfn(0.0,0.23)
            var across := small.randfn(0.0,0.104)
            var q := base+track*span+track.orthogonal()*across
            if q.length()>1.02: continue
            var p := bed.root_at(q.x*bed.size.x,q.y*bed.size.z)
            if p.y< -0.91*bed.size.y: continue
            var b := s*small.randf_range(0.46,1.0)*(1.0-0.41*absf(span))
            if covered(bed.axes*p,b*0.31): continue
            var basis := _habit(small.randf_range(-1.48,1.48),small.randf_range(0.14,1.78),small.randf()*TAU)
            var size := Vector3(b,b*small.randf_range(0.79,1.82),b*small.randf_range(0.54,1.05))
            var pos := bed.axes*(p+Vector3.UP*b*small.randf_range(-0.32,0.20))
            gems.append(Crystal.new(small.randi(),pos,basis,size,
                    small.randf_range(0.41,0.87),small.randi_range(0,2)))
            bed.shade(p,b)

# A torn volcanic nodule. A succession of diminishing throws packs
# unequal, interlocking kernels into the cavity around the first crystal.
func _bomb() -> void:
    var roll := r.randf_range(-0.73,0.77)
    var angle := Basis(Vector3.BACK,roll)*Basis(Vector3.RIGHT,r.randf_range(0.72,1.29))
    bed=Lava.new(plan,Vector3(r.randf_range(1.14,1.46),r.randf_range(0.49,0.71),
            r.randf_range(0.91,1.16)),angle)
    var spots := PackedVector3Array()
    var u := r.randf_range(-0.27,0.18)
    var w := r.randf_range(-0.11,0.16)
    var root := bed.root_at(u,w)
    var s := r.randf_range(0.34,0.48)
    var dir := _habit(r.randf_range(-1.27,1.41),r.randf_range(-0.26,0.16),r.randf_range(-0.57,0.46))
    var size := Vector3(s,s*r.randf_range(1.23,1.53),s*r.randf_range(0.74,0.99))
    gems.append(Crystal.new(r.randi(),bed.axes*(root+Vector3.UP*s*0.69),dir,size,plan.wear,r.randi_range(0,2)))
    spots.append(Vector3(u,w,s*0.94))
    var fill := r.randf_range(0.73,0.84)
    var count := r.randi_range(57,Crystal.MAX_GEMS)
    var crowd := plan.stream(0x9223).randf_range(1.02,1.21)
    for k in 680:
        if gems.size()>=count: break
        var a := r.randf()*TAU
        var b := r.randf_range(0.105,0.265)*maxf(0.29,1.0-0.0026*k)
        var distance := sqrt(r.randf())*(fill-0.44*b)
        var p := Vector2(cos(a)*bed.size.x,sin(a)*bed.size.z)*distance
        var fit := true
        for spot in spots:
            var sep := Vector2(spot.x,spot.y).distance_squared_to(p)
            if sep<0.81*(spot.z+b)*(spot.z+b):
                fit=false
                break
        if not fit: continue
        var base := bed.root_at(p.x,p.y)
        if base.y< -1.42*bed.size.y: continue
        var pos := bed.axes*(base+Vector3.UP*b*r.randf_range(-0.15,0.34))
        var frame := _habit(r.randf()*TAU,r.randf_range(-0.26,0.85),r.randf_range(-1.23,1.27))
        var dim := Vector3(b,b*r.randf_range(0.88,1.49),b*r.randf_range(0.75,1.24))*crowd
        spots.append(Vector3(p.x,p.y,b))
        gems.append(Crystal.new(r.randi(),pos,frame,dim,
                lerpf(plan.wear,r.randf_range(0.37,0.88),0.64),r.randi_range(0,2)))
        bed.shade(base,b*crowd)


# Both copies share a reference plane and a folded fracture profile.
func _fault() -> void:
    var habit := _habit(r.randf_range(0.27,0.93),r.randf_range(-0.18,0.16),r.randf_range(-0.39,0.37))
    var size := Vector3(r.randf_range(0.56,0.82),1.0,r.randf_range(0.39,0.67))
    var face := Vector3(r.randf_range(-0.42,0.51),1.0,r.randf_range(-0.22,0.23)).normalized()
    var sight := habit.transposed()*Crystal.VIEW
    face=(face-sight*(face.dot(sight)-0.07-0.09*plan.tint)).normalized()
    var plane := face*size
    var u := face.cross(Vector3.BACK).normalized()
    var v := u.cross(face)
    scar=Scar.new(plan.stream(0xe0315),u,size)
    var gap := r.randf_range(0.37,0.48)
    var slip := face*gap+u*r.randf_range(-0.25,0.23)+v*r.randf_range(-0.09,0.09)
    var cut := r.randf_range(-0.19,0.21)
    var choice := r.randi_range(0,2)
    var sd := r.randi()
    var breaks := plan.stream(0x5ca24)
    for side: float in [1.0,-1.0]:
        var frame := habit*Basis(Vector3.UP,side*0.047)
        var gem := Crystal.new(sd,habit*slip*side*0.50,frame,size,plan.wear,choice,false)
        gem.cleave(-plane*side,-cut*side)
        var chip := (-face*side+u*breaks.randf_range(-0.63,0.63)+v*breaks.randf_range(0.39,0.76)).normalized()*size
        gem.cleave(chip,gem.solid.support(chip)-breaks.randf_range(0.072,0.19))
        gems.append(gem)
    # A thin, torn sheet of chips has stopped between the two matching
    # scars. Its density falls away quickly at the two exposed tips.
    var skew := r.randf_range(-0.29,0.42)
    var count := r.randi_range(33,46)
    for i in count:
        var k := r.randf_range(-1.32,1.31)
        var space := r.randf_range(-0.24,0.24)
        var z := skew*k+0.19*sin(3.0*k+plan.tint*TAU)+space
        var mid := face*(cut+scar.height(k*size.x)+r.randfn(0.0,0.16)*gap+0.054*sin(k*4.8+skew))+u*(k*size.x)+v*z
        var l := r.randf_range(0.041,0.109)*lerpf(1.0,0.084,float(i)/count)
        var radii := Vector3(l,l*r.randf_range(0.22,0.74),l*r.randf_range(0.41,1.11))
        var frame := habit*Basis(u,r.randf_range(-1.52,1.14))*Basis(v,r.randf_range(-0.86,0.54))
        var gem := Crystal.new(r.randi(),habit*mid,frame,radii,r.randf_range(0.12,0.64),2,i%5==0)
        if i%5!=0:
            var n := Vector3(breaks.randf_range(-1,1),1.0,breaks.randf_range(-1,1)).normalized()
            gem.cleave(n,breaks.randf_range(0.06,0.58))
            gem.cleave(Vector3(1,-0.63,n.z),breaks.randf_range(0.25,0.87))
        gems.append(gem)

# Successive growth terraces turn by a fraction of a turn and shrink
# exponentially. A seam of smaller daughter crystals follows one flank.
func _volute() -> void:
    var pitch := r.randf_range(0.177,0.221)
    var rot := r.randf_range(-1.18,0.59)
    var phase := r.randf()*TAU
    var tilt := Basis(Vector3.RIGHT,r.randf_range(-0.18,0.33))*Basis(Vector3.UP,r.randf_range(-0.28,0.35))
    var step := r.randf_range(0.318,0.414)
    var n := mini(33,ceili(11.6/step))
    var turn := 0.0
    var buds: Array[Crystal]=[]
    for i in n:
        var t := rot+hand*turn
        var radial := Vector3(cos(t),sin(t),0)
        var tangent := Vector3(-sin(t),cos(t),0)*hand
        var radius := 1.04*exp(-pitch*turn)
        var lead := i==0
        var z := (0.117*sin(phase+turn*1.37)+0.137*cos(turn*0.76))*radius
        var pos := radial*radius+Vector3.BACK*z
        var direction := (tangent-radial*(pitch+r.randf_range(-0.09,0.13))
                +Vector3.BACK*r.randf_range(-0.24,0.18)).normalized()
        var x := direction.cross(Vector3.BACK).normalized()
        var arc := 0.27*sin(phase+turn*1.39)
        var incline := 0.91+0.36*plan.tint+arc
        var frame := Basis(x,direction,x.cross(direction))
        if not lead: frame*=Basis(Vector3.BACK,hand*incline)
        frame*=Basis(Vector3.UP,r.randf_range(-0.29,0.31)+arc)
        var width := step*r.randf_range(0.71,0.89) if not lead else r.randf_range(0.39,0.45)
        var length := r.randf_range(0.44,0.54) if not lead else 0.69
        var size := Vector3(width,length,r.randf_range(0.29,0.42))*radius
        var crystal := Crystal.new(r.randi(),tilt*pos,tilt*frame,size,plan.wear,r.randi_range(0,1))
        gems.append(crystal)
        if i>0 and i<16 and r.randf()<0.54:
            var b := size.x*r.randf_range(0.31,0.63)
            var outer := pos+radius*(radial*0.29+Vector3.BACK*r.randf_range(0.04,0.27))
            var axes := frame*Basis(Vector3.BACK,hand*r.randf_range(0.41,1.11))
            buds.append(Crystal.new(r.randi(),tilt*outer,tilt*axes,Vector3(b,b*1.54,b*0.72),plan.wear,0))
        turn+=step*r.randf_range(0.82,1.08)
    for bud in buds:
        if gems.size()<Crystal.MAX_GEMS: gems.append(bud)
