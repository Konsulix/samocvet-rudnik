## Peal. Each pressure front melts the sand it crosses into a thin
## conchoidal shell. The four broken fronts share a common source.
extends RefCounted

const Stroke := preload("res://scripts/astra/fulgurite_stroke.gd")
const Shell := preload("res://scripts/astra/fulgurite_shell.gd")
const COLS := 107
const ROWS := 31
const AREA := COLS*ROWS
var rng := RandomNumberGenerator.new()
var shell: Shell
var origin := Vector3.ZERO
var fracture := 0.0
var lip := 0.0

func _init(sd: int, strike: Stroke, glass: Shell) -> void:
    shell = glass
    rng.seed = sd ^ 0x613dda
    var path := shell.routes[0]
    var axis := shell.xyz(path[1]-path[7]).normalized()
    axis.z = rng.randf_range(-0.09,0.14)
    axis = axis.normalized()
    var skew := rng.randf_range(-0.075,0.075)
    var sweep := rng.randf_range(-0.41,0.41)
    origin = shell.xyz(path[3])+axis*0.52
    fracture = rng.randf()*42.0
    lip = rng.randf_range(0.97,1.27)
    for i in 4:
        var k := i+2
        var u := rng.randf_range(0.41,0.59)
        var center := path[k].lerp(path[k+1],u)
        # Channel routes are biased towards the opening. The foot of a
        # pressure shell belongs on the actual axis of the glass.
        var knots := strike.bolts[0].knots
        var a: Vector3 = shell.joints[shell.xyz(knots[k])][0]
        var b: Vector3 = shell.joints[shell.xyz(knots[k+1])][0]
        var seat := a.lerp(b,u)
        center = Vector4(seat.x,seat.y,seat.z,center.w)
        var up := axis.rotated(Vector3.BACK,skew*float(i-1))
        var seam := sweep+rng.randf_range(-0.18,0.18)
        var pin := front(center,up,0.43+float(i)*0.265,seam)
        if i==3: strike.pins["fulgurite_peal"][0][0] = pin

func front(center: Vector4, up: Vector3, reach: float, seam: float) -> Vector3:
    var start := shell.verts.size()
    var near_side := Vector3.BACK.slide(up).normalized()
    var side := up.cross(near_side)
    var s := rng.randf()*42.0
    var split := rng.randf_range(1.17,1.68)
    var depth := lip+rng.randf_range(-0.11,0.11)
    var hollow := PackedVector3Array()
    var apex := Vector3.ZERO
    var score := -INF
    var rim := PackedFloat32Array()
    for k in COLS:
        var x := float(k)/(COLS-1)
        var a := seam+split+(TAU-2.0*split)*x
        var edge := depth+0.24*sin(a+fracture)+0.061*cos(4.0*a-s)
        edge += 0.13*shell.noise.get_noise_1d(s+2.6*a)+0.042*shell.noise.get_noise_1d(14.0*a)
        edge -= 0.21*(1.0-smoothstep(0.0,0.41,abs(sin(a*2.0+fracture))))
        edge -= 0.12*(1.0-smoothstep(0.0,0.14,minf(x,1.0-x)))
        rim.append(edge)
    for j in ROWS:
        var v := float(j)/(ROWS-1)
        for k in COLS:
            var x := float(k)/(COLS-1)
            var delta := 0.042*shell.noise.get_noise_2d(v*5.0,k*0.14+s)
            var arc := lerpf(1.09,split*1.03,smoothstep(0.0,0.65,v))+0.089*sin(v*9.0+s)
            var a := seam+arc+(TAU-2.0*arc)*x+delta
            var radial := near_side*cos(a)+side*sin(a)
            var u := lerpf(center.w*0.79/reach,rim[k],v)
            var r := reach*sin(u)
            var ripple := shell.noise.get_noise_3d(cos(a)*1.83,sin(a)*1.83,u*1.6+s)
            var scar := shell.noise.get_noise_3d(cos(a)*7.0,sin(a)*7.0,3.0*u+s)
            var axis := radial*cos(u)+up*sin(u)
            var out := radial*sin(u)-up*cos(u)
            var rings := sin(23.0*u+2.6*ripple+0.91*sin(2.0*a))
            var offset := (0.071*ripple+0.016*scar+0.021*sin(3.0*a+s)+0.006*rings)*v
            var hub := (shell.xyz(center)+up*reach).lerp(origin,smoothstep(0.0,0.89,v))
            var p := hub+out*(reach+offset)
            var thickness := (0.046+0.053*(1.0-v))*(1.0+0.29*ripple+0.19*scar+0.073*rings)
            # Bend the optical frame with the pressure front. Offsetting
            # opposite skins along this normal keeps a real glass edge.
            var radius := 0.26+r*0.39
            var low := p+out*thickness*0.5
            var crust := clampf(0.46+0.61*ripple+0.31*scar+0.52*pow(v,8.0)+0.48*pow(1.0-v,3.0),0.0,1.0)
            shell.vertex(low,Color(crust,0.46+0.45*v,0.0,0.5+ripple*0.47),
                    low-out*radius,radius,axis,radius-thickness)
            shell.section[-1].y = -2.0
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
        var frost := 0.39*smoothstep(0.82,1.0,float(i)/AREA)
        shell.vertex(hollow[i],Color(frost,light,0.0,0.5),pivot,shell.centers[b+3],axis,shell.axes[b+3])
        shell.section[-1].y = -2.0
    shell.grid(start+AREA,COLS,ROWS,true)
    var edges := shell.verts.size()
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
                var radial := (shell.verts[i]-pivot).normalized()
                var facet := axis if edge<2 else axis.cross(radial)
                if edge==0 or edge==2: facet = -facet
                p += facet*(0.013+0.027*chip)*sin(PI*q)
                var dust := clampf(shell.pigment[i].r*q+0.29*chip*sin(PI*q),0.0,1.0)
                shell.vertex(p,Color(dust,0.89,1.0,0.54+0.31*chip),pivot,shell.centers[b+3],axis,shell.axes[b+3])
                shell.section[-1].y = -2.0
        shell.grid(offset,count,4,edge==1 or edge==2)
    # Keep every vertex of the broken lips. Close the tiny wedges
    # between their two bevels so each front encloses a true volume.
    for end in 2:
        for side_index in 2:
            var a := edges+4*COLS*end+side_index*(COLS-1)
            var b := edges+8*COLS+4*ROWS*side_index+end*(ROWS-1)
            var wedge := PackedInt32Array([a,b+ROWS,a+COLS,
                    a+COLS,b+ROWS,a+2*COLS,a+2*COLS,b+ROWS,b+2*ROWS,
                    a+2*COLS,b+2*ROWS,a+3*COLS])
            if end!=side_index: wedge.reverse()
            shell.indices.append_array(wedge)
    shell.seed_grains(start,COLS,ROWS)
    return apex
