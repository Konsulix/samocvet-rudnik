## Small companions of the two deposits. Each group grows inside its
## reserved vertical cylinder. The first root is on the measured triangle.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Poly := preload("res://scripts/astra/alex_poly.gd")
const Recipe := preload("res://scripts/astra/emerald_recipe.gd")
const Bed := preload("res://scripts/astra/emerald_bed.gd")
const Prism := preload("res://scripts/astra/emerald_prism.gd")
static var _mineral: Shader=load("res://shaders/astra/emerald_guest.gdshader")
const Piece := preload("res://scripts/astra/copper_piece.gd")
const BUILDERS := {
    "calcite":preload("res://scripts/astra/calcite.gd"),
    "pyrite":preload("res://scripts/astra/pyrite.gd"),
}

var piece: Piece
var rng: RandomNumberGenerator
var batch := Batch.new()
var kind: String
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
    kind=plan.guest
    if kind in BUILDERS:
        # Keep the entire footprint inside the disk cleared by Sites.
        var frame := Basis(Vector3.UP,_f(-0.74,0.74))
        var radius := extent*(0.78 if kind=="calcite" else 1.0)
        piece=Piece.new(BUILDERS[kind],plan.sd,radius,Transform3D(frame,base))
        batch=piece.batch
        bed.shadow(base,radius)
        var points := batch.positions
        for i in range(0,points.size(),3):
            var a := points[i]
            var b := points[i+1]
            var c := points[i+2]
            var n := (c-a).cross(b-a).normalized()
            var p := (a+b+c)/3.0
            var merit := p.dot(Prism.VIEW)+p.y*0.52+radius*0.24*n.dot(Prism.VIEW)
            if merit>score and n.dot(Prism.VIEW)>0.21:
                score=merit
                pin=[p,n]
        return
    var tone := rng.randf()
    var total := rng.randi_range(2,4)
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
        axis=axis.lerp(site[1],0.55).normalized()
        var frame := Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,angle+_f(-0.85,0.85))
        var begin := batch.positions.size()
        var previous := score
        _book(anchor,frame,reach,tone,i==0,site[1])
        _fit(begin,anchor,reach,score>previous)

# Fit each entire book about its exact contact point. This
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
    if piece:
        piece.finish(root,key.capitalize(),key)
        return
    var mat := ShaderMaterial.new()
    mat.shader=_mineral
    mat.set_shader_parameter("garden",preload("res://assets/astra/emerald_garden.png"))
    batch.finish(root,"MicaBooks",mat,key)
    root.get_child(-1).set_meta("crystal",true)

func density() -> float:
    return {"calcite":2.71,"pyrite":5.0,"emerald_mica":2.88}[kind]
