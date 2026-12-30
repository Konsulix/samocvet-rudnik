extends RefCounted
var cols:=8
var rows:=9

# A constrained rigid stack down each affected column. Centres are measured
# relative to the final cell in tile units. At contact y[i] == y[i+cols].
const STEP:=1./240.
const MASS:=[1.28,1.04,1.17,.77,.92,.72]
const BOUNCE:=[.34,.39,.29,.43,.32,.44]
var bodies:Dictionary={}
var contacts:Array[Dictionary]=[]
var clock_s:=0.
var total_time:=0.
var impulse_count:=0
var active:Array[int]=[]

class Stone:
	var pos:float
	var speed:=0.
	var mass:float
	var bounce:float
	var spin:Vector3
	var roll:=Vector3.ZERO
	var omega:=Vector3.ZERO
	# Passive spring component from the flight tilt alone. The remainder
	# of roll comes from impacts. Neither component feeds back into the solver.
	var bank:=0.
	var bank_speed:=0.
	var side:=0.
	var drift:=0.
	var jumped:=0.
	var first:=-1.
	var release:float
	var drops:int

func reset(gaps:Dictionary,types:Array[int])->void:
	bodies.clear()
	contacts.clear()
	active.clear()
	impulse_count=0
	clock_s=0.
	total_time=0.
	for i in gaps:
		var gem:=Stone.new()
		var k:=types[i]
		gem.pos=-float(gaps[i])
		gem.drops=gaps[i]
		gem.mass=MASS[k]
		gem.bounce=BOUNCE[k]
		var sign_x:=1. if (i+k)%2 else -1.
		gem.spin=Vector3(1.+.38*sin(i*1.6),.82*sign_x,.35*cos(i*3.1+k))
		gem.release=.019*(rows-1-i/cols)+.007*(i%4)
		total_time=maxf(total_time,gem.release+sqrt(gem.drops/29.)+.325)
		bodies[i]=gem
		active.append(i)
	active.sort()
	active.reverse()

func advance(t:float)->void:
	while clock_s+STEP*.5<t:
		clock_s+=STEP
		step()

func strike(i:int,gem:Stone,amount:float)->void:
	if amount<1.6:return
	if gem.first<0.:gem.first=clock_s
	impulse_count+=1
	var impulse:=minf(1.45,amount/10.)
	gem.jumped=maxf(gem.jumped,impulse)
	gem.omega-=gem.spin*6.*impulse
	gem.drift+=gem.spin.y*impulse*1.82
	contacts.append({at=clock_s,cell=i,force=impulse})

func step()->void:
	for i in active:
		var b:Stone=bodies[i]
		if b.release>clock_s:continue
		b.speed+=58.*STEP
		b.pos+=b.speed*STEP
		if b.first<0.:
			b.bank=minf(1.32,(b.drops+b.pos)*.79)
			b.roll=b.spin*b.bank
			b.side=.11*b.spin.y*sin(PI*b.pos/b.drops)
		else:
			b.omega+=(-b.roll*440.-b.omega*21.)*STEP
			b.roll+=b.omega*STEP
			b.bank_speed+=(-b.bank*440.-b.bank_speed*21.)*STEP
			b.bank+=b.bank_speed*STEP
			b.drift+=(-b.side*445.-b.drift*20.)*STEP
			b.side+=b.drift*STEP
			b.jumped*=exp(-10.*STEP)
	# Sequential impulses, restitution only for the initial impact.
	for pass_id in 5:
		for i in active:
			var b:Stone=bodies[i]
			if b.release>clock_s:continue
			var lower:Stone=bodies.get(i+cols)
			var overlap:=b.pos-(lower.pos if lower else 0.)
			if overlap<0.:continue
			var ratio:=lower.mass/(b.mass+lower.mass) if lower else 1.
			b.pos-=overlap*ratio
			if lower:lower.pos+=overlap*(1.-ratio)
			var closing:=b.speed-(lower.speed if lower else 0.)
			if closing<=0.:continue
			var e:=b.bounce if pass_id==0 and closing>1.3 else 0.
			b.speed-=(1.+e)*closing*ratio
			if lower:
				lower.speed+=(1.+e)*closing*(1.-ratio)
				if closing>2.:
					lower.omega+=b.spin*minf(closing,12.)*.66
					lower.drift-=b.spin.y*minf(closing,12.)*.15
			if pass_id==0:strike(i,b,closing)
