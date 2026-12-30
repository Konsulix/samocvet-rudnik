shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform sampler2D silt : repeat_enable, filter_linear_mipmap;
varying vec3 site;
varying vec3 local_n;
varying flat mat3 frame;

#include "res://shaders/astra/opal_ground.gdshaderinc"

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    site = strata*VERTEX;
    local_n = strata*NORMAL;
}

void fragment() {
    vec3 n = NORMAL;
    ALBEDO = ground(site,local_n,COLOR,UV,false,n);
    NORMAL = n;
    ROUGHNESS = 0.9;
    SPECULAR = 0.109;
}
