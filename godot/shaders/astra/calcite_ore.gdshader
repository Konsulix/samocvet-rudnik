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
    // Copper is built directly in specimen space. Only azurite needs
    // separate crystal frames for cleavage and longitudinal striations.
    vec4 q = copper ? vec4(0,0,0,1) : CUSTOM1;
    frame = mat3(normalize(m*rotate_by(q,vec3(1,0,0))),
                 normalize(m*rotate_by(q,vec3(0,1,0))),
                 normalize(m*rotate_by(q,vec3(0,0,1))));
    site = VERTEX;
    spin = q;
    local = copper ? VERTEX : CUSTOM0.xyz;
}

void fragment() {
    vec3 n = normalize(NORMAL);
    vec3 eye = normalize(VIEW);
    vec2 sample_v = vec2(site.x+0.57*site.z,site.y-0.44*site.z);
    vec3 faults = texture(veils,sample_v*2.7).rgb;
    vec3 pits = vec3(0);
    if (copper) {
        pits = texture(veils,sample_v*8.46+COLOR.a).rgb;
        n = normalize(n+studio_normal(vec3(pits.rg-0.5,0.0))*(0.25+0.42*faults.g));
    }
    vec3 r = reflect(-eye,n);
    float edge = 1.0-clamp(dot(eye,n),0.0,1.0);
    vec3 lamp = bank_light(normalize(r+studio_normal(site)*0.46));
    float reach = length((site-root)/extent);
    float key = clamp(0.39+dot(n,vec3(-0.43,0.68,0.16)),0.0,1.0);
    if (copper) {
        float shine = smoothstep(0.07,0.99,0.52+0.34*r.y-0.28*r.x+0.16*r.z);
        vec3 metal = mix(vec3(0.214,0.041,0.024),vec3(0.97,0.419,0.19),0.14+0.66*COLOR.r+0.24*pits.g);
        float tarnish = smoothstep(0.43,0.76,faults.r+0.24*COLOR.g-0.09*reach+0.29*(pits.r-0.43));
        vec3 oxide = mix(vec3(0.034,0.024,0.024),vec3(0.059,0.183,0.135),smoothstep(0.53,0.89,faults.g));
        vec3 color = metal*(0.071+0.71*shine+0.24*key)+metal*lamp*0.47;
        color = mix(color,oxide*(0.37+key),tarnish*0.87);
        ALBEDO = color*(0.42+0.58*smoothstep(0.01,0.42,reach));
    } else {
        vec2 groove = vec2((local.x-0.48*local.z)*1.76,local.y*0.107)+COLOR.ra;
        vec3 streaks = texture(veils,groove).rgb;
        float stripes = 0.53*streaks.g+0.28*streaks.r+0.19*faults.g;
        float tip = smoothstep(0.05,1.0,local.y);
        float cleavage = smoothstep(0.36,0.97,abs((transpose(frame)*n).y));
        float facet = clamp(0.56*key+0.30*COLOR.b+0.31*stripes+0.23*cleavage-0.13,0.0,1.0);
        vec3 blue = mix(vec3(0.002,0.007,0.036),vec3(0.022,0.084,0.272),facet*facet);
        vec3 body = blue*(0.28+0.89*stripes+0.43*tip);
        float seam = smoothstep(0.52,0.88,0.63*faults.r+0.38*streaks.g+0.24*COLOR.a-0.15*tip);
        body = mix(body,vec3(0.018,0.18,0.113)*(0.12+0.87*key),seam*0.72);
        float shine = smoothstep(0.26,0.96,0.53*r.y-0.45*r.x+0.15*stripes+0.41);
        body += vec3(0.038,0.118,0.184)*(0.09+0.87*cleavage)*shine*shine;
        body += vec3(0.12,0.21,0.27)*(0.31*edge*edge+0.23*faults.b+0.19*streaks.b);
        vec3 spec = lamp*vec3(0.044,0.058,0.071)*(0.18+0.48*tip+0.61*stripes);
        ALBEDO = (body+spec)*(0.22+0.78*tip);
    }
}
