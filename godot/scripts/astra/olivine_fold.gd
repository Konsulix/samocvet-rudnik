## A continuous orthorhombic peridot compressed into a recumbent fold.
## Each joint is a mitre, never a glass/air interface. The eight sides
## of a transverse section match on both sides of the bisector plane.
extends RefCounted

const Plan := preload("res://scripts/astra/olivine_plan.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Solid := preload("res://scripts/astra/olivine_solid.gd")
const Crystal := preload("res://scripts/astra/olivine_crystal.gd")
const GROWTH := preload("res://assets/astra/olivine_growth.png")
static var _fold: Shader=load("res://shaders/astra/olivine_fold.gdshader")
const MAX_RUNS := 25 # five limbs + four bends of up to five facets
const CAP_PLANES := 9

var plan: Plan
var r: RandomNumberGenerator
var batch := Batch.new()
var buds := Batch.new()
var gems: Array[Crystal]=[]
var points := PackedVector3Array([Vector3.ZERO])
var axes: Array[Basis]=[]
var sections := PackedVector4Array()
var side := PackedVector4Array()
var depth := PackedVector4Array()
var joint := PackedVector4Array()
var cap := PackedVector4Array()
var width: float
var thick: float
var bevel: float
var hinge_pin := []
var body_pin := []
var _first_knee: int
var _limbs := PackedInt32Array([0])
var _span := 0.0
var _across: Vector3

func _init(recipe: Plan) -> void:
    plan=recipe
    r=plan.stream(0x66ac35)
    width=r.randf_range(0.18,0.25)
    thick=width*r.randf_range(1.26,1.84)
    bevel=r.randf_range(1.34,1.69)
    _path()
    _frames()
    for i in axes.size(): _section(i)
    _growth()
    hinge_pin=_pin(_first_knee)
    body_pin=_pin(axes.size()-1)

func _arc(dir: Vector3,pivot: Vector3,angle: float) -> Vector3:
    var count := r.randi_range(4,5)
    var radius := width*r.randf_range(1.21,1.36)
    for j in count:
        var da := angle/count
        var mid := dir.rotated(pivot,(j+0.5)*da)
        points.append(points[-1]+mid*radius*2.0*sin(absf(da)*0.5))
    return dir.rotated(pivot,angle)

func _path() -> void:
    var hand := plan.hand
    var dir := Vector3.UP
    var axis := Vector3.BACK
    var count := r.randi_range(3,4)
    var span := r.randf_range(1.06,1.49)
    points.append(dir*span*r.randf_range(0.79,1.16))
    for j in count:
        var bend := r.randf_range(3.026,3.152)
        dir=_arc(dir,axis,-hand*bend)
        if j==0: _first_knee=floori(points.size()*0.5)
        _limbs.append(points.size()-1)
        var length := r.randf_range(0.67,1.29) if j+1<count else r.randf_range(1.27,1.79)
        points.append(points[-1]+dir*length*span)
        hand= -hand
    var tilt := Basis(Vector3.BACK,plan.hand*r.randf_range(-1.38,1.48))
    tilt*=Basis(Vector3.RIGHT,r.randf_range(-0.49,0.55))*Basis(Vector3.UP,r.randf_range(-0.77,0.65))
    _across=tilt.x
    var centre := Solid.mean(points)
    for i in points.size(): points[i]=tilt*(points[i]-centre)

static func _plane(n: Vector3,p: Vector3) -> Vector4:
    return Vector4(n.x,n.y,n.z,n.dot(p))

static func _normal(plane: Vector4) -> Vector3:
    return Vector3(plane.x,plane.y,plane.z)

func _frames() -> void:
    var roll := r.randf_range(-0.07,0.07)
    for i in points.size()-1:
        var v := points[i+1]-points[i]
        var dir := v.normalized()
        if i==0:
            axes.append(Basis(_across,dir,_across.cross(dir))*Basis(Vector3.UP,roll))
            joint.append(_plane(dir,points[0]))
        else:
            # Parallel transport is the unique no-twist rotation here.
            var previous := axes.back() as Basis
            axes.append((Basis(Quaternion(previous.y,dir))*previous).orthonormalized())
            joint.append(_plane((previous.y+dir).normalized(),points[i]))
        side.append(_plane(axes[i].x/width,points[i]))
        depth.append(_plane(axes[i].z/thick,points[i]))
        sections.append(Vector4(_span,v.length(),0,0))
        _span+=v.length()
    joint.append(_plane(axes[-1].y,points[-1]))
    for i in range(1,axes.size()-1):
        var slope := axes[i+1].y-axes[i-1].y
        sections[i].z=slope.dot(axes[i].x)
        sections[i].w=slope.dot(axes[i].z)

# Emit the real termination planes and use the exact same equations for
# the refracted exit. Each chisel also has a separately seeded fresh chip.
func _crown(i: int,tip: Vector3,dir: Vector3) -> void:
    var frame := axes[i]
    var sx := r.randf_range(0.98,1.83)
    var sz := r.randf_range(0.41,0.82)
    var rx := r.randf_range(0.08,0.48)
    var rz := r.randf_range(0.28,0.66)
    var summit := tip+dir*width*(0.39*rx*sx+0.53*rz*sz)
    for a: float in [-1.0,1.0]:
        var x := frame.x*sx*a
        var z := frame.z*sz*a
        cap.append(_plane((dir+x).normalized(),tip+dir*(width*sx*rx)))
        cap.append(_plane((dir+z).normalized(),tip+dir*(thick*sz*rz)))
        for b: float in [-1.0,1.0]:
            cap.append(_plane((dir+x*0.68+frame.z*sz*b*0.64).normalized(),summit))
    var chip := (dir*0.49+frame.x*r.randf_range(-1.0,0.93)+frame.z*r.randf_range(-0.83,0.91)).normalized()
    cap.append(_plane(chip,tip+dir*width*r.randf_range(0.03,0.63)))

func _section(i: int) -> void:
    var s := Solid.new()
    var centre := (points[i]+points[i+1])*0.5
    var scale := Vector3(width,sections[i].y*0.5+width*1.6,thick)
    var frame := axes[i]
    for a: float in [-1.0,1.0]:
        for b: float in [-1.0,1.0]: s.slice(Vector3(a,0,b),bevel)
    var planes := PackedVector4Array([-joint[i],joint[i+1]])
    if i==0 or i==axes.size()-1:
        var start := cap.size()
        if i==0: _crown(i,points[0],-frame.y)
        else: _crown(i,points[-1],frame.y)
        planes.append_array(cap.slice(start))
    var base := s.faces.size()
    for plane in planes:
        var n := _normal(plane)
        s.slice(frame.transposed()*n*scale,plane.w-n.dot(centre))
    for j in s.faces.size():
        if j==base and i>0: continue
        if j==base+1 and i<axes.size()-1: continue
        var loop := s.faces[j]
        if loop.size()<3: continue
        var normal := (frame*(s.planes[j].normal/scale)).normalized()
        var shade := Color(float(j==base+1+CAP_PLANES),float(j>=base),0.0)
        var uv := Vector2(0,i)
        var a := centre+frame*(scale*loop[0])
        for k in range(2,loop.size()):
            var b := centre+frame*(scale*loop[k-1])
            var c := centre+frame*(scale*loop[k])
            batch.triangle(a,b,c,normal,shade,uv)

func _pin(i: int) -> Array:
    var from := (points[i]+points[i+1])*0.5
    var axis := axes[i]
    var best := -INF
    var result := []
    for v: Vector2 in [Vector2(1,0),Vector2(0,1),Vector2(1,1),Vector2(1,-1)]:
        var n := axis.x*v.x/width+axis.z*v.y/thick
        var d := 1.0 if v.length_squared()<1.5 else bevel
        var light := n.dot(Crystal.VIEW)
        if absf(light)/d>best:
            best=absf(light)/d
            result=[from+Crystal.VIEW*(d/absf(light)),n.normalized()*signf(light)]
    return result

# Split growth on the stretched side. The foot of each younger prism is
# inside a section of the parent, including the half-hidden back row.
func _bud(at: Vector3,dir: Vector3,reach: float,size: float) -> void:
    if gems.size()>=Crystal.MAX_GEMS-axes.size(): return
    var seed_axis := dir.normalized()
    var across := seed_axis.cross(Vector3.BACK).normalized()
    var basis := Basis(across,seed_axis,across.cross(seed_axis))
    basis*=Basis(Vector3.UP,r.randf_range(-0.76,0.52))
    var dimensions := Vector3(size,reach,size*r.randf_range(0.74,1.13))
    var pos := at+seed_axis*reach*0.49
    var tiny := Crystal.new(r.randi(),pos,basis,dimensions,plan.wear*1.1,r.randi_range(0,2))
    tiny.emit(buds,gems.size())
    gems.append(tiny)

func _growth() -> void:
    r=plan.stream(0xcd59d)
    # Unequal sheaves of daughter crystals on the two free ends.
    for i: int in [0,axes.size()-1]:
        var toward := -1.0 if i==0 else 1.0
        var stem := axes[i].y*toward
        var foot := points[1] if i==0 else points[-2]
        var outward := axes[i].x*toward*plan.hand
        if i!=0 and _limbs.size()==4: outward= -outward
        var front := axes[i].z
        var group := r.randi_range(7,11) if i==0 else r.randi_range(4,7)
        for j in group:
            var phi := r.randf_range(-1.64,1.71)
            var side_dir := outward*cos(phi)+front*sin(phi)
            var offset := outward*width*cos(phi)+front*thick*sin(phi)
            var root := foot+stem*sections[i].y*r.randf_range(0.16,0.58)+offset*0.81
            var b := width*r.randf_range(0.29,0.94)
            var h := b*r.randf_range(1.56,3.17)
            _bud(root,stem+side_dir*r.randf_range(0.07,0.51),h,b)
    # Crust at the two hinge lines, denser on the shorter return.
    for i in range(1,axes.size()-1):
        if _limbs.has(i): continue
        var arc := _limbs.bsearch(i)
        var outward := axes[i].x*plan.hand*(-1.0 if arc%2==1 else 1.0)
        var group := r.randi_range(1,4) if arc==1 else r.randi_range(-1,1)
        var m := (points[i]+points[i+1])*0.5
        for j in group:
            var u := r.randf_range(-0.69,0.69)
            var root := m+outward*width*(0.89-0.31*absf(u))+axes[i].z*u*thick
            var b := width*r.randf_range(0.17,0.49)
            var along := r.randf_range(-0.67,0.83)
            var dir := outward+axes[i].y*along+axes[i].z*u
            _bud(root,dir,b*r.randf_range(0.89,1.54),b)
    # Local blockers for the rays leaving the smaller crystals.
    for i in axes.size():
        var mid := (points[i]+points[i+1])*0.5
        var dim := Vector3(width,sections[i].y*0.52,thick)
        var segment := Crystal.new(r.randi(),mid,axes[i],dim,0.1,2,false)
        segment.stops.x=bevel
        gems.append(segment)

func finish(root: Node3D,young: ShaderMaterial) -> void:
    var mat := ShaderMaterial.new()
    mat.shader=_fold
    mat.set_shader_parameter("last_run",axes.size()-1)
    joint.resize(MAX_RUNS+1)
    mat.set_shader_parameter("joints",joint)
    var data := {side_axis=side,deep_axis=depth,runs=sections}
    for field in data:
        var values: PackedVector4Array=data[field]
        values.resize(MAX_RUNS)
        mat.set_shader_parameter(field,values)
    mat.set_shader_parameter("crowns",cap)
    mat.set_shader_parameter("bevel",bevel)
    mat.set_shader_parameter("width",width)
    mat.set_shader_parameter("phase",plan.tint)
    mat.set_shader_parameter("wear",plan.wear)
    mat.set_shader_parameter("growth",GROWTH)
    mat.set_shader_parameter("dye",Plan.DYE[plan.palette]*(0.88+plan.tint*0.25))
    batch.finish(root,"FoldedPeridot",mat,"crystal")
    buds.finish(root,"Overgrowth",young,"crystal")
