shader_type spatial;
render_mode unshaded, cull_back;

#define AMBER_WATER
const int guest = 1;
uniform vec4 spin;
uniform sampler2D veils : filter_linear_mipmap,repeat_enable;
#include "res://shaders/astra/amber_optics.gdshaderinc"
#include "res://shaders/astra/common/optics.gdshaderinc"
#include "res://shaders/astra/common/enhydro.gdshaderinc"
#include "res://shaders/astra/amber_resin.gdshaderinc"
