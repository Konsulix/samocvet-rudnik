## Water-worn pieces of a once continuous opal seam. The axial intercepts
## of each nodule place its natural fracture inside the lip of the bone.
extends "res://scripts/astra/skull_cove.gd"

const Opal := preload("res://scripts/astra/opal.gd")
const Inlay := preload("res://scripts/astra/skull_inlay.gd")
var plan: Dictionary
var bank: Array[Inlay] = []

func _nobby(res: int, shape: Vector3, window := false) -> Inlay:
    var mat := Opal.enamel(plan,rng)
    var gem := Opal.Nodule.new()
    gem.make(rng,shape,res,f(0.13,0.42)+g.stage*0.13,window)
    gem.polish(mat)
    mat.set_shader_parameter("on_bone",true)
    # A thin bud intersects fewer colour bands than a broad window.
    var coverage := smoothstep(3,12,res)
    mat.set_shader_parameter("grain",float(mat.get_shader_parameter("grain"))*lerpf(0.39,1.0,coverage))
    mat.set_shader_parameter("ribbon_frequency",lerpf(0.28,1.0,coverage))
    for i in gem.skin.points.size():
        var shade := gem.skin.ink[i]
        var lift := smoothstep(-0.74,0.07,gem.skin.points[i].y)
        shade.r=lerpf(0.25,1.0,lift)*lerpf(0.68,1.0,coverage)
        gem.skin.ink[i]=shade
    var piece := Inlay.new(gem.skin.points,gem.skin.normals,gem.skin.indices,mat)
    piece.colours=gem.skin.ink
    piece.uv=gem.skin.coords
    piece.optical=true
    piece.measure()
    bank.append(piece)
    return piece

func draw(root: Node3D, sites: Array[Site]) -> float:
    plan=Opal.traits(seed_v)
    plan.shape="nobby"
    root.set_meta("palette",Opal.BODY_KEYS[plan.body])
    var main := _nobby(15,Vector3(0.72,1.0,0.49),true)
    var plate := _nobby(9,Vector3(0.81,1.0,0.57))
    var eye := _nobby(12,Vector3(0.98,1.0,0.61),true) if g.iris else null
    var bud := _nobby(5,Vector3(0.84,1.0,0.78))
    var sliver := _nobby(4,Vector3(0.61,1.0,0.58))
    var seedling := _nobby(3,Vector3(0.91,1.0,0.83))
    var angle := f(-0.49,0.52)
    var head: Vector3 = lead.form.axis
    for s in order(sites,63):
        var axis := s.axis
        var twist := s.spin
        var w := s.r
        var h := s.h
        var part := seedling
        var depth := 0.94
        if s.region=="vault" and s.main:
            var hero := summit(s)
            part=main if hero else (plate if w>0.055 else bud)
            twist=angle+f(-0.38,0.38)
            h*=0.88 if hero else 0.62
            w*=2.02 if hero else 1.57
            match g.form:
                "seam":
                    axis=axis.slerp(head,0.46)
                    h*=0.73
                    twist+=0.68
                "twins":
                    axis=axis.slerp(Vector3.UP,0.24)
                    w*=0.84
                    h*=1.08 if s==lead.form else 0.89
                "halo":
                    twist+=axis.x*0.81
                    w*=1.13
                "plume":
                    h*=1.14 if hero else 0.88
        elif s.focus!=Vector3.ZERO:
            # Join the window to the displaced rear wall before opening it
            # towards the viewer. Both pieces contain the same point.
            var delta := s.focus-s.p
            var dir := delta.normalized() if delta.length()>0.001 else axis
            bud.stamp(bud.rise(s.p,facing(dir,s.spin),w,w,delta.length()+w*0.31,w*0.58))
            var lens := facing(axis,angle)
            var seat := Basis(lens.x,-lens.z,axis)
            var t := Transform3D(seat.scaled_local(Vector3(1.53,1.34,1.54)*w),s.focus)
            eye.stamp(t,s,s.focus+axis*w*0.78)
            continue
        elif s.region=="eye":
            if s.main:
                # The shallow lobe shows the join between a polished bud
                # and the edge of the socket. Both share the scan vertex.
                var rim := facing(axis,twist)*Basis(Vector3.BACK,0.96)
                seedling.stamp(seedling.rise(s.p,rim,w*1.14,w*1.25,h*0.37,w*0.52))
            w*=1.18
            h*=0.71
        elif s.region=="tooth" and s.main:
            part=sliver
            w*=1.48
            h*=f(0.71,0.97)
            twist=angle+f(-0.88,0.93)
        elif s.region=="maw" and s.main:
            part=bud
            w*=1.49
            h*=f(0.48,0.75)
            axis=(axis+Vector3(f(-0.73,0.78),0,0.41)).normalized()
        elif s.main:
            part=bud if w>0.026 else seedling
            w*=1.69
            depth=1.19
            h*=0.54
        else:
            h*=0.46
            w*=1.12
        if s.broken: h*=0.45
        var axes := facing(axis,twist)
        var sink := minf(0.63*w,h*0.73)
        var place := part.rise(s.p,axes,w,w*depth,h,sink)
        part.stamp(place,s,s.p+axis*h*0.62)
        # Low flows between the windows share a heel with the parent.
        if part==main or part==plate:
            for side: float in [-1,1]:
                var lean := axes*Basis(Vector3.RIGHT,side*f(0.45,1.08))*Basis(Vector3.BACK,side*f(0.25,0.67))
                var r := w*f(0.36,0.68)
                bud.stamp(bud.rise(s.p,lean,r,r,h*f(0.39,0.74),r*0.51))
    var volume := 0.0
    for i in bank.size(): volume+=bank[i].finish(root,"Opal%d"%i)
    return volume
