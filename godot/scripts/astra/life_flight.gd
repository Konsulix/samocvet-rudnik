## A pilot for one of the common Fly models. Its parent is in specimen space.
## All free flight is above the highest vertex. Departures and approaches
## occupy the two vertical shafts certified by LifeSurvey.
extends Node3D

const Survey := preload("res://scripts/astra/life_survey.gd")
const TYPES := ["monarch","apollo","peacock","swallowtail","chestnut"]
# (22.12, owner: all ten) The rarer ones never lead, they come with another: a stone found before keeps its butterfly.
# About every fourth flock has one, so each of them is on one find in a hundred, against one in twenty-five of the common.
const RARE := ["bluetiger","hawkmoth","bluebottle","silkmoth","spangle"]
const RARE_P := 0.36   # of the flocks of two or three

# (22.12, owner: always one, and called just "Butterflies") The kinds that fly round this stone, the first as it always
# was by the seed, up to two more on a stream of their own: 30 % one, 40 % two, 30 % three. They are mostly of its kind;
# the monarch's model is five times heavier, so beside one fly others. One that finds no perch of its own only flies.
static func flock(sd: int) -> Array[String]:
    var out: Array[String] = [TYPES[posmod(sd,TYPES.size())]]
    var rng_v := RandomNumberGenerator.new()
    rng_v.seed = sd ^ 0x3c6ef1b7
    var roll := rng_v.randf()
    var count := 1 if roll<0.30 else (2 if roll<0.70 else 3)
    var same := rng_v.randf()<0.62 and out[0]!="monarch"
    for k in count-1:
        out.append(out[0] if same else TYPES[rng_v.randi_range(1,TYPES.size()-1)])
    if count>1 and rng_v.randf()<RARE_P: out[-1] = RARE[rng_v.randi_range(0,RARE.size()-1)]
    return out

static var models := {}
static var loading := Mutex.new()

static func prepare() -> void:
    loading.lock()
    for kind: String in TYPES:
        if models.has(kind): continue
        var path: String = SpecButterfly.DIR+SpecButterfly.MODELS[kind].file
        if ResourceLoader.load_threaded_request(path)==OK: models[kind]=path
    loading.unlock()

# Measured on the skinned models with span 1, wings raised (tests/astra_fly_fit; the hawk-moth and the blue tiger in
# their own sitting clips).
const FEET := {monarch=0.0032,apollo=0.0497,peacock=0.0479,swallowtail=0.0609,chestnut=0.1285,
    bluetiger=0.0026,hawkmoth=0.0309,bluebottle=0.2265,silkmoth=0.1592,spangle=0.1678}
# Where in the clip the wings are raised, and how far on they are down.
const STROKE := {monarch=[0.0,0.215],chestnut=[0.0,0.432],bluebottle=[0.0,0.40],silkmoth=[0.0,0.40],spangle=[0.0,0.40],
    bluetiger=[0.058,0.09],hawkmoth=[0.542,0.27]}
# The flying clip holds the body this much higher than the sitting one.
const LIFT := {bluetiger=0.3095,hawkmoth=0.1171}
const TOES := {
    monarch=Vector3(0.237,0,0.131), apollo=Vector3(0.0497,0,0.0095),
    peacock=Vector3(0.0512,0,0.0098), swallowtail=Vector3(0.04054,0,0.00775),
    chestnut=Vector3(-0.137,0,-0.038), bluetiger=Vector3(-0.1818,0,0.1365),
    hawkmoth=Vector3(-0.0552,0,0.0964), bluebottle=Vector3(-0.0106,0,-0.0167),
    silkmoth=Vector3(0.0034,0,-0.0048), spangle=Vector3(0.1072,0,0.0189)
}
var fly: SpecButterfly.Fly
var rng := RandomNumberGenerator.new()
var wings := 0.0
var span := 0.0
var sky := 0.0
var sites := []
var current := 0
var taken: Array[int] = []   # which perch each of the flock holds or makes for (shared by them all)
var place := 0               # this one's place in it
var mates: Array[Node3D] = []   # the flock itself (shared too)
var age := 0.0
var air := 0.0
var stroke := 0.0
var _speed := 0.0
var _guide_pos := Vector3.ZERO
var _guide_basis := Basis.IDENTITY
var _guide_state := 0
var _guide_spot := []
var _approach := 0.0
var _leg := 0
const CRUISE := 0
const DESCEND := 1
const PERCHED := 2
const CLIMB := 3
var _stems := {}
var _clocks: Array[ShaderMaterial] = []
var _turn := Vector4.ZERO
var _startled := false
# (24.12, the user: butterflies hung in a column over the stone and never came down.) Without a perch it circles the find
# and asks for one again after `_seek` seconds; `_held` - how long it has hung over its perch, the shaft not free
var _seek := 0.0
var _held := 0.0

func setup(root: Node3D, sd: int, width: float, tips: Array, obstacles: Array) -> void:
    rng.seed = sd ^ 0x7db39a71
    span = width
    var kind: String = TYPES[posmod(sd,TYPES.size())]
    var style: Dictionary = _style(kind)
    wings = span*0.105*style.span
    var survey := Survey.new()
    var geometry: Array = root.get_meta("life_geometry",[])
    if not geometry.is_empty():
        if root.has_meta("life_beads"):
            obstacles.append_array(root.get_meta("life_beads"))
            root.remove_meta("life_beads")
        var skull := root.has_meta("skull_genes")
        sites=survey.perches(geometry,span,wings,tips,obstacles,skull)
        if geometry.size()>1 and (sites.is_empty() or sites[0][2]=="crystal"):
            # A compact find may only admit a smaller butterfly.
            var small := wings*(0.62 if skull else 0.78)
            var retry := Survey.new().perches(geometry,span,small,tips,obstacles,skull)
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
    taken=[0]
    mates=[self]
    _launch(root,sd,kind,style)

static func _style(kind: String) -> Dictionary:
    loading.lock()
    if not models.has(kind): models[kind]=load(SpecButterfly.DIR+SpecButterfly.MODELS[kind].file)   # (a rare one: when first met)
    if models.get(kind) is String:
        models[kind]=ResourceLoader.load_threaded_get(models[kind])
    loading.unlock()
    return SpecButterfly.KINDS[kind]

# Another of the flock, over the perches surveyed for the first: no larger than it, on a level plane of its own, to a
# perch none of the others holds.
func follow(root: Node3D, sd: int, lead: Node3D, kind: String) -> void:
    taken=lead.taken
    mates=lead.mates
    place=taken.size()
    sites=lead.sites
    wings=lead.wings
    var seat := _free(0)     # (none left for it: it flies till one of the others gives up its own, _seek)
    rng.seed = sd ^ 0x7db39a71 ^ (place*0x1f35b)
    span = lead.span
    _stems=lead._stems.duplicate()
    var style := _style(kind)
    wings = minf(lead.wings,span*0.105*style.span)*rng.randf_range(0.86,0.97)
    sky = lead.sky+1.05*lead.wings*place
    current=maxi(0,seat)
    taken.append(current if seat>=0 else -1)
    mates.append(self)
    _launch(root,sd+place*101,kind,style)

# The next perch from `from` on that is well apart from the others': seen from above, by their shafts. Two perches one over
# the other on a tall stone share a shaft, and their two butterflies waited for each other for good.
func _free(from: int) -> int:
    for i in sites.size():
        var at := (from+i)%sites.size()
        var clear := true
        for k in taken.size():
            if k!=place and taken[k]>=0 and Vector2(gate(at).x-gate(taken[k]).x,gate(at).z-gate(taken[k]).z).length()<1.5*wings: clear=false
        if clear: return at
    return -1

# Nobody of the flock over this perch: the way down or up its shaft crosses the others' planes.
func _open(i: int) -> bool:
    var g := gate(i)
    for m in mates:
        if m!=self and Vector2(m.fly.pos.x-g.x,m.fly.pos.z-g.z).length()<1.25*wings: return false
    return true

func _launch(root: Node3D, sd: int, kind: String, style: Dictionary) -> void:
    fly=SpecButterfly.put_model(self,Rng32.new(sd*7+3),kind,style.style,wings,true,Vector3.UP*sky,Vector3.UP,sites)
    fly.set_meta("our_life",true)
    fly.set_process(false)
    fly.looked=true
    fly.top_n=root
    fly.pos=fly.position
    fly.perch=sites
    set_meta("gene","fly_"+kind)
    set_meta("our_life",true)
    # Fly navigates in its own units, on a level plane above the find.
    # The only target is the entrance of the next certified corridor.
    _guide_pos=Vector3(rng.randf_range(-0.52,0.52),0.38,0.52)
    if place>0:
        # Each starts on its own side, and leaves the card's framing of the stone as it was with one.
        _guide_pos=_guide_pos.rotated(Vector3.UP,place*2.1)
        for part in fly.find_children("*","MeshInstance3D",true,false): part.set_meta("astra_no_frame",true)
    _guide_state=fly.FLY
    # What it circles in its own units: the find's middle part. Without it every round led to one point over the centre.
    fly.box=AABB(Vector3(-0.55,0.0,-0.55),Vector3(1.1,0.9,1.1))
    stroke=0.5
    _target()

func _ready() -> void:
    fly.set_process(false)
    fly.ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
    update_pose(0.0)

func _target() -> void:
    if sites.is_empty() or taken[place]<0:
        fly.perch=[]
        _seek=rng.randf_range(2.5,5.0)
        return
    var goal := gate(current)/(span*0.55)
    goal.y=0.0
    fly.perch=[[goal,Vector3.UP,"rock"]]

# Down from its perch: on to another, or, when one of the flock has none, it leaves its own to it for a while.
func _move_on() -> void:
    var waits := false
    for k in taken.size():
        if k!=place and taken[k]<0: waits=true
    _take(-1 if waits else _free((current+1)%sites.size()))

func _take(i: int) -> void:
    taken[place]=i
    if i>=0: current=i
    _target()

# Its pilot back in the air, the place it held among the flock's given up with it.
func _lift_off(wait: float) -> void:
    if _guide_state in [fly.SIT,fly.LAND] and not _guide_spot.is_empty(): fly._claim(_guide_spot[0],false)
    _guide_state=fly.FLY
    fly.timer=wait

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

# Let the original controller choose its waypoints, impulses, glides,
# heading and rest time. Keep its local integrator separate from the
# rendered position so a moving flower never feeds back into the flight.
func _advance(dt: float) -> void:
    fly.pos=_guide_pos
    fly.position=_guide_pos
    fly.basis=_guide_basis
    fly.spot=_guide_spot
    fly.state=_guide_state
    fly._process(dt)
    _guide_pos=fly.pos
    _guide_basis=fly.basis
    _guide_spot=fly.spot
    _guide_state=fly.state

func _navigate(dt: float) -> Vector3:
    if _leg==PERCHED:
        if _startled:
            if _guide_state!=fly.FLY: _lift_off(rng.randf_range(2.0,4.0))
        elif dt>0.0 and _guide_state!=fly.FLY:   # (ready to go but the shaft is taken: its pilot waits here too, not flies off alone)
            _advance(dt)
        if _guide_state==fly.SIT or not _open(current): return shaft(current,0.0)
        _leg=CLIMB
        _approach=0.0
    if _leg==CLIMB:
        _approach=minf(1.0,_approach+dt/(0.34 if _startled else 0.79))
        var at := shaft(current,_approach)
        if _approach>=1.0:
            _leg=CRUISE
            _startled=false
            _move_on()
        return at
    if _leg==DESCEND:
        _approach=maxf(0.0,_approach-dt/0.93)
        if _approach==0.0: _leg=PERCHED
        return shaft(current,_approach)
    if not sites.is_empty() and taken[place]<0:
        _seek-=dt
        if _seek<=0.0: _take(_free(rng.randi_range(0,sites.size()-1)))
    var prev := _guide_pos
    if dt>0.0:
        _advance(dt)
        var speed := (_guide_pos.y-prev.y)/dt
        var push := (speed-_speed)/dt
        _speed=speed
        # The card samples the skinned clip manually. Drive its downstroke
        # from the real upward impulse and let the wings open on a glide.
        var opening := 0.5+0.5*tanh(push*0.18)
        stroke=lerpf(stroke,opening,1.0-exp(-dt*float(fly.st.hz)*6.5))
    if _guide_state==fly.SIT and not sites.is_empty():
        if not _open(current):
            var here := gate(current)
            _held+=dt
            if _held>0.8:
                # Somebody is in the shaft: another round, not a wait over it.
                _held=0.0
                _lift_off(rng.randf_range(1.0,2.5))
                _take(_free((current+1)%sites.size()))
            return here
        _held=0.0
        _leg=DESCEND
        _approach=1.0
        return gate(current)
    var at := _guide_pos*span*0.55
    var rise := maxf(0.0,_guide_pos.y)*span*0.16
    if mates.size()>1: rise=0.30*wings*tanh(rise/(0.30*wings))   # (it keeps below the next one's plane)
    at.y=sky+rise
    return at

func update_pose(dt: float) -> void:
    age+=dt
    for mat in _clocks: mat.set_shader_parameter(&"perch_time",age)
    var at := _navigate(dt)
    var normal := Vector3.UP
    var room := wings
    fly.state=fly.FLY
    if not sites.is_empty():
        fly.spot=sites[current]
        if _leg!=CRUISE:
            normal=fly.spot[1]
            room=(at-(fly.spot[0] as Vector3)).dot(normal)
            fly.state=fly.SIT if _leg==PERCHED else (fly.LAND if _leg==DESCEND else fly.OFF)
    air=smoothstep(0.85,1.14,room/wings)
    air=maxf(air,smoothstep(0.85,0.90,(at.y-sky)/wings+0.91))
    var beat := TAU*age*float(fly.st.hz)+fly.phase
    # Align to the face over the full approach instead of projecting
    # a turning heading onto a steep plane in the last few frames.
    var blend := 1.0
    fly.basis=_guide_basis
    if _leg!=CRUISE:
        var bearing := 1.24 if fly.spot[0].x<0.0 else -1.24
        var nose := Vector3(sin(bearing),0,cos(bearing))
        var seated := Basis(Quaternion(Vector3.UP,normal))*Basis(nose,Vector3.UP,nose.cross(Vector3.UP))
        blend=smoothstep(0.38,1.0,_approach)
        fly.basis=seated.slerp(_guide_basis,blend)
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
    var sweep := lerpf(0.5-0.5*cos(beat),stroke,blend)
    var phase := 0.0
    if fly.anim.has("sit"):
        if air<0.01:
            clip="sit"
            phase=fposmod(age/(6.0 if fly.kind=="monarch" else fly.ap.get_animation(fly.anim.sit).length),1.0)
        else:
            phase=fposmod(STROKE[fly.kind][0]+sweep*STROKE[fly.kind][1],1.0)
            fly.get_child(0).position.y-=float(LIFT.get(fly.kind,0.0))*wings
    else:
        var spread := 0.086+0.065*sin(age*3.25) if idle else 0.14*cos(beat)
        var center: float = STROKE.get(fly.kind,[0.33,0.432])[0]
        # Sweep from the raised pose to the bottom of the same stroke
        # and back, shortening it smoothly near the supporting plane.
        phase=fposmod(center+lerpf(spread,STROKE.get(fly.kind,[0.33,0.432])[1]*sweep,air),1.0)
    var anim: String = fly.anim[clip]
    if fly.ap.current_animation!=anim: fly.ap.play(anim,0.0)
    fly.ap.seek(phase*fly.ap.get_animation(anim).length,true)
