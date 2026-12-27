shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

uniform sampler2D melt : repeat_disable, filter_linear;
uniform vec4 melt_grid;
uniform sampler2D fields : repeat_enable, filter_linear_mipmap;
uniform vec4 bubbles[8];
uniform int count;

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

// Only the first gas interface on this chord can interrupt its light.
// The front surface of the liquid is still outside this calculation.
vec3 vapour(vec3 p, vec3 d, float dist, vec3 absorption, vec3 back) {
    float stop = dist;
    vec3 n = vec3(0);
    for (int i=0; i<min(count,8); i++) {
        vec3 delta = p-bubbles[i].xyz;
        float b = dot(d,delta);
        float r = bubbles[i].w;
        float z = b*b-dot(delta,delta)+r*r;
        if (z<=0.0) continue;
        float t = -b-sqrt(z);
        if (t<=0.0 || t>=stop) continue;
        stop = t;
        n = (delta+d*t)/r;
    }
    if (stop==dist) return back;
    vec3 reflected = frame*reflect(d,n);
    float critical = smoothstep(0.79,0.85,dot(n,-d));
    vec3 lamp = vec3(0.53,0.39,0.19)*smoothstep(-0.36,0.97,reflected.y);
    lamp += 0.69*bank_light(reflected);
    vec3 gas = mix(lamp,0.61*back,critical)*exp(-absorption*stop);
    return mix(back,gas,0.82);
}

void fragment() {
    vec3 eye = normalize(transpose(frame)*VIEW);
    vec3 n = normalize(transpose(frame)*NORMAL);
    vec4 skin = texture(fields,site.xy*vec2(0.51,1.08)+site.z*0.49);
    vec3 warp = vec3(skin.rg-0.5,skin.b-0.5);
    n = normalize(n+warp*0.093);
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
    vec3 sky = mix(vec3(0.021,0.018,0.022),vec3(0.91,1.03,1.17),light*light);
    sky *= 1.0-0.89*smoothstep(0.61,1.0,-outside.z);
    sky += 0.76*bank_light(outside);
    float fall = -v.y+dot(v.xz,tilt);
    if (fall>0.04) {
        vec2 floor_at = far_end.xz+v.xz*(far_end.y-dot(far_end.xz,tilt))/fall;
        if (column(floor_at).r>-2.0) {
            sky = fresh*textureLod(rock,floor_at*0.51-offset_uv,2.0).g;
        }
    }
    // At a shallow angle the view through the bridge terminates in one
    // of the yellow walls. The two sides of the liquid share this light.
    float wall = abs(patch.b-0.5+v.x*0.41);
    sky = mix(sky,vec3(1.1,0.77,0.016)*(0.47+0.55*light),smoothstep(0.36,0.54,wall));
    if (trapped) sky *= vec3(0.44,0.31,0.19);
    vec3 mid = site+0.5*length_in*d;
    vec4 bedded = section_at(mid);
    vec2 flow = bedded.ba*vec2(0.53,0.19)+vec2(0.22,-1.28)*(mid.z-bedded.r);
    flow.y += 0.77*mid.y;
    vec4 haze = textureLod(fields,flow+offset_uv,1.3);
    vec4 vein = textureLod(fields,flow*vec2(1.59,2.4)-offset_uv.yx,1.84);
    float twist = smoothstep(0.08,0.96,0.63*haze.b+0.37*vein.b);
    vec3 absorption = vec3(4.04,9.21,39.0)*(0.65+1.33*twist);
    vec3 pass = exp(-absorption*length_in);
    float up = clamp(0.62+0.51*(frame*n).y,0.0,1.0);
    vec3 diffuse = vec3(0.47,0.26,0.008)*(0.21+0.72*up)*(1.25-0.81*twist);
    vec3 body = sky*pass+diffuse*sqrt(pass)*(1.0-exp(-8.1*length_in));
    body += vec3(0.72,0.51,0.11)*(0.57*haze.a+0.67*vein.a)*sqrt(pass)*up;
    body = vapour(site,d,length_in,absorption,body);
    vec3 r = normalize(frame*(reflect(-eye,n)+0.29*site));
    float fresnel = pow(1.0-clamp(dot(eye,n),0.0,1.0),5.0);
    vec3 gloss = bank_light(r)*(0.048+0.18*fresnel);
    gloss += vec3(0.81,0.92,1.0)*(0.11*fresnel+0.026*smoothstep(0.5,1.0,r.y));
    float ao = 1.0-0.48*smoothstep(0.32,0.51,abs(section_at(site).b-0.5));
    ALBEDO = ao*(body+gloss);
}
