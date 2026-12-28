## Iron roses unfurl from a sheaf of specularite. The red lamellae and
## the peacock film follow the native plan, including on the thin edges.
extends "res://scripts/astra/skull_fire.gd"

const Hematite := preload("res://scripts/astra/hematite.gd")
const Roll := Hematite.Roll
const Cut := Hematite.Cut
var plan: Roll
var sheets: Cut
var iron: Hematite.Growth
var turn: float

func _rose(s: Site, at: Vector3, n: Vector3, size: float) -> void:
    # A stout basal table joins the whorls to the blade beneath them.
    sheets.plate(at-n*size*0.13,Cut.facing(n),size*0.57,size*0.54,size*0.22,Cut.Shape.TABULAR,0)
    var first := sheets.body.positions.size()
    iron._rosette(at,n,size,s==lead.form or s==lead.get("iris"))
    s.pin(sheets.body,first,at+n*size*0.32)

func _sheet(s: Site) -> void:
    var axis := outward(s)
    var w := s.r*f(0.82,1.14)
    var h := s.h
    var thick := w*f(0.22,0.46)
    var detail := 0
    var kind := Cut.Shape.SCALE
    var spin := s.spin
    var bloom := false
    var crown := s.main and s.region=="vault"
    var iris := s.focus!=Vector3.ZERO
    if crown:
        bloom=plan.form==Roll.Form.ROSE and s==lead.form
        spin=turn+0.71*axis.x+f(-0.31,0.31)
        kind=Cut.Shape.LANCE
        detail=2 if s.h>0.21 else 1
        if plan.form in [Roll.Form.TABLES,Roll.Form.KIDNEY]:
            kind=Cut.Shape.TABULAR
            w*=1.33
            h*=0.83
        if g.form=="halo": kind=Cut.Shape.PETAL
        if bloom: h*=0.71
    elif iris:
        kind=Cut.Shape.TABULAR
        h=s.p.distance_to(s.focus)+s.r*0.15
        thick=w*0.51
    elif s.region=="tooth":
        w*=0.83
        thick=w*0.61
        h*=0.43 if s.broken else f(0.77,0.99)
        spin=f(-0.84,0.84)
        kind=Cut.Shape.PETAL if s.broken else Cut.Shape.LANCE
    else:
        h*=0.75
    var frame := facing(axis,spin)
    var half := maxf(h*0.63,w*0.74)
    var center := s.p+axis*half*0.51
    var first := sheets.body.positions.size()
    var red := f(0.67,1.0) if plan.sanguine and rng.randf()<0.23 else 0.0
    sheets.plate(center,frame,w,half,thick,kind,detail,red,iron.iris())
    if s.main: s.pin(sheets.body,first,center+axis*half*0.42)
    if crown and s.h>0.124:
        # Parallel partings at the heel diverge towards their terminations.
        for i in 4:
            var side := -1.0 if i%2 else 1.0
            var page := frame*Basis(Vector3.RIGHT,side*f(0.08,0.46))*Basis(Vector3.BACK,f(-0.38,0.38))
            var length_v := half*f(0.43,0.91)
            var foot := s.p+frame.z*thick*side*0.69
            var scarlet := f(0.65,1.0) if plan.sanguine and i==1 else 0.0
            sheets.plate(foot+page.y*length_v*0.59,page,w*f(0.53,0.89),length_v,thick*0.43,
                    Cut.Shape.PETAL,0,scarlet,iron.iris(0.73))
    if iris:
        var n := (s.axis+VIEW*0.62).normalized()
        _rose(s,center+axis*half*0.82+n*s.r*0.21,n,s.r*1.48)
    elif bloom:
        var n := (VIEW+axis*0.38).normalized()
        _rose(s,center+axis*half*0.72+n*thick*0.86,n,maxf(1.61*w,h*0.57))

func draw(root: Node3D, sites: Array[Site]) -> float:
    plan=Roll.new(seed_v)
    plan.surface=clampf(plan.surface*0.56+g.stage*0.14,0.0,1.0)
    root.set_meta("palette","hematite_red" if plan.sanguine else "steel")
    sheets=Cut.new(seed_v,plan)
    iron=Hematite.Growth.new(seed_v,sheets)
    turn=plan.hand*f(0.16,0.55)
    var chips := 0
    for s in sites:
        if not s.main:
            if chips>=59: break
            chips+=1
        _sheet(s)
    var field := Hematite.Shadow.new([sheets.body],false)
    var mat := ShaderMaterial.new()
    mat.shader = Hematite.metal
    Hematite.bind_metal(mat,plan,field)
    sheets.body.finish(root,"Specularite",mat,"crystal")
    return sheets.body.volume()
