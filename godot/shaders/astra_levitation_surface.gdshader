shader_type spatial;
render_mode cull_disabled, depth_draw_always;

// The game's standard faceted glass, with all specimen traits off.
#define FLAT
#define TRANSP
#define IRID
#define GLASS
#include "res://shaders/spec.gdshaderinc"
