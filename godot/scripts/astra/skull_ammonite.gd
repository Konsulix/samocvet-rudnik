## Whorls bedded by the outer turn. Smaller fragments of the same body
## chamber carry the ribbing down the beak, through the jaw and into shale.
extends "res://scripts/astra/skull_cove.gd"

const Ammonite := preload("res://scripts/astra/ammonite.gd")
const Inlay := preload("res://scripts/astra/skull_inlay.gd")
const Whorl := Ammonite.Whorl

class Arc:
    var piece: Inlay
    var local: Transform3D
    var length: float
    var radius: float

    func plant(p: Vector3, axes: Basis, r: float, h: float, site: Site=null) -> void:
        var radial := r/radius
        var seat := Transform3D(axes.scaled_local(Vector3(radial,h/length,radial)),p)
        piece.stamp(seat*local,site,p+axes.y*h*0.57)

var recipe: Dictionary
var bank: Array[Inlay] = []

func _surface(body: Whorl) -> Inlay:
    var mat := Ammonite.material(Ammonite.COAT,body,recipe)
    mat.set_shader_parameter("on_bone",true)
    var shell := body.shell
    var part := Inlay.new(shell.points,shell.normals,shell.faces,mat)
    part.colours=shell.dyes
    part.uv=shell.growth
    part.uv2=shell.layer
    part.optical=true
    bank.append(part)
    return part

# Both ends of the chord lie inside the turn. This also lets a piece
# bridge a socket between two exact points, even when the wall is oblique.
func _arc(angle: float, rings: int, sides: int) -> Arc:
    var body := Whorl.new(seed_v,recipe,true)
    var start := 0.71
    body.fragment(start,angle,rings,sides)
    var a := body.station(start+angle*0.86)
    var b := body.station(start+angle*0.13)
    var axis := (b.origin-a.origin).normalized()
    var plane := Vector3.BACK
    var across := axis.cross(plane).normalized()
    var arc := Arc.new()
    arc.piece=_surface(body)
    arc.length=b.origin.distance_to(a.origin)
    arc.radius=a.basis.x.length()
    arc.local=Transform3D(Basis(across,axis,across.cross(axis)),a.origin).affine_inverse()
    return arc

func draw(root: Node3D, sites: Array[Site]) -> float:
    recipe=Ammonite.roll(seed_v)
    root.set_meta("palette",Ammonite.MINERALS[recipe.mineral])
    var parent := Whorl.new(seed_v,recipe)
    parent.coil_mesh(16)
    var full := _surface(parent)
    var hook := parent.lead>0.0
    var child := Whorl.new(seed_v,recipe,true)
    var juvenile: Inlay
    if g.iris or g.form=="halo":
        child.coil_mesh(10)
        juvenile=_surface(child)
    var rib := _arc(1.48,15,9)
    var tooth := _arc(0.82,9,10)
    var chip := _arc(0.72,5,8)
    var twist := f(-0.41,0.44)
    var sign_x := -1.0 if f(0,1)<0.5 else 1.0
    for s in order(sites,45):
        var axis := s.axis
        var h := s.h
        var w := s.r
        var angle := s.spin
        var part := chip
        var adult := summit(s)
        var young: bool = s.main and s.region=="vault" and g.form=="halo" and s.h>lead.form.h*0.61
        if adult or young:
            # Put the centre line of the outer chamber through the actual
            # fracture. The two faces of a whorl wind in opposite senses.
            var hooked := adult and hook
            var base := 1.57 if hooked else f(0.46,0.92)
            var seat := parent.station(parent.lead+base) if adult else child.station(base)
            var side := signf(axis.x) if g.form in ["twins","halo"] else sign_x
            var pose := facing(axis,twist+side*0.31)
            if side<0.0: pose*=Basis(Vector3.UP,PI)
            pose*=Basis(Vector3.BACK,base-PI*0.5)
            var radius := 0.32*h+0.65*w
            if hooked: radius*=0.59
            if not adult: radius*=0.61
            if g.beast in ["spoonbill","raven","hornbill"]: radius*=0.84
            if g.form=="seam": radius*=1.24
            var frame := pose.scaled(Vector3.ONE*radius)
            var origin := s.p-frame*seat.origin
            var coil := full if adult else juvenile
            coil.stamp(Transform3D(frame,origin),s,origin+axis*radius*0.42)
            continue
        if s.focus!=Vector3.ZERO:
            var out := (axis+VIEW*0.37).normalized()
            var rim := facing(out,twist+axis.x*1.04)
            var disk := Basis(rim.x,-rim.z,out)
            if axis.x<0: disk*=Basis(Vector3.UP,PI)
            var pose := Transform3D(disk.scaled(Vector3.ONE*w*1.21),s.focus)
            var link := pose*child.station(1.14).origin-s.p
            var dir := link.normalized() if link.length()>0.001 else axis
            tooth.plant(s.p,facing(dir,s.spin),w*0.48,maxf(link.length(),0.002))
            juvenile.stamp(pose,s,s.focus+out*w*0.36)
            continue
        if s.main and s.region=="vault":
            angle=twist+axis.x*0.81+f(-0.72,0.61)
            part=rib if w>0.051 else tooth
            h*=0.53
            w*=0.79
        elif s.region=="eye":
            h*=0.41
            w*=0.57
        elif s.main and s.region=="tooth":
            angle=twist+f(-0.37,0.54)
            h*=0.67
            w*=0.87
            part=tooth
        elif s.main and s.region=="maw":
            axis=(axis+Vector3(f(-0.61,0.73),0,0.74)).normalized()
            part=tooth
            h*=0.54
        elif s.main:
            h*=0.51
            w*=0.86
            part=tooth if w>0.032 else chip
        else:
            h*=0.42
            w*=0.76
        if s.broken: h*=0.42
        part.plant(s.p,facing(axis,angle),w,h,s)
    var volume := 0.0
    for i in bank.size(): volume+=bank[i].finish(root,"Whorls%d"%i)
    return volume
