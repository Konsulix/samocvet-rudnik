// Native, air-filled capillaries give the shared Rutile gene the look of
// tubes in beryl. Intersect the actual needle axes with the refracted ray.
float sample_id(float x) { return fract(37.32*fract(x*0.37871+0.452)*fract(x*0.6277+0.135)); }

vec4 tubes(vec3 p, vec3 d, float reach, float h, vec3 u, float pixel, vec3 absorption) {
    vec3 n = cross(u,vec3(0,1,0));
    vec4 result = vec4(0.0);
    for (int j=0; j<10; ++j) {
        float a = sample_id(float(j)+24.7*phase);
        float b = sample_id(float(j)*1.95+phase*16.7);
        float c = sample_id(float(j)+38.1+phase);
        vec3 axis = u*(0.12*phase-0.058+(b-0.52)*0.037)+n*(0.098*a-0.041);
        vec3 base = 1.28*(a-0.5)*u+1.04*(c-0.5)*n;
        vec2 delta = p.xz-base.xz-axis.xz*(p.y-h*0.5);
        vec2 speed = d.xz-axis.xz*d.y;
        float t = -dot(delta,speed)/max(0.00001,dot(speed,speed));
        if (t<0.0 || t>=reach) continue;
        float z = (p.y+t*d.y)/h;
        float tip = min(z-0.067-0.36*c,0.97-0.31*b-z);
        if (tip<0.0) continue;
        vec2 q = delta+t*speed;
        float width = (0.009+0.019*b*b)*smoothstep(0.0,0.037,tip);
        float dist = length(q);
        float mask = 1.0-smoothstep(max(0.0,width-0.82*pixel),width+0.94*pixel,dist);
        mask *= min(1.0,1.78*width/pixel);
        float sign_v = sign(q.x*speed.y-q.y*speed.x);
        float wall = 1.0-smoothstep(0.0,0.72,abs(dist/max(0.0001,width)-0.58));
        float glare = smoothstep(0.32,0.78,0.71*a+0.14*sign_v+0.26*sin(z*17.0+c*61.0));
        vec3 metal = mix(vec3(0.89,0.50,0.14),vec3(0.74,0.92,1.0),smoothstep(0.28,0.57,c));
        vec3 colour = metal*(0.031+0.43*glare+0.47*wall*(0.42+glare));
        colour *= exp2(-absorption*t*0.36);
        result = mix(result,vec4(colour,1.0),mask*0.92);
    }
    return vec4(result.rgb/max(result.a,0.0001),result.a);
}

vec4 old_face(vec3 q, vec3 w, float top, float k, vec3 tint, float lod) {
    vec3 gap = abs(w-abs(hex_axes(q)));
    float ridge = min(max(gap.x,gap.y),max(min(gap.x,gap.y),gap.z));
    float cap = abs(top-q.y);
    vec3 ice = textureLod(veils,(q.xy+q.z*vec2(-0.49,0.73))*0.73+phase,lod).rgb;
    float plane = min(cap,lo(gap));
    vec4 film = phantom_layer(top-q.y,plane,min(ridge,cap),ice,tint,k);
    float line = 1.0-smoothstep(0.016,0.15,cap);
    film.a *= 0.36+0.55*line+0.18*ice.r;
    film.rgb *= 0.32+0.79*line+0.48*ice.g;
    return film;
}

vec4 memory_shell(vec3 p, vec3 d, float reach, float h, float k, vec3 colour, float lod) {
    vec3 w = widths[0].xyz*k;
    float top = h*(0.14+0.86*k);
    vec2 span = hex_segment(p,d,w,top);
    if (span.x>=reach || span.y<=max(0.0,span.x)) return vec4(0.0);
    vec4 a = vec4(0.0);
    vec4 b = vec4(0.0);
    if (span.x>0.0) a = old_face(p+d*span.x,w,top,k,colour,lod);
    if (span.y<reach) b = old_face(p+d*span.y,w,top,k,colour,lod);
    return phantom_pair(a,b,min(reach,span.y)-max(0.0,span.x));
}

#include "res://shaders/astra/aquamarine_tales.gdshaderinc"

// Each iteration of the heavy effects is inside its own mutually
// exclusive branch. Small neighbours never enter this function.
vec4 inclusion(vec3 p, vec3 d, vec3 view, float reach, float h, vec3 across, float seed,
        float pixel, float lod, vec3 absorption, float time) {
    if (deposit==1) {
        vec3 tint = phase<0.46 ? vec3(0.091,0.423,0.194) : vec3(0.87,0.94,0.99);
        vec4 a = memory_shell(p,d,reach,h,0.685,tint,lod);
        vec4 b = memory_shell(p,d,reach,h,0.485,tint*1.17,lod);
        vec4 ghost = phantom_pair(a,b,0.84);
        return vec4(ghost.rgb*exp2(-absorption*reach*0.21),ghost.a);
    }
    if (deposit==2) return tubes(p,d,reach,h,across,pixel,absorption);
    if (deposit==3) {
        vec4 layer = iris_veil(veils,striae,h,ICE,1.42,p,d,reach,across,seed,true,lod);
        return vec4(layer.rgb*exp2(-absorption*reach*0.148),layer.a);
    }
    if (deposit==4) {
        vec4 tree = dendrite(p,d,reach,across,h,pixel);
        return vec4(tree.rgb*exp2(-absorption*reach*0.17),tree.a);
    }
    if (deposit==6) return copper_current(p,d,reach,h,across,pixel,absorption,time);
    if (deposit==7) return inland_tide(p,d,reach,h,across,lod,absorption,time);
    if (deposit==8) return mantle(p,d,view,reach,h,across,lod,absorption,time);
    return vec4(0.0);
}
