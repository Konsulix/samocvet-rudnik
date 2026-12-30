extends RefCounted

const BANK=["flux","pulse","awaken","bed","bind","bit","chuck","core","cross","draw_in","fan","fault","filament","geode","induct","intake","land0","land1","land2","land3","land4","land5","quarry","rail","ram","ratchet","rumble","shear","spark","torque","triple","vein","void"]
const LAND=["land0","land1","land2","land3","land4","land5"]
var score=[]
var fall_seen={}
var last_contact=-1.
var groups=0
var last_edge=-1

func cue(at:float,key:String,gain:float,pitch:=1.)->void:
	score.append([maxf(0.,at),key,gain,pitch])

func orb(start:float,pulse:float,finish:float,level:float)->void:
	cue(start,"flux",level-8.,clampf(1.10/(finish-start),.58,1.97))
	cue(pulse-.015,"pulse",level-16.)
	cue(finish,"core",level-7.)

func plan(board,offset:float,relays:Dictionary)->Array:
	score=[]
	var step=board.step_data
	var effect=board.effect
	var pair=""
	var fire=0.
	if step.paired:
		pair=effect.pair.replace("v","h")
		fire=effect.ignition
		if "o" in pair:
			if pair=="oo":
				cue(0.,"awaken",-8.,.735)
				cue(.11,"draw_in",-11.,1.31)
				cue(fire-.26,"intake",-12.,1.19)
				cue(fire,"void",-5.,.84)
			else:
				cue(0.,"awaken",-9.)
				cue(fire,("filament" if "h" in pair else ("geode" if "b" in pair else "induct")),-8.)
				cue(effect.shatter,"core",-10.,1.12)
		elif "d" in pair:
			cue(.055,"chuck",-10.,.91)
			if pair=="dd":
				cue(.147,"ratchet",-12.,1.25)
				cue(fire,"triple",-7.)
			else:
				cue(.152,"spark",-14.,.84 if "b" in pair else 1.24)
				cue(fire,"torque",-9.,.93)
				cue(fire+.193,"intake",-14.,1.37)
				cue(fire+.42,"ram" if "b" in pair else "rail",-5.)
		else:
			cue(.034,"spark",-13.,1.15 if pair=="hh" else .89)
			cue(fire-.31,"intake",-10.,1. if pair!="bb" else .87)
			cue(fire,("cross" if pair=="hh" else ("fault" if pair=="bb" else "fan")),-5.)
	elif effect==board.sphere:
		orb(0.,effect.LOCK_TIME,effect.BREAK,0.)
	elif step.slot>=0:
		match board.arrangement[step.slot]:
			"d":cue(0.,"chuck",-11.,1.15)
			"h","v","b":cue(0.,"spark",-14.,1.27)
	for i in relays:
		var hit=relays[i]
		match hit.kind:
			"o":orb(hit.at,hit.lock,hit.finish,-2.)
			"d":cue(hit.at,"chuck",-14.,1.29)
			_:cue(hit.at,"spark",-17.,1.47)

	# Pair signatures already include the primary impact. Only schedule
	# independent secondary sources and converted stones over those sounds.
	for e in step.trace:
		if e.type not in ["rocket","boom","drill"]:continue
		var cell=e.r*board.C+e.c
		var t=offset+e.t*.001
		var dt=t-fire
		var variation=1.+.037*((e.c+3*e.r+board.game.moves)%5-2)
		if pair!="" and not "o" in pair:
			if not "d" in pair and dt<.055:continue
			if "d" in pair:
				if e.type=="drill" and cell==effect.dst:
					if pair=="dd":cue(t+.42,"bit",-9.,variation+dt*1.35)
					continue
				if pair!="dd" and absf(dt-.43)<.001 and e.type!="drill":continue
		if pair=="oo" and e.type=="boom" and e.rad==6:continue
		var copy=step.paired and effect.conversions.has(cell)
		var lower=copy or relays.has(cell)
		match e.type:
			"rocket":
				cue(t,"vein" if lower else "shear",-12. if lower else -6.,variation*(.92 if e.sp=="rv" else 1.))
			"boom":cue(t,"rumble" if lower else "quarry",-10. if lower else -6.,variation)
			"drill":
				cue(t,"ratchet" if copy else "torque",-12. if copy else -8.,variation)
				cue(t+.42,"bit",-14. if copy else -7.,variation)
	if not step.born.is_empty():cue(.18,"bind",-16.,1.12)
	score.sort_custom(func(a,z):return a[0]<z[0])
	var last={}
	var result=[]
	for sound in score:
		var key=sound[1]
		var spacing=.054 if key=="bit" and pair=="dd" else (.14 if key in ["rumble","torque","core","flux","vein","ratchet"] or (key=="bit" and "o" in pair) else .087)
		if sound[0]-last.get(key,-1.)<spacing:continue
		last[key]=sound[0]
		var overlap=0
		for j in range(result.size()-1,-1,-1):
			if sound[0]-result[j][0]>.32:break
			overlap+=1
		sound[2]-=clampf((overlap-1)*1.45,0.,9.)
		result.append(sound)
	return result

func start_fall()->void:
	fall_seen.clear()
	last_contact=-1.
	groups=0

func contacts(board,first:int)->void:
	# A stack transfers several impulses in a solver step. Take the strongest
	# first contact per short window and let the weaker rebounds stay silent.
	var hits=board.column.contacts
	var best=null
	for j in range(first,hits.size()):
		var h=hits[j]
		if fall_seen.has(h.cell) or h.force<.4:continue
		fall_seen[h.cell]=true
		if h.at-last_contact<.071:continue
		if not best or h.force>best.force:best=h
	if not best or groups>=3:return
	var seed=board.game.moves*17+board.turn_index*11+best.cell*5+groups
	var edge=(seed+board.ids[best.cell])%LAND.size()
	if edge==last_edge:edge=(edge+1)%LAND.size()
	last_edge=edge
	var pitch=clampf(1.09-.043*board.column.bodies[best.cell].drops+.023*(seed%7-3),.79,1.17)
	var db=-24.+(best.force-1.)*4.-groups*1.8-minf(board.turn_index,3)*.65
	board.play_sound(LAND[edge],db,pitch)
	if groups==0 and board.column.active.size()>=23:board.play_sound("bed",db-6.,pitch)
	last_contact=best.at
	groups+=1
