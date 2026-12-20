shader_type spatial;
// Secondary beryl and phenakite receive ordinary studio lighting. Their
// absorption bands do not switch when the alexandrite changes colour.
render_mode unshaded, cull_back;
uniform float lamp : hint_range(0.0,1.0) = 0.0;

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
    vec3 out_n = frame*n;
    vec3 sky = normalize(frame*(reflect(-eye,n)+p*0.062));
    float low = smoothstep(-0.41,0.49,out_n.y-0.44*out_n.x);
    float light = clamp(0.27+0.38*low+0.27*q.y/h-0.21*q.x-0.17*q.z,0.01,1.0);
    float edge = 1.0-clamp(dot(eye,n),0.0,1.0);
    float crown = smoothstep(0.49,0.94,middle.y/h);
    float cover = smoothstep(-0.12,0.49,p.y/h);
    vec3 cold = vec3(0.93,0.98,1.04);
    vec3 warm = vec3(1.09,0.78,0.52);
    vec3 source = mix(cold,warm,lamp);
    vec3 silica = mix(vec3(0.51,0.376,0.238),vec3(0.41,0.456,0.512),seed);
    vec3 extinction = mix(vec3(0.39,0.51,0.66),vec3(0.63,0.48,0.42),seed);
    if (emerald) {
        extinction = mix(vec3(3.73,0.52,1.44),vec3(4.28,0.62,1.03),seed);
        silica = mix(vec3(0.009,0.181,0.084),vec3(0.026,0.39,0.202),crown);
    }
    float optical = (0.36+t)*(0.78+scatter*0.78-0.17*crown);
    vec3 trans = exp2(-extinction*optical);
    float fracture = 0.23+0.47*etch.b+0.39*veil.a-0.21*etch.r;
    float shade = (0.24+0.43*scatter)*(0.22+COLOR.g)*(0.46+0.47*low);
    vec3 body = silica*shade+trans*(0.01+0.53*light*light);
    body += mix(vec3(0.18),silica,0.52)*(veil.a+fracture)*0.13;
    body *= 0.32+0.45*COLOR.g+0.45*etch.b;
    vec3 key = normalize(vec3(-0.67,0.46,0.59));
    float panel = smoothstep(0.91,0.984,dot(key,sky))+0.60*smoothstep(0.949,0.988,sky.y);
    float glint = (0.03+0.048*low+0.43*panel)*(0.56+0.93*COLOR.b+0.22*etch.g);
    float hair = 1.0-smoothstep(0.016,0.082,abs(fract(middle.y*0.99+0.19*veil.b)-0.58));
    body *= 1.0-0.17*hair;
    if (emerald) {
        float zone = smoothstep(0.42,0.93,fract(0.67+1.4*middle.y/h+0.066*veil.b));
        body += 0.18*trans*zone*(0.43+etch.b);
        source = mix(source,vec3(0.89,0.99,0.84),0.44);
    }
    vec3 spec = vec3(glint+0.15*pow(edge,4.0));
    ALBEDO = ((emerald ? 1.0 : 1.14)*body+spec)*(0.21+0.79*cover)*source;
}
