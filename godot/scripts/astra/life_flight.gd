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
# (24.12, owner) area - the mine of the find's mineral: only what flies there (Nature); -1 - any, as before.
static func flock(sd: int, area := -1) -> Array[String]:
    var out: Array[String] = [TYPES[posmod(sd,TYPES.size())] if area<0 else Nature.fly(area,sd)]
    var rng_v := RandomNumberGenerator.new()
    rng_v.seed = sd ^ 0x3c6ef1b7
    var roll := rng_v.randf()
    var count := 1 if roll<0.30 else (2 if roll<0.70 else 3)
    var same := rng_v.randf()<0.62 and out[0]!="monarch"
    for k in count-1:
        if area>=0: out.append(out[0] if same else Nature.fly(area,sd,k+1))
        else: out.append(out[0] if same else TYPES[rng_v.randi_range(1,TYPES.size()-1)])
    if area<0 and count>1 and rng_v.randf()<RARE_P: out[-1] = RARE[rng_v.randi_range(0,RARE.size()-1)]
    return out

static var models := {}
static var loading := Mutex.new()

static func prepare() -> void:
    loading.lock()
    for kind: String in Nature.FLIES[0]+Nature.FLIES[1]:   # (the mines that have her stones; another when first met)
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
var _slow := 0.0      # the pilot's height without its bounce
var _s := 0.0         # in the shaft: how high over the perch it is
var _vs := 0.0        # its speed there, and the same without the bounce
var _vm := 0.0
var _off := Vector3.ZERO   # what it was beside the shaft as it came to it
var _hover := 0.0
var _touch := 0.0     # seconds since its feet came down
# (25.12, the user: it twitches as it lands) The height it is shown at on the way down: far up its own, bounce and all; the nearer
# the rock the less of the bounce, which over the spot was only a shake. And the last of the way, braked evenly to a stop.
var _calm := 0.0
var _high := 0.0
var _off_k := 1.0
var _set_s := 0.0     # how high it was as it began to settle, and how long that takes
var _set_t := 0.0
var _since := 0.0     # seconds in the shaft
var _shown := Quaternion.IDENTITY   # how it is turned on the screen: never faster than it could turn
var _turned := false
var _low := false     # (the monarch) so near the rock that its stroke is held short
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
    var kind: String = flock(sd,int(root.get_meta("life_mine",-1)))[0]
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
        if _mine(at): return at
    return -1

func _mine(at: int) -> bool:
    for k in taken.size():
        if k!=place and taken[k]>=0 and Vector2(gate(at).x-gate(taken[k]).x,gate(at).z-gate(taken[k]).z).length()<1.5*wings: return false
    return true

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
    # Fly navigates on a level plane above the find, at its own true speed.
    # The only target is the entrance of the next certified corridor.
    var k := span*0.55
    _guide_pos=Vector3(rng.randf_range(-0.52,0.52),0.38,0.52)*k
    _slow=_guide_pos.y
    if place>0:
        # Each starts on its own side, and leaves the card's framing of the stone as it was with one.
        _guide_pos=_guide_pos.rotated(Vector3.UP,place*2.1)
        for part in fly.find_children("*","MeshInstance3D",true,false): part.set_meta("astra_no_frame",true)
    _guide_state=fly.FLY
    # What it circles in its own units: the find's middle part. Without it every round led to one point over the centre.
    fly.box=AABB(Vector3(-0.55,0.0,-0.55)*k,Vector3(1.1,0.9,1.1)*k)
    _target()

func _ready() -> void:
    fly.set_process(false)
    fly.ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
    # its kind's own beat: how long, how hard, how readily it sails
    fly._m_init()
    _guide_basis=fly._m_basis()
    update_pose(0.0)

func _goal(i: int) -> Array:
    var g := gate(i)
    return [Vector3(g.x,0.0,g.z),Vector3.UP,"rock"]

# It wanders between the perches, keeping off the ones the others hold, and comes down only to its own (_advance).
func _target() -> void:
    fly.lands=not sites.is_empty() and taken[place]>=0
    fly.perch=range(sites.size()).filter(_mine).map(_goal) if fly.lands else []
    if not fly.lands: _seek=rng.randf_range(2.5,5.0)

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
    fly.state=fly.FLY
    fly.timer=wait
    fly.land_key=Vector3.INF
    fly._m_next()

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
    _air_clip()
    fly._process(dt)
    if fly.state==fly.LAND and _guide_state==fly.FLY:
        # time to come down: to the perch that is its own among the flock's
        fly._claim(fly.spot[0],false)
        fly.spot=_goal(current)
        fly._claim(fly.spot[0],true)
        fly.way=fly.spot[0]+Vector3.UP*fly.size*1.1
    _guide_pos=fly.pos
    _guide_basis=fly.basis
    _guide_spot=fly.spot
    _guide_state=fly.state

func _air_clip() -> void:
    if _leg!=PERCHED and fly.ap.current_animation!=String(fly.anim.fly):
        fly.ap.play(fly.anim.fly,0.0)
        fly._playing="fly"

# (24.12, the user: the old flight, its rhythm, all of it.) Up and down a shaft it goes as it flies: gravity all the time,
# a push on every downstroke, each beat as hard as it takes to rise or sink at `want` - the same wings, the same bounce.
func _beat_step(dt: float, want: float) -> void:
    _air_clip()
    fly.want_glide=false
    if fly.wing==3:
        fly.wing=4
        fly.wph=0.0
    var n := ceili(dt/0.008)
    var g: float = fly.grav*fly.size
    for k in n:
        var h := dt/n
        fly._m_wings(h)
        if fly.beat: fly.stroke=clampf(1.0+0.8*(want-_vm)/(g*fly.beat_t),0.35,1.8)*rng.randf_range(0.93,1.07)
        _vs+=(-g+(2.2*g*fly.stroke if fly.lift>0.0 else 0.0)-_vs*1.5)*h
        _vm=lerpf(_vm,_vs,1.0-exp(-h/0.16))
        _s+=_vs*h
    # nose up as it hangs
    fly.mpitch=lerpf(fly.mpitch,0.3,minf(1.0,dt*6.0))
    fly.mroll=lerpf(fly.mroll,0.0,minf(1.0,dt*8.0))
    fly.state=fly.FLY
    _guide_basis=Basis(_guide_basis.get_rotation_quaternion().slerp(fly._m_basis().get_rotation_quaternion(),1.0-exp(-dt*11.0)))

# Where in the shaft it is so high over its perch.
func _at_height(i: int, h: float) -> float:
    var foot := shaft(i,0.0).y
    var a := 0.0
    var b := 1.0
    for k in 14:
        var m := (a+b)*0.5
        if shaft(i,m).y-foot<h: a=m
        else: b=m
    return b if h>0.0 else 0.0

func _navigate(dt: float) -> Vector3:
    if _leg==PERCHED:
        _touch+=dt
        if _startled:
            if _guide_state!=fly.FLY: _lift_off(rng.randf_range(2.0,4.0))
        elif dt>0.0 and _guide_state!=fly.FLY:   # (ready to go but the shaft is taken: its pilot waits here too, not flies off alone)
            _advance(dt)
        if _guide_state==fly.SIT or not _open(current): return shaft(current,0.0)
        # It jumps off on a hard beat.
        _guide_state=fly.FLY
        _leg=CLIMB
        _s=0.0
        _vs=5.0*fly.size
        _vm=_vs
        fly.wing=0
        fly.wph=0.0
        fly.ct=0.0
        fly.stroke=1.5
        fly.beats_left=3
    var top := gate(current).y-shaft(current,0.0).y if not sites.is_empty() else 0.0
    if _leg==CLIMB:
        _beat_step(dt,maxf(5.0*fly.size,top/(0.42 if _startled else 1.25)))
        _s=maxf(_s,0.0)
        _approach=_at_height(current,_s)
        if _s>=top:
            _leg=CRUISE
            _startled=false
            fly.vel=Vector3.UP*_vs
            _guide_pos=_goal(current)[0]+Vector3.UP*0.01
            _slow=_guide_pos.y
            _move_on()
            fly.pos=_guide_pos
            fly._m_next()
            return _cruise()
        return shaft(current,_approach)
    if _leg==DESCEND:
        _hover-=dt
        _since+=dt
        _off*=exp(-dt*5.5*smoothstep(0.0,0.35,_since))
        if _set_t<=0.0:
            # It hangs over the spot a moment, then comes down to it, slower and slower.
            var down := clampf(_s/fly.size*1.9,1.0,maxf(3.4,top/fly.size/1.9))*fly.size
            _beat_step(dt,0.0 if _hover>0.0 else -down)
            _s=maxf(_s,0.0)
            _touch=0.0
            _calm=lerpf(_calm,_s,1.0-exp(-dt/0.15))
            var was := _high
            _high=_calm+(_s-_calm)*smoothstep(1.2,5.0,_calm/fly.size)
            if _high<=0.42*fly.size and dt>0.0:
                _set_s=_high
                _set_t=clampf(2.0*_high/maxf((was-_high)/dt,0.01),0.35,0.75)
        else:
            _touch+=dt
            var left := 1.0-clampf(_touch/_set_t,0.0,1.0)
            _high=_set_s*left*left
            _s=_high
            if left<=0.0:
                _set_t=0.0
                _leg=PERCHED
                _touch=0.0
                _guide_state=fly.SIT
                fly.state=fly.SIT
                fly.land_key=Vector3.INF
                fly.vel=Vector3.ZERO
                fly.timer=fly._rnd(fly.st.sit)
                fly.sun=0.0
                fly.sun_to=0.0
                fly.sun_t=0.9+rng.randf()
        _approach=_at_height(current,_high) if _leg==DESCEND else 0.0
        return shaft(current,_approach)+Vector3.UP*maxf(0.0,_high-top)+_off*minf(1.0,smoothstep(0.35,0.9,_approach)/_off_k)
    if not sites.is_empty() and taken[place]<0:
        _seek-=dt
        if _seek<=0.0: _take(_free(rng.randi_range(0,sites.size()-1)))
    if dt>0.0:
        _advance(dt)
        _slow=lerpf(_slow,_guide_pos.y,1.0-exp(-dt/0.6))
    var at := _cruise()
    if not sites.is_empty() and _guide_state==fly.LAND:
        var g := gate(current)
        if Vector2(at.x-g.x,at.z-g.z).length()<0.55*fly.size or fly.stage==2:
            if not _open(current):
                # Somebody is in the shaft: it hangs there a moment, then makes another round.
                _held+=dt
                fly.stage=0
                fly.retarget=6.0
                fly.way=fly.spot[0]+Vector3.UP*fly.size*1.1
                if _held<1.4: return at
                _held=0.0
                _lift_off(rng.randf_range(1.0,2.5))
                _take(_free((current+1)%sites.size()))
                return at
            _leg=DESCEND
            _held=0.0
            _s=top+at.y-g.y
            _calm=_s
            _high=_s
            _set_t=0.0
            _since=0.0
            _vs=fly.vel.y
            _vm=0.0
            _hover=rng.randf_range(0.25,0.6)
            # (over a perch high on the stone the shaft is short and it joins it part of the way down: from where it is, not a hop)
            _approach=_at_height(current,_s)
            _off=at-shaft(current,_approach)
            _off.y=0.0
            _off_k=maxf(0.25,smoothstep(0.35,0.9,_approach))
    return at

# Its place in the air: the pilot's own, its slow rises flattened to keep it by the find, its bounce whole.
func _cruise() -> Vector3:
    var rise := maxf(0.0,_slow)*0.29
    if mates.size()>1: rise=0.30*wings*tanh(rise/(0.30*wings))   # (it keeps below the next one's plane)
    var bounce := _guide_pos.y-_slow
    var room := 0.42*wings+rise
    if bounce<0.0: bounce=-room*tanh(-bounce/room)
    return Vector3(_guide_pos.x,sky+rise+bounce,_guide_pos.z)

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
    # (Turned half round from its seat, the way between the two swung from one side to the other within a frame, up to 130
    # degrees.) On the screen it turns there no faster than a butterfly does, and eases into the pose.
    var aim := fly.basis.get_rotation_quaternion()
    if _turned and dt>0.0:
        var gap := _shown.angle_to(aim)
        var go := gap*(1.0-exp(-dt*11.0)) if _leg!=CRUISE else gap
        go=minf(go,dt*(6.5 if _leg!=CRUISE else 13.0))
        if gap>0.0001: aim=_shown.slerp(aim,clampf(go/gap,0.0,1.0))
    _shown=aim.normalized()
    _turned=true
    fly.basis=Basis(_shown)
    # Put the lowest foot on the chosen interior point, even when the
    # model origin is behind its legs. Recenter before the first full beat.
    var settle := 1.0-smoothstep(0.14,0.42,room/wings)
    if settle>0.0 and not _clocks.is_empty() and _stems.has(fly.spot[0]):
        at+=_perch_offset(fly.spot[0])*settle
    fly.pos=at
    fly.position=at
    fly.get_child(0).position=-TOES[fly.kind]*wings*settle
    var sits: bool = fly.anim.has("sit")
    var ap: AnimationPlayer = fly.ap
    if _leg==PERCHED and sits:
        var nm: String = fly.anim.sit
        if ap.current_animation!=nm: ap.play(nm,0.0)
        ap.seek(fposmod(age/(6.0 if fly.kind=="monarch" else ap.get_animation(nm).length),1.0)*ap.get_animation(nm).length,true)
        return
    _air_clip()
    # close over the rock its wings stay up, clear of it, but go on quivering till the feet are down
    var near := air
    if _leg==DESCEND or _leg==CLIMB: near=maxf(air,0.2*smoothstep(0.02,0.4,(_high if _leg==DESCEND else _s)/fly.size))
    if fly.full:
        # The monarch's clip is its own beat, whole; near the rock the same beat, but short of it.
        if fly.beat or air<0.5: _low=air<0.99
        var ct: float = fly.ct
        if _low: ct=(0.5-0.5*cos(TAU*fposmod(ct if ct<0.42 else ct-0.42,0.11)/0.11))*0.215*near*ap.get_animation(fly.anim.fly).length
        ap.seek(ct,true)
    else:
        if ap.current_animation!=String(fly.anim.fly):
            ap.play(fly.anim.fly,0.0)
        var up: float = fly.st.up
        var a: float = lerpf(up,fly.pose_a,near)
        if sits: fly.get_child(0).position.y-=float(LIFT.get(fly.kind,0.0))*wings
        elif _leg==PERCHED:
            # Two soft dying flicks as it settles, then as it sits: closed, now and then opened to the sun, a slow clap.
            var f := clampf(_touch/0.8,0.0,1.0)
            a=lerpf(up,fly.pose_a,smoothstep(0.0,1.0,clampf((_touch-0.5)*2.0,0.0,1.0)))-pow(sin(_touch*9.0),2.0)*0.34*(1.0-f)*(1.0-f)
        fly.stage=0
        fly.pose_a=a
        fly._m_pose()
