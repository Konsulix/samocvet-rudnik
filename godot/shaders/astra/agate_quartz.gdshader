shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float phase;
uniform float light_admit;
uniform vec3 surrounding : source_color;
varying flat mat3 frame;
varying flat vec4 spin;
varying vec3 site;
#include "res://shaders/astra/common/optics.gdshaderinc"
#include "res://shaders/astra/common/sprout.gdshaderinc"
uniform sampler2D bud_years : source_color, repeat_disable, filter_linear_mipmap;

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
    if (grow_on > 0.5 && (grow_h < -999.0 || site.y > grow_h)) { discard; }
    vec3 p = vec3(UV,UV2.x);
    float h = UV2.y;
    float slope = 0.8660254 / (1.5 * COLOR.r);
    vec3 plane = face(p,h,slope);
    vec3 n = studio_normal(plane);
    vec3 inside = refract(-VIEW,n,0.649);
    vec3 d = rotate_by(spin,transpose(frame) * inside);
    float reach = travel(p,d,h,slope);
    float t = reach;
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
    vec3 mid = site + rotate_by(vec4(-spin.xyz,spin.w),d * reach * COLOR.b * 0.05);
    vec4 veil = texture(grain, vec2(mid.x + 0.63 * mid.z, mid.y - 0.48 * mid.z) * 2.45 + phase);
    float height = clamp((p.z - 0.59) / (h + 1.5 * COLOR.r - 0.59),0.0,1.0);
    float seat = smoothstep(0.19,h+0.08,p.z);
    float ao = (0.138 + 0.92 * COLOR.g * COLOR.g) * (0.42 + 0.58 * seat);
    // Ghost of the earlier termination. Its inner edge shifts across the
    // outer facets and disappears if the ray never crosses the old tip.
    float head = h - 0.51 + 0.66 * COLOR.a;
    float r = 0.42 + 0.25 * veil.g;
    float high = (p.z - head) * slope - r;
    vec3 a = axes(p.xy);
    vec3 b = axes(d.xy);
    float z = -slope * d.z;
    vec3 pos = mix(vec3(0), (high + a) / max(z - b,vec3(0.001)), step(0.001,z - b));
    vec3 neg = mix(vec3(0), (high - a) / max(z + b,vec3(0.001)), step(0.001,z + b));
    float contact = hi(max(pos,neg));
    vec3 cut = p + d * contact;
    float ghost = smoothstep(0.0,0.041,contact) * smoothstep(0.0,0.041,reach-contact)
                * smoothstep(-0.097,0.051,cut.z-head) * (1.0 - smoothstep(-0.059,0.024,hi(abs(axes(cut.xy))) - r));
    float fog = 0.11 + 0.49 * veil.g + 0.34 * COLOR.a + 0.41 * veil.a + 0.44 * ghost;
    vec3 tint = mix(surrounding * 0.37,vec3(0.68,0.87,0.98), veil.r * 0.61 + 0.35 * COLOR.a + 0.18 * ghost);
    float density = t * (0.16 + 0.79 * COLOR.b) * fog;
    vec3 through = exp2(-vec3(1.54,1.28,1.12) * density);
    float opening = smoothstep(-0.48,0.48,rd.z) * smoothstep(0.08,0.84,q.z);
    vec3 transmitted = mix(surrounding * (0.11 + 0.23 * veil.r),vec3(0.38,0.67,0.93),opening);
    transmitted += bank_light(rd) * (0.071 + 0.54 * opening);
    transmitted *= 0.29 + 0.89 * light_admit;
    vec3 body = transmitted * through + tint * (1.0 - exp2(-density)) * (0.55 + 0.69 * height);
    float fresnel = 0.048 + 0.95 * pow(1.0 - clamp(dot(VIEW,n),0.0,1.0),5.0);
    vec3 reflection = bank_light(reflect(-VIEW,n)) * fresnel;
    // Bevel only the reflected lobe. Keep the true prism planes for exit
    // intersections even on a longitudinal arris or a cap shoulder.
    vec3 edge_dist = abs(axes(p.xy));
    float second = sum3(edge_dist) - hi(edge_dist) - lo(edge_dist);
    float bevel = 1.0 - smoothstep(0.0,0.067,hi(edge_dist) - second);
    float lip = 1.0 - smoothstep(0.0,0.065,abs(p.z - h));
    vec3 round_n = studio_normal(normalize(vec3(p.xy,plane.z + slope * lip * 0.45 + 0.001)));
    reflection += bank_light(reflect(-VIEW,round_n)) * (0.079 * bevel + 0.037 * lip);
    NORMAL = n;
    ALBEDO = body * 0.16 * ao;
    EMISSION = body * 0.91 * ao + reflection * (0.82 * ao + 0.19 * sqrt(ao));
    if (grow_on > 0.5) {
        float layer = (mid.y+0.36*length(mid.xz)) / bud_extent.y;
        vec4 band = textureLod(bud_years,vec2(layer+0.032*(veil.g-0.5),0.5),3.7);
        float deposition = 1.0 - smoothstep(0.5,0.94,layer);
        EMISSION *= mix(vec3(1.0),0.25 + 1.26*band.rgb,deposition);
        EMISSION += sprout_light(site,max(bevel,lip),transpose(frame)*VIEW);
    }
    ROUGHNESS = 0.074 + 0.052 * veil.r + 0.13 * (1.0 - seat);
    SPECULAR = 0.44 * ao;
}
