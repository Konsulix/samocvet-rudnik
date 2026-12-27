shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

uniform sampler2D melt : repeat_disable, filter_linear;
uniform vec4 melt_grid;
uniform sampler2D fields : repeat_enable, filter_linear_mipmap;

varying vec3 site;
varying flat mat3 frame;
varying flat vec4 spin;

#include "res://shaders/astra/common/optics.gdshaderinc"
#include "res://shaders/astra/sulphur_wall.gdshaderinc"

void vertex() {
    site = VERTEX;
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    spin = vec4(0,0,0,1);
}

vec4 section_at(vec3 p) {
    return textureLod(melt,(p.xy-melt_grid.xy)*melt_grid.zw,0.0);
}

float inside(vec3 p) {
    vec2 h = section_at(p).rg;
    return h.g-(p.z-h.r)*(p.z-h.r);
}

// Trace the rear meniscus, including the sides of each open blister.
// In the thick parts squared depth lets us advance much faster.
float chord(vec3 p, vec3 d) {
    float t = 0.006;
    float prev = 0.0;
    float val = 0.0;
    for (int i=0; i<16; i++) {
        float s = inside(p+t*d);
        if (s<=0.0) {
            t = mix(prev,t,val/max(val-s,0.000001));
            break;
        }
        prev = t;
        val = s;
        t += 0.007+3.4*s;
    }
    return t;
}

vec3 exit_normal(vec3 p) {
    vec3 e = vec3(0.009,0,0);
    return normalize(vec3(inside(p-e)-inside(p+e),
        inside(p-e.yxz)-inside(p+e.yxz),inside(p-e.yzx)-inside(p+e.yzx)));
}

void fragment() {
    vec3 eye = normalize(transpose(frame)*VIEW);
    vec3 n = normalize(transpose(frame)*NORMAL);
    vec4 skin = texture(fields,site.xy*vec2(0.51,1.08)+site.z*0.49);
    vec3 warp = vec3(skin.rg-0.5,skin.b-0.5);
    n = normalize(n+warp*0.046);
    vec3 d = refract(-eye,n,0.576);
    float length_in = chord(site,d);
    vec3 far_end = site+d*length_in;
    vec3 out_n = exit_normal(far_end);
    vec3 v = refract(d,-out_n,1.736);
    bool trapped = dot(v,v)<0.1;
    if (trapped) v = reflect(d,out_n);
    vec3 outside = frame*v;
    float light = clamp(0.48+0.52*outside.y,0.0,1.0);
    vec4 patch = section_at(far_end);
    vec3 sky = mix(vec3(0.087,0.045,0.029),vec3(0.92,1.02,1.09),light*light);
    sky += 0.55*bank_light(outside);
    float ground = smoothstep(0.041,0.52,-v.y+dot(v.xz,tilt));
    sky = mix(sky,fresh,ground);
    sky = mix(vec3(1.11,0.77,0.014),sky,smoothstep(0.01,0.22,patch.a));
    if (trapped) sky *= vec3(0.59,0.44,0.23);
    vec3 mid = site+0.5*length_in*d;
    vec4 haze = textureLod(fields,(mid.xy+mid.z*vec2(-0.2,0.46))*vec2(0.47,1.42),1.0);
    float density = (0.73+0.48*haze.b)*(0.76+0.46*section_at(mid).a);
    vec3 pass = exp(-vec3(3.87,16.9,37.0)*density*length_in);
    float up = clamp(0.62+0.51*(frame*n).y,0.0,1.0);
    vec3 diffuse = vec3(1.13,0.41,0.019)*(0.24+0.96*up)*(0.82+0.29*haze.b);
    vec3 body = sky*pass+diffuse*sqrt(pass)*(1.0-exp(-6.3*length_in));
    vec3 r = normalize(frame*(reflect(-eye,n)+0.29*site));
    float fresnel = pow(1.0-clamp(dot(eye,n),0.0,1.0),5.0);
    vec3 gloss = bank_light(r)*(0.057+0.29*fresnel);
    gloss += vec3(0.81,0.92,1.0)*(0.11*fresnel+0.026*smoothstep(0.5,1.0,r.y));
    float ao = 0.64+0.36*smoothstep(0.0,0.39,section_at(site).a);
    ALBEDO = ao*(body+gloss);
}
