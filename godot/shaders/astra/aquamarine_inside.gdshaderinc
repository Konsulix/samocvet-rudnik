#include "res://shaders/astra/common/loom.gdshaderinc"
#include "res://shaders/astra/common/rutile.gdshaderinc"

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
    if (deposit==2) {
        vec4 thread = rutile(p,d,reach,pixel,frame,0.36);
        return vec4(thread.rgb*exp2(-absorption*reach*0.15),thread.a);
    }
    if (deposit==3) {
        vec4 layer = iris_veil(veils,striae,h,ICE,1.11,p,d,reach,across,seed,true,lod);
        return vec4(layer.rgb*exp2(-absorption*reach*0.148),layer.a);
    }
    if (deposit==4) {
        vec4 tree = dendrite(p,d,reach,across,h,pixel);
        return vec4(tree.rgb*exp2(-absorption*reach*0.17),tree.a);
    }
    if (deposit==6) return loom(p,d,reach,pixel,frame,absorption*0.39,time);
    if (deposit==7) return inland_tide(p,d,reach,h,across,lod,absorption,time);
    if (deposit==8) return mantle(p,d,view,reach,h,across,lod,absorption,time);
    return vec4(0.0);
}
