shader_type spatial;
render_mode unshaded, cull_back;
uniform float tint;
varying vec3 site;
varying float height;
varying vec3 in_cell;
varying flat vec4 spin;
varying flat mat3 frame;

#include "res://shaders/astra/common/optics.gdshaderinc"

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m*rotate_by(CUSTOM1,vec3(1,0,0))),
                 normalize(m*rotate_by(CUSTOM1,vec3(0,1,0))),
                 normalize(m*rotate_by(CUSTOM1,vec3(0,0,1))));
    site = VERTEX;
    spin = CUSTOM1;
    in_cell = CUSTOM0.xyz;
    height = CUSTOM0.w;
}

void fragment() {
    vec3 n = normalize(NORMAL);
    vec3 edge = reflect(-VIEW,n);
    float h = smoothstep(-0.57,0.96,in_cell.y/height);
    float turn = 0.54+0.46*dot(n,vec3(-0.56,0.78,0.27));
    float face = 0.24+0.61*turn+0.18*max(0.0,edge.y);
    float light = COLOR.r*(0.17+0.87*h)*(0.49+0.68*COLOR.b);
    vec3 resin = mix(vec3(0.58,0.32-0.26*tint,0.011),vec3(1.06,0.94-0.38*tint,0.037),h);
    resin = mix(resin,vec3(0.91,0.84,0.43),COLOR.g*COLOR.g*0.58);
    vec3 lamp = bank_light(normalize(edge+0.53*studio_normal(site)));
    ALBEDO = light*(resin*face+lamp*0.039);
}
