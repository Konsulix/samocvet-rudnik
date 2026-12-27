## Peal. Each pressure front melts the sand it crosses into a thin
## conchoidal shell. The three broken fronts share the leader's bends.
extends RefCounted

const Stroke := preload("res://scripts/astra/fulgurite_stroke.gd")
const Shell := preload("res://scripts/astra/fulgurite_shell.gd")
const COLS := 101
const ROWS := 28
const AREA := COLS*ROWS
var rng := RandomNumberGenerator.new()
var shell: Shell

func _init(sd: int, strike: Stroke, glass: Shell) -> void:
    shell = glass
    rng.seed = sd ^ 0x613dda
    var path := shell.routes[0]
    var axis := shell.xyz(path[1]-path[7]).normalized()
    axis.z = rng.randf_range(0.074,0.276)
    axis = axis.normalized()
    var skew := rng.randf_range(-0.28,0.28)
    var sweep := rng.randf_range(-0.23,0.29)
    var spans := [rng.randf_range(0.69,0.92),rng.randf_range(0.92,1.16),rng.randf_range(0.57,0.85)]
    for i in 3:
        var k := i*2+1
        var center := path[k].lerp(path[k+1],rng.randf_range(0.37,0.64))
        var up := axis.rotated(Vector3.BACK,skew*float(i-1))
        var seam := sweep+rng.randf_range(-0.37,0.37)
        var pin := front(center,up,spans[i],seam)
        if i==1: strike.pins["fulgurite_peal"][0][0] = pin

func front(center: Vector4, up: Vector3, reach: float, seam: float) -> Vector3:
    var start := shell.verts.size()
    var near_side := Vector3.BACK.slide(up).normalized()
    var side := up.cross(near_side)
    var s := rng.randf()*42.0
    var split := rng.randf_range(0.47,1.16)
    var depth := rng.randf_range(0.29,0.51)
    var hollow := PackedVector3Array()
    var apex := Vector3.ZERO
    var score := -INF
    var rim := PackedFloat32Array()
    for k in COLS:
        var x := float(k)/(COLS-1)
        var a := seam+split+(TAU-2.0*split)*x
        var edge := 1.0+0.18*sin(2.0*a+s)+0.077*cos(5.0*a-s)
        edge += 0.13*shell.noise.get_noise_1d(s+3.1*a)+0.046*shell.noise.get_noise_1d(19.0*a)
        edge -= 0.21*(1.0-smoothstep(0.0,0.19,abs(sin(a*3.0+s))))
        edge *= 0.76+0.24*smoothstep(0.0,0.09,minf(x,1.0-x))
        rim.append(edge)
    for j in ROWS:
        var v := float(j)/(ROWS-1)
        for k in COLS:
            var x := float(k)/(COLS-1)
            var delta := 0.057*shell.noise.get_noise_2d(v*5.0,k*0.14+s)
            var arc := split*(0.39+0.61*sqrt(v))
            var a := seam+arc+(TAU-2.0*arc)*x+delta
            var radial := near_side*cos(a)+side*sin(a)
            var r0 := center.w*0.81
            var span := reach*lerpf(1.0,rim[k],v)
            var r := lerpf(r0,span,v)
            var u := (r-r0)/reach
            var ripple := shell.noise.get_noise_3d(cos(a)*1.83,sin(a)*1.83,u*1.6+s)
            var scar := shell.noise.get_noise_3d(cos(a)*7.0,sin(a)*7.0,3.0*u+s)
            var height := depth*(1.58*u-0.77*u*u)+v*(0.092*ripple+0.014*scar+0.047*sin(3.0*a+s))
            var p := shell.xyz(center)+radial*r+up*height
            var grad := depth*(1.58-1.54*u)/reach
            var axis := (radial+grad*up).normalized()
            var out := (radial*grad-up).normalized()
            var thickness := (0.054+0.081*(1.0-v))*(1.0+0.27*ripple+0.13*scar)
            # Bend the optical frame with the pressure front. Offsetting
            # opposite skins along this normal keeps a real glass edge.
            var radius := 0.26+r*0.39
            var low := p+out*thickness*0.5
            var crust := clampf(0.52+0.52*ripple+0.19*scar+0.37*pow(v,5.0)+0.37*(1.0-v),0.0,1.0)
            shell.vertex(low,Color(crust,0.46+0.45*v,0.0,0.5+ripple*0.47),
                    low-out*radius,radius,axis,radius-thickness)
            hollow.append(p-out*thickness*0.5)
            if j==ROWS-1 and r+0.38*p.z>score:
                apex = p
                score = r+0.38*p.z
    shell.grid(start,COLS,ROWS,false)
    for i in AREA:
        var j := start+i
        var b := j*4
        var pivot := Vector3(shell.centers[b],shell.centers[b+1],shell.centers[b+2])
        var axis := Vector3(shell.axes[b],shell.axes[b+1],shell.axes[b+2])
        var light := lerpf(0.38,1.0,smoothstep(0.0,0.67,float(i)/AREA))
        shell.vertex(hollow[i],Color(0,light,0.0,0.5),pivot,shell.centers[b+3],axis,shell.axes[b+3])
    shell.grid(start+AREA,COLS,ROWS,true)
    for edge in 4:
        var count := COLS if edge<2 else ROWS
        var offset := shell.verts.size()
        for j in 4:
            var q := float(j)/3.0
            for k in count:
                var row := (0 if edge==0 else ROWS-1) if edge<2 else k
                var col := k if edge<2 else (0 if edge==2 else COLS-1)
                var i := start+row*COLS+col
                var b := 4*i
                var pivot := Vector3(shell.centers[b],shell.centers[b+1],shell.centers[b+2])
                var axis := Vector3(shell.axes[b],shell.axes[b+1],shell.axes[b+2])
                var p := shell.verts[i+AREA].lerp(shell.verts[i],q)
                var chip := shell.noise.get_noise_2d(float(k)*0.26,s+j)
                p += axis*(0.017+0.011*chip)*sin(PI*q)
                var dust := shell.pigment[i].r*q*q
                shell.vertex(p,Color(dust,0.89,1.0,0.54+0.31*chip),pivot,shell.centers[b+3],axis,shell.axes[b+3])
        shell.grid(offset,count,4,edge==1 or edge==2)
    shell.seed_grains(start,COLS,ROWS)
    return apex
