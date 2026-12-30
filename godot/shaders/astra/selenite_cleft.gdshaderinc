// Coordinates belong to blade zero, including behind a younger step.
// The same physical segment bounds all four types of buried deposits.
#include "res://shaders/astra/common/phantom.gdshaderinc"
#include "res://shaders/astra/common/iris_veil.gdshaderinc"
#include "res://shaders/astra/common/dendrite.gdshaderinc"
#include "res://shaders/astra/common/rutile.gdshaderinc"

uniform sampler2D iris_cloud : repeat_enable, filter_linear_mipmap;
uniform sampler2D iris_detail : repeat_enable, filter_linear_mipmap;

// Both sides of the oblique growth shell. Its cap repeats the cleavage
// slope of the parent. Subtle terraces keep the milky rim from reading
// like a line painted on the broad face.
vec4 ghost_skin(vec3 at,vec3 half_size,vec3 offset,float slope,float lod,float seed) {
    vec3 q = at-offset;
    vec3 dist = half_size-abs(q);
    float ridge = min(dist.x,dist.z);
    float below = half_size.y-q.y;
    vec4 ply = textureLod(tissue,vec2(q.x+q.z*0.49,q.y+slope*q.x)*vec2(0.65,0.42)+seed,lod+0.38);
    vec3 grain = vec3(ply.r*0.82,ply.g,ply.a*0.44);
    vec4 layer = phantom_layer(below,below,ridge,grain,vec3(0.73,0.88,0.93),half_size.y);
    float lip = 1.0-smoothstep(0.0,0.075,min(dist.x,below));
    float feather = smoothstep(0.01,0.75,q.y+half_size.y);
    layer.a = clamp(layer.a+lip*(0.26+0.46*ply.g),0.0,0.94)*feather;
    return layer;
}

vec4 ghost(vec3 p,vec3 d,float reach,float lod) {
    vec4 lead = forms[0];
    float slope = lead.z;
    float seed = lead.w;
    float h = lead.x-abs(slope);
    vec3 half_size = vec3(0.62+0.09*seed,h*0.292,lead.y*0.54);
    vec3 offset = vec3(0.037-0.09*seed,h*(0.42+0.052*seed),0);
    vec3 o = vec3(p.x,p.y-p.x*slope,p.z);
    vec3 u = vec3(d.x,d.y-d.x*slope,d.z);
    vec3 rec = mix(vec3(-1),vec3(1),step(vec3(0),u))/max(abs(u),vec3(0.00001));
    vec3 a = (offset-half_size-o)*rec;
    vec3 b = (offset+half_size-o)*rec;
    vec3 near_v = min(a,b);
    vec3 far_v = max(a,b);
    float t = max(near_v.x,max(near_v.y,near_v.z));
    float end = min(far_v.x,min(far_v.y,far_v.z));
    if (min(end,reach)<=max(t,0.0)) return vec4(0);
    vec4 front = ghost_skin(o+u*t,half_size,offset,slope,lod,seed);
    vec4 rear = ghost_skin(o+u*end,half_size,offset,slope,lod+0.67,seed+0.19);
    front.a *= step(0.0,t);
    rear.a *= step(end,reach);
    front.rgb *= exp2(-dye*max(0.0,t)*0.63);
    rear.rgb *= exp2(-dye*end*0.63);
    return phantom_pair(front,rear,end-t);
}

vec4 cleft(vec3 p,vec3 d,float reach,float lod,float layer) {
    vec4 lead = forms[0];
    float pixel = exp2(lod)/225.0;
    vec3 across = vec3(1,0,0);
    if (inclusion==4) return ghost(p,d,reach,lod);
    if (inclusion==3) {
        return rutile(p,d,reach,pixel,frame,0.49);
    }
    if (inclusion==1) {
        // A smaller, deeper colony follows a second cleavage.
        vec3 start = p-vec3(0,0,lead.y*layer);
        float h = lead.x;
        if (layer<0.0) {
            start.x = -start.x+0.26;
            d.x = -d.x;
            h *= 0.79;
        }
        vec4 branch = dendrite(start,d,reach,across,h,pixel);
        branch.rgb += vec3(0.17,0.049,0.013)*(1.0-branch.a)*branch.a;
        return branch;
    }
    if (inclusion==2) {
        vec4 veil = iris_veil(iris_cloud,iris_detail,lead.x,PEARL,1.52,p,d,reach,across,lead.w,true,lod);
        veil.rgb *= exp2(-dye*0.26*reach);
        return veil;
    }
    return vec4(0);
}
