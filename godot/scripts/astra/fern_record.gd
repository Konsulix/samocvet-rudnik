## One scan, imported once. The silhouette is a small CPU-side copy for
## placement, incision of the bedding plane and pin selection on workers.
extends Resource

const GRID := 48
@export var field: Texture2D
@export var footprint: PackedByteArray
# The two Osmunda scans also retain their actual 3D surfaces for Reprise.
# x,y address the projected fossil. z is signed depth in the source scan.
@export var frond: PackedVector3Array
@export var faces: PackedInt32Array
