extends "res://scripts/game/mineral/resonance_hybrid.gd"

const LOCK_TIME=.435
const IDLE_RATE=1.25

func uses_grains()->bool:
	return true

# Integral of a speed profile with a smooth rise and fall. Both acceleration
# and velocity match at the endpoints, with no stationary interval in between.
func phase_at(x:float,ramp:float)->float:
	var u=clampf(x,0.,1.)
	var edge=minf(u,1.-u)
	var v=minf(1.,edge/ramp)
	var area=(ramp*v*v*v*(1.-.5*v)+maxf(0.,edge-ramp))/(1.-ramp)
	return area if u<.5 else 1.-area

func ring_pose(k:int,normal:Vector3)->Quaternion:
	if not b.use_smooth_rings():return super.ring_pose(k,normal)
	var base:Quaternion=initial[k]
	var from:Vector3=(base*normal).normalized()
	var goal=debris.PLANE.normalized()
	# This axis has equal projections on the current and target normals.
	# Choose the long arc once so alignment never reverses the winding.
	var axis=(goal.cross(from).normalized()+(goal+from).normalized()*(.94 if k==0 else -.85)).normalized()
	if axis.length_squared()<.99:axis=goal.cross(Vector3.UP).normalized()
	var a=from.slide(axis)
	var z=goal.slide(axis)
	var angle=fposmod(atan2(axis.dot(a.cross(z)),a.dot(z)),TAU)
	if angle<.001:angle=TAU
	var u=clampf(s/LOCK_TIME,0.,1.)
	var turn=Quaternion(axis,angle*phase_at(u,.236))
	# Carry the idle angular velocity into the first frames of the wind-up.
	var idle_axis=([b.INNER,b.OUTER][k]+[Vector3(-.22,.21,.012),Vector3(-.265,-.15,.016)][k]).normalized()
	var idle_speed=TAU*IDLE_RATE/(14. if k==0 else -19.) if b.ticking else 0.
	var carry=Quaternion(idle_axis,idle_speed*s*pow(1.-u,3.))
	var pose=(turn*carry*base).normalized()
	if s<=LOCK_TIME:return pose
	# Both bands pass through the same plane at the pulse, then make opposing
	# half-turns. Reversing the normal restores exactly the same ring plane.
	var sweep=phase_at((s-LOCK_TIME)/(BREAK-LOCK_TIME),.24 if k==0 else .32)
	var spindle=Vector3(.19,1.,0.) if k==0 else Vector3(-1.,.2,0.)
	return (Quaternion(spindle.slide(goal).normalized(),PI*sweep)*pose).normalized()
