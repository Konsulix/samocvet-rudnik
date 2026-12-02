shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_back, shadows_disabled;
// the beast's ghost (beast_ghost.gdshaderinc) seen through what is in front of it: the triceratops's head of light
// inside its drop of amber, whose skin writes depth
#include "res://shaders/beast_ghost.gdshaderinc"
