shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float phase;
uniform float light_admit;
varying flat mat3 frame;
varying flat vec4 spin;
varying vec3 site;
#include "res://shaders/astra/common/optics.gdshaderinc"

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m[0]), normalize(m[1]), normalize(m[2]));
    // The mesh stores local-to-host. studio_normal takes its inverse.
    spin = vec4(-CUSTOM0.xyz, CUSTOM0.w);
    site = VERTEX;
}

vec3 axes(vec2 xy) {
    return vec3(xy.x, dot(xy,vec2(0.5,0.8660254)), dot(xy,vec2(-0.5,0.8660254)));
}

// Three pairs of prism planes and the three pairs on the termination.
float travel(vec3 p, vec3 d, float h, float slope) {
    vec3 a = axes(p.xy);
    vec3 b = axes(d.xy);
    vec3 sides = (0.8660254 - a * sign(b)) / max(abs(b),vec3(0.00001));
    float reach = 0.8660254 + (h - p.z) * slope;
    float tilt = slope * d.z;
    vec3 pos = mix(vec3(16), (reach - a) / max(tilt + b,vec3(0.00001)), step(0.0001,tilt + b));
    vec3 neg = mix(vec3(16), (reach + a) / max(tilt - b,vec3(0.00001)), step(0.0001,tilt - b));
    float foot = d.z < -0.0001 ? -p.z/d.z : 16.0;
    return max(0.0, min(foot, lo(min(sides,min(pos,neg)))));
}

vec3 face(vec3 p, float h, float slope) {
    vec3 planes = axes(p.xy);
    vec3 side = abs(planes);
    vec2 n = side.y > side.z ? vec2(0.5,0.8660254)*sign(planes.y) : vec2(-0.5,0.8660254)*sign(planes.z);
    if (side.x > max(side.y,side.z)) { n = vec2(sign(planes.x),0.0); }
    if (p.z < 0.0001) { return vec3(0,0,-1); }
    return normalize(vec3(n,step(h+0.0001,p.z) * slope));
}

void fragment() {
    vec3 p = vec3(UV,UV2.x);
    float h = UV2.y;
    float slope = 0.8660254 / (1.5 * COLOR.r);
    vec3 n = studio_normal(face(p,h,slope));
    vec3 inside = refract(-VIEW,n,0.649);
    vec3 d = rotate_by(spin,transpose(frame) * inside);
    float t = travel(p,d,h,slope);
    vec3 q = p + d * t;
    vec3 out_n = studio_normal(face(q,h,slope));
    vec3 rd = refract(inside,-out_n,1.54);
    bool bounce = dot(rd,rd) < 0.1;
    if (bounce) {
        rd = reflect(inside,out_n);
        vec3 b = rotate_by(spin,transpose(frame) * rd);
        float len = travel(q,b,h,slope);
        q += b * len;
        t += 0.81 * len;
        out_n = studio_normal(face(q,h,slope));
        vec3 exit_dir = refract(rd,-out_n,1.54);
        rd = dot(exit_dir,exit_dir) > 0.1 ? exit_dir : reflect(rd,out_n);
    }
    vec3 mid = site + rotate_by(vec4(-spin.xyz,spin.w),d * t * COLOR.b * 0.035);
    vec4 veil = texture(grain, vec2(mid.x + 0.63 * mid.z, mid.y - 0.48 * mid.z) * 2.45 + phase);
    float height = clamp((p.z - 0.59) / (h + 1.5 * COLOR.r - 0.59),0.0,1.0);
    float seat = smoothstep(0.64,h+0.56,p.z);
    float ao = (0.12 + 0.93 * COLOR.g * COLOR.g) * (0.18 + 0.82 * seat);
    float fog = (0.13 + 0.84 * veil.g + 0.68 * COLOR.a + 0.55 * veil.a);
    vec3 tint = mix(vec3(0.024,0.089,0.19),vec3(0.48,0.72,0.94), veil.r * 0.61 + 0.28 * COLOR.a);
    vec3 through = exp2(-vec3(2.31,1.37,0.74) * t * (0.12 + COLOR.b) * fog);
    float opening = smoothstep(-0.64,0.62,rd.z) * smoothstep(0.12,1.1,q.z);
    vec3 transmitted = mix(vec3(0.005,0.015,0.035),vec3(0.32,0.53,0.67),opening);
    transmitted += bank_light(rd) * (0.031 + 0.41 * opening);
    transmitted *= 0.29 + 0.89 * light_admit;
    vec3 body = transmitted * through + tint * (1.0 - through) * (0.46 + 0.79 * height);
    float fresnel = 0.048 + 0.95 * pow(1.0 - clamp(dot(VIEW,n),0.0,1.0),5.0);
    vec3 reflection = bank_light(reflect(-VIEW,n)) * fresnel;
    NORMAL = n;
    ALBEDO = body * 0.33 * ao;
    EMISSION = body * 0.65 * ao + reflection * (0.58 * ao + 0.24 * sqrt(ao));
    ROUGHNESS = 0.095 + 0.095 * veil.r + 0.13 * (1.0 - seat);
    SPECULAR = 0.32 * ao;
}
