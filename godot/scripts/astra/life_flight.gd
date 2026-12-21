## A pilot for one of the common Fly models. Its parent is in specimen space.
## All free flight is above the highest vertex. Departures and approaches
## occupy the two vertical shafts certified by LifeSurvey.
extends Node3D

const Survey := preload("res://scripts/astra/life_survey.gd")
const TYPES := ["monarch","apollo","peacock","swallowtail","chestnut"]
static var models := {}
static var loading := Mutex.new()

static func prepare() -> void:
    loading.lock()
    for kind: String in TYPES:
        if models.has(kind): continue
        var path: String = SpecButterfly.DIR+SpecButterfly.MODELS[kind].file
        if ResourceLoader.load_threaded_request(path)==OK: models[kind]=path
    loading.unlock()

# Measured on the skinned models with span 1, wings raised.
const FEET := {monarch=0.0032,apollo=0.0497,peacock=0.0479,swallowtail=0.0609,chestnut=0.1285}
const TOES := {
    monarch=Vector3(0.237,0,0.131), apollo=Vector3(0.0497,0,0.0095),
    peacock=Vector3(0.0512,0,0.0098), swallowtail=Vector3(0.04054,0,0.00775),
    chestnut=Vector3(-0.137,0,-0.038)
}
var fly: SpecButterfly.Fly
var rng := RandomNumberGenerator.new()
var wings := 0.0
var span := 0.0
var sky := 0.0
var sites := []
var current := 0
var next := 0
var age := 0.0
var clock := 0.0
var rest := 0.0
var duration := 0.0
var arc := Vector3.ZERO
var yaw := 0.0
var air := 0.0
var _stems := {}
var _clocks: Array[ShaderMaterial] = []
var _turn := Vector4.ZERO
var _startled := false

func setup(root: Node3D, sd: int, width: float, tips: Array, obstacles: Array) -> void:
    rng.seed = sd ^ 0x7db39a71
    span = width
    var kind: String = TYPES[posmod(sd,TYPES.size())]
    var style: Dictionary = SpecButterfly.KINDS[kind]
    loading.lock()
    if models.get(kind) is String:
        models[kind]=ResourceLoader.load_threaded_get(models[kind])
    loading.unlock()
    wings = span*0.105*style.span
    var survey := Survey.new()
    var geometry: Array = root.get_meta("life_geometry",[])
    if not geometry.is_empty():
        if root.has_meta("life_beads"):
            obstacles.append_array(root.get_meta("life_beads"))
            root.remove_meta("life_beads")
        sites=survey.perches(geometry,span,wings,tips,obstacles)
        if geometry.size()>1 and (sites.is_empty() or sites[0][2]=="crystal"):
            # A compact find may only admit a smaller butterfly.
            var small := wings*0.78
            var retry := Survey.new().perches(geometry,span,small,tips,obstacles)
            if not retry.is_empty() and retry[0][2]!="crystal":
                wings=small
                sites=retry
        root.remove_meta("life_geometry")
    for site: Array in sites:
        if site[2]!="flowers": continue
        for tip: Array in tips:
            if tip[0]==site[0] and tip.size()>4:
                _stems[site[0]]=tip[4]
                break
    var peak := survey.top
    if geometry.is_empty():
        for piece in root.get_children():
            if piece is MeshInstance3D:
                peak=maxf(peak,(piece.transform*piece.get_aabb()).end.y)
    sky = maxf(peak,0.0)+0.91*wings
    fly=SpecButterfly.put_model(self,Rng32.new(sd*7+3),kind,style.style,wings,true,Vector3.UP*sky,Vector3.UP,sites)
    fly.set_meta("our_life",true)
    fly.set_process(false)
    fly.looked=true
    fly.top_n=root
    fly.pos=fly.position
    fly.perch=sites
    set_meta("gene","fly_"+kind)
    set_meta("our_life",true)
    plan()
    clock=duration*0.47

func _ready() -> void:
    fly.set_process(false)
    fly.ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
    update_pose(0.0)

func plan() -> void:
    current=next
    next=(current+1)%maxi(1,sites.size())
    if clock==0.0: next=0
    duration=rng.randf_range(3.5,4.7)
    rest=rng.randf_range(1.7,3.2)
    var side := 1.0 if rng.randf()<0.5 else -1.0
    arc=Vector3(side*rng.randf_range(0.15,0.26),rng.randf_range(0.024,0.065),rng.randf_range(0.12,0.29))*span

func _process(dt: float) -> void:
    update_pose(minf(dt,0.05))

func bind_perches(copies: Dictionary) -> void:
    # Only the materials supporting a landing share the pilot's clock.
    # The same flower can appear several times on one circuit.
    for point: Vector3 in _stems.keys():
        var stem: Dictionary = _stems[point]
        if not copies.has(stem.mat):
            _stems.erase(point)
            continue
        var mat: ShaderMaterial = copies[stem.mat]
        if mat not in _clocks: _clocks.append(mat)
        var pose: Transform3D = stem.pose
        var tip: Vector3 = pose.affine_inverse()*point
        var sway: float = mat.get_shader_parameter("sway")
        stem.flex=smoothstep(0.10,1.0,tip.y)*(0.16+sway)
        stem.wind=tip.y*tip.y*sway

func sway_perch(turn: Vector4) -> void:
    _turn=turn
    if fly.state==fly.SIT and _stems.has(fly.spot[0]) and Vector3(turn.x,turn.y,turn.z).length()>0.36:
        # End the rest. The usual departure starts at this exact flower.
        clock=duration+rest
        _startled=true

# Mirror fungi_model's two bends only at the occupied vertex.
func _perch_offset(point: Vector3) -> Vector3:
    var stem: Dictionary = _stems[point]
    var basis_local: Basis = stem.pose.basis
    var b := global_basis*basis_local
    var r := global_transform*point - Vector3.UP*_turn.w
    var lag := r.cross(Vector3(_turn.x,_turn.y,_turn.z))/sqrt(0.36+r.length_squared())
    var local := b.transposed()*lag/b.y.length()
    local.y=0.0
    var ph: float = stem.phase
    var breeze := Vector3(sin(age*1.15+ph)+0.4*sin(age*2.7+ph*1.7),0,0.7*cos(age*0.9+ph*1.3))
    return basis_local*(local*stem.flex+breeze*stem.wind)

func gate(i: int) -> Vector3:
    var g: Vector3 = sites[i][0]+sites[i][1]*wings*0.34
    g.y=sky
    return g

func shaft(i: int, u: float) -> Vector3:
    var p: Vector3 = sites[i][0]
    var n: Vector3 = sites[i][1]
    var outer := gate(i)
    var h := u*u*(3.0-2.0*u)
    # First move out along the face normal, then climb vertically.
    var foot: float = FEET[fly.kind]
    var along := lerpf(foot,0.34,smoothstep(0.0,0.60,u))
    var v := p+n*wings*along
    v.y += (outer.y-p.y-n.y*wings*0.34)*h
    return v

func location(t: float) -> Vector3:
    if sites.is_empty():
        return Vector3(arc.x*sin(t*TAU),sky+arc.y*(1.0-cos(2*t*TAU)),arc.z*cos(t*TAU))
    if t<0.24: return shaft(current,t/0.24)
    if t>0.76: return shaft(next,(1.0-t)/0.24)
    var u := smoothstep(0.24,0.76,t)
    var swing := sin(PI*u)
    return gate(current).lerp(gate(next),u)+arc*swing+Vector3.RIGHT*(span*0.095*sin(TAU*u))

func update_pose(dt: float) -> void:
    age+=dt
    for mat in _clocks: mat.set_shader_parameter(&"perch_time",age)
    clock+=dt
    if clock>=duration+rest:
        clock-=duration+rest
        plan()
    if _startled:
        clock+=dt*1.5*(1.0-smoothstep(0.0,0.24,clock/duration))
        if clock>=duration*0.24: _startled=false
    var t := clampf(clock/duration,0,1)
    if sites.is_empty(): t=age/4.5
    var at := location(t)
    var normal := Vector3.UP
    var room := wings
    fly.state=fly.FLY
    if not sites.is_empty():
        fly.spot=sites[current if t<0.5 else next]
        normal=fly.spot[1]
        room=(at-(fly.spot[0] as Vector3)).dot(normal)
        if t>=1.0: fly.state=fly.SIT
        elif t>0.76: fly.state=fly.LAND
        elif t<0.24: fly.state=fly.OFF
        if t>=0.24 and t<=0.76: room=wings
    # Until a whole stroke fits, keep the body tangent and the wings above
    # the feet. At the gate even a fully banked model fits inside 0.85 span.
    air=smoothstep(0.85,1.14,room/wings)
    if sites.is_empty() or (t>=0.24 and t<=0.76): air=1.0
    if not sites.is_empty() and (t<0.24 or t>0.76):
        air=maxf(air,smoothstep(0.85,0.90,(at.y-sky)/wings+0.91))
    var beat := TAU*age*float(fly.st.hz)+fly.phase+0.58*sin(age*3.1)
    var bob := (0.057*sin(beat-0.8)+0.12*sin(age*5.3))*air
    at.y+=wings*maxf(bob,-0.05)
    var tangent := location(t+0.001)-location(t-0.001)
    if Vector2(tangent.x,tangent.z).length_squared()>1e-10:
        var target := atan2(tangent.x,tangent.z)
        yaw=lerp_angle(yaw,target,1.0-exp(-dt*6.0))
    var up := normal.lerp(Vector3.UP,air).normalized()
    if air<1.0:
        var bearing := 1.24 if fly.spot[0].x<0.0 else -1.24
        yaw=lerp_angle(yaw,bearing,1.0-exp(-dt*8.0*(1.0-air)))
    var nose := Vector3(sin(yaw),0,cos(yaw)).slide(up).normalized()
    var turn := Basis(nose,up,nose.cross(up))
    var bank := 0.27*sin(age*3.3)*air
    var pitch := (0.12+0.09*sin(beat)+float(SpecButterfly.MODELS[fly.kind].pitch))*air
    fly.basis=turn*Basis(Vector3.RIGHT,bank)*Basis(Vector3.BACK,pitch)
    # Put the lowest foot on the chosen interior point, even when the
    # model origin is behind its legs. Recenter before the first full beat.
    var settle := 1.0-smoothstep(0.14,0.42,room/wings)
    if settle>0.0 and not _clocks.is_empty() and _stems.has(fly.spot[0]):
        at+=_perch_offset(fly.spot[0])*settle
    fly.pos=at
    fly.position=at
    fly.get_child(0).position=-TOES[fly.kind]*wings*settle
    var idle := fly.state==fly.SIT
    var clip := "fly"
    var phase := fposmod(beat/TAU,1.0)
    if fly.kind=="monarch":
        if air<0.01:
            clip="sit"
            phase=fposmod(age/6.0,1.0)
        else:
            phase=(phase*0.22+(0.31 if phase>0.5 else 0.0))/0.533333
    else:
        var spread := 0.086+0.065*sin(age*3.25) if idle else 0.14*cos(beat)
        var center := 0.0 if fly.kind=="chestnut" else 0.33
        # Sweep from the raised pose to the bottom of the same stroke
        # and back, shortening it smoothly near the supporting plane.
        phase=fposmod(center+lerpf(spread,0.216*(1.0-cos(beat)),air),1.0)
    var anim: String = fly.anim[clip]
    if fly.ap.current_animation!=anim: fly.ap.play(anim,0.0)
    fly.ap.seek(phase*fly.ap.get_animation(anim).length,true)
