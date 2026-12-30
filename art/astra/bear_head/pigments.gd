# Offline only. Use the original walk cycles and hands, including their
# transparent grain. One texture for the wall, no viewport or live atlas.
extends SceneTree

const ROOT := "res://assets/specimen/den/"
const WALK := ["bear","bison","horse","hunters","lions","mammoth","reindeer"]
const PRINTS := ["stencil_0","stencil_1","print_0","print_1","paw_0","paw_1","paw_2","stencil_soot"]
const CELL := Vector2i(244,204)
const BORDER := Vector2i(3,3)

func _init() -> void:
	var ink := Image.create_empty(CELL.x*8,CELL.y*8,false,Image.FORMAT_RGBA8)
	for row in 8:
		for col in 8:
			var name := "prints/%s.png" % PRINTS[col] if row==7 else "walk/%s_%d.png" % [WALK[row],col]
			var src := Image.load_from_file(ProjectSettings.globalize_path(ROOT+name))
			src.convert(Image.FORMAT_RGBA8)
			src.resize(CELL.x-6,CELL.y-6,Image.INTERPOLATE_LANCZOS)
			ink.blit_rect(src,Rect2i(Vector2i.ZERO,src.get_size()),Vector2i(col,row)*CELL+BORDER)
	ink.fix_alpha_edges()
	quit(ink.save_png("res://assets/astra/den/paintings.png"))
