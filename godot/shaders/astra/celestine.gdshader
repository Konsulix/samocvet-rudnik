shader_type spatial;
render_mode unshaded, cull_back;

#define CELESTINE_LAYERS
#include "res://shaders/astra/celestine_tablet.gdshaderinc"
#include "res://shaders/astra/celestine_light.gdshaderinc"
