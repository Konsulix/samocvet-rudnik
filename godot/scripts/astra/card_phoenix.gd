# The phoenix lives on the skulls of three birds only; on any other find this card adds nothing.
extends RefCounted


static func attach(ctx: Dictionary) -> void:
	var genes: Dictionary = ctx.stone.get_meta("skull_genes",{})
	if not genes.get("beast","") in ["raven","spoonbill","hornbill"]:
		return
	var bone := ctx.stone.find_child("cranium",true,false) as MeshInstance3D
	if bone and bone.get_active_material(0) is ShaderMaterial:
		Keep.res("res://scripts/astra/card_phoenix_fire.gd").new().start(ctx,bone,genes)
