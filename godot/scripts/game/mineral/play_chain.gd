extends "res://scripts/game/mineral/balance_effect.gd"
# A tap or a single special hitting a second bonus. Unlike a pair there is
# just one body at the source. All secondary hits stay in the model's order.
func activate(slot:int,trace:Array)->void:
	src=slot
	dst=slot
	lead=slot
	pair="single"
	events=trace
	resonance=false
	double_orb=false
	begin(slot,0)

func assemble()->void:
	var fire=ignition+.01+b.first_hit
	var u=smoothstep(maxf(.04,fire-.21),fire,t)
	var obj=b.pieces3d[src]
	var size=1.+.22*u-.075*bell((t-.086)/.048)
	position_actor(obj,core+Vector3.BACK*.36*u,frame.basis,size if t<fire else 0.)
	if obj.has_meta("fire"):
		for mat in obj.get_meta("fire").mats:mat.set_shader_parameter("ignition",u*.54)
	if b.arrangement[src]=="d":
		obj.find_child("Helix*",true,false).rotation.y=phase0+t*t*132.

func make_chips(i:int,part:int)->void:
	if not b.step_data.merge.has(i):super.make_chips(i,part)
