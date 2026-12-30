## At the last common hinge the two axial furrows open all the way
## through. Each lobe develops its own axis, pleurae and fused tail fan.
extends "res://scripts/astra/trilobite_mesh.gd"

const Fossil = preload("res://scripts/astra/trilobite_shell.gd")

var dividing := false
var root := Vector3.ZERO
var shoulder := Vector3.ZERO
var elbow := Vector3.ZERO
var end := Vector3.ZERO
var hand := 0
var radius := 0.0
var turn := 0.0
var rise := 0.0
var stem := 0.0
var length := 1.0
var foot := Vector2.ONE
var fan := Vector2.ONE

func add(v: Vector3, dye: Color) -> void:
    if dividing and v.y>0.34:
        dye.r *= lerpf(1.0,0.48,smoothstep(0.34,Fossil.NECK,v.y))
    super.add(v,dye)

# Bend the new tergites in anatomical space. The old patch triangulation
# then computes normals on the final, damaged and compressed stone.
func world(v: Vector3) -> Vector3:
    if dividing:
        var u := clampf((Fossil.NECK-v.y)/length,0.0,1.0)
        var spine: Vector3
        var down: Vector3
        if hand==0:
            spine = root.bezier_interpolate(shoulder,elbow,end,u)
            down = root.bezier_derivative(shoulder,elbow,end,u).normalized()
        else:
            # Constant arc length per hinge, including the straight base.
            # A pinched turn would fold the inner pleurae over each other.
            var arc := stem+turn*radius
            var s := u*arc
            var a := maxf(0.0,(s-stem)/radius)
            spine = root + Vector3(hand*radius*(1.0-cos(a)), -minf(stem,s)-radius*sin(a),
                rise*u*u*(3.0-2.0*u))
            down = Vector3(hand*sin(a),-cos(a),6.0*rise*u*(1.0-u)/arc).normalized()
        var across := Vector3(-down.y,down.x,0.0).normalized()
        spine += down*(Fossil.NECK-v.y-u*length)
        var size := foot.lerp(fan,smoothstep(0.01,0.81,u))
        # Leave space for the other branch until the tips diverge.
        var loose := smoothstep(0.18,0.46,u)
        if hand==0 or v.x*hand<0.0:
            size.x *= lerpf(0.92 if hand==0 else 0.81,1.0,loose)
        size.x += 0.097*sin(PI*u)*loose
        if hand==0:
            # Start as wide as the old rachis and narrow over four joints.
            v.x += 0.176*sin(4.53*v.x)*(1.0-smoothstep(0.0,0.38,u))
        v = spine + across*(v.x*size.x) + across.cross(-down)*(v.z*size.y)
    return super.world(v)

func fork(shell: Fossil) -> int:
    var rng := shell.rng
    shell.shield()
    for side in [-1,1]:
        shell.eye(side)
        shell.genal(side)
    var count := roundi(shell.segments*0.58)
    var t := float(count)/shell.segments
    var y := Fossil.NECK-(Fossil.NECK-Fossil.END)*t
    shell.thorax(count)
    shell.tubercles()

    var spread := rng.randf_range(0.56,0.69)
    var drop := rng.randf_range(0.19,0.35)
    var sweep := rng.randf_range(-0.31,0.31)
    var curl := rng.randf_range(2.15,2.85)
    var height := rng.randf_range(0.23,0.66)
    var axis := shell.rachis(t)
    var total := shell.span(t)
    var pin := -1
    var upper_tip := -INF
    dividing = true
    for side in [-1,1,0]:
        hand = side
        var ramus := Fossil.new()
        ramus.configure(self,rng)
        ramus.width = 1.0
        ramus.segments = rng.randi_range(7,9)
        ramus.damage = shell.damage*0.45
        length = Fossil.NECK-Fossil.END+ramus.tail_span
        if side==0:
            root = Vector3(0,y+0.055,0.0)
            shoulder = root + Vector3(0,-0.58,0.0)
            elbow = root + Vector3(-sweep*0.49,-1.23,-0.21)
            end = root + Vector3(sweep,-rng.randf_range(1.76,1.92),-height*0.43)
            foot = Vector2(axis*1.76,0.93)
            fan = Vector2(0.60,0.67)
        else:
            var x := (axis+total)*0.5
            root = Vector3(side*x,y+0.086,-0.018)
            stem = drop+side*sweep*0.25
            radius = spread+side*sweep*0.091
            turn = curl+side*sweep*0.89
            rise = height-side*sweep*0.98
            foot = Vector2((total-axis)*0.87,0.62)
            fan = Vector2(0.39,0.47)
        ramus.thorax()
        ramus.pygidium()
        telson(ramus,side)
        # Favour the higher branch, clear of the lower returning spur.
        if side!=0 and p[-1].y>upper_tip:
            upper_tip = p[-1].y
            pin = ramus.pins.rachis
    dividing = false
    return pin

func telson(ramus: Fossil, side: int) -> void:
    var path := PackedVector3Array()
    var radii := PackedVector2Array()
    var reach := ramus.rng.randf_range(0.48,0.67) if side==0 else ramus.rng.randf_range(0.39,0.57)
    var tip := Fossil.END-ramus.tail_span
    for i in 23:
        var t := i/22.0
        var r := pow(1.007-t,1.46)
        path.append(Vector3(0.21*side*t*t,tip+0.21-reach*t,0.111-0.068*t+0.12*t*t))
        radii.append(Vector2(0.20*r,0.10*r))
    ramus.horn(path,radii)
