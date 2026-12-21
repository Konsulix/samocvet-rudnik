shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://shaders/astra/skull_vane.gdshaderinc"

void fragment() {
    float u = abs(UV.x);
    if (u>0.71 && barb_group(UV.x,UV.y,COLOR.r)>0.94-0.72*(u-0.71)) discard;
    vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
    ALBEDO = vane(n,VIEW,UV.x,UV.y,COLOR.r,COLOR.g,COLOR.b)*COLOR.a;
}
