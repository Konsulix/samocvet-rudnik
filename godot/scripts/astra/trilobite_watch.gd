## An entire schizochroal field has taken the place of the pygidial axis.
## The fused pleurae continue around it. Each socket has a single optical
## axis, but every point on its cap has its own spherical surface normal.
extends RefCounted

const Fossil = preload("res://scripts/astra/trilobite_shell.gd")
const Testa = preload("res://scripts/astra/trilobite_mesh.gd")
const SIDES := 12
const RADIUS := 1.48
const SOCKET := [
    Vector2(1.27,-1.16),Vector2(1.39,-0.25),Vector2(1.23,0.033),
    Vector2(1.06,0.13),Vector2(0.90,-0.084)
]

var optics := Testa.new()
var cap_volume := 0.0
var center := Vector3.ZERO
var span := Vector2.ZERO
var bulge := 0.0
var hinge := 0.0
var shoulder := 0.0

func sculpt(shell: Fossil) -> int:
    var rng := shell.rng
    shell.shield()
    for side in [-1,1]:
        shell.eye(side)
        shell.genal(side)
    var count := roundi(shell.segments*0.47)
    shell.thorax(count)
    shell.tubercles()
    var t := float(count)/shell.segments
    hinge = Fossil.NECK-(Fossil.NECK-Fossil.END)*t
    shoulder = shell.span(t)
    span.x = shell.width*rng.randf_range(0.56,0.623)
    span.y = span.x*rng.randf_range(1.02,1.14)
    center = Vector3(0,hinge-span.y-0.09,0.229)
    bulge = span.x*rng.randf_range(0.62,0.79)
    shield(shell,t)
    field(shell.skin)
    return lenses(shell)

# A curved fan of fused ribs outside the dark circumocular furrow.
func shield(shell: Fossil, t: float) -> void:
    var mesh := shell.skin
    var bands := shell.rng.randi_range(9,12)
    var length := 2.48*span.y+0.086
    var w := 112
    var h := 86
    for underside in [false,true]:
        for j in h+1:
            var b := 1.0-float(j)/h
            b = lerpf(b,sin(b*PI*0.5),0.47)
            for i in w+1:
                # Map a half square to a half disk. The last row follows
                # the lower arc instead of converging on a single tooth.
                var a := 2.0*float(i)/w-1.0
                a = lerpf(a,sin(a*PI*0.5),0.47)
                var u := b*sqrt(1.0-0.5*a*a)
                var dx := a*sqrt(1.0-0.5*b*b)
                var x := dx*lerpf(shoulder,1.79*span.x,smoothstep(0.0,0.56,u))
                var s := dx/sqrt(maxf(0.00001,1.0-u*u))
                var y := hinge-length*u-shell.reach(t,absf(s))*pow(1.0-u,3.0)+0.072*(1.0-u)
                var d := Vector2(x,y-center.y)/span
                var fault := mesh.weather.get_noise_2d(x*0.68,y*0.68)
                var r := d.length()+0.028*fault
                var angle := atan2(absf(d.x),-d.y)
                var rim := Fossil.bell((r-1.052)*19.0)
                var furrow := Fossil.bell((r-1.118)*28.0)
                # The arc must go to zero at the last point of the fan.
                var arc := maxf(0.0,r-1.04)*absf(d.x)
                var band := float(bands)*(angle+0.37*arc)+0.29*fault
                var rib := 0.5+0.5*cos(2.0*band)
                var crack := pow(1.0-rib,3.5)
                var edge := sqrt(maxf(0.0,(1.0-a*a)*(1.0-b*b)))
                var z := 0.038+0.21*edge
                var exposed := smoothstep(1.08,1.26,r)*smoothstep(0.02,0.22,u)
                var tip := (0.058+0.044*fault)*exposed*pow(rib,2.1)*smoothstep(0.51,0.98,1.0-edge)
                x += x*tip
                y += (y-center.y)*tip
                if underside:
                    z = -0.025-edge*(0.065+0.096*Fossil.bell(r*1.42))
                    z -= 0.027*rim+0.068*edge*rib*exposed
                    mesh.add(Vector3(x,y,z),Color(0.58+0.18*rim,0.24*rim,0.20,0))
                else:
                    z += (0.119*rim-0.052*furrow)*edge
                    z += exposed*(0.072*rib-0.048*crack)*smoothstep(0.0,0.29,edge)
                    z += 0.029*exposed*Fossil.bell((rib-0.93)*7.0)*edge
                    var shade := 0.49+0.43*smoothstep(0.86,1.04,r)-0.42*furrow
                    shade -= 0.57*crack*exposed
                    shade *= 0.44+0.56*smoothstep(0.02,0.135,u)
                    mesh.add(Vector3(x,y,z),Color(shade,0.58*rim+0.49*rib*exposed,0,0))
        mesh.patch(w+1,h+1,underside)
    mesh.rim(w+1,h+1)

# Equidistant radial coordinates keep the lenses well spaced as the
# visual field turns away from the animal's long axis.
func dome(v: Vector2) -> Vector3:
    var r := maxf(v.length(),0.00001)
    var flat := v*span*(sin(r*1.19)/(r*sin(1.19)))
    return center+Vector3(flat.x,flat.y,bulge*(cos(r*1.19)-cos(1.19))/(1.0-cos(1.19)))

func field(mesh: Testa) -> void:
    var steps := 44
    for j in steps+1:
        for i in steps+1:
            var a := Vector2(i,j)*(2.0/steps)-Vector2.ONE
            var disk := a*Vector2(sqrt(1.0-0.5*a.y*a.y),sqrt(1.0-0.5*a.x*a.x))
            var v := dome(disk*1.09)
            v.z -= 0.007+0.154*smoothstep(0.89,1.0,disk.length())
            mesh.add(v,Color(0.55,0.06,0.93,0))
    mesh.patch(steps+1,steps+1)

func lenses(shell: Fossil) -> int:
    var rng := shell.rng
    var mesh := shell.skin
    var step := rng.randf_range(0.092,0.131)
    var angle := rng.randf_range(-0.44,0.44)
    var pin := -1
    var closest := 1.0
    var count := ceili(1.21/step)
    for j in range(-count,count+1):
        for i in range(-count,count+1):
            var uv := Vector2(i+0.5*absi(j%2),j*0.8660254).rotated(angle)*step
            if uv.length()>0.975-step*0.34: continue
            var shift := Vector2(mesh.weather.get_noise_2dv(uv*0.68),mesh.weather.get_noise_2dv(uv*0.68+Vector2.ONE))
            uv += shift*step*0.22
            var at := mesh.world(dome(uv))
            var dx := (mesh.world(dome(uv+Vector2.RIGHT*0.002))-at)*(step/0.002)
            var dy := (mesh.world(dome(uv+Vector2.DOWN*0.002))-at)*(step/0.002)
            var axis := dx.cross(dy).normalized()
            var across := dx.normalized()
            var frame := Basis(across,axis.cross(across),axis)*Basis(Vector3.BACK,angle)
            frame *= Basis(Vector3.RIGHT,shift.x*0.075)*Basis(Vector3.UP,shift.y*0.075)
            var r := minf(dx.length(),dy.length())*rng.randf_range(0.37,0.437)
            var grade := mesh.weather.get_noise_3dv(at*0.78)
            at += axis*(grade*0.26*r)
            var index := socket(mesh,at,frame*r)
            var distance := uv.distance_squared_to(Vector2(0.26,0.32))
            if distance<closest:
                closest = distance
                pin = index
            if rng.randf()<shell.damage*maxf(0.0,0.044-0.31*grade): continue
            lens(at,frame,r)
    return pin

func socket(mesh: Testa, at: Vector3, axes: Basis) -> int:
    var start := mesh.p.size()
    for j in SOCKET.size():
        var s: Vector2 = SOCKET[j]
        var shade := 0.79 if j==3 else (0.49 if j==2 else 0.29)
        for i in SIDES:
            var a := TAU*i/SIDES
            var r := s.x*lerpf(1.0,1.13 if i%2==1 else 1.0,1.0-j/4.0)
            mesh.p.append(at+axes*Vector3(r*cos(a),r*sin(a),s.y))
            mesh.c.append(Color(shade,0.32,0.46,0))
    mesh.patch(SIDES,SOCKET.size(),false,true)
    return start+3*SIDES+2

func lens(at: Vector3, frame: Basis, r: float) -> void:
    var axis := frame.z
    var dye := Color(0.5+0.5*axis.x,0.5+0.5*axis.y,0.5+0.5*axis.z,r*10.0)
    # The lens mesh is open at its seat. Integrate the spherical cap
    # above that plane instead of enclosing a cone to the model origin.
    var rise := r*(RADIUS-sqrt(RADIUS*RADIUS-1.0))
    cap_volume += PI*rise*rise*(RADIUS*r-rise/3.0)
    var origin := at-axis*(r*sqrt(RADIUS*RADIUS-1.0))
    for rho in [1.0,0.75,0.40]:
        var start := optics.p.size()
        var height := sqrt(RADIUS*RADIUS-rho*rho)
        for i in SIDES:
            var a := TAU*i/SIDES
            var n := frame*Vector3(rho*cos(a),rho*sin(a),height)/RADIUS
            optics.p.append(origin+n*(RADIUS*r))
            optics.n.append(n)
            optics.c.append(dye)
            if rho<1.0:
                var k := start+i
                var next := start+(i+1)%SIDES
                optics.quad(k-SIDES,next-SIDES,next,k)
    var crown := optics.p.size()
    optics.p.append(origin+axis*(RADIUS*r))
    optics.n.append(axis)
    optics.c.append(dye)
    for i in SIDES:
        optics.ix.append(crown-SIDES+i)
        optics.ix.append(crown)
        optics.ix.append(crown-SIDES+(i+1)%SIDES)

func emit(root: Node3D, mineral: int, rng: RandomNumberGenerator) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/trilobite_watch.gdshader")
    mat.set_shader_parameter("radius",RADIUS)
    mat.set_shader_parameter("fields",load("res://assets/astra/trilobite_spar.png"))
    var cool := mineral in [1,2] or (mineral==0 and rng.randf()<0.50)
    mat.set_shader_parameter("depth",rng.randf_range(3.12,3.65))
    var tone := rng.randf()
    var wall := Color("255479").lerp(Color("147962"),tone) if cool else Color("83370e").lerp(Color("965821"),tone)
    var base := Color("eab465").lerp(Color("f4d294"),tone) if cool else Color("70b7d4").lerp(Color("96d9ae"),tone)
    mat.set_shader_parameter("wall",wall)
    mat.set_shader_parameter("base",base)
    optics.emit(root,"Facets",mat)
