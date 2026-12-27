shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#define ONE_BLOOD
#include "res://shaders/astra/realgar_optics.gdshaderinc"
