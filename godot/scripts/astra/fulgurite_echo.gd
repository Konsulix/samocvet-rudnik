## Native electrum in the channel. The discharge spreads into fans of
## tapered crystal blades at each fork. Narrow ridges catch a moving light.
extends RefCounted

const Stroke := preload("res://scripts/astra/fulgurite_stroke.gd")
const Shell := preload("res://scripts/astra/fulgurite_shell.gd")
const Bed := preload("res://scripts/astra/fulgurite_bed.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Fields := preload("res://assets/astra/fulgurite_flow.png")
static var alloy_shader := load("res://shaders/astra/fulgurite_echo.gdshader") as Shader

var rng := RandomNumberGenerator.new()
var metal := Batch.new()
var tint: Vector3
var path := PackedVector4Array()
var budget := 14500

static func xyz(p: Vector4) -> Vector3:
    return Vector3(p.x,p.y,p.z)

static func flake(p: Vector3, r: float) -> Vector4:
    return Vector4(p.x,p.y,p.z,r)

func _init(sd: int, strike: Stroke, shell: Shell, bed: Bed) -> void:
    rng.seed = sd ^ 0x644d31
    budget = mini(budget,191000-shell.indices.size()/3-(bed.piece.positions.size()/3 if bed else 0))
    tint = Vector3(1.0,0.493,0.106) if strike.hue!=1 else Vector3(0.65,0.83,1.0)
    var broken := strike.form==Stroke.Form.STILL
    var body := shell.routes[0].duplicate()
    if broken:
        body.append_array(shell.routes[1])
        body.append_array(shell.routes[2])
    elif strike.form==Stroke.Form.NEGATIVE:
        var cut := strike.voids[0]
        for i in range(cut.size()-1): body.append(cut[i])
        body.append_array(shell.routes[1])
    path = leader(body,1.0,true,broken)
    var start := 3 if broken else 1
    if strike.form==Stroke.Form.NEGATIVE: start = 2
    for j in range(start,shell.routes.size()):
        if budget<840: break
        var bolt := strike.bolts[j]
        if bolt.size<0.09 or bolt.cleft.z<=0.0: continue
        if not bolt.mouth and rng.randf()>0.62: continue
        var lateral := shell.routes[j].duplicate()
        if not bolt.mouth: lateral[0] = bolt.knots[0]
        if j==1 and strike.form==Stroke.Form.RETURN: lateral[-1] = bolt.knots[-1]
        leader(lateral,0.68,bolt.mouth)
    if bed and bed.broad:
        for i in metal.positions.size():
            var p := metal.positions[i]
            metal.positions[i].z += bed.height(p.x,-p.y)
        for i in path.size():
            path[i].z += bed.height(path[i].x,-path[i].y)
    var view := Vector3(0,0.19,1.0).normalized()
    if bed and bed.broad: view = bed.frame.transposed()*view
    var pin := xyz(path[1])
    var best := -INF
    for i in range(1,path.size()-1):
        var t := float(i)/(path.size()-1)
        var here := xyz(path[i])
        var clearance := 0.44
        for key: String in strike.pins:
            if key=="fulgurite_echo": continue
            var delta: Vector3 = here-strike.pins[key][0][0]
            clearance = minf(clearance,delta.slide(view).length())
        var score := clearance-0.47*absf(t-0.41)+3.0*path[i].w
        if score>best:
            best = score
            pin = here
    strike.pins["fulgurite_echo"] = Shell.anchor(metal.positions,metal.normals,pin,view,0,metal.positions.size())

func leader(knots: PackedVector4Array, scale: float, mouth: bool, gaps := false) -> PackedVector4Array:
    var points := PackedVector4Array()
    for i in knots.size():
        var node := knots[i]
        var dir := (xyz(knots[mini(i+1,knots.size()-1)])-xyz(knots[maxi(i-1,0)])).normalized()
        var side := dir.cross(Vector3.BACK).normalized()
        var normal := side.cross(dir)
        var r := node.w
        var target := xyz(node)+r*(side*rng.randf_range(-0.25,0.25)+normal*rng.randf_range(-0.08,0.17))
        var width := minf(0.024,r*0.111)*scale
        if i==0 and mouth:
            var pivot := xyz(node)+dir*r*0.28
            target = pivot+side*r*0.079
            # A nucleation point just below the lip, rooted on one wall.
            # Two unequal dendrites are silhouetted across the dark aperture.
            spray(target,(side*0.69-normal*0.12-dir*0.23)*r,-normal,width,5)
            spray(target,(-side*0.52+normal*0.55-dir*0.056)*r,side,width*0.84,4)
            spray(target,(-side*0.35-normal*0.46+dir*0.07)*r,side,width*0.62,3)
        if i>0:
            var a := points[-1]
            var delta := target-xyz(a)
            var across := delta.cross(Vector3.BACK).normalized()
            var sign_p := 1.0 if rng.randf()<0.5 else -1.0
            var span := minf(0.33*delta.length(),0.275*(r+knots[i-1].w))
            var offset := across*sign_p*span
            var knee := xyz(a)+delta*rng.randf_range(0.31,0.62)+offset
            knee.z += rng.randf_range(-0.45,0.45)*span
            var swell := lerpf(a.w,width,0.45)
            points.append(flake(knee,swell*rng.randf_range(1.05,1.62)))
            if r>0.045 and budget>750:
                var shoot := -offset*rng.randf_range(1.36,2.4)+delta*rng.randf_range(0.12,0.53)
                shoot.z += rng.randf_range(-0.21,0.37)*r
                spray(knee,shoot,across,swell*0.88,rng.randi_range(2,5))
                if r>0.12:
                    spray(knee,0.83*offset-delta*0.35,-across,swell*0.44,2)
                # The leading edge spreads into a second, stepped tree
                # in open air. Keep the primary path independent of it.
                var open_gap := gaps and i in [3,6]
                if scale==1.0 and (open_gap or (r>0.12 and i in [2,4])) and budget>1650:
                    var state := rng.state
                    var reach := (1.42 if open_gap else 0.79)*r
                    var spur := (across*sign_p+dir*0.52+normal*0.27).normalized()*reach
                    var fork := knee+spur*0.57+dir*0.27*reach
                    var ray := dir*0.75-across*sign_p*0.63+normal*0.23
                    spray(knee,spur,dir,swell*0.85,4)
                    blade(PackedVector4Array([flake(knee,swell*0.55),flake(fork,swell*0.76),
                            flake(fork+ray*reach*0.77,0.0003)]),0.61)
                    spray(fork,ray*reach,normal,swell*0.51,3)
                    rng.state = state
        points.append(flake(target,width*(0.059 if i==knots.size()-1 else rng.randf_range(0.38,0.72))))
    blade(points,1.0)
    return points

# Side arms alternate between the two crystallographic directions of a
# spray. Each arm first fattens into a spearhead and then thins to a cusp.
func spray(base: Vector3, delta: Vector3, guide: Vector3, width: float, count: int) -> void:
    if delta.length_squared()<0.00009 or width<0.001 or budget<520: return
    var dir := delta.normalized()
    var side := guide.slide(dir).normalized()
    if side.length_squared()<0.1: side = dir.cross(Vector3.UP).normalized()
    var cross_v := dir.cross(side)
    var points := PackedVector4Array([flake(base,width*0.53)])
    var bias := rng.randf_range(-0.53,0.51)
    for i in count:
        var u := (float(i)+rng.randf_range(0.42,0.96))/(count+0.38)
        var step := delta.length()/count
        var a := base+u*delta+step*(side*rng.randf_range(-0.38,0.41)+cross_v*rng.randf_range(-0.15,0.15))
        var r := width*pow(1.0-u,0.68)*rng.randf_range(0.61,1.68)
        points.append(flake(a,r))
        var sign_p := -1.0 if i%2 else 1.0
        var reach := (0.32+0.25*rng.randf())*(1.0-u)*delta.length()
        var arm := (dir*0.53+side*(sign_p+bias)*0.99+cross_v*rng.randf_range(-0.48,0.37))*reach
        var elbow := a+arm*0.54+dir*0.37*reach
        var tip := elbow+0.43*arm
        blade(PackedVector4Array([flake(a,0.41*r),flake(elbow,0.86*r),flake(tip,0.00016)]),0.28)
        if r>0.0045 and i<3 and budget>500:
            blade(PackedVector4Array([flake(elbow,0.37*r),flake(elbow+delta*0.15,0.00012)]),0.13)
    points.append(flake(base+delta,0.00016))
    blade(points,0.59)

# A flattened kite in cross section. The offset ridge divides a broad
# mirror from the oxidised bevel. No cylindrical core under the blades.
func blade(bones: PackedVector4Array, order: float) -> void:
    if budget<8*bones.size(): return
    var line := PackedVector4Array([bones[0]])
    for i in range(1,bones.size()):
        var a := bones[i-1]
        var b := bones[i]
        var d := xyz(b-a)
        var span := d.cross(Vector3.BACK).normalized()
        var cuts := clampi(ceili(d.length()/0.061),1,7)
        for k in range(1,cuts):
            var p := a.lerp(b,float(k)/cuts)
            var shear := span*rng.randf_range(-0.59,0.61)*minf(0.066,d.length()*0.36)
            p.w *= rng.randf_range(0.24,1.15)
            line.append(flake(xyz(p)+shear,p.w))
        line.append(b)
    budget -= 8*line.size()
    var previous := PackedVector3Array()
    var spin := rng.randf_range(-0.89,0.94)
    var grade := rng.randf()
    for i in line.size():
        var a := xyz(line[maxi(0,i-1)])
        var b := xyz(line[mini(i+1,line.size()-1)])
        var c := xyz(line[i])
        var axis := (b-a).normalized()
        var across := axis.cross(Vector3.BACK).normalized()
        if across.length_squared()<0.5: across = axis.cross(Vector3.UP).normalized()
        spin = clampf(spin+rng.randf_range(-0.48,0.48),-1.28,1.28)
        var u := across.rotated(axis,spin)*line[i].w
        var v := u.cross(axis)
        var tip := rng.randf_range(-0.68,0.43)*u
        var ring := PackedVector3Array([c+u,c+tip+0.43*v,c-u,c-0.26*v])
        if i>0:
            for k in 4:
                var n := ring[k]+ring[k-1]-2.0*c
                var shade := Color(grade,rng.randf(),order,1)
                var uv := Vector2(1.0 if k==1 or k==3 else 0.0,rand_grade(i,k))
                metal.triangle(previous[k-1],previous[k],ring[k],n,shade,uv)
                metal.triangle(previous[k-1],ring[k],ring[k-1],n,shade,uv)
        if i==0 or i==line.size()-1:
            for k in 4:
                metal.triangle(c,ring[k-1],ring[k],axis if i else -axis,Color(grade,0.5,order))
        previous = ring

func rand_grade(i: int, k: int) -> float:
    return fposmod(0.182*i+0.348*k+0.08*rng.randf(),1.0)

func finish(root: Node3D, glass: ShaderMaterial) -> PackedVector3Array:
    var mat := ShaderMaterial.new()
    mat.shader = alloy_shader
    mat.set_shader_parameter("tint",tint)
    mat.set_shader_parameter("fields",Fields)
    metal.finish(root,"Afterbolt",mat,"fulgurite_echo")
    # The optical proxy is the main stepped leader. Keep the final tip
    # and both lips of a break even on a stroke with many knees.
    var points := PackedVector4Array()
    var count := mini(17,path.size())
    for i in count:
        points.append(path[roundi(float(i)*(path.size()-1)/(count-1))])
    points.resize(17)
    glass.set_shader_parameter("leader",points)
    glass.set_shader_parameter("leader_count",count)
    glass.set_shader_parameter("metal",tint)
    return metal.positions
