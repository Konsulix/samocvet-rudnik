shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

#define OPAL_SEAM
#include "res://shaders/astra/opal_optics.gdshaderinc"
