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
    float path = reach*(0.59+0.82*COLOR.r+1.12*veil);
    float inner = 1.0-smoothstep(0.36,0.72,level+0.19*(dust.b-0.5));
    float ledge = smoothstep(0.68,0.715,second.y/h+0.055*layers.x);
    path *= (0.77+0.63*inner+0.36*ledge);
    vec3 dye = honey ? vec3(0.236,1.089,3.116) : vec3(2.42,0.966,0.771);
    vec3 tint = exp2(-path*dye);
    vec3 milk = honey ? vec3(0.54,0.251,0.094) : vec3(0.096,0.267,0.395);
    float clear = 0.25+0.69*side*side+0.21*COLOR.g;
    vec3 scatter = mix(milk,vec3(0.528,0.48,0.41),clamp(0.69*veil*level+0.17*COLOR.r,0.0,1.0));
    vec3 body = mix(tint*clear,scatter,0.29+0.33*veil)*(0.114+0.64*facet+0.34*side);
    float growth = honey ? second.y/h : mid.x+0.12*mid.z;
    if (honey) {
        float layer_depth = mid.y/h+0.17*(mid.x+mid.z)+0.051*(dust.b-0.50);
        float front = smoothstep(0.44,0.54,layer_depth)-smoothstep(0.63,0.652,layer_depth);
        float band = 1.0-smoothstep(0.0,0.064,abs(layer_depth-0.625));
        vec3 amber = vec3(0.481,0.172,0.051)*exp2(-0.49*path*dye);
        body = mix(body,amber,0.38*front);
        body += (vec3(0.071,0.061,0.054)+tint*0.137)*band*(0.39+0.63*dust.b);
        body += vec3(0.083,0.057,0.031)*smoothstep(0.32,0.73,level)*(1.0-COLOR.a);
    }
    float seam = abs(sin(growth*14.0+2.0*dust.b));
    float layer = (1.0-smoothstep(0.05,0.38+0.37*fwidth(growth),seam));
    body *= 0.69+0.52*layers.x+0.21*layer;
    body += vec3(0.12,0.119,0.103)*dust.a*facet;
    vec3 r = frame*reflect(-eye,n);
    float silk = smoothstep(0.72,0.979,dot(r,normalize(vec3(-0.81,0.53,0.16))));
    float rim = smoothstep(0.85,0.994,dot(r,normalize(vec3(0.68,0.45,-0.68))));
    float spec = (0.21*silk+0.35*rim+0.092*pow(1.0-clamp(dot(eye,n),0.0,1.0),5.0));
    float base = smoothstep(0.10,0.773,p.y/h);
    body += vec3(spec)*(0.56+0.74*dust.b)+vec3(0.024)*(1.0-COLOR.a);
    vec3 shadow = honey ? vec3(0.12,0.06,0.10) : vec3(0.039,0.048,0.097);
    float depth = 1.0-smoothstep(0.02,0.65,UV.x*10.0);
    body = mix(body,shadow,0.41*(1.0-base)+0.19*depth);
    // Narrow, pearly cleavage planes catch the lamp above the rock.
    float flash = (1.0-smoothstep(0.0,0.13,abs(r.x+0.28*r.y-0.64)))*max(0.0,r.y+0.21);
    body += vec3(0.111,0.132,0.147)*flash*(0.42+dust.b);
    body += (honey ? vec3(0.143,0.061,0.017) : vec3(0.029,0.053,0.074))*level*veil;
    ALBEDO = body*(0.23+0.77*base)*(0.61+0.31*COLOR.g)*(honey ? 0.83 : 0.94);
}
