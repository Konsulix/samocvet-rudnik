## Directors for growth on a worn socket, rim or ridge. In the rest pose
## +Z faces the viewer. Keep the display face legible as the card turns.
extends "res://scripts/astra/skull_mineral.gd"

func grow(root: Node3D, sd: int, traits: Dictionary, pins: Dictionary, sites: Array[Site]) -> float:
    root.set_meta("reserve_flock",true)
    return super.grow(root,sd,traits,pins,sites)

static func facing(axis: Vector3, roll: float, front := VIEW) -> Basis:
    var right := axis.cross(front)
    if right.length_squared()<0.0001:
        right = axis.cross(Vector3.UP if absf(axis.y)<0.9 else Vector3.RIGHT)
    right = right.normalized()
    return Basis(right,axis,right.cross(axis))*Basis(Vector3.UP,roll)

# Twins share the same rolled height, even on a tiny feathered bird.
func summit(s: Site) -> bool:
    return s==lead.form or (g.form=="twins" and s.main and s.region=="vault" and is_equal_approx(s.h,lead.form.h))

# Give the optical slots to the tallest crest and the two ocular centres
# before reserving any for the sockets' little inward-pointing teeth.
func priority(s: Site) -> float:
    if s==lead.form: return 8.0
    if not s.main: return s.r
    if s.focus!=Vector3.ZERO: return 6.0
    return (3.0 if s.region=="vault" else 1.0)+s.r+s.h

func order(sites: Array[Site], grains: int) -> Array[Site]:
    sites.sort_custom(func(a: Site,b: Site) -> bool: return priority(a)>priority(b))
    var n := 0
    while n<sites.size() and sites[n].main: n+=1
    return sites.slice(0,n+grains)
