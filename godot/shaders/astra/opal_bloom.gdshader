shader_type spatial;
render_mode unshaded, cull_back;

#define OPAL_BLOOM
uniform vec4 cup_x[16];
uniform vec4 cup_y[16];
uniform vec4 cup_z[16];
uniform float cup_span;
varying flat mat3 cup_frame;
varying flat vec3 cup_centre;
varying flat vec2 cell;

#include "res://shaders/astra/opal_optics.gdshaderinc"
