shader_type spatial;
render_mode unshaded, cull_back;

#define AMBER_CLEAR
const int guest = 0;
uniform bool iris;
uniform bool living;
uniform float tide_phase = -1.0;
uniform sampler2D veils : filter_linear_mipmap,repeat_enable;
uniform sampler2D etchings : filter_linear_mipmap,repeat_enable;
#include "res://shaders/astra/amber_optics.gdshaderinc"
#define iris iris_veil_iris
#define slope iris_veil_slope
#define radius iris_veil_radius
#include "res://shaders/astra/common/iris_veil.gdshaderinc"
#undef iris
#undef slope
#undef radius
#include "res://shaders/astra/amber_resin.gdshaderinc"
