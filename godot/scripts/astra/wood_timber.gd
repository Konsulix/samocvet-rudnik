## A log in material coordinates. Walk from the back pith across the broken
## end, up the bark and back to the pith on the polished end. The same fibres
## run across all three surfaces. Dimensions are in units of the top radius.
extends RefCounted

var steps := 208
var length: float
var width: float
var start: Vector3
var axes: Basis
var bend := Vector2.ZERO
var sweep := Vector2.ZERO
var bias := Vector2.ZERO
var flare := 0.12
var squash := 0.88
var twist := 0.0
var burl := 1.0
var split_count := 5
var weather := 0.5
var polish := 0.0
var damage := 0.0
var silica := 0.5
var pocket := Vector2.ZERO
var volume := 0.0
var _flake := PackedFloat32Array()
var apron := 0.0
var buried := 0.0
var sockets: Array[Vector4] = []
var splinter := 0.0
var snap := 0.0
var heel := 0.0
var cleft := 0.0
var plane := Vector2.ZERO
var knot_site := Vector4.ZERO
var opal_origin := Vector3.ZERO
var hollow := 0.0
var drift := Vector2.ZERO
var fluted := 1.0
var scar_normal := Vector2.ZERO
var scar_window := Vector4.ZERO
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()

var _dirs := PackedVector2Array()
var _lobes := PackedFloat32Array()
var _ridge := PackedFloat32Array()
var _mouth := PackedFloat32Array()
var _depth := PackedFloat32Array()
var _tip := PackedFloat32Array()
var _throat := PackedFloat32Array()
var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _grain := PackedVector2Array()
var _along := PackedVector2Array()
var _surface := PackedColorArray()
var _section := PackedFloat32Array()
var _indices := PackedInt32Array()
var _phase := Vector2.ZERO
var _pitch := 0.0
var _bowl := 0.0
var _first_side := 0
var _last_side := 0
var _lip := 0
var _wall_rows := 0

func _init(sd: int, foot: Vector3, top: Vector3, radius: float) -> void:
    rng.seed = sd
    start = foot
    width = radius
    length = foot.distance_to(top)/radius
    var z := (top-foot).normalized()
    var x := Vector3.UP.cross(z).normalized()
    if x.length_squared() < 0.95:
        x = Vector3.RIGHT
    axes = Basis(x,z.cross(x).normalized(),z)
    noise.seed = rng.randi_range(0,2000000000)
    noise.frequency = 1.0
    noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    noise.fractal_type = FastNoiseLite.FRACTAL_NONE
    _phase = Vector2(rng.randf()*TAU,rng.randf()*TAU)
    _pitch = rng.randf_range(0.62,1.24)
    _bowl = rng.randf_range(-0.027,0.03)
    weather = rng.randf_range(0.25,1.0)
    squash = rng.randf_range(0.79,1.08)
    twist = rng.randf_range(-0.23,0.23)
    flare = rng.randf_range(0.04,0.19)
    split_count = rng.randi_range(3,7)

func _outline() -> void:
    var j := rng.randi_range(4,7)
    var k := rng.randi_range(8,12)
    var p := rng.randf()*TAU
    var q := rng.randf()*TAU
    # A broken, conchoidal patch adjoining the polished face. The same
    # chip grows inward at each wear threshold, preserving all other rolls.
    var chip_dir := -1.08+0.58*sin(p+_phase.y)
    var chipped := Vector2.from_angle(chip_dir)
    var second := Vector2.from_angle(chip_dir+2.52)
    var shell := 0.16+0.11*silica+0.35*damage
    # Long wavelength flutes die away as we approach the pith. A second,
    # much rougher profile belongs only to the last few years and the bark.
    for i in steps:
        var a := TAU*float(i)/steps
        var d := Vector2.from_angle(a)
        _dirs.append(d)
        var arc := 1.0-smoothstep(0.13,0.68+0.56*damage,d.distance_to(chipped))
        var notch := 1.0-smoothstep(0.04,0.62+0.38*damage,d.distance_to(second))
        _flake.append(shell*arc+damage*0.49*notch)
        var v := 0.057*cos(3*a+_phase.x)+0.039*sin(j*a+_phase.y)+0.023*cos(k*a+p)
        _lobes.append(burl*(v + 0.079*noise.get_noise_2dv(d*1.6)))
        var flute := 0.034*noise.get_noise_2dv(d*7.0)+0.012*sin(18*a+q)
        flute += 0.023*noise.get_noise_2dv(d*15.0) + rng.randf_range(-0.011,0.011)
        _ridge.append(flute)
        if hollow>0.0:
            var wave := 0.039*cos(3*a+q)+0.029*sin(j*a+p)+0.014*sin(11*a+q)
            wave += 0.071*noise.get_noise_2dv(d*2.7)+0.030*noise.get_noise_2dv(d*5.2)
            _throat.append(clampf(hollow + d.dot(drift)+wave*fluted,0.16,0.77))
    _mouth.resize(steps)
    _depth.resize(steps)
    _tip.resize(steps)
    _tip.fill(1.0)
    # Checks start *inside* the end grain and take material out of the
    # perimeter. Closer-spaced samples either side give them a sharp lip.
    for f in split_count:
        var at := roundi(steps*(p/TAU+(float(f)+rng.randf_range(-0.28,0.28))/split_count))
        var reach := rng.randf_range(0.19,0.76)
        var size := rng.randf_range(0.035,0.18)
        var span := rng.randf_range(1.0,3.8)*steps/200.0
        for offset in range(-5,6):
            var i := posmod(at+offset,steps)
            var influence := maxf(0,1.0-absf(offset)/span)
            _mouth[i] = maxf(_mouth[i],influence*size)
            if absi(offset) <= 1:
                _depth[i] = 1.0 if offset == 0 else rng.randf_range(0.01,0.12)
                _tip[i] = reach

func _place(p: Vector2, t: float, z: float) -> Vector3:
    var r := p.rotated((t-1.0)*twist)
    var scale := 1.0+flare*(1.0-t)+apron*(1.0-t)*(1.0-t)*(1.0-t)
    if heel>0.0:
        scale *= 0.11+0.89*smoothstep(-0.15,heel,t*length)
    r = Vector2(r.x,r.y*squash)*scale+bend*(4.0*t*(1.0-t))
    r += sweep*(10.39*t*(1.0-t)*(1.0-2.0*t))
    return start + axes*Vector3(r.x,r.y,z)*width

func toward(direction: Vector3) -> Vector2:
    return Vector2(direction.dot(axes.x),direction.dot(axes.y)).normalized()

func outward(t: float, angle: float) -> Vector3:
    var d := Vector2.from_angle(angle+(t-1.0)*twist)
    return (axes.x*d.x+axes.y*d.y/squash).normalized()

func aim_cut(slant: float) -> void:
    bias = -toward(Vector3.BACK)*Vector2(1.0,squash)*slant

func crook(offset: Vector3) -> void:
    bend = Vector2(offset.dot(axes.x),offset.dot(axes.y))/width

func centre(t: float) -> Vector3:
    return _place(Vector2.ZERO,t,t*length)

func hew(direction: Vector3, depth: float, with_eye: bool) -> void:
    plane = toward(direction).rotated(0.42*twist)
    cleft = depth
    if with_eye:
        knot_site = Vector4(rng.randf_range(-0.41,0.41),length*rng.randf_range(0.30,0.68),
                rng.randf_range(0.18,0.29),rng.randf_range(1.38,1.93))

# A lenticular piece has spalled off the far side of the fossil. Its
# footprint widens under the dark rim and closes along the fibres.
func spall() -> void:
    var pattern := RandomNumberGenerator.new()
    pattern.seed = rng.seed^0x259c186
    scar_normal = toward(Vector3.FORWARD).rotated(twist*0.52+pattern.randf_range(-0.49,0.49))
    scar_window = Vector4(pattern.randf_range(0.27,0.57),pattern.randf_range(0.43,0.66),
            pattern.randf_range(0.61,1.16),pattern.randf_range(0.29,0.49))

# Store the seat in timber coordinates. The lip pulls the surrounding
# fibres aside and casts a narrow shadow on the parent even without SSAO.
func socket(t: float, direction: Vector3, radius: float, slope: float) -> int:
    var theta := toward(direction).angle()+(1.0-t)*twist
    sockets.append(Vector4(theta,t,radius/width,slope))
    return sockets.size()-1

func _vertex(i: int, radial: float, t: float, surface: float) -> void:
    var d := _dirs[i]
    var u := d.x
    var v := d.y
    var side := surface == 0.0
    var inside := surface == 2.0
    var inner := 0.0
    var lip := 0.0
    if hollow > 0.0:
        # A crooked tunnel, flared at either end. Every row on the two
        # cut faces starts at this contour, including the jagged back rim.
        var channel := _throat[i]
        channel += 0.027*noise.get_noise_3d(u*9,v*9,t*length*6.2)
        channel -= (0.057+_ridge[i]*0.64)*sin(t*PI)
        var rim_dist := radial*(1.0-channel)
        radial = channel+rim_dist
        var lining := minf(0.18,0.30*(1.0-channel))
        inner = maxf(0.0,1.0-rim_dist/lining)
        lip = 1.0-smoothstep(0.0,0.056,rim_dist)
    var outer := smoothstep(0.71,1.0,radial)
    var edge := smoothstep(0.9,1.0,radial)
    var rind := noise.get_noise_3d(u*3.1,v*3.1,t*length*0.68)
    var splinters := noise.get_noise_3d(u*13.0,v*13.0,t*length*2.7)
    var chip := noise.get_noise_3d(u*23.0,v*23.0,t*length*7.0)
    var abraded := smoothstep(-0.18,0.62,rind+0.27*splinters+0.45*(weather-0.58))
    var fissure := _depth[i]*smoothstep(_tip[i],minf(1.01,_tip[i]+0.24),radial)
    var check := _mouth[i]*(0.52+0.48*t)
    var loss := abraded*(0.043+weather*0.043)+check
    var arc := _flake[i]
    var impact := 0.0
    if arc>0.0:
        var front := radial-(1.0-arc+0.049*rind+0.021*chip)
        impact = smoothstep(-0.027,0.078,front)*smoothstep(0.21,0.97,t)
        loss += arc*(0.14+0.33*damage)*t*t*(0.82+0.19*splinters)
    var torn := 0.0
    if scar_window.w>0.0 and scar_normal.dot(d)>0.0:
        var dz := (t-scar_window.x)/scar_window.y
        var dx := d.distance_to(scar_normal.rotated(0.16*sin(t*5.0+_phase.y)+0.13*dz))
        var span := dx/scar_window.z
        var frame := 1.0-dz*dz-span*span+0.12*rind+0.072*splinters
        torn = smoothstep(-0.011,0.89,frame)
    var grain_r := radial-radial*radial*loss
    var skin := radial*radial*radial*radial
    grain_r += skin*(chip*0.017+splinters*0.009)
    var live := grain_r + _lobes[i]*radial*(0.42+0.58*radial)
    live += skin*(_pitch*_ridge[i] + 0.015*splinters+0.025*rind)
    var cast := 1.0
    var grain_shift := 0.0
    var shield := 1.0
    if side and not sockets.is_empty():
        var az := TAU*float(i)/steps
        for knot in sockets:
            var across := wrapf(az-knot.x,-PI,PI)/knot.z
            var up := (t-knot.y)*length/knot.z
            var height := up*(0.80-0.18*knot.w)
            var dist := sqrt(across*across+height*height)
            var collar := 1.0-smoothstep(0.82,1.87,dist)
            var pull := 1.0-smoothstep(0.18,2.4,dist)
            var skirt := smoothstep(0.04,0.28,minf(t,1.0-t)*length)
            live += skirt*collar*knot.z*(0.24+0.084*chip)
            grain_shift -= 0.53*skirt*pull*across*knot.z/TAU
            shield *= 1.0-pull
            cast *= 1.0-skirt*0.86*(1.0-smoothstep(0.75,1.52,dist+0.09*rind))
    if torn>0.0:
        torn *= shield
        var gouge := radial*torn*scar_window.w
        live -= gouge
        grain_r -= gouge
    # Curved checks. Displace a whole annual layer, including the colour
    # coordinates, so the two sides belong to the same piece of wood.
    var sway := noise.get_noise_2d(u*radial*4.7,v*radial*4.7)*0.023
    d = d.rotated((sway+0.013*sin(radial*19+_phase.x))*(1.0-t*0.21))
    # Intersect the log with a slightly bowed longitudinal split. Pull
    # the whole end grid towards the new rim on the clipped side rather
    # than stacking end triangles on the plane.
    var cut := 0.0
    var across_plane := plane.cross(d)
    if cleft > 0.0 and plane.dot(d)>0.02:
        var face := plane.dot(d)
        var rise := t-0.5
        var rip := sin(_phase.x+5.41*t)
        var stop := 1.0-cleft + rise*0.21 + 0.133*rip
        var fall := noise.get_noise_2d(8.7*across_plane,length*t*1.1)
        stop = maxf(0.17,stop) + 0.011*fall + 0.003*chip
        var border := stop/face
        var reach := 1.0-loss+_lobes[i]+_pitch*_ridge[i]
        cut = smoothstep(-0.013,0.053,reach-border)
        var dressed := minf(1.0,border/(1.0+_lobes[i]*0.46))
        live = lerpf(live,radial*border,cut)
        grain_r = lerpf(grain_r,radial*dressed,cut)
        fissure *= 1.0-cut*0.86
    var xy := d*live
    var z := length*t + bias.dot(xy)*(t*0.85+0.15)
    var rough := 1.0
    var shade := 1.0
    var bark := 0.0
    var bevel := minf(1.0,length*0.8)
    if inside:
        rough = 0.87
        shade = 0.55 + 0.11*chip + 0.10*splinters - 0.28*sin(t*PI)
        xy += 0.014*chip*d
    elif side:
        var fade := minf(t,1.0-t)*length
        var rise := smoothstep(0.0,0.09,fade)
        xy += d*rise*(0.018+0.011*chip+0.013*splinters)*(1.0-cut)
        bark = (1.0-cut)*(1.0-smoothstep(0.025,0.082,loss-splinters*0.017))
        shade = 0.87 + clampf(splinters*0.19+chip*0.05,-0.23,0.13)
        rough = 1.0-0.86*cut*rise
        shade = lerpf(shade,0.98,cut)
        if torn>0.0:
            var revealed := smoothstep(0.04,0.31,torn+0.13*chip)
            bark *= 1.0-revealed
            shade *= 0.61+0.37*smoothstep(0.25,0.78,torn)
            rough = lerpf(rough,0.63+0.21*chip,revealed)
    else:
        bark = smoothstep(0.910,0.982,grain_r-0.11*loss+0.017*rind)
    var broken := noise.get_noise_2dv(xy*2.4+_phase)*0.12+noise.get_noise_2dv(xy*8.0)*0.055
    var scar := (0.009+0.024*weather)*absf(chip)+loss*0.27
    z += (1.0-t)*bevel*(broken+edge*(0.082+scar)+fissure*0.051)
    z -= t*bevel*(edge*(0.039+scar)+outer*scar*0.19+0.122*fissure)
    if splinter+snap > 0.0:
        var butt := (1.0-t)*(1.0-t)*splinter
        var top := t*t*snap
        var fault := 0.31*noise.get_noise_2dv(xy*1.6)+0.17*noise.get_noise_2dv(xy*4.8)+0.10*_ridge[i]+0.053*chip
        var ridge := radial*(fault+radial*(0.086*noise.get_noise_2dv(xy*11.7)-0.055))
        z += (butt-top)*minf(1.0,length*0.37)*(ridge+broken*0.36)
    if hollow>0.0:
        z -= lip*(2.0*t-1.0)*(0.031+0.013*splinters+0.014*chip)
    if surface == 1.0:
        var bruise := smoothstep(0.88,1.01,radial+scar*0.71+0.025*rind)
        rough = maxf(maxf(polish,snap*0.91),bruise)
        z += live*live*_bowl + broken*0.013 + broken*polish*0.57
    if impact>0.0:
        var scoop := 0.42+0.54*radial+0.41*broken+0.098*chip+0.17*splinters
        z -= impact*bevel*(0.073+0.48*arc)*scoop
        rough = maxf(rough,impact*(0.64+0.27*silica))
        bark *= 1.0-0.94*impact
        shade *= 1.0-0.17*impact
    if surface==1.0 and pocket!=Vector2.ZERO:
        var distance := (d*grain_r).distance_to(pocket)+0.011*rind
        var dip := 1.0-smoothstep(0.114,0.27,distance)
        var banking := 1.0-smoothstep(0.013,0.121,absf(distance-0.255))
        z += 0.070*banking-0.114*dip
        shade *= 1.0-0.68*dip
        rough = maxf(rough,0.25*banking)
    shade *= cast*maxf(0.16,1.0-0.66*fissure-check*1.55)
    if buried > 0.0:
        shade *= 0.29+0.71*smoothstep(buried-0.68,buried+0.68,t*length)
    _verts.append(_place(xy,t,z))
    _grain.append(d*grain_r)
    _along.append(Vector2(z,float(i)/steps+grain_shift))
    _surface.append(Color(rough,bark,shade,1.0-fissure))
    _section.append(cut if side else -inner)
    _section.append(across_plane*grain_r)

func _row(r: float, t: float, surface: float) -> void:
    var row := _verts.size()
    for i in steps:
        _vertex(i,r,t,surface)
    # Duplicate only the seam, with continuous normals and an unwrapped
    # circumference, so derivatives stay small across the cut in atan.
    _verts.append(_verts[row])
    _grain.append(_grain[row])
    _along.append(Vector2(_along[row].x,_along[row].y+1.0))
    _surface.append(_surface[row])
    _section.append(_section[2*row])
    _section.append(_section[2*row+1])
    if row>0:
        _stitch(row-steps-1,row)

func _stitch(first: int, second: int) -> void:
    for i in steps:
        var c := second+i
        var a := first+i
        _indices.append(a)
        _indices.append(c)
        _indices.append(a+1)
        _indices.append(a+1)
        _indices.append(c)
        _indices.append(c+1)

func _core(front: bool) -> void:
    var hub := _verts.size()
    var row := hub-steps-1 if front else 0
    _vertex(0,0.0,1.0 if front else 0.0,1.0 if front else -1.0)
    for i in steps:
        _indices.append(hub)
        _indices.append(row+i+int(front))
        _indices.append(row+i+int(not front))

# Signed tetrahedra in local coordinates; shared internal faces cancel.
static func volume_of(verts: PackedVector3Array, indices: PackedInt32Array) -> float:
    var six := 0.0
    for i in range(0,indices.size(),3):
        six += verts[indices[i]].dot(verts[indices[i+1]].cross(verts[indices[i+2]]))
    return absf(six)/6.0

func _smooth(count: int) -> PackedVector3Array:
    var six := 0.0
    var normals := PackedVector3Array()
    normals.resize(_verts.size())
    for i in range(0,_indices.size(),3):
        var a := _indices[i]
        var b := _indices[i+1]
        var c := _indices[i+2]
        var n := (_verts[c]-_verts[a]).cross(_verts[b]-_verts[a])
        six += _verts[a].dot(n)
        normals[a] += n
        normals[b] += n
        normals[c] += n
    for row in range(0,count,steps+1):
        normals[row] += normals[row+steps]
        normals[row+steps] = normals[row]
    for i in normals.size():
        normals[i] = normals[i].normalized()
    volume = absf(six)/6.0
    return normals

func prepare(small := false) -> void:
    _outline()
    var back := 1 if small else maxi(9,roundi(steps*0.070))
    for j in range(0 if hollow>0.0 else 1,back+1):
        _row(float(j)/back,0.0,-1.0)
    _first_side = _verts.size()
    var runs := (2 if steps<10 else 4) if small else clampi(roundi(steps*0.077*length),8,68)
    for j in range(1,runs):
        _row(1.0,float(j)/runs,0.0)
    _last_side = _verts.size()
    for r in ([1.0,0.92] if small else [1.0,0.975,0.94,0.90]):
        _row(r,1.0,1.0)
    var front := (1 if steps<10 else 3) if small else maxi(10,roundi(steps*0.094))
    for j in range(front,0,-1):
        _row(0.86*float(j)/front,1.0,1.0)
    var count := _verts.size()
    if hollow>0.0:
        _lip = count
        _row(0.0,1.0,1.0)
        _wall_rows = clampi(roundi(length*20),9,34)
        for i in range(1,_wall_rows):
            _row(0.0,1.0-float(i)/_wall_rows,2.0)
        count = _verts.size()
        _stitch(count-steps-1,0)
    else:
        _core(true)
        _core(false)
    _normals = _smooth(count)

# Approximate the volume of the bent limb by overlapping spheres. Sample
# the actual cross sections so the chain follows the taper, flat split
# and buried root. Keep the last sphere recessed behind the cut surface.
func occluders() -> PackedVector4Array:
    var spheres := PackedVector4Array()
    var layers := floori(float(_last_side-_first_side)/(steps+1))
    var count := clampi(ceili(length/0.61),3,18)
    for k in count:
        var t := (k+0.5)/count
        var row := _first_side+clampi(roundi(t*(layers+1))-1,0,layers-1)*(steps+1)
        var centre_at := Vector3.ZERO
        for j in 12:
            centre_at += _verts[row+roundi(j*steps/12.0)]
        centre_at *= 1.0/12.0
        var radius := 0.0
        for j in 12:
            radius += centre_at.distance_to(_verts[row+roundi(j*steps/12.0)])
        radius *= 0.92/12.0
        var inset := minf(t,1.0-t)*length*width
        radius = minf(radius,inset+0.21*width)
        spheres.append(Vector4(centre_at.x,centre_at.y,centre_at.z,radius))
    return spheres

func shade_joint(spheres: PackedVector4Array) -> void:
    var bounds := AABB(Vector3(spheres[0].x,spheres[0].y,spheres[0].z),Vector3.ZERO)
    var reach := 0.0
    for s in spheres:
        bounds = bounds.expand(Vector3(s.x,s.y,s.z))
        reach = maxf(reach,2.1*s.w)
    bounds = bounds.grow(reach)
    for i in _verts.size():
        var p := _verts[i]
        if not bounds.has_point(p):
            continue
        var shadow := 0.0
        for s in spheres:
            var v := Vector3(s.x,s.y,s.z)-p
            var d2 := v.length_squared()
            if d2>=4.41*s.w*s.w:
                continue
            var d := sqrt(d2)
            var facing := _normals[i].dot(v)/maxf(0.0001,d)
            var cover := 1.0-smoothstep(0.74,2.1,d/s.w)
            shadow = maxf(shadow,cover*clampf(0.68+0.69*facing,0.0,1.0))
        if shadow>0.0:
            _surface[i].b *= 1.0-0.74*shadow

func arrays() -> Array:
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = _verts
    arrays[Mesh.ARRAY_NORMAL] = _normals
    arrays[Mesh.ARRAY_TEX_UV] = _grain
    arrays[Mesh.ARRAY_TEX_UV2] = _along
    arrays[Mesh.ARRAY_COLOR] = _surface
    arrays[Mesh.ARRAY_CUSTOM0] = _section
    arrays[Mesh.ARRAY_INDEX] = _indices
    return arrays

func mesh() -> ArrayMesh:
    var result := ArrayMesh.new()
    result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays(),[],{},Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
    return result

func _pin(index: int) -> Array[Vector3]:
    return [_verts[index],_normals[index]]

func cut_site(target: Vector2) -> Array[Vector3]:
    # Find this fibre where the broken or polished face actually cut it.
    # The last vertex belongs to the opposite end of the trunk.
    var closest := _last_side
    var best := INF
    for i in range(_last_side,_verts.size()-1):
        if _surface[i].a<0.92 or _surface[i].g>0.4:
            continue
        var dist := _grain[i].distance_squared_to(target)
        if dist<best:
            best = dist
            closest = i
    return _pin(closest)

# On a solid cut the lifted annual layers draw the adjacent grain up
# with them. Preserve the fibre coordinates across the resulting knuckle.
func draw_up(sites: PackedVector3Array) -> void:
    for i in range(_last_side,_verts.size()-1):
        var dist := INF
        for seat in sites:
            dist = minf(dist,_verts[i].distance_squared_to(seat))
        var reach := sqrt(dist)/width
        var raised := 1.0-smoothstep(0.06,0.44,reach)
        if raised>0.0:
            var pull := Vector3.UP*width*raised*(0.14+0.12*raised)
            _verts[i] += pull
            _along[i].x += pull.dot(axes.z)/width
            _surface[i].r += 0.19*raised
    _normals = _smooth(_verts.size()-2)

func side_point(t: float, angle: float) -> Vector3:
    var row := roundi(t*(float(_last_side-_first_side)/(steps+1)+1))-1
    var index := posmod(roundi(steps*angle/TAU),steps)
    return _verts[_first_side+row*(steps+1)+index]

func eye_site() -> Array[Vector3]:
    # Select a real point on the curved face, not the ideal cutting plane.
    var best := INF
    var closest := _first_side
    for i in range(_first_side,_last_side):
        if _section[i*2]<0.81:
            continue
        var error := Vector2(_section[i*2+1]-knot_site.x,_along[i].x-knot_site.y).length_squared()
        if error<best:
            best = error
            closest = i
    return _pin(closest)

func split_site() -> Array[Vector3]:
    # Leave the end available for the opal callout. Find a clear strip of
    # grain on the exposed side, away from the concentric rings of the knot.
    var closest := _first_side
    var best := INF
    var height := 0.62 if knot_site.y<0.5*length else 0.37
    for i in range(_first_side,_last_side):
        if _section[2*i]<0.82 or _surface[i].a<0.92:
            continue
        var target := Vector2(_section[2*i+1],_along[i].x)
        var eye := (target-Vector2(knot_site.x,knot_site.y))/Vector2(1.0,maxf(1.0,knot_site.w))
        var penalty := 1.0-smoothstep(knot_site.z,1.55*knot_site.z+0.01,eye.length())
        var score := absf(target.y/length-height)+absf(target.x+0.18)*0.32+penalty
        score += 0.12*(1.0-_normals[i].z)+0.4*(1.0-_surface[i].b)
        if score<best:
            closest = i
            best = score
    return _pin(closest)

func _wall_index(t: float, angle: float) -> int:
    var sample := roundi((1.0-t)*_wall_rows)
    var row := _lip + sample*(steps+1) if sample<_wall_rows else 0
    return row+posmod(roundi(steps*angle/TAU),steps)

func wall_point(t: float, angle: float) -> Vector3:
    return _verts[_wall_index(t,angle)]

func wall_site(t: float, angle: float) -> Array[Vector3]:
    return _pin(_wall_index(t,angle))

func rim_site(fraction: float, angle: float) -> Array[Vector3]:
    var row := roundi(lerpf(float(_lip),float(_last_side),fraction)/(steps+1))
    return _pin(row*(steps+1)+posmod(roundi(steps*angle/TAU),steps))

func opal_site(band: float, centre_pith: Vector2) -> Array[Vector3]:
    # Find a polished, intact patch on the chosen growth band. Prefer the
    # transverse exposure where the domains appear wide rather than foreshortened.
    var best := INF
    var closest := _last_side
    var end := _lip if hollow>0.0 else _verts.size()-2
    var theta := 2.85 if hollow>0.0 else (0.18 if cleft>0.0 else -0.46)
    var aim := Vector2.from_angle(theta)*band
    for i in range(_last_side,end):
        if _surface[i].a<0.96 or _surface[i].r>0.39:
            continue
        var fibre := _grain[i]
        var q := fibre-centre_pith*(1.0-fibre.length_squared())
        var score := absf(q.length()-band)+0.085*(1.0-_normals[i].z)+0.19*q.distance_to(aim)
        if score<best:
            best = score
            closest = i
    opal_origin = Vector3(_grain[closest].x,_grain[closest].y,_along[closest].x)
    return _pin(closest)
