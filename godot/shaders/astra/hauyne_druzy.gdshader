shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/astra/common/rainbow.gdshaderinc"
uniform vec3 quartz_tint;
uniform vec3 reflected_glass;
const float quartz_bounce = 0.58;

void fragment() {
    float face = UV.y;
    float grain;
    float rough;
    float ao;
    float shine;
    float gloss;
    float metal;
    vec3 color;
    vec3 emission;
    #include "res://shaders/astra/common/druzy.gdshaderinc"
    float angle = clamp(dot(VIEW,NORMAL),0.0,1.0);
    ALBEDO = color*(0.62+0.35*grain)*ao*vec3(0.51,0.81,1.12);
    ROUGHNESS = gloss+0.075+rough*(1.0-face);
    METALLIC = metal;
    SPECULAR = shine*0.53;
    if (irid_area>0.0) emission += rainbow(vec2(0),COLOR.rg,angle,COLOR.rgb,COLOR.r,0.25);
    EMISSION = emission+color*0.18*(1.0-angle);
}
