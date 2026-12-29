## Exceptional continuations of the cuticle. All points use the same bend,
## diagenetic distortion and mineral fields as the original tergites.
extends RefCounted

const Fossil = preload("res://scripts/astra/trilobite_shell.gd")
const Testa = preload("res://scripts/astra/trilobite_mesh.gd")
const RINGS := 25
const SIDES := 16

static func flight(shell: Fossil) -> int:
    var rng := shell.rng
    var pitch := (Fossil.NECK-Fossil.END)/shell.segments
    var sweep := rng.randf_range(0.82,1.08)
    var arc := rng.randf_range(0.87,1.06)
    var anchor := -1
    for j in shell.segments:
        var t := (j+0.5)/shell.segments
        var mid := Fossil.NECK - (j+0.5)*pitch
        var span := (1.37+0.46*sin(PI*1.19*t)-0.28*t)*sweep
        var end_y := (1.60-2.95*t-0.26*sin(PI*t))*arc
        var lift := 0.21+0.15*cos(3.0*t)+rng.randf_range(-0.027,0.027)
        for side in [-1,1]:
            var origin := Vector3(side*shell.span(t)*0.68,mid-0.039,0.088)
            var tip := Vector3(side*(span+rng.randf_range(-0.039,0.041)),end_y,lift)
            var c1 := origin+Vector3(0.40*side,-0.052-0.19*t,0.145)
            var c2 := tip-Vector3(side*(0.136+0.167*sin(PI*t)),0.56-0.208*t,0.20)
            c2.y += 0.85*t
            var stop := 1.0-rng.randf_range(0.052,0.226)*smoothstep(0.0,0.49,shell.damage*0.73-rng.randf())
            blade(shell,origin,c1,c2,tip,stop,pitch)
            if j==2:
                var index := shell.skin.p.size()-(RINGS-16)*SIDES+4
                if anchor<0 or shell.skin.p[anchor].z<shell.skin.p[index].z: anchor = index
    return anchor

# The keels split into a shallow trough and a turned, finer trailing edge.
# The blades flare together at their bases and separate at the tips.
static func blade(shell: Fossil, a: Vector3, b: Vector3, c: Vector3, d: Vector3, stop: float, pitch: float) -> void:
    var mesh := shell.skin
    for j in RINGS+1:
        var u := stop*float(j)/RINGS
        var point := a.bezier_interpolate(b,c,d,u)
        var dir := a.bezier_derivative(b,c,d,u).normalized()
        var right := Vector3.BACK.cross(dir).normalized()
        var normal := dir.cross(right)
        var taper := pow(maxf(0.003,1.0-u),0.73)
        var width := pitch*taper*(0.52+1.23*u)
        var thick := 0.069*taper
        for i in SIDES:
            var x := cos(i*TAU/SIDES)
            var y := sin(i*TAU/SIDES)
            var keel := pow(maxf(0,y),21.0)
            var h := thick*(y*0.50+keel*0.73-0.078*Fossil.bell((absf(x)-0.41)*12))
            var shade := (0.76+0.19*y-0.25*Fossil.bell((absf(x)-0.40)*9.0))*lerpf(0.49,1.0,smoothstep(0.16,0.46,u))
            var rim := 0.62*keel+0.36*absf(x)
            var split := 0.0
            if stop<1.0:
                # Cleavage leaves an oblique lip and a missing flake.
                var plane := sin(stop*71.0)
                var chip := Fossil.bell(4.5*(x-plane*0.50))
                var end := smoothstep(0.83,1.0,float(j)/RINGS)
                split = (0.85*plane*x+0.26*y-0.61*chip)*width*end
                rim += 0.65*end
                shade *= 1.0-0.38*chip*end
            mesh.add(point+right*width*x+normal*h+dir*split,Color(shade,rim,0,0.36))
    mesh.patch(SIDES,RINGS+1,false,true)
    var end := mesh.p.size()-SIDES
    for i in range(1,SIDES-1):
        mesh.ix.append(end)
        mesh.ix.append(end+i+1)
        mesh.ix.append(end+i)

# Fused ammonite whorls. The logarithmic spiral fixes the spacing of
# successive turns, with a transverse rib curving back on each flank.
static func ammon(shell: Fossil) -> int:
    var mesh := shell.skin
    var rng := shell.rng
    var span := rng.randf_range(0.423,0.512)
    var pitch := rng.randf_range(0.126,0.157)
    var turns := rng.randf_range(2.29,2.73)
    var ribs := rng.randi_range(23,31)
    var phase := rng.randf()*TAU
    var steps := ceili(turns*ribs*6.0)
    var count := 26
    var anchor := -1
    for side in [-1,1]:
        var center := Vector3(side*(0.71*shell.width+span),0.924,0.072)
        for j in steps+1:
            var u := float(j)/steps
            var t := u*turns*TAU
            var r := span*exp(-t*pitch)
            var a := PI+0.224-t
            var out := Vector3(side*cos(a),sin(a),0)
            var p := center + r*out*(1.0-0.94*smoothstep(0.87,1.0,u))
            p.x -= side*0.153*shell.width*(1.0-smoothstep(-0.02,0.93,t))
            p.z += smoothstep(0.12,1.28,t)*0.159 + sin(a)*0.052*(1.0-u)
            var scale_v := r*(0.46+0.36*pitch)
            scale_v *= 0.35+0.65*smoothstep(-0.07,1.09,t)
            var v := Vector3.BACK*float(side)
            var curl := 0.35*sin(2.65*t+phase)+0.29*sin(5.27*t+1.9*phase)
            var flake := Fossil.bell(6.7*(t-2.14-0.71*sin(phase+side)))
            for i in count:
                var b := TAU*i/count
                var x := cos(b)
                var y := sin(b)
                var chamber := float(ribs)*t+curl+1.75*x+1.9*sin(b)*sin(b)+phase
                var rib := pow(0.5+0.5*cos(chamber),2.3)
                var seam := pow(0.5-0.5*cos(chamber),3.2)
                var keel := pow(maxf(0.0,x),13.0)
                var notch := flake*pow(maxf(0,x+0.13*sin(3.0*b)),3.0)
                var radial := scale_v*(1.0+0.14*rib-0.046*seam+0.05*keel-0.41*notch)
                var q := p+radial*(out*x+v*y*1.13)
                q.z -= 0.093*u
                var shade := (0.83+0.17*rib-0.21*seam-0.31*pow(absf(x),4.0))*lerpf(0.55,1.0,smoothstep(0.01,0.83,t))
                mesh.add(q,Color(shade*(1.0-0.31*notch),rib*0.62+0.22*keel+0.42*notch,0,0.35))
            if j==roundi(1.76*steps/(turns*TAU)):
                var index := mesh.p.size()-count+(7 if side>0 else 20)
                if anchor<0 or mesh.p[anchor].z<mesh.p[index].z: anchor = index
        mesh.patch(count,steps+1,false,true)
        var end := mesh.p.size()-count
        var start := end-count*steps
        for i in range(1,count-1):
            mesh.ix.append(start)
            mesh.ix.append(start+i)
            mesh.ix.append(start+i+1)
            mesh.ix.append(end)
            mesh.ix.append(end+i+1)
            mesh.ix.append(end+i)
    return anchor

# Swept, thorn-bearing pleurae and a divergent pygidial fork.
static func spines(shell: Fossil) -> int:
    var rng := shell.rng
    var pitch := (Fossil.NECK-Fossil.END)/shell.segments
    var size := rng.randf_range(0.79,1.12)
    var anchor := -1
    for j in range(1,shell.segments,2):
        var t := (j+0.5)/shell.segments
        var mid := Fossil.NECK-(j+0.5)*pitch
        var x := shell.span(t)
        var length := 0.29+0.28*sin(t*PI)
        for side in [-1,1]:
            var origin := Vector3(side*x*0.762,mid-shell.reach(t,0.64)-0.024,0.067)
            var d := Vector3(side*(length*size+0.031*x),-0.21-length*0.92,rng.randf_range(-0.018,0.182))
            var cut := 1.0-rng.randf_range(0.19,0.63)*smoothstep(0.0,0.51,shell.damage-rng.randf())
            var first := shell.skin.p.size()
            thorn(shell,origin,d,cut)
            if j==3:
                var index := first+roundi((shell.skin.p.size()-first)*0.486)
                if anchor<0 or shell.skin.p[anchor].z<shell.skin.p[index].z: anchor = index
    for side in [-1,1]:
        var base := Vector3(side*0.196,Fossil.END-shell.tail_span*0.66,0.097)
        thorn(shell,base,Vector3(side*0.23,-0.54*size,0.035),1.0)
    return anchor

static func thorn(shell: Fossil, p: Vector3, d: Vector3, end: float) -> void:
    var path := PackedVector3Array()
    var radii := PackedVector2Array()
    for i in 17:
        var t := i*end/16.0
        var r := 0.074*pow(1.008-t,1.18)*(0.54+0.46*smoothstep(0.0,0.21,t))
        path.append(p+d*t+Vector3(0.29*d.x,0,-0.022)*sin(t*PI))
        radii.append(Vector2(r,r*0.746))
    shell.horn(path,radii)

# A pyritised cuticle retains islands of euhedral growth. Sample the
# already enrolled surface, keeping each new grain buried at its foot.
static func pyritise(mesh: Testa, seed_v: int) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v ^ 0x341e6a
    var clusters := FastNoiseLite.new()
    clusters.seed = rng.randi()
    clusters.frequency = rng.randf_range(1.63,2.77)
    var count := mesh.p.size()
    var left := rng.randi_range(135,248)
    for i in 4700:
        if left<=0: break
        var k := rng.randi_range(0,count-1)
        var attr := mesh.c[k]
        if attr.r<0.58 or attr.b>0.08 or attr.a>0.08: continue
        var p := mesh.p[k]
        var grade := clusters.get_noise_3dv(p)
        if grade<0.36: continue
        var n := mesh.n[k]
        var tangent := n.cross(Vector3.UP if absf(n.y)<0.95 else Vector3.RIGHT).normalized()
        var spin := Basis(tangent,n.cross(tangent),n)
        spin = spin*Basis(Vector3.BACK,1.3*grade+rng.randf_range(-0.49,0.49))
        spin = spin*Basis(Vector3.RIGHT,rng.randf_range(0.13,0.77))
        # Large cubes are rare and nucleate only on a rich seam.
        var extent := rng.randf_range(0.007,0.021+0.019*(grade-0.31))
        if grade>0.48 and rng.randf()<0.24: extent *= 1.63
        var tint := Color(attr.r,rng.randf_range(0.22,0.99),0,0.62)
        cube(mesh,p-n*extent*0.40,spin*extent,tint)
        left -= 1

static func cube(mesh: Testa, p: Vector3, b: Basis, tint: Color) -> void:
    var z := b.z
    var x := b.x
    var y := b.y
    var lo := p-z
    var hi := p+z*0.81
    var top := p+z
    mesh.face(lo-y-x,lo+y-x,lo+y+x,lo-y+x,tint)
    mesh.face(top-(x+y)*0.81,top+(x-y)*0.81,top+(x+y)*0.81,top+(y-x)*0.81,tint)
    for side in 4:
        var a := -x-y
        var d := x-y
        mesh.face(lo+a,lo+d,hi+d,hi+a,tint)
        mesh.face(hi+a,hi+d,top+d*0.81,top+a*0.81,tint)
        var old := y
        y = -x
        x = old
