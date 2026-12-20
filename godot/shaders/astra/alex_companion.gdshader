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

// The alternating long and short vertices form two triads of faces.
// Follow an internal ray to either the body or a sloping terminal facet.
vec4 triad(vec3 p,vec3 d,float h,float slope,float tip,float side) {
    vec2 a = vec2(1.36986,0.27828*side);
    vec2 b = -0.5*a+vec2(-a.y,a.x)*0.866025;
    mat3 axes = mat3(vec3(a.x,0,a.y),vec3(b.x,0,b.y),vec3(-a.x-b.x,0,-a.y-b.y));
    vec3 u = p*axes;
    vec3 v = d*axes;
    vec3 body = max(vec3(0.001),1.0-u)/max(v,vec3(0.00001));
    vec3 cap = max(vec3(0.001),tip+(h-p.y)*slope-u)/max(v+d.y*slope,vec3(0.00001));
    vec3 times = min(body,cap);
    float t = min(times.x,min(times.y,times.z));
    vec3 normal = axes*step(times,vec3(t));
    if (t>=min(cap.x,min(cap.y,cap.z))) normal.y = slope;
    return vec4(normalize(normal),t);
}

void fragment() {
    bool emerald = UV.y>0.5;
    float seed = UV.x;
    float h = stone.w;
    vec3 p = stone.xyz;
    vec3 n = normalize(transpose(frame)*NORMAL);
    vec3 eye = normalize(transpose(frame)*VIEW);
    vec4 etch = texture(lattice,vec2(p.x-0.72*p.z,0.24*p.y)*0.63+seed);
    if (!emerald) n = normalize(n+0.12*(etch.rgb-vec3(0.5)));
    vec3 d = refract(-eye,n,emerald ? 0.63 : 0.60);
    vec3 speed = bars(d);
    vec3 limit = (0.866025-bars(p)*sign(speed))/max(abs(speed),vec3(0.00001));
    float cap = (d.y>0.0 ? h-p.y : p.y+0.84)/max(abs(d.y),0.00001);
    float t = max(0.0,min(cap,min(limit.x,min(limit.y,limit.z))));
    vec3 rear = vec3(0.0,sign(d.y),0.0);
    if (!emerald) {
        vec4 a = triad(p,d,h,-UV.y,COLOR.a,1.0);
        vec4 b = triad(p,d,h,-UV.y,COLOR.a,-1.0);
        vec4 side = (a.w<b.w) ? a : b;
        t = min(cap,side.w);
        if (side.w<cap) rear = side.xyz;
    }
    vec3 middle = p+d*t*0.49;
    vec3 q = p+t*d;
    vec4 veil = texture(lattice,0.32*middle.xy+vec2(-0.15,0.13)*middle.z+seed);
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
    } else {
        vec3 view_out = frame*rear;
        vec3 mirror = normalize(frame*(reflect(d,rear)+0.13*q));
        float window = smoothstep(-0.16,0.67,mirror.y-0.53*mirror.x);
        float face = smoothstep(0.04,0.78,view_out.y-0.51*view_out.x);
        float slit = 1.0-smoothstep(0.022,0.14,abs(mirror.x+0.46-0.33*mirror.y));
        float beam = 0.024+0.55*window+0.47*face+0.52*slit;
        float mist = smoothstep(0.34,0.98,scatter+0.21*veil.a);
        body = mix(body,trans*beam*(0.62+0.69*veil.b),0.72-0.43*mist);
        body += (0.014+0.14*veil.a)*vec3(0.88,0.93,1.0);
        float bar = 1.0-smoothstep(0.023,0.14,abs(sky.x-0.71));
        glint += 0.38*bar*smoothstep(-0.39,0.41,sky.z)*(1.0-0.32*etch.b);
    }
    vec3 spec = vec3(glint+0.15*pow(edge,4.0));
    ALBEDO = ((emerald ? 1.0 : 1.14)*body+spec)*(0.21+0.79*cover)*source;
}
