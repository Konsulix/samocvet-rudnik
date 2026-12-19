// Include after the crystal's frame, spin, phase and before vertex().
// frame maps crystal axes to view, spin maps crystal to specimen.
uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform sampler2D growth : repeat_enable, filter_linear_mipmap;
uniform float flank;

#include "res://shaders/astra/common/optics.gdshaderinc"
#include "res://shaders/astra/common/enhydro.gdshaderinc"
#include "res://shaders/astra/common/eclipse.gdshaderinc"
#include "res://shaders/astra/common/chlorite.gdshaderinc"
#include "res://shaders/astra/common/limonite.gdshaderinc"
