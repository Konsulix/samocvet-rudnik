## Mineral fibres on the same surveyed rock ledges as the living layer.
## pin(xz) intersects the actual cap mesh and returns a root-space Vector3.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Ground := preload("res://scripts/astra/common/rock_growth.gd")
const KEY := "tufts"
const LABEL := "Tufts"
enum Form { FAN, NEEDLES, PUFF }
enum Tone { GOLD, WHITE, RUST, GREEN, DARK }
const FORMS := ["fan","needles","puff"]
const TONES := ["gold","white","rust","green","dark"]
const PAIRS := [
    [Color("ad5814"),Color("ffde78")], [Color("849bb4"),Color("fff9e6")],
    [Color("742318"),Color("f48d40")], [Color("096154"),Color("8bd8a0")],
    [Color("101125"),Color("526185")]]
const CROSS := [Vector2(1,0),Vector2(-0.5,0.8660254),Vector2(-0.5,-0.8660254)]

var rng := RandomNumberGenerator.new()
var batch := Batch.new()
var anchor := []
var form: int
var tone: int

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

# Constant section orientation about the chord. The profile along the
# strand separates a fine, bowed hair from a straight terminated prism.
func _fibre(path: PackedVector3Array, profile: PackedFloat32Array, width: float, tint: Color) -> void:
    var axis := (path[-1]-path[0]).normalized()
    var frame := Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,_f(0,TAU))
    var prev := PackedVector3Array()
    var uv := Vector2(0,rng.randf())
    for k in path.size():
        var ring := PackedVector3Array()
        var next := Vector2(float(k)/(path.size()-1),uv.y)
        for q: Vector2 in CROSS:
            ring.append(path[k]+(frame.x*q.x+frame.z*q.y)*width*profile[k])
        if k:
            for j in 3:
                var a := prev[j-1]
                var b := prev[j]
                var c := ring[j-1]
                var d := ring[j]
                var n := (c-a).cross(b-a).normalized()
                batch.vertex(a,n,tint,uv)
                batch.vertex(b,n,tint,uv)
                batch.vertex(c,n,tint,next)
                if k<path.size()-1:
                    batch.vertex(c,n,tint,next)
                    batch.vertex(b,n,tint,uv)
                    batch.vertex(d,n,tint,next)
        uv=next
        prev=ring

func _cluster(base: Vector3, r: float, pin: Callable, first: bool) -> void:
    var yaw := _f(-0.57,0.57)
    var side := Vector3.RIGHT.rotated(Vector3.UP,yaw)
    var front := side.cross(Vector3.UP)
    var count := [125,97,420][form] as int
    if not first: count=roundi(count*0.49)
    var best := -INF
    var height := _f(1.71,2.47)
    var wind := side*_f(-0.38,0.38)+front*_f(-0.18,0.18)
    var spread := _f(0.82,1.08)
    for i in count:
        var phase := i*2.399963+_f(-0.11,0.11)
        var radial := side*cos(phase)+front*sin(phase)
        var offset := radial*r*_f(0.012,0.17)
        if form==Form.FAN:
            offset += side*r*(float(i)/count-0.5)*0.45
        var foot: Vector3 = pin.call(Vector2(base.x+offset.x,base.z+offset.z))
        if not foot.is_finite(): continue
        foot.y-=r*0.062
        var tip: Vector3
        var path: PackedVector3Array
        var profile: PackedFloat32Array
        var width: float
        var t := (i+rng.randf())/count
        if form==Form.FAN:
            # Several partings, with a few stray hairs in the gaps.
            var x := t*2.0-1.0
            x += 0.058*sin(x*17.0)+_f(-0.039,0.039)
            var length := height*(1.0-0.31*x*x)*_f(0.47,1.13)
            var bend := side*x*spread+front*_f(-0.34,0.34)+wind
            tip=base+r*(bend+Vector3.UP*length)
            var bow := r*(0.085*bend+radial*_f(-0.06,0.06))
            path=PackedVector3Array([foot,foot.lerp(tip,0.35)-bow,foot.lerp(tip,0.73)-bow*0.84,tip])
            profile=PackedFloat32Array([1,0.80,0.46,0])
            width=_f(0.011,0.025)
        elif form==Form.NEEDLES:
            var y := _f(0.14,0.29)+0.71*t
            var dir := (radial*sqrt(1.0-y*y)+Vector3.UP*y*1.36+wind*0.39).normalized()
            var length := r*_f(0.45,1.15)*(1.0+0.38*y)
            tip=foot+dir*length
            width=_f(0.011,0.034)
            path=PackedVector3Array([foot,tip-dir*r*width*_f(1.8,4.2),tip])
            profile=PackedFloat32Array([1,_f(0.38,0.79),0])
        else:
            # A silk ball opens out of a dense core. Distribute fibres
            # over solid angle, then break its outline with longer wisps.
            var y := t*1.68-0.68
            var dir := radial*sqrt(1.0-y*y)+Vector3.UP*y
            var heart := base+r*(Vector3.UP*0.57+wind*0.23)
            var length := r*(1.12 if i%13==0 else _f(0.54,0.99))
            tip=heart+dir*length
            var curl := radial.cross(Vector3.UP)*r*_f(-0.20,0.20)
            path=PackedVector3Array([foot,heart+dir*length*0.23,heart+dir*length*0.64+curl,tip])
            profile=PackedFloat32Array([0.63,1,0.69,0])
            width=_f(0.014,0.033)
        var tint: Color = PAIRS[tone][0].lerp(PAIRS[tone][1],_f(0.06,1.0))
        # Keep the whole convex section inside the surveyed disk. Never
        # rescale a root after intersecting the actual cap.
        for j in range(1,path.size()):
            var d := path[j]-base
            var flat := Vector2(d.x,d.z).limit_length(r*(0.99-width))
            path[j]=base+Vector3(flat.x,d.y,flat.y)
        tip=path[-1]
        _fibre(path,profile,r*width,tint)
        var score := tip.y+tip.z*0.51-absf(tip.x-base.x)*0.43
        if first and score>best:
            best=score
            anchor=[tip,Vector3.BACK]

func grow(root: Node3D, sd: int, style: Dictionary, pin: Callable, shadow := Callable()) -> Array:
    rng.seed=sd ^ 0x746eaf
    var forms: Array = style.forms
    var tones: Array = style.tones
    form=forms[rng.randi_range(0,forms.size()-1)]
    tone=tones[rng.randi_range(0,tones.size()-1)]
    var radius: float = style.radius
    var visible: Callable = style.get("visible",Callable())
    for i in rng.randi_range(mini(2,style.count),style.count):
        var site := Ground.take(root,radius if i==0 else radius*_f(0.41,0.69),
                radius*(0.32 if i==0 else 0.21),visible if i==0 else Callable())
        if site.is_empty(): break
        _cluster(site[0],site[2],pin,i==0)
        if shadow.is_valid(): shadow.call(site[0],site[2]*1.18,0.85)
    if anchor.is_empty(): return []
    root.set_meta("tuft_style",FORMS[form]+"-"+TONES[tone])
    var grown_forms: Array = root.get_meta("tuft_forms",[])
    if FORMS[form] not in grown_forms:
        grown_forms.append(FORMS[form])
        root.set_meta("tuft_forms",grown_forms)
    if root.has_meta("life_geometry"):
        var geometry: Array = root.get_meta("life_geometry")
        geometry.append(batch.positions)
    return anchor

func finish(root: Node3D) -> void:
    if anchor.is_empty(): return
    var mat := ShaderMaterial.new()
    mat.shader=load("res://shaders/astra/common/tufts.gdshader")
    mat.set_shader_parameter("softness",[0.46,0.0,1.0][form])
    batch.finish(root,LABEL,mat,KEY)
