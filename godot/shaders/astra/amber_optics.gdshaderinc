uniform sampler2D boundary : filter_linear, repeat_disable;
uniform sampler2D fields : filter_linear_mipmap, repeat_enable;
uniform mat3 pose;
uniform vec3 radius;
uniform vec3 dye;
uniform vec2 offset;
uniform float slope;
uniform float milk;
uniform float wear;
uniform vec4 heel;
uniform bool embedded = false;
uniform sampler2D relief : filter_linear, repeat_disable;
uniform mat3 to_bed;

const float IOR = 1.54;
varying vec3 surface;
varying vec3 facet;
varying mat3 frame;

uniform float shell_span = 0.49689441;
uniform bool on_bone = false;
#include "res://shaders/astra/skull_inlay.gdshaderinc"
void vertex() {
    surface = transpose(pose) * VERTEX;
    facet = transpose(pose) * NORMAL;
    mat3 mv = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(mv[0]), normalize(mv[1]), normalize(mv[2])) * pose;
    if (on_bone) {
        mat3 axes = inlay_axes(CUSTOM1);
        surface = CUSTOM0.xyz;
        facet = transpose(axes) * NORMAL;
        frame *= axes;
    }
}

// Sample the reverse face of the actual nodule. xyz = normal in unit space.
vec4 shell_at(vec3 p) {
    vec2 v = p.xy / max(dot(abs(p), vec3(1)), 0.00001);
    if (p.z < 0.0) {
        v = (1.0 - abs(v.yx)) * mix(vec2(-1), vec2(1), step(vec2(0), v));
    }
    return textureLod(boundary, 0.5 + shell_span * v, 0.0);
}

// Intersect the reference sphere, then correct along the chord by the
// tangent plane at its radial image. No full-screen buffer or back pass.
float chord(vec3 p, vec3 ray, out vec3 back) {
    vec3 o = p / radius;
    vec3 d = ray / radius;
    float scale = length(d);
    d /= scale;
    float center = -dot(o, d);
    float h2 = dot(o, o) - center*center;
    float t = center + sqrt(max(1.0 - h2, 0.08));
    vec4 s;
    for (int i = 0; i < 3; i++) {
        vec3 q = o + d*t;
        s = shell_at(q);
        vec3 tangent = normalize(q) * s.w;
        t += clamp(dot(s.xyz, tangent-q) / max(dot(s.xyz, d), 0.35), -0.46, 0.46);
        t = max(t, 0.01);
    }
    back = normalize(shell_at(o + d*t).xyz / radius);
    return t / scale;
}

float shine(float x, float width, float feather) {
    return 1.0 - smoothstep(width, width + feather, abs(x));
}

// A bank of high, soft windows reflected in a convex or chipped face.
vec3 studio(vec3 r, float blur) {
    vec3 light = normalize(vec3(-0.71,0.692,-0.146));
    vec3 up = normalize(cross(light,vec3(0.67,0.81,0.39)));
    float x = dot(r, cross(up,light));
    float y = dot(r,up);
    float falloff = smoothstep(0.58,0.98,dot(r,light));
    float box = shine(x-0.06,0.341,0.076+blur)*shine(y+0.005,0.036,blur*0.86);
    box *= 1.0-0.79*shine(x+0.14,0.012,blur*0.57);
    box += 0.25*shine(x-0.15,0.276,0.07+blur)*shine(y+0.084,0.012,blur);
    float haze = shine(x,0.13,0.45)*shine(y-0.031,0.017,0.15+blur);
    float strip = shine(r.z+0.28*r.y-0.044,0.031,blur*1.42)*shine(r.y-0.217,0.29,0.136+blur)*smoothstep(0.23,0.72,r.x);
    float rim = shine(r.y-0.27,0.051,blur*1.47) * shine(r.x+0.37,0.43,blur*2.7) * smoothstep(0.16,0.65,-r.z);
    float lamp = pow(max(0.0,dot(r,normalize(vec3(-0.54,0.79,0.32)))), 54.0);
    float card = shine(x-0.154,0.171,0.125+blur) * shine(y+0.381,0.019,blur*1.27);
    float sky = smoothstep(-0.26,0.19,r.y)*0.89+0.71*max(0.0,-r.z);
    return vec3(0.12,0.141,0.185) * (0.095 + 0.54*abs(r.x) + sky)
        + vec3(1.0,0.941,0.865) * ((box*12.7 + haze*1.34 + 2.7*card)*falloff + lamp*1.18 + rim*1.61)
        + vec3(0.79,0.89,1.0) * strip*2.86;
}

vec4 grain_at(vec3 p, vec3 blend, vec2 shift) {
    return texture(fields,p.xy+shift)*blend.z + texture(fields,p.zy+shift.yx)*blend.x
          + texture(fields,p.zx-shift)*blend.y - 0.5;
}

// Finite diffuse backlight. Both direction after leaving the resin and
// position on the far wall determine which part of the room is visible.
vec3 room(vec3 r, vec3 at) {
    vec3 q = normalize(r + 0.32 * at);
    float sky = smoothstep(-0.22, 0.82, q.y);
    float panel = smoothstep(0.24, 0.99, dot(q, normalize(vec3(0.29,-0.41,-1.0))));
    float floor_light = smoothstep(0.42, 0.9, dot(q, normalize(vec3(-0.25,-0.79,-0.65))));
    float band = shine(q.x-0.32*q.y+0.59, 0.085, 0.19) * smoothstep(-0.11, 0.51, -q.z);
    return vec3(0.016,0.022,0.047) + vec3(0.58,0.66,0.91)*sky*0.108
        + vec3(1.0,0.81,0.51) * (panel*0.69 + floor_light*0.65 + band*0.47);
}

vec4 drift(vec3 p) {
    vec2 q = vec2(p.x+0.47*p.z, p.y+slope*p.x-0.32*p.z-0.21*min(p.x*p.x,1.0));
    vec4 curl = texture(fields, offset + q*vec2(0.263,0.172)) - 0.5;
    q += curl.rg*vec2(0.39,0.17);
    q.y += 0.145*sin(p.x*4.8 + offset.x*13.0 + p.z*1.6) + curl.r*0.52;
    vec4 v = texture(fields, offset.yx + q*vec2(0.095,0.69));
    float flow = 0.57*v.r + 0.26*curl.g + 0.16*v.g;
    float line = q.y + 0.25*v.g + 0.105*v.r;
    float ribbon = shine(line+0.226,0.017,0.049) + 0.37*shine(line+0.132,0.007,0.024);
    float cloud = smoothstep(0.48,1.04,-line + 0.32*v.r) + 0.62*ribbon;
    return vec4(flow,cloud, v.b, line);
}
