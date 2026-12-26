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
    tip = Vector3(hand*lean,f(0.29,0.41),0.008)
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
    # Oblique sheaf. Blades in a course start along one sweeping fault.
    # Their roots turn towards the incoming stream. The rear course carries
    # the long blades, followed by two successively shorter flights.
    var film := 1.0 if cut.roll.peacock else 0.0
    var cant := f(0.18,0.41)
    var breadth := f(0.89,1.18)
    var extent := f(0.86,1.12)
    var face_dir := Vector3(hand*f(-0.2,0.17),f(0.16,0.51),1).normalized()
    var plane := Cut.facing(face_dir)
    for row in 3:
        var count := rng.randi_range(6,8)-row
        var gain := [1.0,0.66,0.38][row] as float
        var foot := tip+face_dir*(row-1)*0.119+Vector3.UP*(0.092-row*0.061)
        for i in count:
            var u := (float(i)+f(-0.12,0.14))/(count-1.0)
            var lean := hand*(u*1.65-1.02-cant+0.11*row)*breadth
            var sweep := plane*Vector3(sin(lean),cos(lean),0.0)
            var up := sweep.rotated(sweep.cross(face_dir),f(-0.19,0.18)+row*0.19)
            var x := up.cross(face_dir).normalized().rotated(up,hand*f(0.12,0.67))
            var frame := Basis(x,up,x.cross(up))
            var h := extent*gain*f(0.42,0.573)*(1.12-0.58*u*u)
            var w := h*f(0.29,0.56)
            var d := w*f(0.12,0.36)
            var start := foot+hand*plane.x*(u-0.5)*f(0.14,0.38)*gain
            var p := start+up*h*f(0.77,0.95)
            var red := f(0.53,0.99) if (row==2 or row==1 and i==0) else 0.0
            if red>0.0: d *= 0.36
            var tint := film*f(0.73,1.0)
            cut.plate(p,frame,w,h,d,Cut.Shape.LANCE,2,red,tint)
            if row==1 and i==2:
                focus = p+frame.z*d+up*h*0.45
                face = frame.z
            for j in rng.randi_range(1,2):
                var q := p-frame.z*d*f(0.59,1.63)-up*h*f(0.13,0.36)+x*w*f(-0.61,0.53)
                var twin := frame.rotated(x,f(-0.21,0.16)).rotated(frame.z,f(-0.15,0.16))
                cut.plate(q,twin,w*f(0.46,0.97),h*f(0.67,1.0),d*0.58,Cut.Shape.LANCE,1,red,tint,0.78)
    # The underside accretes down towards the rising fragments.
    for i in 14:
        var q := tip+Vector3(f(-0.148,0.141),f(-0.056,0.03),f(0.01,0.16))
        var down := Vector3(f(-0.75,0.43),-1.0,f(0.12,0.52)).normalized()
        var x := down.cross(Vector3.BACK).normalized().rotated(down,f(-1.46,1.25))
        var frame := Basis(x,down,x.cross(down))
        var r := f(0.045,0.129)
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
    for i in 173:
        var big := i<16
        var mid := i>=16 and i<65
        var t := f(0.0,1.0)
        if big: t = (i+f(0.19,0.84))/16
        var swatch := phase+PI*(i%2)+f(-0.36,0.36)
        var orbit := f(0.115,0.249) if i<139 else f(0.144,0.402)
        var p := _path(t,swatch,orbit)
        var axis := Vector3(f(-1,1),f(-0.56,0.57),f(-1,1)).normalized()
        var frame := Cut.facing(axis).rotated(axis,f(-0.69,0.73))
        var r := f(0.043,0.079) if big else (f(0.017,0.046) if mid else f(0.006,0.024))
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
