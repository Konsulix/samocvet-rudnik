shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://shaders/astra/skull_vane.gdshaderinc"

void fragment() {
    float gap = separation(UV.x,UV.y,COLOR.r);
    if (gap>0.57) discard;
    vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
    ALBEDO = vane(n,VIEW,UV.x,UV.y,COLOR.r,COLOR.g,COLOR.b)*COLOR.a*(1.0-0.49*gap);
}
