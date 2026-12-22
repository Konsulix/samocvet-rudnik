## Test inventory (astra-skulls-copper): a chrysocolla skull, mouflon.
extends RefCounted

const Skull := preload("res://scripts/astra/skull.gd")
const TITLE := Skull.TITLE

static func build(seed_v: int) -> Node3D:
	return Skull.build(seed_v, {beast="mouflon", mineral="chrysocolla"})
