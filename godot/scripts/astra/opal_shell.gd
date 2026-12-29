## A silicified pectinid, preserved with both valves. Each rib is part of
## the closed, convex shell. Successive growth margins lose small sectors
## to old fractures, and the two valves meet at a fine, recessed suture.
extends RefCounted

const Surface := preload("res://scripts/astra/opal_surface.gd")
const Relief := preload("res://scripts/astra/opal_relief.gd")
const STEPS := 86

var skin := Surface.new()
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var frame: Transform3D
var phase: float
var yaw: float
var reach: float
var sweep: float
var offset: float
var flare: float
var ear: float
var bulge: float
var window: Vector2
var relief: float
var ribs: int
var count: int
var breaks := PackedVector3Array()

func _init(sd: int) -> void:
    rng.seed=sd ^ 0x5e88f314
    noise.seed=rng.randi()
    noise.frequency=2.3
    noise.fractal_gain=0.44
    phase=rng.randf()*TAU
    yaw=rng.randf_range(-0.67,0.67)
    reach=rng.randf_range(1.48,1.76)
    sweep=rng.randf_range(0.91,1.13)
    offset=rng.randf_range(-0.224,0.224)
    flare=rng.randf_range(0.76,1.04)
    ear=rng.randf_range(0.21,0.38)
    bulge=rng.randf_range(0.28,0.43)
    ribs=rng.randi_range(10,18)
    count=14*ribs
    for i in rng.randi_range(1,4):
        breaks.append(Vector3(rng.randf_range(-1,1),rng.randf_range(0.06,0.16),rng.randf_range(0.025,0.123)))
    var tilt := rng.randf_range(-0.31,0.09)
    var side := rng.randf_range(-0.28,0.31)
    frame=Transform3D(Basis(Vector3.BACK,yaw)*Basis(Vector3.UP,side)*Basis(Vector3.RIGHT,tilt),Vector3.ZERO)
    window=Vector2(rng.randf_range(-0.41,0.41),rng.randf_range(0.39,0.76))
    relief=rng.randf_range(0.031,0.047)

func pair(u: float, t: float) -> void:
    var a := absf(u)
    var h := u*sweep+0.084*offset*sin(PI*t+phase+u)
    var crest := (u+1)*PI*ribs+1.24*sin(5.1*u+phase)+0.39*sin(11.1*u+3*t)+0.32*cos(3*u+phase+5*t)
    var accent := pow(0.5+0.5*cos(crest),0.49)
    var flank := 1.0-smoothstep(0.86,1.0,a)
    var large := noise.get_noise_2d(u*0.92,t)
    var fine := noise.get_noise_2d(5.7*u,4.1*t)
    var loss := 0.0
    for chip in breaks:
        var notch := (u-chip.x)/chip.y
        if absf(notch)<1.0:
            loss+=chip.z*(1.0-notch*notch)*(1.0+0.34*fine)
    var broken := smoothstep(0.006,0.12,loss)
    var edge := clampf(0.985-loss+0.019*large+0.009*fine,0.81,0.992)
    var g := t*edge
    var r := reach*(1.0-0.301*u*u-0.066*pow(a,6)+0.38*offset*u)
    r += (0.071*accent-0.039)*flank+0.026*large
    var wings := u*(0.092+ear*pow(a,3)*(1.0-smoothstep(0.011,0.32,t))*(1.0-u*offset))
    var x := (sin(h)*r*g+wings)*flare+offset*g*g
    var y := -0.5*reach+g*cos(h)*r+0.041*pow(a,3)+0.039*large*(1.0-t)
    var breadth := maxf(0.0,sin(PI*g))
    var dome := pow(breadth,0.71)*pow(maxf(0,cos(a*1.567)),0.58)
    var valve := bulge*dome*(1.14-0.39*g)
    # Abrasion opens a lacuna through the ribs on one side of the crown.
    var dist := (Vector2(u,t)-window).length()+0.135*large
    var worn := 1.0-smoothstep(0.127,0.44,dist)
    var waves := smoothstep(0.064,0.41,t)*flank
    var amp := 0.79+0.36*large+0.14*sin(23.0*u+phase)
    var flute := relief*amp*(accent-0.51)*waves
    var terrace := (sin(g*57+large*1.7)*0.0031+0.0037*fine)*(1.0-0.83*worn)
    var fold := 0.039*large+0.061*u*g+0.043*sin(phase+2.7*u+2.9*t)
    var keel := 0.072*exp(-u*u*15)*(1.0-smoothstep(0.0,0.23,t))
    var wall := 0.038+keel+0.016*flank
    var ridge := 1.0-waves*(1.0-accent)*(1.0-0.93*worn)
    var rim := smoothstep(0.913,1.0,t)
    var wear := clampf(0.39+0.37*(1.0-ridge)+0.38*large+0.52*broken*rim-0.28*worn,0,1)
    var dirt := -0.248+0.44*(1.0-smoothstep(0.02,0.28,t))+0.146*(1.0-ridge)
    dirt+=0.272*rim+0.206*large+0.192*broken*rim+0.097*pow(a,4)
    var shade := 0.54+0.46*ridge
    var stria := g+0.005*large
    var front := fold+wall+valve+flute*(1.0-0.92*worn)-0.011*worn+terrace
    var back := fold-wall-0.73*valve-0.71*flute-terrace
    skin.point(Vector3(x,y,front),Color(shade,wear,broken*rim,ridge),Vector2(dirt,stria))
    skin.point(Vector3(x,y,back),Color(shade,wear,broken*rim,ridge),Vector2(dirt+0.047,stria))

func valves() -> void:
    var step := 2*(count+1)
    for row in STEPS+1:
        for i in count+1:
            pair(2.0*i/count-1.0,float(row)/STEPS)
            if row==0 or i==0: continue
            var k := row*step+2*i
            skin.quad(k-step-2,k-step,k,k-2)
            skin.quad(k-step-1,k-1,k+1,k-step+1)
    var rim := PackedInt32Array()
    for i in count: rim.append(2*i)
    for j in STEPS: rim.append(j*step+2*count)
    for i in count: rim.append(STEPS*step+2*(count-i))
    for j in STEPS: rim.append((STEPS-j)*step)
    var prev := rim
    # The thinner, darker seam between valves follows even the broken ribs.
    for j in range(1,7):
        var ring := PackedInt32Array()
        for i in rim.size():
            var k := rim[i]
            if j==6:
                ring.append(k+1)
                continue
            var t := j/6.0
            var p := skin.points[k].lerp(skin.points[k+1],t)
            var chord := skin.points[rim[(i+1)%rim.size()]]-skin.points[rim[i-1]]
            var outwards := Vector3(chord.y,-chord.x,0).normalized()
            var dark := j==3
            p+=outwards*(-0.009 if dark else 0.013)
            var tint := Color(0.21 if dark else 0.87,0.55,0.18,0.67)
            ring.append(skin.point(p,tint,Vector2(0.15 if dark else -0.072,skin.coords[k].y)))
        for i in rim.size():
            var other := (i+1)%rim.size()
            skin.quad(prev[i],ring[i],ring[other],prev[other])
        prev=ring
    skin.smooth()

func grow(root: Node3D, mat: ShaderMaterial) -> Dictionary:
    valves()
    skin.break_edge(root)
    Relief.new().inside(mat,skin)
    mat.set_shader_parameter("wear",rng.randf_range(0.24,0.79))
    mat.set_shader_parameter("valves",true)
    skin.create("Shell",mat,root,frame)
    return {
        body=skin.anchor(frame,Vector3(-0.41,-0.17,0.37)),
        flash=skin.anchor(frame,Vector3(0.27,0.21,0.41)),
        shell=skin.anchor(frame,Vector3(-0.13,0.69,0.24))
    }
