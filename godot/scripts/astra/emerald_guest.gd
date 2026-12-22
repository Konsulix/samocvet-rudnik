## Small companions of the two deposits. Each group grows inside its
## reserved vertical cylinder. The first root is on the measured triangle.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Poly := preload("res://scripts/astra/alex_poly.gd")
const Recipe := preload("res://scripts/astra/emerald_recipe.gd")
const Bed := preload("res://scripts/astra/emerald_bed.gd")
const Prism := preload("res://scripts/astra/emerald_prism.gd")
static var _mineral: Shader=load("res://shaders/astra/emerald_guest.gdshader")
const RHOMB := Basis(Vector3(0.588,0.54,0),Vector3(-0.294,0.54,0.50922),Vector3(-0.294,0.54,-0.50922))

var rng: RandomNumberGenerator
var batch := Batch.new()
var kind: int
var count := 0
var pin := []
var score := -INF
var base: Vector3
var extent: float
var bed: Bed

func _f(low: float,high: float) -> float:
    return rng.randf_range(low,high)

func _init(plan: Recipe,host: Bed,site: Array) -> void:
    if site.is_empty(): return
    bed=host
    rng=Recipe.stream(plan.sd,0x755d031)
    base=site[0]
    extent=site[2]
    kind=["calcite","pyrite","emerald_mica"].find(plan.guest)
    var tone := rng.randf()
    var total := rng.randi_range(5,9) if kind!=2 else rng.randi_range(2,4)
    var bias := _f(-0.52,0.52)
    var angle := _f(-0.92,0.92)
    for i in total:
        var anchor := base
        var distance := 0.0
        if i:
            var offset := Vector2.from_angle(2.40*i+angle)*_f(0.43,0.73)
            anchor=bed.pin(Vector2(base.x,base.z)+offset*extent)
            if not anchor.is_finite() or absf(anchor.y-base.y)>extent*0.81: continue
            distance=offset.length()
        var reach := extent*(1.0-distance)
        var axis := Vector3(bias+_f(-0.25,0.25),1,_f(-0.32,0.26)).normalized()
        if kind==2: axis=axis.lerp(site[1],0.55).normalized()
        var frame := Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,angle+_f(-0.85,0.85))
        var begin := batch.positions.size()
        var previous := score
        if kind==2:
            _book(anchor,frame,reach,tone,i==0,site[1])
            _fit(begin,anchor,reach,score>previous)
            continue
        var r := reach*(_f(0.49,0.553) if i==0 else _f(0.365,0.517))
        var shape := RHOMB if kind==0 else Basis.IDENTITY
        var rise := _f(0.51,0.76) if kind==0 else _f(0.34,0.58)
        if i>0: rise*=_f(0.4,1.0)
        var hull := Poly.new()
        _nick(hull)
        _emit(hull,shape,anchor+axis*r*rise,frame,r,anchor.y,tone)
        _fit(begin,anchor,reach,score>previous)
        bed.shadow(anchor,1.62*r)

# Fit each entire book or rhomb about its exact contact point. This
# preserves the intergrowth even when the last leaf projects outwards.
func _fit(begin: int,anchor: Vector3,reach: float,adjust: bool) -> void:
    var far := reach
    for j in range(begin,batch.positions.size()):
        var d := batch.positions[j]-anchor
        far=maxf(far,Vector2(d.x,d.z).length())
    if far<=reach: return
    var fit := reach/far
    if adjust: pin[0]=anchor.lerp(pin[0],fit)
    for j in range(begin,batch.positions.size()):
        batch.positions[j]=anchor.lerp(batch.positions[j],fit)
        batch.coords[j].y*=fit

func _nick(hull: Poly) -> void:
    # Broken corners, fine edge facets and unequal pyrite striations.
    var bevel := _f(0.029,0.093)
    for i in 3:
        for j: float in [-1.0,1.0]:
            for k: float in [-1.0,1.0]:
                var n := Vector3.ZERO
                n[i]=j
                n[(i+1)%3]=k
                hull.cut(n,2.0-bevel*_f(0.63,1.71))
    for j in rng.randi_range(1,4):
        var n := Vector3(_f(-1,1),_f(0.28,1.0),_f(-1,1)).normalized()
        hull.cut(n,hull.support(n)-_f(0.14,0.39))

func _book(p: Vector3,frame: Basis,room: float,tone: float,first: bool,support: Vector3) -> void:
    var angle := _f(0.37,0.84)
    var merit := -INF
    var best := frame
    for tilt: float in [angle,-angle,0.58*angle,-0.58*angle]:
        var turn := frame*Basis(Vector3.RIGHT,tilt)
        var face := turn.y.dot(Prism.VIEW)
        var value := 0.68*turn.y.dot(support)-absf(face-0.44)
        if value>merit:
            merit=value
            best=turn
    frame=best
    var pages := rng.randi_range(5,9) if first else rng.randi_range(3,5)
    var r := room*_f(0.74,0.811)
    var twist := _f(-0.16,0.18)
    var height := -0.021
    for i in pages:
        var half := _f(0.029,0.075)
        var spread := _f(0.81,1.0)*(1.0-0.18*float(i)/pages)
        var axis := frame*Basis(Vector3.UP,i*twist+_f(-0.051,0.052))
        var at := p+frame*Vector3(_f(-0.068,0.066),height+half,_f(-0.06,0.064))*r
        var shape := Basis.from_scale(Vector3(spread,half,spread*_f(0.67,0.91)))
        var plate := Poly.new()
        for j in 6:
            var a := TAU*j/6.0+_f(-0.086,0.089)
            plate.cut(Vector3(cos(a),0,sin(a)),_f(0.77,1.071))
        plate.cut(Vector3(_f(-1,1),0.21,1).normalized(),_f(0.649,1.0))
        _emit(plate,shape,at,axis,r,p.y,tone)
        height+=1.96*half
    bed.shadow(p,r*1.41)

func _emit(shape: Poly,form: Basis,at: Vector3,frame: Basis,r: float,y0: float,tone: float) -> void:
    batch.origin=at
    batch.frame=frame
    batch.rotation=frame.get_rotation_quaternion()
    batch.scale=r
    batch.height=y0
    var transform_n := form.inverse().transposed()
    var uv := Vector2(count,r)
    count+=1
    var seed := rng.randf()
    for i in shape.faces.size():
        var poly := shape.faces[i]
        if poly.is_empty(): continue
        var normal := (transform_n*shape.planes[i].normal).normalized()
        var shade := Color(tone,seed,rng.randf(),float(i>=6))
        var center := form*Poly.mean(poly)
        for j in poly.size():
            batch.local_tri(center,form*poly[j-1],form*poly[j],normal,shade,uv)
        var point := at+frame*center*r
        var n := frame*normal
        var merit := point.y+point.z*0.81+0.53*r+0.061*n.dot(Prism.VIEW)
        if merit>score and n.dot(Prism.VIEW)>0.21:
            score=merit
            pin=[point,n]

func finish(root: Node3D,key: String) -> void:
    var mat := ShaderMaterial.new()
    mat.shader=_mineral
    mat.set_shader_parameter("mineral",kind)
    mat.set_shader_parameter("garden",preload("res://assets/astra/emerald_garden.png"))
    mat.set_shader_parameter("rhomb_inverse",RHOMB.inverse())
    batch.finish(root,"MicaBooks" if kind==2 else key.capitalize(),mat,key)
    root.get_child(-1).set_meta("crystal",true)

func density() -> float:
    return [2.71,5.0,2.88][kind]
