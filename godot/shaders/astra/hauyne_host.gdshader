shader_type spatial;
render_mode diffuse_burley, specular_disabled;
#include "hauyne_basalt.gdshaderinc"

uniform sampler2D basalt_n : hint_normal, repeat_enable, filter_linear_mipmap;
varying vec3 native;
varying vec3 rock_n;
varying flat mat3 normal_to_view;

void vertex() {
    native = to_bed*VERTEX;
    rock_n = to_bed*NORMAL;
    normal_to_view = mat3(MODELVIEW_MATRIX)*transpose(to_bed);
}

void fragment() {
    vec3 n = normalize(rock_n);
    vec3 weights = n*n;
    weights *= weights;
    weights /= dot(weights,vec3(1));
    vec3 p = native*etch_offset.w+etch_offset.xyz;
    vec3 grit = scan3(basalt,p*0.88,weights);
    vec3 slab = scan3(scarp,p*0.48-0.15,weights);
    vec3 color = stone_color(grit,slab,COLOR.g,COLOR.b,UV.y);
    vec2 g = texture(basalt_n,p.yz*0.88).xy*2.0-1.0;
    vec2 h = texture(basalt_n,p.zx*0.88).xy*2.0-1.0;
    vec2 k = texture(basalt_n,p.xy*0.88).xy*2.0-1.0;
    vec3 slope = weights.x*vec3(0,g)+weights.y*vec3(h.y,0,h.x)+weights.z*vec3(k,0);
    vec3 geom = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
    geom *= sign(dot(geom,NORMAL));
    vec3 shade_n = normalize(normal_to_view*(n+slope*(0.78+0.36*COLOR.g)));
    NORMAL = normalize(mix(shade_n,geom,0.27));
    float occlusion = COLOR.r*(0.64+0.36*COLOR.a)*(0.29+0.71*UV2.x)*(0.57+0.43*UV2.y);
    vec3 bounce = vec3(0.004,0.044,0.105)*(1.0-UV2.x);
    ALBEDO = (color+bounce)*occlusion;
    ROUGHNESS = 0.91;
    AO = 0.32+0.68*occlusion;
}
