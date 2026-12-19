shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform bool copper;
uniform vec3 root;
uniform float extent;
varying vec3 site;
varying vec3 local;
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
    local = CUSTOM0.xyz;
}

void fragment() {
    vec3 n = normalize(NORMAL);
    vec3 eye = normalize(VIEW);
    vec3 r = reflect(-eye,n);
    float edge = 1.0-clamp(dot(eye,n),0.0,1.0);
    vec3 lamp = bank_light(normalize(r+studio_normal(site)*0.46));
    float reach = length((site-root)/extent);
    float key = clamp(0.39+dot(n,vec3(-0.43,0.68,0.16)),0.0,1.0);
    vec2 sample_v = vec2(site.x+0.57*site.z,site.y-0.44*site.z);
    vec3 faults = texture(veils,sample_v*2.7).rgb;
    if (copper) {
        float shine = smoothstep(0.07,0.99,0.52+0.34*r.y-0.28*r.x+0.16*r.z);
        vec3 metal = mix(vec3(0.288,0.056,0.021),vec3(1.0,0.46,0.193),0.18+0.65*COLOR.r+0.16*faults.g);
        float tarnish = smoothstep(0.53,0.87,faults.r+0.18*COLOR.g-0.073*reach);
        vec3 oxide = mix(vec3(0.034,0.024,0.024),vec3(0.059,0.183,0.135),smoothstep(0.53,0.89,faults.g));
        vec3 color = metal*(0.14+0.72*shine+0.26*key)+metal*lamp*0.49;
        color = mix(color,oxide*(0.37+key),tarnish*0.87);
        ALBEDO = color*(0.42+0.58*smoothstep(0.01,0.42,reach));
    } else {
        vec2 groove = vec2((local.x-0.48*local.z)*1.76,local.y*0.107)+COLOR.ra;
        vec3 streaks = texture(veils,groove).rgb;
        float stripes = 0.53*streaks.g+0.28*streaks.r+0.19*faults.g;
        float tip = smoothstep(0.05,1.0,local.y);
        float cleavage = smoothstep(0.36,0.97,abs((transpose(frame)*n).y));
        float facet = clamp(0.56*key+0.30*COLOR.b+0.31*stripes+0.23*cleavage-0.13,0.0,1.0);
        vec3 blue = mix(vec3(0.002,0.009,0.057),vec3(0.013,0.092,0.54),facet*facet);
        vec3 body = blue*(0.42+0.69*stripes+0.61*tip);
        float shine = smoothstep(0.26,0.96,0.53*r.y-0.45*r.x+0.15*stripes+0.41);
        body += vec3(0.032,0.21,0.39)*(0.13+0.86*cleavage)*shine*shine;
        body += vec3(0.18,0.34,0.58)*(0.34*edge*edge+0.17*faults.b+0.13*streaks.b);
        vec3 spec = lamp*vec3(0.047,0.068,0.108)*(0.19+0.74*tip+0.29*stripes);
        ALBEDO = (body+spec)*(0.22+0.78*tip);
    }
}
