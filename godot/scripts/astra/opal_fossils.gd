## Three opal replacements. All keep both faces, including the underside of
## the test and the conical alveolus at the broken end of the rostrum.
extends RefCounted

const Surface := preload("res://scripts/astra/opal_surface.gd")
const Relief := preload("res://scripts/astra/opal_relief.gd")
var skin := Surface.new()
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var phase: float
var frame: Transform3D

func _init(sd: int) -> void:
    rng.seed=sd ^ 0x540fe12b
    phase=rng.randf()*TAU
    noise.seed=rng.randi()
    noise.frequency=2.62
    noise.fractal_gain=0.46

# All three rings are counterclockwise as seen along the positive pole.
func close_row(n: int, start: int) -> void:
    var j := skin.points.size()-n
    for i in n:
        var a := j+i
        var b := j+(i+1)%n
        if start==0:
            skin.triangle(0,a,b)
        else:
            skin.quad(a-n,a,b,b-n)

func cap(n: int, tip: Vector3, uv: Vector2, c: Color) -> void:
    var last := skin.point(tip,c,uv)
    for i in n: skin.triangle(last,last-n+(i+1)%n,last-n+i)

func tooth() -> void:
    const N := 96
    const ROWS := 205
    var hand := -1.0 if rng.randf()<0.5 else 1.0
    var lean := rng.randf_range(0.13,0.38)*hand
    var width := rng.randf_range(0.70,0.93)
    var notch := rng.randf_range(0.21,0.31)
    var serrations := rng.randi_range(23,32)
    var twist := rng.randf_range(-0.15,0.15)
    var arch := rng.randf_range(0.26,0.38)
    frame=Transform3D(Basis(Vector3.BACK,-0.63*lean+rng.randf_range(-0.18,0.18))
          *Basis(Vector3.UP,rng.randf_range(-0.24,0.26))*Basis(Vector3.RIGHT,-0.13),Vector3.ZERO)
    skin.point(Vector3(0,0.64,0.04),Color(0.54,0.88,0.0,1.0),Vector2(0.24,1.0))
    for j in ROWS:
        var t := 1.0-(j+0.5)/ROWS
        var root := smoothstep(0.661,0.715,t)
        var blade := minf(1.0,t/0.687)
        var lobes := maxf(0.0,(t-0.687)/0.313)
        var end := smoothstep(0.91,1.0,t)
        var curve := sin(PI*clampf((t-0.66)/0.34,0,1))
        var cusp := pow(blade,0.881)*(1.0-0.086*sin(PI*blade))
        var sweep := lean*(1.0-t)*(1.0-0.78*t)
        var wing := cusp+0.047*root+0.14*curve-0.039*end
        var teeth := pow(0.5+0.5*cos(blade*TAU*serrations),0.72)
        var shoulder := smoothstep(0.0,0.12,t)*(1.0-smoothstep(0.61,0.7,t))
        for i in N:
            var a := TAU*i/N
            var u := cos(a)
            var across := absf(u)
            var lateral := -sin(a)
            var large := noise.get_noise_2d(0.71*u,t)
            var fine := noise.get_noise_2d(u*4.1,t*3.1)
            var outer := smoothstep(0.81,1.0,across)
            # Low enamel ridges meet in a serrated cutting edge. The
            # two broad, porous lobes are part of the same tooth.
            var x := sweep+width*u*wing*(1.0+root*(0.047*large-0.047*u*hand))
            x+=shoulder*outer*u*(0.019*teeth+0.006*fine)
            var at_neck := 0.41-arch*pow(across,1.48)
            var top := 0.637+notch*smoothstep(0.063,0.60,across)-0.25*pow(across,5)
            var y := -1.165+1.575*blade-arch*pow(across,1.48)*blade*blade
            if t>0.687: y=lerpf(at_neck,top,lobes)
            y+=root*(0.045*large+0.011*fine)-0.025*u*blade
            var ridge := exp(-24.0*pow(u+0.12*hand,2))
            var thickness := (0.157+0.051*ridge)*pow(blade,0.68)*(1.0-0.62*across)
            thickness+=root*(0.038+0.13*curve+0.052*large+0.027*fine)
            var z := lateral*thickness*(1.0-0.885*end)
            z+=0.041*blade+twist*u*blade*0.51+0.048*root*large
            z+=0.004*shoulder*sin(31.0*u+phase+4.0*t)*(1.0-across)
            var collar := exp(-pow((t-0.682+0.007*large)/0.015,2))
            var edge := outer*shoulder
            var uv := Vector2(-0.31+0.51*root+0.28*edge+root*(0.14*large+0.08*fine),t)
            var shade := 0.99-0.65*collar-0.17*root+0.07*root*fine
            var ink := Color(shade,0.135+0.64*root+0.22*edge,root,edge)
            skin.point(Vector3(x,y,z),ink,uv)
        close_row(N,j)
    cap(N,Vector3(lean,-1.167,0),Vector2(-0.2,0),Color(0.84,0.28,0,1))

func test_shell() -> void:
    const N := 300
    const ROWS := 134
    var width := rng.randf_range(0.89,1.08)
    var high := rng.randf_range(0.38,0.59)
    var bulge := rng.randf_range(0.034,0.054)
    var lengths := PackedFloat32Array()
    for arm in 5: lengths.append(rng.randf_range(0.994,1.209))
    frame=Transform3D(Basis(Vector3.BACK,rng.randf_range(-0.38,0.38))
        *Basis(Vector3.UP,rng.randf_range(-0.19,0.19))*Basis(Vector3.RIGHT,-0.11),Vector3.ZERO)
    skin.point(Vector3(0,0,high-0.067),Color(0.25,0.48,1,1),Vector2(0.0,1.0))
    for j in ROWS:
        var t := PI*(j+1)/(ROWS+1)
        var r := sin(t)
        var z0 := cos(t)
        for i in N:
            var a := TAU*i/N
            var dir := Vector2.from_angle(a)
            var ray := (a-0.5*PI+0.027*sin(3.0*t+phase))*5.0/TAU
            var arm := roundi(ray)
            var side := absf(ray-arm)
            var dist := t/lengths[posmod(arm,5)]
            var width_here := 0.211*pow(maxf(0.0,sin(PI*minf(1,dist))),0.56)*(1.32-0.66*dist)
            var border := smoothstep(0.036,0.127,dist)*(1.0-smoothstep(0.988,1.036,dist))
            var petal := (1.0-smoothstep(width_here-0.013,width_here+0.013,side))*border
            var line := exp(-pow((side-width_here)/0.034,2))*border
            var well := exp(-pow((side-width_here)/0.019,2))*border
            var pore := well*pow(0.5+0.5*cos(dist*TAU*14.0),1.5)
            var paired := exp(-pow((side-width_here+0.035)/0.017,2))*border
            pore=maxf(pore,paired*pow(0.5+0.5*cos(dist*TAU*14.0+1.8),1.65))
            var vein := exp(-pow(side/0.027,2))*border
            var plates := cos(t*59.0+0.32*cos(a*10.0))
            var knob := pow(0.5+0.5*cos(ray*TAU*7.0),2.3)*pow(0.5+0.5*plates,2.1)
            var fine := noise.get_noise_3d(dir.x*r*4.7,dir.y*r*4.7,z0*3.1)
            var large := noise.get_noise_3d(dir.x*r,dir.y*r,z0)
            var chest := 1.0+bulge*cos(5.0*a-PI*0.5)*r*r+0.032*large
            var radius := r*chest
            var off := smoothstep(0.68,1.31,t)
            var body := high*(z0 if z0>0.0 else z0*0.59)
            var button := exp(-pow(t/0.109,2))
            var mouth := exp(-pow((PI-t)/0.21,2))
            var relief := 0.025*petal-0.014*line-0.028*pore+0.014*vein
            relief+=(0.003*plates+0.019*knob)*(1.0-0.64*petal)*smoothstep(0.08,0.37,r)
            relief+=0.012*large+0.009*fine-0.067*button
            var p := Vector3(dir.x*width*radius,dir.y*radius,body)
            p+=Vector3(dir.x*r,dir.y*r,z0)*relief
            p.z+=0.146*mouth
            var uv := Vector2(-0.34+0.23*off+0.18*large+0.097*fine,maxf(line,0.51*vein))
            var ink := Color(0.99-0.49*pore-0.24*line-0.57*button-0.68*mouth,
                0.152+0.32*off+0.27*knob,clampf(pore+button+mouth,0,1),petal)
            skin.point(p,ink,uv)
        close_row(N,j)
    cap(N,Vector3(0,0,-0.59*high+0.146),Vector2(0.01,0),Color(0.29,0.8,1,0))

func rostrum() -> void:
    const N := 104
    const INNER := 39
    const ROWS := 151
    var length := rng.randf_range(2.07,2.40)
    var size := rng.randf_range(0.283,0.356)
    var lean := rng.randf_range(-0.16,0.16)
    var twist := rng.randf_range(-0.27,0.25)
    var tilt := rng.randf_range(0.34,0.53)
    var yaw := rng.randf_range(-0.19,0.20)
    var diagonal := rng.randf_range(0.52,0.91)*(-1 if rng.randf()<0.5 else 1)
    frame=Transform3D(Basis(Vector3.BACK,diagonal)*Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,tilt),Vector3.ZERO)
    skin.point(Vector3(0,0.5*length-0.56,0),Color(0.24,0.62,0.4,1),Vector2(0.08,0))
    for j in INNER+ROWS:
        var bore := j<INNER
        var t := float(j+1)/INNER if bore else float(j-INNER+1)/(ROWS+1)
        var h := 0.5*length-0.56*(1.0-t) if bore else (0.5-t)*length
        var y := 0.0 if bore else t
        var taper := pow(maxf(0.0,1.0-y*y),0.73)
        var radius := 0.73*t if bore else (0.96+0.156*sin(PI*y))*taper
        var lip := 1.0-smoothstep(0.002,0.071,y)
        var broken := 1.0-smoothstep(0.016,0.047,y)
        var hand := sin(t*PI)*0.064 if bore else 0.0
        for i in N:
            var a := TAU*i/N
            var g := sin(a+1.49+twist*y)
            var ridge := exp(-g*g*61.0)*smoothstep(0.12,0.71,y)
            var d := Vector2(cos(a),-sin(a))
            var coarse := noise.get_noise_3d(d.x,d.y,y*2.15)
            var fine := noise.get_noise_3d(d.x*3.1,d.y*3.1,y*5.7)
            var r := radius*size*(1.0+0.026*coarse+0.008*fine-0.114*ridge)
            var rim := (0.023*fine+0.041*coarse+0.057*cos(a-0.22))*lip*(t if bore else 1.0)
            var x := d.x*r+lean*y*y+hand
            var z := d.y*r*0.89+0.042*sin(PI*y)
            var uv := Vector2(-0.34+0.41*broken+0.11*coarse+0.14*ridge,y)
            var shade := (0.24+0.62*t if bore else 0.99)-0.38*ridge
            var c := Color(shade,0.14+0.31*lip,broken,ridge)
            skin.point(Vector3(x,h+rim,z),c,uv)
        close_row(N,j)
    cap(N,Vector3(lean,-0.5*length,0),Vector2(-0.14,1),Color(0.84,0.38,0,0))
    # Make the hidden apical line move with the actual taper at rotation.
    # Parameters are read by the rostrum material after growth.
    axial=Vector3(length,lean,size)

var axial := Vector3.ZERO

func grow(root: Node3D, mat: ShaderMaterial, kind: int) -> Dictionary:
    var target := Vector3.ZERO
    var label := ""
    match kind:
        0:
            tooth()
            label="SharkTooth"
            target=Vector3(0.41,0.57,0.36)
        1:
            test_shell()
            label="Urchin"
            target=Vector3(0.07,0.69,0.41)
        3:
            rostrum()
            label="Belemnite"
            target=Vector3(0.02,0.79,0.26)
    skin.smooth()
    skin.break_edge(root)
    Relief.new().inside(mat,skin)
    mat.set_shader_parameter("wear",rng.randf_range(0.12,0.38))
    mat.set_shader_parameter("cast_kind",kind+1)
    mat.set_shader_parameter("rostrum",axial)
    skin.create(label,mat,root,frame)
    return {
        body=skin.anchor(frame,Vector3(-0.23,-0.31,0.29)),
        flash=skin.anchor(frame,Vector3(0.21,0.14,0.37)),
        shell=skin.anchor(frame,target)
    }
