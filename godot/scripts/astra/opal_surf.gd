## The fossil of a breaking wave. The lip rolls right over an empty
## bore. At the instant of replacement even the detached spray is kept.
extends RefCounted

const Surface := preload("res://scripts/astra/opal_surface.gd")
const Rock := preload("res://scripts/astra/opal_rock.gd")
const Relief := preload("res://scripts/astra/opal_relief.gd")
const RINGS := 146
const SLICES := 96

var wave := Surface.new()
var foam := Surface.new()
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var frame: Transform3D
var phase: float
var width: float
var height: float
var twist: float
var crest: float
var curl: float
var rush: float
var wind: float
var outside := PackedVector2Array()
var hollow := PackedVector2Array()
var small := Surface.new()
var drop := Surface.new()

func _init(sd: int) -> void:
    rng.seed=sd ^ 0x681ca963
    noise.seed=rng.randi()
    noise.frequency=2.76
    noise.fractal_gain=0.47
    phase=rng.randf()*TAU
    width=rng.randf_range(0.86,1.08)
    height=rng.randf_range(0.89,1.21)
    twist=rng.randf_range(-0.15,0.15)
    crest=rng.randf_range(-0.12,0.118)
    curl=rng.randf_range(-0.11,0.13)
    rush=rng.randf_range(0.12,0.41)
    wind=rng.randf_range(-0.22,0.15)
    var tilt := rng.randf_range(-0.14,0.16)
    var yaw := rng.randf_range(-0.21,0.21)+(PI if rng.randf()<0.5 else 0.0)
    frame=Transform3D(Basis(Vector3.BACK,tilt)*Basis(Vector3.UP,yaw),Vector3.ZERO)
    outside=PackedVector2Array([
        Vector2(-0.51,-0.692),Vector2(-1.037,-0.482),Vector2(-0.81,-0.154),
        Vector2(-0.61,0.207),Vector2(-0.42,0.531),Vector2(-0.141,0.82),
        Vector2(0.29,0.966),Vector2(0.692,0.777),Vector2(0.846,0.446),Vector2(0.716,0.123)])
    hollow=PackedVector2Array([
        Vector2(0.48,-0.702),Vector2(0.81,-0.455),Vector2(0.364,-0.313),
        Vector2(0.03,-0.159),Vector2(0.081,0.122),Vector2(0.173,0.291),
        Vector2(0.331,0.377),Vector2(0.496,0.307),Vector2(0.55,0.242),Vector2(0.608,0.148)])
    small.sphere(3)
    drop.sphere(8)

func track(points: PackedVector2Array, u: float) -> Vector2:
    var k := u*(points.size()-1)
    var i := mini(points.size()-2,floori(k))
    return points[i].cubic_interpolate(points[i+1],points[maxi(i-1,0)],points[mini(i+2,points.size()-1)],k-i)

func surface(u: float, angle: float) -> Vector3:
    var c := cos(angle)
    var s := sin(angle)
    var f := smoothstep(0.36,1,u)
    var spill := smoothstep(0.67,1,u)
    var swell := smoothstep(0.08,0.56,u)
    var w := noise.get_noise_3d(c,s,u)
    var small_scale := noise.get_noise_3d(3*c,3*s,u*2.7)
    var stream := sin(16.0*angle+0.9*phase+2.7*u+0.67*w)
    var fluting := (0.096*w+0.021*stream+0.034*small_scale)*(0.66+0.92*f)
    var r := 1.0+fluting+0.03*sin(5.0*angle+phase+5.0*u)
    var lip := track(outside,u)
    var throat := track(hollow,u)
    var q := throat.lerp(lip,0.5+0.5*c*r)
    var span := (0.5-0.161*u-0.162*spill)*(0.35+0.65*smoothstep(0,0.139,u))
    var taper := smoothstep(0.902,1.0,u)
    span *= 1.0-0.88*taper
    var z := span*s*r+twist*sin(u*5.2)
    # Keep the last sections in order as the radius contracts. On the
    # falling lip the flutes change the radius, not the lateral offset.
    var sweep := 1.0-smoothstep(0.67,0.93,u)
    var x := width*q.x+f*(crest+0.115*s)+spill*(0.019*stream+0.056*w)*sweep
    var y := (1+(height-1)*swell)*q.y-curl*spill+0.053*spill*w+0.045*s*swell
    x += wind*sin(u*5.1)*smoothstep(0.07,0.39,u)+rush*(u-0.59)*swell
    y += spill*(0.046*sin(angle*5.0+phase)+0.042*c)*smoothstep(0.76,0.922,u)
    y+=0.023*small_scale*f*(0.6+0.4*c)
    if taper>0.0:
        # Turn the lip inward and round off its end in all three axes,
        # leaving a very small ring for the cap instead of a flat cut.
        var tip := 0.5*(lip+throat)
        var end_x := width*tip.x+crest+wind*sin(u*5.1)+rush*(u-0.59)-0.073*taper
        x=lerpf(x,end_x+0.019*c+0.008*s,taper)
        y=lerpf(y,height*tip.y-curl-0.059*taper+0.011*c,taper)
    return Vector3(x,y,z)

func body() -> void:
    for row in RINGS+1:
        var u := float(row)/RINGS
        for i in SLICES:
            var a := TAU*i/SLICES
            var p := surface(u,a)
            var gravel := noise.get_noise_3dv(p*2.6)
            var crown := smoothstep(0.46,0.91,u)*smoothstep(-0.27,0.84,cos(a))
            var plume := maxf(crown,smoothstep(0.87,1,u))
            var worn := clampf(0.27+0.28*gravel+0.44*plume,0,1)
            var shadow := smoothstep(-0.744,-0.29,p.y)
            var hollow_ao := 0.72+0.28*smoothstep(-1.0,-0.24,cos(a))
            var tint := Color(hollow_ao*(0.42+0.58*shadow),worn,plume,0.5+0.5*cos(a))
            var data := Vector2(-0.33+0.32*plume+0.09*gravel,u)
            wave.point(p,tint,data)
        if row>0:
            var first := (row-1)*SLICES
            for i in SLICES:
                var a := first+i
                var b := first+((i+1)%SLICES)
                wave.quad(a,b,b+SLICES,a+SLICES)
    for end in 2:
        var base := end*RINGS*SLICES
        var mid := Vector3.ZERO
        for i in SLICES: mid+=wave.points[base+i]
        var centre := wave.point(mid/SLICES,Color(0.84,0.36,1.0,1),Vector2(0.099,end))
        for i in SLICES:
            var j := base+(i+1)%SLICES
            if end==1: wave.triangle(centre,base+i,j)
            else: wave.triangle(centre,j,base+i)

func tongue(p: Vector3, origin: Vector3, direction: Vector3, reach: float, lift: float, r: float) -> void:
    # A thin, torn sheet curling up to a droplet. The foot is buried
    # inside the wave. The last ring closes just under a bead of silica.
    const SIDES := 19
    const STEPS := 23
    var axis := direction.normalized()
    var up := Vector3(-axis.y,axis.x,0)
    var first := wave.points.size()
    var drift := rng.randf_range(-0.13,0.13)
    var last := p
    for row in STEPS+1:
        var u := float(row)/STEPS
        var path := reach*u*u
        var h := lift*(1.0-cos(u*3.68))*0.5
        var emerge := 1.0-pow(1.0-u,3)
        var centre := origin.lerp(p,emerge)+axis*path+up*h+Vector3.BACK*drift*u*u
        var tangent := (axis*(0.01+2*reach*u)+up*lift*1.84*sin(u*3.68)+(p-origin)*3.0*pow(1-u,2)).normalized()
        var normal := Vector3(-tangent.y,tangent.x,0)
        var thick := r*(0.19+0.8*pow(1-u,0.83)+0.083*sin(PI*u*2.7))*(0.24+0.76*smoothstep(0,0.24,u))
        var white := smoothstep(0.32,0.99,u)
        for i in SIDES:
            var a := TAU*i/SIDES
            var rim := normal*cos(a)+Vector3.BACK*sin(a)*(1.42-0.61*u)
            var rough := noise.get_noise_3dv(centre*1.68+rim*0.26)
            var q := centre+rim*thick*(1.0+0.32*rough)
            wave.point(q,Color(0.84+0.16*u,0.44,white,1.0),Vector2(-0.32+0.33*white+0.08*rough,u))
        if row>0:
            var start := first+(row-1)*SIDES
            for i in SIDES:
                var a := start+i
                var b := start+(i+1)%SIDES
                wave.quad(a,b,b+SIDES,a+SIDES)
        if u>0.71 and rng.randf()<0.52:
            spray(centre+normal*thick,thick*0.72,tangent,0.34)
        last=centre
    var start_cap := wave.point(origin,Color(0.58,0.34,0.51,1.0),Vector2(-0.24,0.0))
    var cap := wave.point(last,Color(1.0,0.34,0.88,1.0),Vector2(0.032,1.0))
    for i in SIDES:
        var a := first+i
        var b := first+(i+1)%SIDES
        wave.triangle(start_cap,b,a)
        wave.triangle(cap,a+STEPS*SIDES,b+STEPS*SIDES)
    spray(last,r*0.23,axis*1.43,0.6)
    var kick := axis*rng.randf_range(0.065,0.196)
    spray(last+kick,r*rng.randf_range(0.19,0.33),axis*1.6,1.0)

func torn_lip() -> void:
    var peaks := rng.randi_range(5,9)
    for i in peaks:
        var u := 0.41+0.549*(i+rng.randf()*0.48)/peaks
        var t := clampf((u-0.41)/0.55,0,1)
        var a := rng.randf_range(-0.74,0.86)
        var dir := Vector3(cos(0.86-t*2.21),sin(0.86-t*2.21),0)
        var reach := rng.randf_range(0.207,0.408)
        var base := surface(u,a)
        var root := base.lerp(surface(u,a+PI),0.38)
        tongue(base,root,dir,reach,rng.randf_range(0.098,0.219),rng.randf_range(0.073,0.146))
    for i in rng.randi_range(2,4):
        var a := rng.randf_range(1.93,3.8)
        var u := rng.randf_range(0.116,0.156)
        var base := surface(u,a)
        var root := base.lerp(surface(u,a+PI),0.28)
        var dir := Vector3(1,rng.randf_range(0.04,0.48),0)
        tongue(base,root,dir,rng.randf_range(0.18,0.29),rng.randf_range(0.122,0.292),rng.randf_range(0.09,0.16))

# Botryoidal white opal and the last hanging droplets share one draw.
func spray(pos: Vector3, r: float, stretch: Vector3, sky: float, flight := 0.0) -> void:
    r*=1.0-0.16*sky
    var shape := drop if r>0.036 or (sky>0.58 and r>0.021) else small
    var first := foam.points.size()
    var v := stretch.normalized()
    var size := lerpf(stretch.length(),1.0,0.26*sky)
    var warmth := rng.randf()
    for q in shape.points:
        var dot_v := v.dot(q)
        var s := (q+(size-1.0)*v*dot_v)*(1.0-0.179*dot_v)
        var move := r*(1.0+0.088*noise.get_noise_3dv(pos*2.3+q*0.52))
        foam.point(pos+move*s,Color(0.79+0.21*q.y,warmth,sky,0.5+0.5*dot_v),Vector2(r,flight))
        foam.secondary.append(Vector2(pos.x,pos.y))
    for k in shape.indices: foam.indices.append(first+k)

func spray_field() -> void:
    for cluster in rng.randi_range(16,26):
        var u := rng.randf_range(0.49,1.0)
        var a := rng.randf_range(-0.89,0.81) if u<0.92 else rng.randf()*TAU
        var r := rng.randf_range(0.026,0.058)
        var rise := Vector3(1.0,cos(PI*(u-0.46)*1.57),rng.randf_range(-0.42,0.42))
        spray(surface(u,a),r,rise,0.15)
        for i in rng.randi_range(4,12):
            var p := surface(clampf(u+rng.randf_range(-0.041,0.04),0.41,1),a+rng.randf_range(-0.28,0.28))
            spray(p,r*rng.randf_range(0.19,0.54),rise,0.0)
    # A broken arc of air separates ejected drops from the crest.
    for i in rng.randi_range(4,8):
        var u := rng.randf_range(0.618,0.946)
        var a := rng.randf_range(-0.52,0.81)
        var p := surface(u,a)
        var r := rng.randf_range(0.016,0.051)
        var rise := Vector3(1.0,1.0-(u-0.6)*3.76,rng.randf_range(-0.38,0.38))
        p+=rise*rng.randf_range(0.107,0.263)
        spray(p,r,rise*1.16,1.0)
        for j in rng.randi_range(1,4):
            p+=Vector3(rng.randf_range(-0.088,0.093),rng.randf_range(-0.062,0.095),rng.randf_range(-0.12,0.1))
            spray(p,r*rng.randf_range(0.16,0.55),rise,0.83)

func grow(root: Node3D, sd: int, kind: int, mat: ShaderMaterial, spume: ShaderMaterial) -> Dictionary:
    body()
    torn_lip()
    wave.smooth()
    spray_field()
    # Three drops leave the lip in sequence. Keep the hero's original
    # RNG stream intact, including the character of the supporting bed.
    var launch := surface(0.679,0.51)
    var landing := surface(0.916,0.38)
    spume.set_shader_parameter("launch",launch)
    spume.set_shader_parameter("landing",landing)
    var state := rng.state
    for i in 3:
        spray(launch,0.072-i*0.013,Vector3(1.0,0.75,0.21),1.0,i+1.0)
    rng.state=state
    var rock := Rock.new(sd,kind)
    var grade := rng.randf_range(-0.216,0.23)
    var extension := rng.randf_range(-0.086,0.129)
    var side := signf(frame.basis.z.z)
    var centre := Vector3(extension,-0.737,0.066*side)
    var dims := Vector3(rng.randf_range(0.98,1.21),rng.randf_range(0.24,0.374),rng.randf_range(0.58,0.734))
    dims.x*=Rock.margin(root)
    var toe := rng.randf_range(-0.74,-0.26)
    var water := Relief.new()
    water.inside(mat,wave)
    rock.block(dims,61,centre)
    for i in rock.skin.points.size():
        var p := rock.skin.points[i]
        # A shallow saddle under the bore exposes the jets at its foot.
        # The ledge behind it rises with the swell but leaves a chipped
        # end to the lower shelf, even for the steepest tilted rocks.
        var mid := centre.y+grade*p.x*0.68
        var cut := smoothstep(-0.53,0.37,p.x-0.35*p.z)
        var heightfield := noise.get_noise_2d(p.x-0.28,p.z*1.52)
        var scarp := smoothstep(0.19,0.49,side*p.z)*(1.0-smoothstep(0.087,0.55,absf(p.x-toe+0.26*heightfield)))
        var ledge := -0.413-0.117*cut+0.235*scarp+0.147*heightfield+0.35*grade*p.x
        var dy := p.y-centre.y
        p.y=mid+dy if dy<0.0 else mid+dy*maxf(0.103,ledge-mid)/(0.87*dims.y)
        rock.skin.points[i]=p
        rock.skin.coords[i]=Vector2(water.clearance(p),rock.skin.coords[i].y)
    rock.skin.smooth()
    rock.skin.break_edge(root,Vector3(-1.0,-0.27,0.35),true)
    rock.profile()
    rock.mount(root,frame)
    rock.beneath(mat,Transform3D.IDENTITY)
    mat.set_shader_parameter("breaker",true)
    mat.set_shader_parameter("wear",rng.randf_range(0.23,0.66))
    wave.create("Breaker",mat,root,frame).extra_cull_margin=0.25
    foam.create("Spray",spume,root,frame).extra_cull_margin=0.65
    return {
        body=wave.anchor(frame,Vector3(-0.39,-0.097,0.57*side)),
        flash=wave.anchor(frame,Vector3(-0.21,0.43*height,0.53*side)),
        surf=wave.anchor(frame,Vector3(0.48+crest,0.54*height,0.47*side))
    }
