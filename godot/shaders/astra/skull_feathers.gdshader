shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://shaders/astra/skull_vane.gdshaderinc"

void fragment() {
    if (abs(UV.x)>0.18 && separation(UV.x,UV.y,COLOR.r)>0.57) discard;
    vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
    ALBEDO = vane(n,VIEW,UV.x,UV.y,COLOR.r,COLOR.g,COLOR.b)*COLOR.a;
}
