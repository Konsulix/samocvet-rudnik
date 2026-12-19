shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D fields : repeat_enable, filter_linear_mipmap;
uniform bool honey;
uniform int count;
uniform vec4 planes[16];
varying vec4 point;
varying flat mat3 frame;

vec3 swivel(vec4 q,vec3 p) {
    return p+2.0*cross(q.xyz,cross(q.xyz,p)+q.w*p);
}

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m*swivel(CUSTOM1,vec3(1,0,0))),
                 normalize(m*swivel(CUSTOM1,vec3(0,1,0))),
                 normalize(m*swivel(CUSTOM1,vec3(0,0,1))));
    point = CUSTOM0;
}

void fragment() {
    vec3 n = normalize(transpose(frame)*NORMAL);
    vec3 eye = normalize(transpose(frame)*VIEW);
    float h = point.w;
    vec3 p = point.xyz;
    vec3 stretch = vec3(1,1.0/h,1);
    vec3 ray = refract(-eye,n,honey ? 0.62 : 0.61);
    float reach = 20.0;
    vec3 back = n;
    for (int j=0; j<16; j++) {
        if (j>=count) break;
        vec4 cut = planes[j];
        vec3 a = cut.xyz*stretch;
        float speed = dot(ray,a);
        if (speed<=0.00001) continue;
        float t = (cut.w-dot(p,a))/speed;
        if (t<reach) {
            reach = max(0.0,t);
            back = normalize(a);
        }
    }
    vec3 second = p+ray*reach;
    vec3 mid = p+ray*reach*0.41;
    vec2 sample_at = mid.xy+vec2(-0.6,0.53)*mid.z;
    vec4 dust = texture(fields,sample_at*vec2(0.48,0.31)+COLOR.r);
    vec2 layers = texture(fields,vec2(mid.x+0.61*mid.z,mid.y)*vec2(0.57,0.09)+COLOR.b).ba;
    float level = clamp(mid.y/h,0.0,1.0);
    float facet = clamp(0.45+dot(frame*n,vec3(-0.51,0.57,0.116)),0.09,1.0);
    float side = clamp(0.45+dot(frame*back,vec3(-0.56,0.44,-0.23)),0.0,1.0);
    float veil = 0.33*dust.b+0.51*layers.x+0.63*dust.a;
    float path = reach*(0.39+0.67*COLOR.r+0.72*veil);
    vec3 dye = honey ? vec3(0.114,0.79,2.38) : vec3(2.42,0.65,0.46);
    vec3 tint = exp2(-path*dye);
    vec3 milk = honey ? vec3(0.73,0.39,0.131) : vec3(0.191,0.42,0.542);
    float clear = 0.55+0.37*side+0.11*COLOR.g;
    vec3 scatter = mix(milk,vec3(0.71,0.68,0.66),clamp(veil*level+0.21*COLOR.r,0.0,1.0));
    vec3 body = mix(tint*clear,scatter,0.29+0.33*veil)*(0.16+0.74*facet+0.39*side);
    float growth = honey ? second.y/h : mid.x+0.12*mid.z;
    float seam = abs(sin(growth*14.0+2.0*dust.b));
    float layer = (1.0-smoothstep(0.05,0.38+0.37*fwidth(growth),seam));
    body *= 0.82+0.22*layers.x+0.119*layer;
    body += vec3(0.12,0.119,0.103)*dust.a*facet;
    vec3 r = frame*reflect(-eye,n);
    float silk = smoothstep(0.72,0.979,dot(r,normalize(vec3(-0.81,0.53,0.16))));
    float rim = smoothstep(0.85,0.994,dot(r,normalize(vec3(0.68,0.45,-0.68))));
    float spec = (0.32*silk+0.51*rim+0.19*pow(1.0-clamp(dot(eye,n),0.0,1.0),5.0));
    float base = smoothstep(0.03,0.61,p.y/h);
    body += vec3(spec)*(0.56+0.74*dust.b)+vec3(0.043)*(1.0-COLOR.a);
    ALBEDO = body*(0.27+0.73*base)*(0.65+0.22*COLOR.g);
}
