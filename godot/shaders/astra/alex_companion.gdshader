shader_type spatial;
// Secondary beryl and phenakite receive ordinary studio lighting. Their
// absorption bands do not switch when the alexandrite changes colour.
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D lattice : repeat_enable, filter_linear_mipmap;
varying vec4 stone;
varying flat mat3 frame;

vec3 rotate_q(vec4 q,vec3 p) {
    return p+2.0*cross(q.xyz,cross(q.xyz,p)+q.w*p);
}

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m*rotate_q(CUSTOM1,vec3(1,0,0))),
                 normalize(m*rotate_q(CUSTOM1,vec3(0,1,0))),
                 normalize(m*rotate_q(CUSTOM1,vec3(0,0,1))));
    stone = CUSTOM0;
}

vec3 bars(vec3 p) {
    return vec3(0.866025*p.x+0.50*p.z,p.z,0.866025*p.x-0.50*p.z);
}

void fragment() {
    bool emerald = UV.y>0.5;
    float seed = UV.x;
    float h = stone.w;
    vec3 p = stone.xyz;
    vec3 n = normalize(transpose(frame)*NORMAL);
    vec3 eye = normalize(transpose(frame)*VIEW);
    vec3 d = refract(-eye,n,0.63);
    vec3 speed = bars(d);
    vec3 limit = (0.866025-bars(p)*sign(speed))/max(abs(speed),vec3(0.00001));
    float cap = (d.y>0.0 ? h-p.y : p.y+0.84)/max(abs(d.y),0.00001);
    float t = max(0.0,min(cap,min(limit.x,min(limit.y,limit.z))));
    vec3 middle = p+d*t*0.49;
    vec3 q = p+t*d;
    vec4 veil = texture(lattice,0.32*middle.xy+vec2(-0.15,0.13)*middle.z+seed);
    vec4 etch = texture(lattice,vec2(p.x-0.72*p.z,0.24*p.y)*0.63+seed);
    float scatter = clamp(0.57*veil.b+0.43*etch.b+0.21*veil.a,0.0,1.0);
    float light = clamp(0.34+0.31*dot(frame*n,vec3(-0.69,0.72,0.16))+0.32*q.y/h-0.23*q.x,0.05,1.0);
    float edge = 1.0-clamp(dot(eye,n),0.0,1.0);
    float crown = smoothstep(0.59,0.94,middle.y/h);
    float cover = smoothstep(-0.22,0.57,p.y/h);
    vec3 brown = vec3(0.213,0.129,0.069);
    vec3 clear = mix(vec3(0.62,0.56,0.43),vec3(0.74,0.82,0.91),seed);
    vec3 color = mix(brown,clear,0.52+0.39*crown+0.06*COLOR.g);
    vec3 trans = exp2(-vec3(0.34,0.43,0.55)*t*(0.39+scatter));
    if (emerald) {
        vec3 extinction = mix(vec3(2.84,0.46,1.26),vec3(3.43,0.66,0.89),seed);
        trans = exp2(-extinction*(0.31+t)*(0.86+scatter-0.47*crown));
        color = mix(vec3(0.018,0.18,0.096),vec3(0.178,0.55,0.343),crown);
        color += vec3(0.083,0.096,0.067)*veil.a;
    }
    float shade = (0.43+0.71*scatter)*(0.76+0.38*COLOR.g);
    vec3 body = color*shade+0.41*trans*light;
    float root = 0.19+0.81*cover;
    ALBEDO = body*root*0.66;
    EMISSION = (trans*(0.022+0.30*light)+0.056*color+vec3(0.083)*pow(edge,4.0))*root;
    ROUGHNESS = 0.21+0.19*scatter-0.08*COLOR.b;
    SPECULAR = 0.42;
}
