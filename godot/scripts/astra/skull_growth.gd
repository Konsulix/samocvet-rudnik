## Crystal beds are brushes over the actual scan. A brush paints the replacement
## front into the bone and scatters small points on the same patch of vertices.
extends RefCounted

const Scan := preload("res://scripts/astra/skull_scan.gd")
const Point := preload("res://scripts/astra/amethyst2_point.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Amethyst := preload("res://scripts/astra/amethyst2.gd")
const Mineral := preload("res://scripts/astra/skull_mineral.gd")
const Site := Mineral.Site
const FIRE := ["sulphur","aragonite","obsidian","fulgurite","olivine","realgar","hematite","hauyne"]
const BUILDERS := {
    "celestine":"res://scripts/astra/skull_celestine.gd",
    "trilobite":"res://scripts/astra/skull_trilobite.gd",
    "ammonite":"res://scripts/astra/skull_ammonite.gd",
    "wood":"res://scripts/astra/skull_wood.gd",
    "amber":"res://scripts/astra/skull_amber.gd",
    "opal":"res://scripts/astra/skull_opal.gd",
    "selenite":"res://scripts/astra/skull_selenite.gd",
    "rhodochrosite":"res://scripts/astra/skull_rhodochrosite.gd",
    "fern":"res://scripts/astra/skull_fern.gd",
    "agate":"res://scripts/astra/skull_agate.gd",
    "sphalerite":"res://scripts/astra/skull_sphalerite.gd",
    "galena":"res://scripts/astra/skull_galena.gd",
    "barite":"res://scripts/astra/skull_barite.gd",
    "siderite":"res://scripts/astra/skull_siderite.gd",
    "nativecu":"res://scripts/astra/skull_nativecu.gd",
    "chrysocolla":"res://scripts/astra/skull_chrysocolla.gd",
    "malachite":"res://scripts/astra/skull_malachite.gd",
    "emerald":"res://scripts/astra/skull_emerald.gd",
    "aquamarine":"res://scripts/astra/skull_aquamarine.gd",
    "cuprite":"res://scripts/astra/skull_cuprite.gd",
    "azurite":"res://scripts/astra/skull_azurite.gd",
    "hauyne":"res://scripts/astra/skull_hauyne.gd",
    "hematite":"res://scripts/astra/skull_hematite.gd",
    "realgar":"res://scripts/astra/skull_realgar.gd",
    "olivine":"res://scripts/astra/skull_olivine.gd",
    "fulgurite":"res://scripts/astra/skull_fulgurite.gd",
    "obsidian":"res://scripts/astra/skull_obsidian.gd",
    "aragonite":"res://scripts/astra/skull_aragonite.gd",
    "sulphur":"res://scripts/astra/skull_sulphur.gd",
    "pyrite":"res://scripts/astra/skull_pyrite.gd",
    "calcite":"res://scripts/astra/skull_calcite.gd",
    "alexandrite":"res://scripts/astra/skull_alexandrite.gd",
    "gold":"res://scripts/astra/skull_gold.gd",
    "garnet":"res://scripts/astra/skull_garnet.gd",
    "fluorite":"res://scripts/astra/skull_fluorite.gd",
    "smoky":"res://scripts/astra/skull_smoky.gd",
    "quartz":"res://scripts/astra/skull_quartz.gd",
}
const VIEW := Vector3(0,0.22,1)
var quartz_volume: float
const Rock := preload("res://scripts/astra/skull_rock.gd")
var rock: Rock
var rock_volume := 0.0
# Crown centres and lateral spreads in each scan's native frame.
const BROW := {
    "":[0.64,0.105,0.31], "wolf":[0.37,-0.23,0.23], "raven":[0.25,-0.45,0.17],
    "triceratops":[0.29,-0.58,0.39], "deer":[0.63,0.08,0.235],
    "bear":[0.39,-0.32,0.31], "fox":[0.34,-0.32,0.23], "alligator":[0.18,-0.47,0.24],
    "trex":[0.52,-0.29,0.33], "spoonbill":[-0.034,-0.56,0.105],
    "hornbill":[0.26,-0.36,0.13], "horse":[0.39,-0.40,0.18], "lion":[0.30,-0.22,0.32]
}

var crust := {}
var parts: Dictionary
var lm: Dictionary
var g: Dictionary
var seed_v: int
var rng := RandomNumberGenerator.new()
var wear := RandomNumberGenerator.new()
var hand: float
var basis: Basis
var marks: Dictionary
var crest: Site   # (22.12) another high crystal of a crown: the King's callout ends on it, the mineral's on lead.form
var lead := {}
var fault: Vector3
var sources := PackedVector3Array()
var pool: Array[Site] = []
var region := "vault"
var size_k: float
var crown: Vector3
var width: float
var between_horns := false

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func grow(sd: int, traits: Dictionary, scan: Dictionary, side: float, pose: Basis, root: Node3D, pins: Dictionary) -> void:
    seed_v = sd
    g = traits
    parts = scan.parts
    lm = scan.lm
    hand = side
    basis = pose
    marks = pins
    rng.seed = sd ^ 0x475f630
    wear.seed = sd ^ 0x9718
    for key: String in parts:
        var patch := PackedFloat32Array()
        patch.resize(parts[key].verts.size())
        crust[key] = patch
    var b: Array = BROW.get(g.beast,[0.58,-0.08,0.24])
    # These two mounts have the broad horn socket *above* the old brush.
    # The Fire Horizon grows on the exposed ridge, clear of the socket.
    between_horns = g.mineral in FIRE and g.beast in ["ram","longhorn"]
    if between_horns:
        b = [0.705,-0.077,0.128] if g.beast=="ram" else [0.785,0.027,0.214]
    width = b[2]
    crown = Vector3(0,b[0],b[1])
    size_k = _f(0.90,1.15)
    if g.beast in ["raven","hornbill","spoonbill"]: size_k *= 0.76
    if g.maw: size_k *= 0.74
    if g.beast in ["ram","mouflon","longhorn","musk_ox"]: size_k *= 0.81
    if g.skin=="feathers": size_k *= 0.80
    match g.form:
        "plume": _plume()
        "seam": _seam()
        "twins": _twins()
        "halo": _halo()
    if g.get("violet_scar",false) or g.mineral=="gold": _scar()
    if g.mineral=="garnet": _studs()
    if g.get("iceland_spar",false) or g.get("sun",false):
        region = "sun" if g.mineral=="pyrite" else "spar"
        var scan_plate: Scan = parts.cranium
        var i := _plate()
        var r := (0.18 if region=="sun" else 0.145)*size_k
        if g.beast=="wolf" and region=="sun": r *= 0.84
        lead.rare = _brush("cranium",scan_plate.verts[i],scan_plate.normals[i],r,r,6,0.62 if region=="sun" else 0.37)
    region = "bill"
    if g.beast=="spoonbill": _paddle()
    if g.beast in ["raven","hornbill"]: _bill()
    if g.beast=="triceratops":
        # The edge of the shield is thin. Carry a tapering mineralised
        # split in from its rim across the broad face of the frill.
        for j in 8:
            var t := j/7.0
            var p := Vector3(hand*(0.30-0.09*t+_f(-0.02,0.02)),0.08-0.16*t,-0.62+0.38*t)
            var r := lerpf(0.047,0.009,t)*_f(0.75,1.21)
            _brush("cranium",p,Vector3(hand,0.81,-0.64),r,r*_f(1.38,2.52),6,0.77)
    if g.get("twin_lenses",false): _lenses()
    elif g.iris: _sockets()
    if g.maw: _mouth()
    if g.crystal_teeth: _teeth()
    if parts.has("horns"): _antlers()
    if g.skin=="geode": _lining()
    if g.beast!="" and g.beast!="spoonbill": _apron()
    _fringe()
    # Water finds a route over the brow. Follow the actual scan after the
    # sockets, horns and teeth have been placed on their original stream.
    if g.mineral=="chrysocolla" and g.skin!="feathers":
        var saved := rng.state
        _scar()
        rng.state=saved
    if g.show=="rock":
        rock = Rock.new()
        rock.make(self)
    _break_beds()
    if g.mineral=="amethyst2":
        _glass(root)
    else:
        var builder: Mineral = (load(BUILDERS[g.mineral]) as GDScript).new()
        quartz_volume = builder.grow(root,sd,g,lead,pool)
        for key: String in lead:
            var site: Site = lead[key]
            marks[key] = [site.hit]
        if crest and not crest.hit.is_empty(): marks.crest = [crest.hit]

func _nearest(key: String, aim: Vector3, normal: Vector3) -> int:
    var part: Scan = parts[key]
    var best := INF
    var index := 0
    for i in part.verts.size():
        var d := part.verts[i].distance_squared_to(aim)
        if d > best: continue
        d += 0.006*maxf(0,1.0-part.normals[i].dot(normal))
        if d < best:
            best = d
            index = i
    return index

func _point(p: Vector3, axis: Vector3, radius: float, length: float) -> Site:
    var r := radius
    var dir := basis*(axis.normalized() if axis.length_squared()>0.00001 else Vector3.UP)
    var gem := Site.new(basis*p,dir,r,length,_f(-PI,PI),region)
    if g.mineral=="amethyst2":
        gem.violet = Point.new(gem.p-dir*r*0.86,dir,r,length+r*0.86,gem.spin,0.17,wear)
    sources.append(p)
    pool.append(gem)
    return gem

func _brush(key: String, aim: Vector3, axis: Vector3, r: float, length: float, count: int, spread := 1.0) -> Site:
    var part: Scan = parts[key]
    var dir := axis.normalized()
    if between_horns:
        if region=="vault":
            var ram: bool = g.beast=="ram"
            aim.y=maxf(aim.y,crown.y-0.054)
            if ram: aim.x=clampf(aim.x,-0.133,0.133)
            dir=Vector3(dir.x*(0.39 if ram else 0.90),dir.y+0.12,dir.z*0.68+0.36).normalized()
            length*=1.33 if ram else 1.13
            spread*=0.83
        elif region=="eye": spread*=0.47 if g.beast=="longhorn" else 0.79
    var idx := _nearest(key,aim,dir)
    var p := part.verts[idx]
    var gem := _point(p,dir,r,length)
    gem.main = true
    var bed: PackedFloat32Array = crust[key]
    var radius := maxf(0.05,2.25*r*spread)
    if g.mineral=="garnet": radius = maxf(0.024,r*1.52*spread)
    var sites := PackedInt32Array()
    for i in part.verts.size():
        var d := p.distance_squared_to(part.verts[i])
        if d > 4.84*radius*radius: continue
        var k := sqrt(d)/radius
        bed[i] = maxf(bed[i],1.0-0.73*smoothstep(0.28,1.46,k)-0.27*smoothstep(1.0,2.2,k))
        if k > 0.26 and k < 1.07 and part.normals[i].dot(dir)>-0.18:
            if g.skin=="feathers" and not g.iris and _in_orbit(part.verts[i]): continue
            sites.append(i)
    for i in mini(count,sites.size()):
        var pick := rng.randi_range(i,sites.size()-1)
        var j := sites[pick]
        sites[pick] = sites[i]
        var off := part.verts[j]-p
        var outward := off.normalized()
        var strength := 1.15-0.60*off.length()/radius
        var small := r*_f(0.105,0.33)*strength
        if i < 4: small = r*_f(0.36,0.61)
        var tilt := dir + outward*_f(0.28,0.96)+part.normals[j]*0.55
        _point(part.verts[j],tilt,small,small*_f(1.45,3.54))
    return gem

# Trace the near side of the braincase. Reproject each successive break
# onto the scan, so the vein can curve around the brow or over the frill.
func _scar() -> void:
    region = "scar"
    var view := (basis.transposed()*VIEW).normalized()
    var start := crown + Vector3(hand*width*0.42,0,-0.05)
    var end := crown + Vector3(hand*width*1.17,-0.29,0.29)
    if g.beast=="": end = Vector3(hand*0.36,0.18,0.42)
    if lm.get("mount",false): end = crown+Vector3(hand*0.12,-0.44,0.28)
    if g.beast in ["spoonbill","raven","hornbill"]: end = crown+Vector3(hand*0.17,-0.16,-0.08)
    if g.beast=="triceratops": end = Vector3(hand*0.36,-0.08,-0.39)
    var scan: Scan = parts.cranium
    for j in 12:
        var t := j/11.0
        var q := start.lerp(end,t)+view*(0.11*sin(t*PI))
        q.x += 0.034*sin(10*t)
        var i := _nearest("cranium",q,view)
        var dir := (scan.normals[i]+view*0.57+Vector3.UP*(1.0-t)).normalized()
        var r := size_k*(0.026+0.048*exp(-48*(t-0.64)*(t-0.64)))*_f(0.82,1.18)
        var site := _brush("cranium",scan.verts[i],dir,r,r*_f(1.47,2.38),7,0.78)
        if j==7 and g.mineral=="amethyst2": lead.rare = site

# The exposed plate of bone below the crown. Work in the scan frame,
# including mounted skulls, whose snout points down.
func _plate() -> int:
    var view := (basis.transposed()*VIEW).normalized()
    var aim := crown+Vector3(hand*width*0.49,-0.15,0.28)
    if g.beast=="": aim = Vector3(hand*0.063,0.33,0.455)
    if g.beast=="wolf": aim = Vector3(hand*0.086,0.15,0.223)
    if g.beast in ["spoonbill","raven","hornbill"]: aim = crown+Vector3(hand*0.14,-0.058,-0.05)
    if lm.get("mount",false): aim = crown+Vector3(hand*0.085,-0.38,0.23)
    if g.beast=="triceratops": aim = Vector3(hand*0.27,0.03,-0.44)
    var scan: Scan = parts.cranium
    var best := INF
    var idx := 0
    for i in scan.verts.size():
        var p := scan.verts[i]
        var d := p.distance_squared_to(aim)
        if d>=best or _in_orbit(p): continue
        d += 0.051*(1.0-scan.normals[i].dot(view))+0.031*crust.cranium[i]
        if d<best:
            idx = i
            best = d
    return idx

func _studs() -> void:
    region = "matrix"
    var scan: Scan = parts.cranium
    var idx := _plate()
    var p := scan.verts[idx]
    var n := scan.normals[idx]
    var tangent := n.cross(Vector3.RIGHT).normalized()
    var span := size_k*(0.78 if g.beast in ["spoonbill","raven","hornbill"] else 1.0)
    for j in 11:
        var dist := sqrt((j+1)*0.0625)
        var aim := p+tangent.rotated(n,j*2.4)*span*0.32*dist
        var i := _nearest("cranium",aim,n)
        if _in_orbit(scan.verts[i]) or scan.normals[i].dot(n)<0.14: continue
        var r := span*_f(0.026,0.081)*(1.12-dist*0.49)
        _brush("cranium",scan.verts[i],scan.normals[i],r,r,2,0.62)

func _seam() -> void:
    var skew := _f(-0.15,0.12)
    var crest := rng.randi_range(1,3)
    for j in range(-4,6):
        var t := j*0.22
        var place := crown+Vector3(hand*width*t, -0.16*t*t,skew+0.18*t)
        var h := exp(-0.15*(j-crest)*(j-crest))
        var size := size_k*(0.029+h*_f(0.049,0.085))
        var dir := Vector3(hand*(t*0.83+_f(-0.19,0.19)),1.0-0.28*t,0.27*t+_f(-0.4,0.28))
        # Track a seam on the actual silhouette, from the occiput towards
        # the beak, antler burr or shield rim.
        match g.beast:
            "":
                place = crown+Vector3(hand*width*t, -0.24*t*t,skew+0.29*t)
            "triceratops":
                place = Vector3(t*0.39*hand,0.28-0.31*t*t,-0.65+0.07*t*t)
                dir = Vector3(t*hand,0.88-0.38*t*t,-0.59)
            "deer":
                place = crown+Vector3(hand*0.27*t, -0.052*t*t,0.14)
                dir = Vector3(hand*t*0.43,1,0.29)
            "wolf":
                place = Vector3(hand*(0.16+t*0.09),0.34-0.22*t*t,-0.27+0.46*t)
                dir = Vector3(hand*0.49,0.90,-0.62+0.31*t)
            "spoonbill":
                place = Vector3(0.044*t*hand,-0.044+0.12*t,-0.41+0.32*t)
                dir = Vector3(0.21*hand,1.0,-0.84)
                size *= 1.0-0.47*maxf(t,0.0)
            "hornbill":
                place = Vector3(0.035*hand,0.38-0.53*t*t*0.21,-0.04+0.38*t)
                dir = Vector3(0.40*hand,1.0,-0.46+t*0.65)
            "raven":
                place = Vector3(hand*(0.074+0.048*t),0.23-0.12*t*t,-0.39+0.56*t)
                dir = Vector3(hand*0.21,1,-0.91)
                size *= 1.0-0.49*maxf(0,t)
        var gem := _brush("cranium",place,dir,size,size*_f(2.4,4.0),18)
        if j==crest: lead.form = gem

func _plume() -> void:
    var sweep := _f(0.43,1.32)
    for j in 8:
        var t := j/7.0
        var p := crown+Vector3(hand*width*(0.20+0.41*t),-0.17*t*t,0.23*t-0.085)
        var dir := Vector3(hand*(0.36-t*0.46+_f(-0.3,0.3)),1.0,-sweep+1.49*t)
        if g.beast in ["raven","spoonbill"]:
            dir = Vector3(hand*(0.21+_f(-0.2,0.2)),0.61+0.71*t,-1.34+t)
            p.z += 0.13*t
        if g.beast=="triceratops":
            p = Vector3(hand*(0.085+0.31*t),0.30-0.30*t,-0.63)
            dir = Vector3(hand*t,0.96-0.69*t,-sweep)
        var r := size_k*lerpf(0.128,0.029,t)*_f(0.83,1.13)
        var gem := _brush("cranium",p,dir,r,r*_f(3.4,4.72),20)
        if j==0: lead.form = gem

func _twins() -> void:
    var lean := _f(0.33,0.89)
    var length := _f(0.43,0.65)*size_k
    for s: float in [hand,-hand]:
        var place := crown+Vector3(width*s,-0.098,0)
        if g.beast=="deer": place = Vector3(0.15*s,0.64,0.11)
        var dir := Vector3(s*lean,1.0,-0.32)
        if g.beast=="deer": dir = Vector3(s*0.22,1.0,0.24)
        var gem := _brush("cranium",place,dir,0.116*size_k,length,56)
        if s == hand: lead.form = gem
        else: crest = gem
        for i in range(1,4):
            var q := place+Vector3(-s*0.058*i,0.04*i,0.044*i)
            _brush("cranium",q,Vector3(s*(lean-0.24*i),1,0.05*i),size_k*(0.083-0.014*i),length*(0.68-0.142*i),10)

# A split vault. The high rear lip fans out radially. The front rim
# has only short points, leaving the broken centre open to view.
func _halo() -> void:
    var depth := minf(width*0.83,0.22)
    var tilt := _f(-0.19,0.17)
    var flare := _f(0.75,1.14)
    var height := _f(0.43,0.57)*size_k
    var centre := crown
    if g.beast=="deer": centre.z = -0.084
    if g.beast in ["bear","fox","lion"]: centre.z += 0.14
    if g.beast=="spoonbill": centre.y = -0.025
    if g.beast=="hornbill": centre += Vector3(0,0.04,0.06)
    for j in range(-9,9):
        var a := (j+_f(-0.13,0.13))*TAU/18.0
        var side := sin(a)
        var rear := cos(a)
        var q := centre+Vector3(width*side, -0.15*side*side,-depth*rear)
        var dir := Vector3(flare*side+tilt,1.0,-0.65*rear-0.18)
        if g.beast=="triceratops":
            q = Vector3(0.42*side,0.26-0.27*side*side,-0.57-0.096*rear)
            dir = Vector3(1.19*side,1.05-0.69*side*side,-0.75)
        if g.beast=="raven":
            q.x *= 0.76
            q.y += 0.04
            q.z -= 0.026
        if lm.get("mount",false): dir = Vector3(side*0.49,1.0,0.26-0.36*rear)
        var peak := absi(j)%2==0
        var rise := smoothstep(-0.51,0.76,rear)
        var h := height*(0.14+0.86*rise)*(1.0 if peak else 0.53)*_f(0.83,1.09)
        if j==0: h = height*1.22
        var r := size_k*(0.036+0.036*rise)*(1.22 if peak else 0.78)
        var gem := _brush("cranium",q,dir,r,h,13,0.88)
        if j==0: lead.form = gem
        if j==2*int(hand): crest = gem

# The two blades end at different depths. The longer, lower spoon
# holds a pocket of quartz with peaks reaching up into the gape.
func _paddle() -> void:
    var offset := _f(-0.06,0.06)
    var centre := 0.55+offset
    var lip: bool = g.form=="seam" or g.form=="twins"
    for j in 13:
        var t := j/12.0
        var z := lerpf(0.23,0.68,t)
        var x := hand*(0.012+0.054*sin(t*PI)-0.069*t*t)
        var p := Vector3(x,-0.175+0.105*z,z)
        var swell := exp(-89.0*(z-centre)*(z-centre))
        var r := (0.012+0.038*swell)*_f(0.76,1.14)
        var axis := Vector3(hand*(0.31+_f(-0.41,0.33)),0.96,(t-0.61)*1.99)
        _brush("cranium",p,axis,r,r*_f(3.1,5.1),11,0.84)
    # A thin seam follows the upper blade and breaks through its flared rim.
    for j in 16:
        var t := j/15.0
        var z := -0.31+0.89*t
        var x := (0.048+0.093*smoothstep(0.28,0.52,z))*hand
        var p := Vector3(x,maxf(-0.05,0.016+0.50*z),z)
        var radius := _f(0.014,0.029)
        if j in [5,6,7]: continue
        if lip and j>=11: radius *= 1.0+1.18*sin((j-11)*0.69)
        var dir := Vector3(hand*0.68,0.91,-0.62+0.44*t)
        _brush("cranium",p,dir,radius,radius*_f(1.9,3.54),7,0.72)

# On the hornbill the seam rolls over the casque, leaving the hooked
# cutting edge free.
func _bill() -> void:
    for j in 14:
        var t := j/13.0
        var q: Vector3
        var dir: Vector3
        var r := _f(0.024,0.046)*(1.08-0.64*t)
        match g.beast:
            "hornbill":
                var z := lerpf(-0.39,0.34,t)
                q = Vector3(0.087*hand*sin(5.1*t),0.34-0.67*z*z,z)
                dir = Vector3(hand*cos(4.0*t),0.83,0.34)
                r *= 0.83 if g.form=="seam" else 1.31
            _:
                q = Vector3(0.084*hand*(1.0-t),0.19+0.073*t,-0.17+0.48*t)
                dir = Vector3(0.35*hand,0.83,-0.79)
                r *= 0.56 if g.form=="seam" else 0.83
        _brush("cranium",q,dir,r,r*_f(1.7,3.3),7,0.77)

func _lenses() -> void:
    region = "lens"
    var a: Array = lm.get("eye_front",[0.18,0.066,0.50])
    var b: Array = lm.get("eye_deep",[0.18,0.067,0.37])
    var radius := float(lm.get("eye_r",0.116))
    if g.beast=="triceratops":
        a = Scan.FRILL_EYE
        b = [0.135,-0.103,-0.04]
        radius = Scan.FRILL_RADIUS
    for s: float in [hand,-hand]:
        var face := Vector3(s*a[0],a[1],a[2])
        var axis := (face-Vector3(s*b[0],b[1],b[2])).normalized()
        var site := _brush("cranium",face-axis*radius*0.68,axis,radius*0.87,radius,17,0.78)
        site.focus = basis*(face-axis*radius*0.19)
        if s==hand:
            lead.rare = site
            if g.iris: lead.iris = site

func _sockets() -> void:
    region = "eye"
    var a: Array = lm.get("eye_front",[0.18,0.066,0.50])
    var b: Array = lm.get("eye_deep",[0.18,0.067,0.37])
    var eye_r := float(lm.get("eye_r",0.116))
    var bird: bool = g.beast in ["raven","hornbill","spoonbill"]
    if bird: eye_r *= 0.73
    for s: float in [hand,-hand]:
        var front := Vector3(s*a[0],a[1],a[2])
        var deep := Vector3(s*b[0],b[1],b[2])
        var dir := (front-deep).normalized()
        deep = front-dir*minf(0.14,deep.distance_to(front))
        if bird:
            deep = front-dir*eye_r*0.55+Vector3.FORWARD*eye_r*0.68
            dir = (dir+Vector3.BACK*0.49).normalized()
        var gem := _brush("cranium",deep,dir,eye_r*0.58,eye_r*1.44,21,1.18)
        # A deposit can grow from the displaced back wall up to the opening.
        gem.focus = basis*(front-dir*eye_r*0.16)
        if s == hand: lead.iris = gem
        for i in 10:
            var spoke := dir.cross(Vector3.UP).normalized().rotated(dir,i*TAU/10)
            var aim := front+spoke*eye_r*0.91
            var ray := dir*0.48-spoke
            _brush("cranium",aim,ray,eye_r*_f(0.14,0.26),eye_r*_f(0.41,0.79),4)

# Centroids of the seven separate tooth islands per half arch, at gum
# height. Project them onto the jaw itself after rotating the mandible.
const UPPER := [Vector3(.032,-.309,.532),Vector3(.085,-.316,.515),Vector3(.114,-.308,.476),
    Vector3(.131,-.317,.422),Vector3(.138,-.295,.368),Vector3(.143,-.281,.310),Vector3(.145,-.266,.230)]
const LOWER := [Vector3(.025,-.484,.506),Vector3(.069,-.480,.498),Vector3(.105,-.460,.458),
    Vector3(.115,-.448,.407),Vector3(.130,-.455,.348),Vector3(.157,-.420,.294),Vector3(.172,-.400,.226)]
const HINGE := Vector3(0,-0.086,0.07)

func _teeth() -> void:
    region = "tooth"
    var jaw: Scan = parts.mandible
    var opened := Basis(Vector3.RIGHT,_f(0.19,0.29))
    for i in jaw.verts.size():
        jaw.verts[i] = HINGE+opened*(jaw.verts[i]-HINGE)
        jaw.normals[i] = opened*jaw.normals[i]
    for top: bool in [true,false]:
        var row: Array = UPPER if top else LOWER
        for sign_x: float in [hand,-hand]:
            var broken := rng.randi_range(0,5)
            for i in row.size():
                var p: Vector3 = row[i]
                p.x *= sign_x
                var axis := Vector3(sign_x*_f(-0.09,0.13),-1 if top else 1,_f(-0.04,0.19))
                if not top:
                    p = HINGE+opened*(p-HINGE)
                    axis = opened*axis
                var radius := _f(0.022,0.028) if i<3 else _f(0.028,0.036)
                var length := _f(0.105,0.137) if top else _f(0.082,0.108)
                if i==2: length *= 1.22
                var gem := _brush("cranium" if top else "mandible",p,axis,radius,length,2,0.63)
                if i==broken:
                    gem.broken = true
                    if gem.violet: gem.violet.impact(3,VIEW)
                if top and sign_x==hand and i==1: lead.crystal_teeth = gem

func _mouth() -> void:
    region = "maw"
    var a: Array = lm.maw[0]
    var b: Array = lm.maw[1]
    var start := Vector3(a[0],a[1],a[2])
    var end := Vector3(b[0],b[1],b[2])
    for i in 16:
        var t := i/15.0
        var p := start.lerp(end,0.10+t*0.86)
        var top := i%3==0
        var key := "mandible" if not top and parts.has("mandible") else "cranium"
        var dir := Vector3(hand*_f(-0.24,0.31),-1 if top else 1,_f(-0.19,0.33))
        var r := _f(0.032,0.056)
        p.x = hand*_f(-0.07,0.095)
        # On the two fused scans the closest surface to the landmark
        # can belong to the opposite jaw. Aim just inside each tooth row.
        match g.beast:
            "wolf":
                p.y += 0.16 if top else -0.10
            "trex":
                p.y = -0.08-0.18*t if top else -0.40-0.033*t
                p.z = 0.08+0.38*t
                r *= 0.86
            "alligator":
                p.y = 0.13+0.14*t if top else -0.16+0.054*t
                p.z = 0.26+0.33*t
                p.x *= 0.84
        var gem := _brush(key,p,dir,r,r*_f(2.7,4.5),12,0.79)
        if i == 13: lead.maw = gem

func _antlers() -> void:
    region = "horn"
    var h: Scan = parts.horns
    for s: float in [hand,-hand]:
        for u: float in [0.09,0.17,0.45]:
            var index := 0
            var best := INF
            for i in h.verts.size():
                if s*h.verts[i].x <= 0.0: continue
                var score := absf(h.horn[i]-u)-0.055*h.normals[i].z-0.035*h.normals[i].y
                if score < best:
                    best = score
                    index = i
            var p := h.verts[index]
            var r := _f(0.034,0.072)
            if g.beast!="deer": r *= 0.71
            if g.beast=="deer" and u>0.4: r *= 1.32
            _brush("horns",p,Vector3(-s*0.61,1,0.48),r,3.1*r,23)

# Broken geode: inward teeth facing one another from the lip of the
# cavity. The same field darkens the interior and exposes a pale rind.
func _lining() -> void:
    region = "geode"
    var scan: Scan = parts.cranium
    var focus := crown+Vector3(hand*width*1.25,-0.235,-0.10)
    var center := scan.verts[_nearest("cranium",focus,Vector3.RIGHT*hand)]
    var bed: PackedFloat32Array = crust.cranium
    var radius := 0.20*size_k
    for i in scan.verts.size():
        var v := scan.verts[i]
        var d := v.distance_to(center)/radius
        if d > 1.14: continue
        bed[i] = maxf(bed[i],1.0-smoothstep(0.70,1.14,d))
        if d < 0.91 and rng.randf()<0.57:
            var dir := (center-v).normalized()*0.72+scan.normals[i]
            var r := _f(0.008,0.024)
            _point(v,dir,r,r*_f(1.47,2.52))

func _in_orbit(p: Vector3) -> bool:
    var eye: Array = lm.get("eye_front",Scan.FRILL_EYE)
    var r := float(lm.get("eye_r",Scan.FRILL_RADIUS))
    var delta := Vector3(absf(p.x)-eye[0],p.y-eye[1],p.z-eye[2])
    if g.beast=="raven": delta.x = maxf(0.0,delta.x)
    return delta.length_squared()<r*r*1.35

# Follow the exposed cheek of the bed with a tapering fracture. Start
# on existing mineral, not at an anatomical landmark that might be empty.
func _apron() -> void:
    var scan: Scan = parts.cranium
    var bed: PackedFloat32Array = crust.cranium
    var mount: bool = lm.get("mount",false)
    var bird: bool = g.beast in ["raven","hornbill","spoonbill"]
    var front := Vector3.DOWN if mount else Vector3.BACK
    var view := (basis.transposed()*VIEW).normalized()
    var start := -1
    var best := -INF
    for i in bed.size():
        if bed[i]<0.41: continue
        var p := scan.verts[i]
        var d := p.distance_to(crown)
        if d>0.54 or _in_orbit(p): continue
        var score := p.dot(view)*0.82+0.16*scan.normals[i].dot(view)-0.58*d+0.17*p.dot(front)
        if score>best:
            best = score
            start = i
    if start<0: return
    var origin := scan.verts[start]
    var toward := front+Vector3(hand*0.19,-0.25,0)
    if mount: toward = Vector3(-origin.x*1.57,-1,0.12)
    if bird: toward = Vector3(0.33*hand,-0.84,-0.32)
    if g.beast=="raven":
        # The orbit opens directly under the rim. Run the exposed crack
        # along the solid rear wall, clear of the hole in the bone.
        var aim := Vector3(hand*0.133,0.19,-0.53)
        origin = scan.verts[_nearest("cranium",aim,view)]
        toward = Vector3(hand*0.37,-0.96,-0.26)
    if g.beast=="triceratops": toward = Vector3(0.24*hand,-0.41,1)
    var last := origin
    var travel := 0.19 if bird else 0.33
    for j in 8:
        var t := (j+1)*0.125
        var aim := origin+toward.normalized()*travel*t+view*0.037
        aim.x += 0.024*sin(12.0*t+hand)
        var idx := _nearest("cranium",aim,view)
        var p := scan.verts[idx]
        if p.distance_to(last)>0.105 or _in_orbit(p): break
        if p==last: continue
        last = p
        var r := lerpf(0.076,0.031,t)*(0.77 if bird else 1.0)
        for i in bed.size():
            var d := scan.verts[i].distance_squared_to(p)
            if d>r*r: continue
            bed[i] = maxf(bed[i],(0.70-0.31*t)*(1.0-smoothstep(0.01,1.0,d/(r*r))))

# A last generation of pale, very small quartz at the receding edge. A
# separate stream leaves all principal points and their contacts unchanged.
func _fringe() -> void:
    region = "rim"
    var r := RandomNumberGenerator.new()
    r.seed = seed_v ^ 0x5416e
    var emitted := 0
    for key: String in parts:
        var scan: Scan = parts[key]
        var bed: PackedFloat32Array = crust[key]
        for i in bed.size():
            if bed[i]<0.16 or bed[i]>0.64 or r.randf()>0.39: continue
            if g.skin=="feathers" and not g.iris and _in_orbit(scan.verts[i]): continue
            var normal := scan.normals[i]
            if normal.length_squared()<0.5: continue
            var rad := r.randf_range(0.005,0.016)*size_k
            bed[i] = maxf(0.35,bed[i])
            _point(scan.verts[i],normal+Vector3.UP*0.26,rad,rad*r.randf_range(0.86,1.98))
            emitted += 1
            if emitted>=145: return

# Move the actual scan. A trough of dark replacement rock, a sharp lip
# of raised flakes and a shallow apron of split bone share a distance field.
# Shift the entire crystal with its vertex, including the smallest fringe.
func _break_beds() -> void:
    var noise := FastNoiseLite.new()
    noise.seed = (seed_v ^ 0x5711) & 0x7fffffff
    noise.frequency = 14.0
    var shifts := {}
    for key: String in parts:
        var scan: Scan = parts[key]
        var bed: PackedFloat32Array = crust[key]
        var touched := false
        for i in bed.size():
            var k := bed[i]
            if k <= 0.0: continue
            var p := scan.verts[i]
            var splinter := noise.get_noise_3dv(p)
            var lip := smoothstep(0.06,0.37,k)*(1.0-smoothstep(0.37,0.74,k))
            var rise := lip*(0.012+0.037*splinter)-0.025*smoothstep(0.52,0.97,k)
            var delta := scan.normals[i]*rise*size_k
            scan.verts[i] += delta
            shifts[p] = basis*delta
            touched = true
        if touched: scan.recompute()
    fault = basis*sources[pool.find(lead.form)]
    for i in pool.size():
        var delta: Vector3 = shifts.get(sources[i],Vector3.ZERO)
        pool[i].p += delta
        if pool[i].violet: pool[i].violet.foot += delta

# Use the amethyst2 point geometry, its per-facet optical frames and the
# free-crystal path of the original glass shader. Only the largest refract
# each other. Small points share the same draw call and skip that ray path.
func _glass(root: Node3D) -> void:
    pool.sort_custom(func(a: Site,b: Site) -> bool: return a.r>b.r)
    var batch := Batch.new()
    var base := PackedVector4Array()
    var inv := PackedVector4Array()
    var shape := PackedVector4Array()
    var cuts := PackedVector4Array()
    base.resize(Amethyst.LIMIT)
    inv.resize(Amethyst.LIMIT)
    shape.resize(Amethyst.LIMIT)
    cuts.resize(5*Amethyst.LIMIT)
    var count := mini(Amethyst.LIMIT,pool.size())
    for i in pool.size():
        var gem := pool[i].violet
        if i<count:
            if g.stage>0 and i<g.stage*2 and not gem.double_tip:
                # A shallow termination chip catches the light at card scale.
                gem.impact(2 if g.stage==1 and i==0 else g.stage,VIEW)
            var a := gem.foot
            var q := gem.axes.get_rotation_quaternion().inverse()
            base[i] = Vector4(a.x,a.y,a.z,gem.radius)
            inv[i] = Vector4(q.x,q.y,q.z,q.w)
            shape[i] = Vector4(-gem.high if gem.double_tip else gem.high,gem.delay,gem.phase,gem.chips.size())
            for j in gem.chips.size(): cuts[5*i+j] = gem.chips[j]
        gem.draw(batch,i if i<count else (-2 if gem.radius<0.018 else -1))
    var pinned := lead.duplicate()
    if crest: pinned.crest = crest
    for badge: String in pinned:
        var gem: Point = pinned[badge].violet
        var aim := gem.foot+gem.axes.y*gem.radius*gem.high*0.54
        var hit := gem.marker(batch,aim,VIEW)
        marks[badge] = [[aim,gem.axes.y]] if hit.is_empty() else [hit]
    var recipe := Amethyst.recipe(seed_v)
    var glass := ShaderMaterial.new()
    glass.shader = load("res://shaders/astra/amethyst2.gdshader")
    glass.set_shader_parameter("free_crystal",true)
    glass.set_shader_parameter("fields",load(Amethyst.Bed.FIELDS))
    glass.set_shader_parameter("hue",recipe.hue)
    glass.set_shader_parameter("quartz_density",recipe.shade*0.84)
    glass.set_shader_parameter("anchors",base)
    glass.set_shader_parameter("frames",inv)
    glass.set_shader_parameter("shapes",shape)
    glass.set_shader_parameter("chips",cuts)
    glass.set_shader_parameter("total",count)
    quartz_volume = batch.volume()
    batch.finish(root,"VioletQuartz",glass,"crystal")
