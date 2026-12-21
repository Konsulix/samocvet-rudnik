## Large plates twin at 60 degrees about their common face normal.
## All the young plates use one optical profile, scaled to their own height.
extends "res://scripts/astra/skull_mineral.gd"

const Alex := preload("res://scripts/astra/alexandrite.gd")
const Prism := preload("res://scripts/astra/alex_prism.gd")
const CUT := Vector4(1.71,1.79,1.68,2.29)
const YOUNG := Vector3(0.59,1.0,0.33)
const SMALL := Alex.CAPACITY-1
var centres := PackedVector4Array()
var sizes := PackedVector4Array()
var spins := PackedVector4Array()
var scars := PackedVector4Array()
var template: Prism
var habits := PackedVector4Array()

func _plate(p: Vector3, axes: Basis, dims: Vector3, large: bool) -> void:
    var big := large and centres.size()<SMALL
    var shape := dims if big else YOUNG*dims.y
    if big:
        var prism := Prism.new(p,axes,shape,CUT,f(0.05,0.29),f(0.24,0.92),rng)
        if g.stage>0 and centres.size()<g.stage*2:
            prism.fracture(Vector3(f(-0.49,0.58),1,0.29),[0,0.09,0.24,0.43][g.stage],null,0.0)
        var q := prism.axes.get_rotation_quaternion().inverse()
        centres.append(Vector4(p.x,p.y,p.z,dims.length()))
        spins.append(Vector4(q.x,q.y,q.z,q.w))
        sizes.append(Vector4(dims.x,dims.y,dims.z,prism.chromium))
        habits.append(CUT)
        scars.append_array(prism.scars)
        prism.draw(batch,centres.size()-1)
        return
    # A single optical profile for the small generation. Omit the
    # subpixel bevels and the many triangles along their edges.
    batch.frame = axes.orthonormalized()
    batch.rotation = batch.frame.get_rotation_quaternion()
    batch.origin = p
    batch.scale = shape.y
    batch.height = SMALL
    var tint := Color(f(0.24,0.92),0.12,0.0,0.53)
    for i in template.cut.faces.size():
        var face := template.cut.faces[i]
        var normal := template.cut.planes[i].normal/YOUNG
        for j in range(2,face.size()):
            batch.local_tri(face[0]*YOUNG,face[j-1]*YOUNG,face[j]*YOUNG,normal,tint,Vector2(SMALL,shape.y))

func _trilling(at: Vector3, axes: Basis, size: float) -> void:
    for side: float in [0.0,-1.0,1.0]:
        var tilt := Basis(Vector3.BACK,side*f(1.01,1.079))*Basis(Vector3.UP,side*f(0.04,0.19))
        var dims := Vector3(f(0.39,0.46),f(0.91,1.07),f(0.20,0.29))*size
        _plate(at-axes.z*absf(side)*size*0.07,axes*tilt,dims,true)

func draw(root: Node3D, sites: Array[Site]) -> float:
    # Reserve full ray data for the crown and both lenses.
    for s in sites:
        if s!=lead.form and not (s.main and s.region=="lens"): continue
        var first := batch.positions.size()
        var side := s.axis.cross(VIEW).normalized()
        var axes := Basis(side,s.axis,side.cross(s.axis))
        var size := maxf(s.r*1.68,s.h*0.62)
        var at := s.p+s.axis*size*0.73
        if s.region=="lens":
            axes = Basis(Quaternion(Vector3.BACK,s.axis))*Basis(Vector3.BACK,s.spin)
            at = s.focus
            size = s.r*1.13
            var delta := at-s.p
            var frame := Basis(Quaternion(Vector3.UP,delta.normalized())) if delta.length()>0.0001 else axes
            _plate(s.p.lerp(at,0.5),frame,Vector3(0.42*s.r,0.5*delta.length()+0.26*s.r,0.42*s.r),true)
        _trilling(at,axes,size)
        s.pin(batch,first,at)
    template = Prism.new(Vector3.ZERO,Basis.IDENTITY,YOUNG,CUT,0.008,0.56,rng)
    var youth := 0
    for s in sites:
        if s==lead.form or (s.main and s.region=="lens"): continue
        if not s.main:
            youth += 1
            if youth>54: break
        var h := (s.h+s.r)*f(0.32,0.45)
        if s.broken: h *= 0.52
        if s.region=="vault": h *= 0.69
        if s.region=="maw": h *= 0.83
        var p := s.p+s.axis*h*0.58
        var first := batch.positions.size()
        _plate(p,s.frame(),Vector3(s.r,h,s.r*0.56),s.main)
        if s.main: s.pin(batch,first,p)
    centres.resize(Alex.CAPACITY)
    spins.resize(Alex.CAPACITY)
    sizes.resize(Alex.CAPACITY)
    habits.resize(Alex.CAPACITY)
    scars.resize(SMALL*4)
    scars.append_array(template.scars)
    sizes[SMALL] = Vector4(YOUNG.x,1,YOUNG.z,0.56)
    habits[SMALL] = CUT
    var glass := ShaderMaterial.new()
    glass.shader = load("res://shaders/astra/alexandrite.gdshader")
    glass.set_shader_parameter("free_plate",true)
    glass.set_shader_parameter("centres",centres)
    glass.set_shader_parameter("spins",spins)
    glass.set_shader_parameter("sizes",sizes)
    glass.set_shader_parameter("habit",habits)
    glass.set_shader_parameter("scars",scars)
    glass.set_shader_parameter("tone",rng.randf())
    glass.set_shader_parameter("phase",f(0,TAU))
    glass.set_shader_parameter("lattice",load("res://assets/astra/alex_lattice.png"))
    glass.set_shader_parameter("silk_map",load("res://assets/astra/alex_silk.png"))
    batch.finish(root,"Chrysoberyl",glass,"crystal")
    root.set_meta("alex_glass",glass)
    var lamp := Alex.CardLamp.new()
    lamp.name = "SkullLamp"
    lamp.apply = Alex.set_lamp
    root.add_child(lamp)
    return batch.volume()
