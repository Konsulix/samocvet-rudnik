## Realgar. A family of inclined prisms shares one lattice and a
## warm buried heel. Scissor twins diverge just above the break.
extends "res://scripts/astra/skull_fire.gd"

const Realgar := preload("res://scripts/astra/realgar.gd")
const Group := Realgar.Group
var plan: Group
var glass := Realgar.Batch.new()
var turn: float

func _blade(p: Vector3, axes: Basis, r: float, h: float, depth: float, head: float, detail: int) -> void:
    var id := plan.bodies.size()
    var prism := plan._place(p,axes,r,h,depth,head)
    prism.emit(glass,id,detail>=0,maxi(0,detail))

func _grow(s: Site) -> void:
    var axis := outward(s)
    var width := s.r*f(0.74,0.96)
    var height := s.h
    var thick := f(0.55,0.83)
    var twist := s.spin
    var head := f(0.69,1.31)
    var detail := -1
    var crown := s.main and s.region=="vault"
    var iris := s.focus!=Vector3.ZERO
    if crown:
        if g.form in ["plume","seam"]:
            axis=axis.slerp(lead.form.axis,0.46)
        if plan.shape==Group.Form.COMB:
            axis=axis.slerp(lead.form.axis,0.26)
            width*=0.86
        if plan.shape==Group.Form.ROSE: thick*=0.71
        if s==lead.form: width*=1.24
        twist=turn+axis.x*0.47+f(-0.19,0.19)
        detail=2 if s==lead.form else (1 if s.h>0.24 else 0)
    elif iris:
        width*=1.19
        height=s.p.distance_to(s.focus)+s.r*0.59
        detail=1
    elif s.region=="tooth":
        head=0.46 if s.broken else 1.24
        height*=0.39 if s.broken else f(0.76,1.04)
        width*=0.85
        twist=turn+f(-0.71,0.71)
    elif not s.main:
        height*=0.72
    var first := glass.indices.size()
    var frame := facing(axis,twist)
    var sink := width*0.83
    _blade(s.p-axis*sink,frame,width,height+sink,thick,head,detail)
    if s.main: pin_faces(s,s.p+axis*height*0.65,glass.positions,glass.indices,first)
    if not (iris or (crown and height>0.132)): return
    var split: bool = plan.shape in [Group.Form.TWINS,Group.Form.ROSE] or g.form=="twins"
    for side: float in [-1.0,1.0]:
        var lean := f(0.19,0.53) if split else f(0.04,0.21)
        var child := frame*Basis(Vector3.BACK,-side*lean)
        var size := width*f(0.34,0.64)
        var start := s.p+frame.x*side*width*0.46
        if iris:
            child=frame*Basis(Vector3.BACK,-side*0.68)
            start+=axis*height*0.46
        var span := width*f(0.84,1.23) if iris else height*f(0.41,0.82)
        _blade(start-child.y*size*0.62,child,size,span+size*0.62,thick,0.91,-1)

func draw(root: Node3D, sites: Array[Site]) -> float:
    plan=Group.new(seed_v,true,100,true)
    plan.wear=clampf(plan.wear*0.49+g.stage*0.18,0.0,1.0)
    turn=plan.hand*f(0.16,0.72)
    root.set_meta("palette",Group.TONE[plan.palette])
    var chips := 0
    for s in sites:
        if not s.main:
            if chips>=54: break
            chips+=1
        _grow(s)
        if s.main and s.region=="vault": plan.major=plan.bodies.size()
    var mat := ShaderMaterial.new()
    mat.shader = Realgar.resin
    Realgar.bind_crystals(mat,plan,Realgar._seats(plan))
    mat.set_shader_parameter("floating",true)
    glass.finish(root,"Realgar",mat,"crystal")
    return survey(root,glass.positions,glass.indices)
