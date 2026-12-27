// Records in the optically active volume of the main rhomb. The common
// maps expect a growth axis with zero at the foot of the crystal.
#include "res://shaders/astra/common/dendrite.gdshaderinc"
#include "res://shaders/astra/common/iris_veil.gdshaderinc"
#include "res://shaders/astra/common/zoned.gdshaderinc"
#include "res://shaders/astra/common/phantom.gdshaderinc"
#include "res://shaders/astra/common/rainbow.gdshaderinc"
uniform int record_kind;
uniform sampler2D veil_clouds : repeat_enable, filter_linear_mipmap;
uniform sampler2D veil_scratches : repeat_enable, filter_linear_mipmap;
uniform mat3 window_axes;
uniform vec3 inclusion_center;
uniform vec2 window_span;

vec4 inclusion(vec3 p, vec3 d, float reach, vec3 dye, float salt, float lod) {
    vec3 local = (p-inclusion_center)*window_axes;
    vec3 ray = d*window_axes;
    float height = window_span.y*1.59;
    float distance = clamp(-local.z*sign(ray.z)/max(abs(ray.z),0.0001),0.0,reach);
    local.y += 0.53*height;
    vec4 mark;
    if (record_kind==2) {
        mark = dendrite(local,ray,reach,vec3(1,0,0),height,exp2(lod)/188.0);
        mark.rgb += vec3(0.041,0.007,0.009)*min(1.0,distance);
    } else {
        mark = iris_veil(veil_clouds,veil_scratches,height,vec3(1.0,0.77,0.61),0.94,
                local,ray,reach,vec3(1,0,0),salt,true,lod+0.36*distance);
        mark.rgb = mix(mark.rgb,vec3(0.21,0.119,0.14),0.17);
        mark.a *= 0.88;
    }
    mark.rgb *= exp2(-dye*distance);
    return mark;
}

// Deposit frost on the two actual intersections with the old shell.
// Use the second nearest face to locate the sharp, mineral-rich lip.
vec4 cherry_shell(vec3 local, mat3 a, mat3 b, float radius, vec3 dust) {
    vec3 q = abs(local*a);
    vec3 r = abs(local*b);
    float face = max(hi(q),hi(r));
    float next = max(min(hi(q),hi(r)),max(sum3(q)-hi(q)-lo(q),sum3(r)-hi(r)-lo(r)));
    float ridge = max(0.0,face-next);
    return phantom_layer(max(0.0,radius-local.y),abs(face-radius),
            ridge,dust,vec3(0.74,0.238,0.211),radius);
}

// Exact near and far event for each band. A ray travelling almost
// parallel to a layer sees a much longer, milkier path inside it.
vec2 interval(float u,float rate,float limit,float lo_layer,float hi_layer) {
    float q = abs(rate)<0.00001 ? 0.00001 : rate;
    vec2 ends_v = (vec2(lo_layer,hi_layer)-u)/q;
    return clamp(vec2(min(ends_v.x,ends_v.y),max(ends_v.x,ends_v.y)),0.0,limit);
}

vec4 bands(vec3 p,vec3 d,float reach,float inv_height,vec3 filter_v,float fleck,float shift) {
    float r = d.y*inv_height;
    float near = clamp((0.39+shift-p.y*inv_height)*sign(r)/max(0.0001,abs(r)),0.0,reach);
    vec3 zone = p+d*near;
    vec3 swirls = textureLod(mist,zone.xz*0.25+shift,1.36).rgb;
    float q = p.y*inv_height+0.026*(fleck-0.44)+0.048*(swirls.r-0.46);
    vec2 a = interval(q,r,reach,0.341+shift,0.399+shift+0.019*swirls.g);
    vec2 b = interval(q,r,reach,0.521+shift,0.539+shift);
    vec2 c = interval(q,r,reach,0.276+shift,0.285+shift);
    vec3 dist = vec3(a.y-a.x,b.y-b.x,c.y-c.x);
    float span = dot(dist,vec3(1.0,1.65,1.39));
    float surface = min(a.y>a.x ? a.x : reach,min(b.y>b.x ? b.x : reach,c.y>c.x ? c.x : reach));
    vec3 color = mix(vec3(0.92,0.82,0.77),vec3(1.0,0.52,0.49),0.47*fleck);
    vec3 dye = vec3(0.0);
    float shadow = growth_zones(q+0.48*r*reach-shift,swirls.r,fleck,
            vec3(0.46,1.08,0.83),vec3(0.08,0.45,0.33),dye);
    vec3 transmission = exp2(-filter_v*surface-dye);
    color *= 1.0-0.27*shadow;
    float milk = 1.0-exp2(-span*(5.2+5.76*swirls.g));
    return vec4(color*(0.38+0.21*fleck)*transmission,milk*(0.69+0.32*swirls.r));
}
