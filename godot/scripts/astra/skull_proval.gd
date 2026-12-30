## Common frames for deposits that grow out of the scan, in the skull's pose.
extends "res://scripts/astra/skull_mineral.gd"

func grow(root: Node3D, sd: int, traits: Dictionary, pins: Dictionary, sites: Array[Site]) -> float:
    # Even on a crowded slab leave room for every butterfly rolled by life.
    root.set_meta("reserve_flock",true)
    if traits.maw:
        # A vein in the bite is distinct from a human tooth socket. Keep
        # the enamel, growing a low druse across the inside of the jaw.
        for s in sites:
            if not s.main or s.region!="maw": continue
            s.axis = (s.axis*0.74+s.frame().x*0.67).normalized()
            s.r *= 1.16
            s.h = s.r*(1.64+0.38*cos(s.spin))
    return super.grow(root,sd,traits,pins,sites)

# Y is a growth axis. Turn the broad cleavage towards the front of the card.
func blade(axis: Vector3, turn := 0.0) -> Basis:
    var x := axis.cross(VIEW)
    if x.length_squared()<0.001: x = axis.cross(Vector3.RIGHT)
    x = x.normalized()
    return Basis(x,axis,x.cross(axis).normalized()).rotated(axis,turn)

# The back wall is not generally in line with the anatomical axis of the eye.
func socket(s: Site) -> Basis:
    var z := (s.axis+VIEW*0.39).normalized()
    var x := Vector3.UP.cross(z).normalized()
    return Basis(x,z.cross(x).normalized(),z)

# Expose the largest sites first to the bounded lists in the mineral shaders.
# Retain every main site, including the little ones in the second tooth row.
func priority(s: Site) -> float:
    if s==lead.form: return 10.0
    if not s.main: return s.r
    if s.focus!=Vector3.ZERO: return 3.0
    if s.region=="vault": return 2.0+s.h
    return 1.0+s.r

func select_sites(sites: Array[Site], extras: int) -> Array[Site]:
    sites.sort_custom(func(a: Site,b: Site) -> bool: return priority(a)>priority(b))
    var n := 0
    while n<sites.size() and sites[n].main: n+=1
    return sites.slice(0,n+extras)
