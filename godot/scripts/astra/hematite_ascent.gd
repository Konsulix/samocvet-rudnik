## Iron breaks loose from the host, sorts itself into two rising streams,
## and crystallises again on the underside of a suspended aggregate.
extends RefCounted

const Cut := preload("res://scripts/astra/hematite_cut.gd")
const Roll := preload("res://scripts/astra/hematite_plan.gd")
const TENT := preload("res://assets/astra/hematite_light.png")
static var program := load("res://shaders/astra/hematite_stream.gdshader") as Shader

var rng := RandomNumberGenerator.new()
var cut: Cut
var motes: Cut
var source := Vector3.ZERO
var tip := Vector3.ZERO
var summit := Vector3.ZERO
var focus := Vector3.ZERO
var face := Vector3.UP
var hand := 1.0
var sway := 0.1
var phase := 0.0
var level := -0.57

func _init(sd: int, shape: Cut) -> void:
    cut = shape
    motes = Cut.new(sd^0x32f87a11,cut.roll)
    rng.seed = sd^0x65ef5d0c
    hand = cut.roll.hand

func f(lo: float, hi: float) -> float:
    return rng.randf_range(lo,hi)

func grow() -> void:
    var lean := f(0.13,0.28)
    sway = f(0.117,0.224)
    phase = f(-PI,PI)
    source = Vector3(-hand*lean,level-0.038,0.042)
    summit = Vector3(hand*lean,f(0.68,0.86),-0.06)
    tip = summit+Vector3(-hand*0.08,-0.148,0.047)
    _rift()
    _crown()
    _stream()

func _rift() -> void:
    # Rusty fans at the lips of the vent. The broadest tablets are sunk
    # a little way into the break so the smaller ones grow out of the iron.
    for i in rng.randi_range(10,15):
        var a := f(0.0,TAU)
        var radial := Vector3(cos(a),0,sin(a))
        var along := radial.rotated(Vector3.UP,0.38*hand)
        var p := source+radial*f(0.088,0.38)+Vector3.UP*f(-0.02,0.08)
        var up := (along*f(0.17,0.97)+Vector3.UP).normalized()
        var x := up.cross(radial).normalized().rotated(up,f(-0.78,0.84))
        var frame := Basis(x,up,x.cross(up))
        var h := f(0.093,0.244)
        var w := h*f(0.33,0.77)
        var red := f(0.41,0.82) if i%3==0 else f(0.0,0.24)
        cut.plate(p,frame,w,h,w*f(0.11,0.39),Cut.Shape.LANCE,1,red,0,0.81)
        for k in rng.randi_range(1,3):
            var q := p+frame.x*w*f(-0.73,0.81)-frame.z*w*f(0.01,0.36)
            cut.plate(q,frame.rotated(x,f(-0.33,0.32)),w*0.58,h*f(0.5,0.89),w*0.14,
                    Cut.Shape.SCALE,0,red,0,0.62)

func _crown() -> void:
    var n := Vector3(-hand*f(0.08,0.45),f(0.42,0.89),1).normalized()
    var main := Cut.facing(n).rotated(n,-hand*f(0.27,0.76))
    var w := f(0.437,0.573)
    var h := f(0.31,0.425)
    var d := f(0.112,0.172)
    var film := 1.0 if cut.roll.peacock else 0.0
    var centre := summit+Vector3.UP*0.054
    cut.plate(centre,main,w,h,d,Cut.Shape.TABULAR,2,0.0,film)
    focus = centre+main.z*d
    face = main.z
    # The upper tablet sheds thin scales in the same inclined plane.
    for i in rng.randi_range(3,5):
        var t := (i+0.3)*0.23
        var q := centre+main.x*w*f(-0.34,0.19)+main.y*h*f(-0.34,0.39)-n*d*(0.5+t*0.93)
        var twin := main.rotated(n,f(-0.33,0.38)).rotated(main.x,f(-0.27,0.16))
        cut.plate(q,twin,w*f(0.74,1.14),h*f(0.91,1.07),d*f(0.24,0.57),Cut.Shape.TABULAR,2,0,film*0.82)
    # Swept outer leaves draw the eye back down to the incoming grains.
    for i in rng.randi_range(8,13):
        var a := f(-1.43,1.24)
        var up := Vector3(sin(a),cos(a),f(-0.24,0.48)).normalized()
        var across := up.cross(Vector3.BACK).normalized().rotated(up,f(-0.84,0.96))
        var frame := Basis(across,up,across.cross(up))
        var high := f(0.157,0.365)
        var width := high*f(0.34,0.68)
        var q := tip+up*high*f(0.43,1.21)+Vector3.RIGHT*f(-0.18,0.18)
        var red := f(0.52,0.87) if i%4==0 else 0.0
        cut.plate(q,frame,width,high,width*f(0.062,0.25),Cut.Shape.LANCE,1,red,film*f(0.41,0.88))
    for i in 12:
        var q := tip+Vector3(f(-0.19,0.19),f(-0.087,0.013),f(0.01,0.16))
        var down := Vector3(f(-0.75,0.43),-1.0,f(0.12,0.52)).normalized()
        var x := down.cross(Vector3.BACK).normalized().rotated(down,f(-1.46,1.25))
        var frame := Basis(x,down,x.cross(down))
        var r := f(0.058,0.139)
        cut.plate(q,frame,r*f(0.43,0.88),r,r*0.16,Cut.Shape.SCALE,1,f(0.29,0.89),0,0.73)

# Generate rest positions on the same curves used in the vertex program.
# The static bounds never depend on the time the card was opened.
func _path(t: float, a: float, orbit: float) -> Vector3:
    var angle := a+hand*t*6.37
    var amp := orbit*(0.73+0.27*cos(TAU*t))
    var bend := Vector3(hand*sway*sin(TAU*t),0,0.14*sin(PI*t))
    return source.lerp(tip,t)+bend+amp*Vector3(cos(angle),0,sin(angle))

func _stream() -> void:
    var batch := motes.body
    for i in 132:
        var big := i<13
        var mid := i>=13 and i<48
        var t := f(0.0,1.0)
        if big: t = (i+f(0.19,0.84))/13
        var swatch := phase+PI*(i%2)+f(-0.53,0.57)
        var orbit := f(0.061,0.242) if i<100 else f(0.124,0.389)
        var p := _path(t,swatch,orbit)
        var axis := Vector3(f(-1,1),f(-0.56,0.57),f(-1,1)).normalized()
        var frame := Cut.facing(axis).rotated(axis,f(-0.69,0.73))
        var r := f(0.039,0.086) if big else (f(0.013,0.036) if mid else f(0.0045,0.016))
        var red := f(0.53,1.0) if i%2==0 else f(0.0,0.19)
        var first := batch.positions.size()
        motes.plate(p,frame,r*f(0.34,0.8),r,r*f(0.068,0.36),Cut.Shape.SCALE,0)
        var speed := 1.0/([6.0,8.0,9.0,10.0,12.0][rng.randi_range(1 if big else 0,4)] as float)
        var spin := f(-0.95,0.88)
        var pigment := Color(red,rng.randf(),minf(1.0,r*15),1.0)
        for j in range(first,batch.positions.size()):
            var delta := batch.positions[j]-p
            var k := j*4
            batch.optical[k] = delta.x
            batch.optical[k+1] = delta.y
            batch.optical[k+2] = delta.z
            batch.optical[k+3] = t
            batch.rotations[k] = swatch
            batch.rotations[k+1] = orbit
            batch.rotations[k+2] = speed
            batch.rotations[k+3] = spin
            batch.tints[j] = pigment

func finish(root: Node3D) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = program
    mat.set_shader_parameter("tent",TENT)
    mat.set_shader_parameter("foot",source)
    mat.set_shader_parameter("tip",tip)
    mat.set_shader_parameter("turn",hand)
    mat.set_shader_parameter("sway",sway)
    motes.body.finish(root,"Upfall",mat,"crystal")
