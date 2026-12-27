## Secondary growth is irregular, but grows in families. Broad plates
## can carry narrow parallel steps. Younger teeth group at their feet.
extends RefCounted

const Table := preload("res://scripts/astra/barite_table.gd")
const Habit := preload("res://scripts/astra/barite_habit.gd")
const Plan := preload("res://scripts/astra/barite_plan.gd")
const Bed := preload("res://scripts/astra/barite_bed.gd")

var group: Habit
var plan: Plan
var rng: RandomNumberGenerator
var form_rng: RandomNumberGenerator
var primary: int


func _init(habit: Habit) -> void:
    group = habit
    plan = habit.plan
    rng = plan.dice(0x2a9057)
    form_rng = plan.dice(0x5d783e)
    primary = habit.plates.size()


func _range(a: float,b: float) -> float:
    return rng.randf_range(a,b)


func _sign() -> float:
    return 1.0 if rng.randf()<0.5 else -1.0


func _steps(p: Table, shoulder: float, toward: float, count: int) -> void:
    var main := p.half
    var top := _range(0.62,1.05)
    var base := _range(-0.88,-0.27)
    var width := _range(0.36,0.68)
    var yaw := _range(-7.0,7.0)
    var angle := rad_to_deg(p.slope.angle())
    var cut := _range(0.33,0.75)
    for i in count:
        var t := (i+0.35)/count
        var high := top-t*_range(0.13,0.53)
        var r := width*(1.0-0.44*t)
        var w := _range(0.13,0.26)
        var size := Vector3(r*main.x,(high-base)*0.5*main.y,main.z*w)
        var center := Vector3(shoulder*(1.13-r+0.18*t),0.5*(high+base),toward*(0.62+0.42*t))*main
        var axes := p.axes*Habit.frame(_range(-2.2,2.2),_range(-2.4,2.4),yaw*t)
        var table := Table.new(p.center+p.axes*center,axes,size,form_rng,cut,angle,
            p.mist+0.07,p.wear)
        table.role = 1.0
        table.tint = p.tint
        group.plates.append(table)


func lamellae() -> void:
    match plan.form:
        Plan.Form.TABLET:
            var h := _sign()
            _steps(group.plates[0],h,_sign(),rng.randi_range(2,5))
            if rng.randf()<0.61:
                _steps(group.plates[0],-h,_sign(),rng.randi_range(1,3))
            if group.plates[1].half.y>0.38:
                _steps(group.plates[1],-h,-1.0,rng.randi_range(1,3))
        Plan.Form.CREST:
            var side := _sign()
            for i in primary:
                var p := group.plates[i]
                if p.half.y>0.43 and (i==0 or rng.randf()<0.43):
                    _steps(p,side*_sign(),side,rng.randi_range(1,3))
        Plan.Form.ROSE:
            for i in primary:
                if rng.randf()<0.24:
                    _steps(group.plates[i],_sign(),-1.0,rng.randi_range(1,2))


func _clearance(point: Vector3) -> float:
    var near := 4.0
    for i in primary:
        var p := group.plates[i]
        var local := p.axes.transposed()*(point-p.center)
        var size := local.abs()-p.half
        var d := maxf(maxf(size.x,size.y),size.z)
        var xy := Vector2(local.x,local.y)
        for j in 4:
            d = maxf(d,xy.dot(Table.CORNERS[j]*p.slope)-p.cuts[j])
        near = minf(near,d)
    return near


func _patch(bed: Bed, region: Vector2, height: float, count: int) -> void:
    var swivel := _range(-72.0,72.0)
    var tilt := _range(-28.0,30.0)
    var shoulder := _range(0.35,0.87)
    var angle := _range(33.0,52.0)
    var line := Vector2.from_angle(_range(-1.6,1.6))
    for i in count:
        var r := _range(0.0,0.19)
        var at := region + line*_range(-0.14,0.14)+Vector2.from_angle(rng.randf()*TAU)*r
        var hit := bed.surface(at)
        if hit.is_empty() or hit[1].y<0.24 or _clearance(hit[0])< -0.02:
            continue
        var h := height*_range(0.44,1.41)*(1.0-r*1.63)
        var roll := tilt+_range(-27.0,32.0)
        var axes := Habit.frame(roll,_range(-15.0,32.0),swivel+_range(-18.0,18.0))
        var alignment := axes.y.dot(hit[1])
        if alignment < 0.12:
            continue
        var center: Vector3 = hit[0]+axes.y*h*0.74
        var size := Vector3(_range(0.39,0.91)*h,h,_range(0.13,0.35)*h)
        var p := Table.new(center,axes,size,form_rng,shoulder,angle,
            _range(0.49,0.99),plan.erosion)
        p.role = 2.0
        group.plates.append(p)


func teeth(bed: Bed) -> void:
    var spots := rng.randi_range(3,6)
    var bias := _sign()
    for i in spots:
        var best := -INF
        var region := Vector2.ZERO
        var front := 1.0 if i<2 or rng.randf()<0.38 else -1.0
        for probe in 15:
            var xz := Vector2(bed.width*_range(-0.91,0.91),bed.depth*front*_range(0.34,0.90))
            var hit := bed.surface(xz)
            if hit.is_empty() or hit[1].y<0.48:
                continue
            var free := _clearance(hit[0])
            var score := -absf(free-0.115)+0.06*rng.randf()+bias*xz.x*0.103
            if score>best:
                best = score
                region = xz
        if best> -0.15:
            _patch(bed,region,_range(0.066,0.14),rng.randi_range(7,15))
        bias = -bias
