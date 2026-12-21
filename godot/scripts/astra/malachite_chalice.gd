## Danila's cup. A lobed seam turns up out of the crust, flares, rolls
## over at the rim and winds down the inside to a second, opposing whirl.
extends RefCounted

const Growth := preload("res://scripts/astra/malachite_growth.gd")
const N := 168
# Closed section from foot to neck, over the lip and into the well.
const PROFILE := [
    Vector2(0,-0.13),Vector2(0.27,-0.09),Vector2(0.34,0.08),Vector2(0.233,0.31),
    Vector2(0.226,0.48),Vector2(0.291,0.62),Vector2(0.51,0.73),Vector2(0.79,0.85),
    Vector2(0.93,0.974),Vector2(0.974,1.067),Vector2(1.001,1.107),Vector2(1.013,1.116),
    Vector2(1.002,1.138),Vector2(0.973,1.143),Vector2(0.926,1.112),Vector2(0.835,1.019),
    Vector2(0.707,0.94),Vector2(0.56,0.892),Vector2(0.441,0.855),Vector2(0.351,0.814),
    Vector2(0.292,0.772),Vector2(0.221,0.723),Vector2(0.153,0.682),Vector2(0.092,0.658),Vector2(0,0.649)]
var g: Growth
var pose: Basis
var at: Vector3
var phase: float
var width: float
var length_v: float
var blades: int
var lean: float
var scroll: float
var bite: float
var loss := PackedFloat32Array()

func _init(parent: Growth) -> void:
    g=parent
    var cant := g.f(0.275,0.49)
    lean=g.hand*g.f(0.088,0.245)
    pose=Basis(Vector3.BACK,lean)*Basis(Vector3.RIGHT,cant)
    at=g.base(g.hand*0.09,-0.292)
    phase=g.f(0,TAU)
    width=g.f(0.82,1.02)
    length_v=g.f(0.96,1.28)
    blades=g.rng.randi_range(4,7)
    scroll=g.hand*g.f(1.68,2.7)
    bite=g.f(0.60,2.52)
    for i in N:
        var a := TAU*i/N
        var distance_v := absf(angle_difference(a,bite))
        var major := clampf(1.33-distance_v/(0.068+0.47*g.injury),0,1)
        var second := absf(angle_difference(a,3.54+0.79*bite))
        var split := clampf(1.25-second/(0.057+0.38*g.injury),0,1)
        var minor := pow(maxf(0.0,sin(3.0*a+phase)),26.0)
        var scar := (0.019+0.44*g.injury)*maxf(major,maxf(split*0.84,0.44*minor))
        loss.append((scar+g.f(0.0,0.009))*g.f(0.74,1.07))
    _cup()
    _whorl()
    for i in 12:
        var a := TAU*i/12.0
        var p := at+Vector3(cos(a)*0.304,0,sin(a)*0.23)
        g.kidney(g.base(p.x,p.z),g.f(0.13,0.262),g.f(0.91,1.69),19,g.rng.randi_range(2,5))
    g.carpet(g.f(0.127,0.214),12,0.157,0.65)

func _cup() -> void:
    var previous := PackedInt32Array()
    var end := PROFILE.size()-1
    var top := -INF
    var bias := g.f(0.28,0.65)
    var salt := g.rng.randf()
    for j in end*3+1:
        var idx := mini(j/3,end-1)
        var t := (j-idx*3)/3.0
        var section: Vector2 = PROFILE[idx].cubic_interpolate(PROFILE[idx+1],PROFILE[maxi(0,idx-1)],
                PROFILE[mini(idx+2,end)],t)
        var r := section.x
        var y := section.y
        var lip := smoothstep(0.74,0.98,r)
        var stem := 1.0-smoothstep(0.44,0.85,y)
        var line := PackedInt32Array()
        var finish := 0.42+0.49*smoothstep(7.5,12.0,idx+t)-0.098*stem
        var pole := j==0 or j==end*3
        for i in (1 if pole else N):
            var a := i*TAU/N
            var fold := a+scroll*(0.68*r+0.31*y)+phase
            var drift := 0.84*sin(a*2.0+phase)+0.41*cos(3*a-0.8*phase)
            var phi := blades*fold+drift*0.52
            var crests := sin(phi)+0.27*sin(2.0*phi+0.18)+0.153*sin(14*a+2.7*r+phase)
            var reach := (0.115-0.062*lip)*crests+0.058*drift+0.053*cos(a-1.42)
            var relief := smoothstep(0.27,0.97,r)*(0.111*crests+0.093*drift-0.197*sin(a-0.11))
            var recess := loss[i]*smoothstep(0.30,1.0,r)
            var radial := r*(1.0+reach-0.79*recess)
            var up := y+relief-0.88*recess
            var q := Vector3(cos(a)*radial,up,sin(a)*radial)
            var warp := g.grit.get_noise_3dv(q*1.41+Vector3.ONE*bias)
            q+=Vector3(cos(a),0.46,sin(a))*warp*(0.013+0.023*stem)*smoothstep(0,0.21,r)
            var p := q*Vector3(width,length_v,width*0.86)
            p.z-=0.178*y*y
            p.x+=0.116*sin(3.0*y)*g.hand
            var site := at+pose*p
            var chip := smoothstep(0.021,0.107,loss[i])*smoothstep(0.59,0.98,r)
            var color := Color(bias,finish*(1.0-0.66*chip),chip,salt)
            # q.y carries the path length across the rolled lip. Outer
            # and inner landmarks coincide along the continuous section.
            q.y=(idx+t)/12.0
            line.append(g.shell.vertex(site,color,q,Growth.Habit.CUP))
            if idx==12 and site.y+site.z*0.35>top:
                top=site.y+site.z*0.35
                g.focus=site
        g.shell.bridge(previous,line)
        previous=line
    g.shell.seal()

# A smaller spiral rises from the bottom of the hollow against the twist
# of the outer flutes. Its two sides meet along real rounded edges.
func _whorl() -> void:
    var previous := PackedInt32Array()
    var loops := g.f(1.28,1.74)
    var tilt := g.f(0,TAU)
    var size := g.f(0.76,1.03)
    var salt := g.rng.randf()
    for j in 145:
        var t := j/144.0
        var ring := PackedInt32Array()
        var a := tilt+g.hand*loops*TAU*t
        var r := size*(0.045+0.394*t)
        var h := 0.686+0.14*t
        var span := (0.13+0.109*t)*pow(maxf(0.0,sin(t*PI)),0.34)
        for k in (1 if j==0 or j==144 else 18):
            var b := TAU*k/18.0
            var d := r+cos(b)*0.051*span/0.18+0.072*sin(b)*t
            var y := h+span*sin(b)+0.044*sin(2.0*a+phase)*t
            var q := Vector3(d*cos(a),y,d*sin(a))
            var p := q*Vector3(width,length_v,width*0.86)
            p.z-=0.178*y*y
            p.x+=0.116*sin(3*y)*g.hand
            q.y=1.6-0.33*(y-0.82)+0.34*t
            var tone := Color(0.33,0.71+0.14*sin(b),0.0,salt)
            var v := g.shell.vertex(at+pose*p,tone,q,Growth.Habit.CUP)
            ring.append(v)
        if g.hand>0: ring.reverse()
        g.shell.bridge(previous,ring)
        previous=ring
    g.shell.seal()
