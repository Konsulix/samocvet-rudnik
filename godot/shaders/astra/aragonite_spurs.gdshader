shader_type spatial;
render_mode unshaded, cull_back;

#define AR_BEND
uniform vec3 fork;
uniform vec3 bend_axis;
uniform float bend_span;
uniform vec4 vanes[3];

#include "res://shaders/astra/aragonite_glass.gdshaderinc"
