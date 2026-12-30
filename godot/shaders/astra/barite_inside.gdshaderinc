#include "res://shaders/astra/common/phantom.gdshaderinc"
#include "res://shaders/astra/common/iris_veil.gdshaderinc"

uniform int buried = 0;
uniform sampler2D iris_cloud : repeat_enable, filter_linear_mipmap;
uniform sampler2D iris_scratches : repeat_enable, filter_linear_mipmap;

// A dusting along an earlier termination. Its hem follows the two
// unequal shoulders rather than a horizontal band on the tablet.
vec4 old_face(vec3 at, float seed, float lod) {
    vec2 gaps = (cuts.xy-at.x*vec2(1,-1)*profile.x)/profile.y-at.y;
    float below = radii.y-at.y;
    float roof = max(0.0,min(below,min(gaps.x,gaps.y)))/radii.x;
    float edge = min(roof,(radii.x-abs(at.x))/radii.x);
    vec2 coord = at.xy+at.z*vec2(-0.74,0.87);
    vec4 dust = textureLod(satin,coord*0.68+vec2(seed,phase),lod+0.79);
    vec3 grain = vec3(dust.b,dust.a,0.56*textureLod(seams,coord*0.40-seed,lod).r);
    vec3 salt = mix(vec3(0.16,0.24,0.31),vec3(0.77,0.74,0.59),0.38+0.46*dust.b);
    vec4 layer = phantom_layer(below/radii.x,roof,edge,grain,salt,radii.y/radii.x);
    float ridge = (1.0-smoothstep(0.012,0.058,edge))*smoothstep(-0.84,0.36,at.y/radii.y);
    layer.a = max(layer.a,0.58*ridge);
    layer.rgb += ridge*vec3(0.15,0.20,0.23);
    return layer;
}

// Clip the inside segment against a smaller, offset copy of all eight
// side planes and both cleavage faces. The eye may see both walls.
vec4 old_table(vec3 p, vec3 d, float reach, float seed, float lod, vec3 absorb) {
    vec3 scale = vec3(0.61+0.12*seed,0.63+0.12*phase,0.42+0.19*seed);
    vec3 center = vec3((seed-0.5)*0.21,-0.092,0.11-phase*0.27)*radii;
    vec3 start = (p-center)/scale;
    vec3 ray = d/scale;
    vec3 inverse = safe3(ray);
    vec3 middle = -start*inverse;
    vec3 span = radii*abs(inverse);
    float enter = max(0.0,big3(middle-span));
    float last = min(reach,small3(middle+span));
    if (enter>=last) return vec4(0);
    vec4 rate = CAP_X*(ray.x*profile.x)+CAP_Y*(ray.y*profile.y);
    vec4 gap = cuts-CAP_X*(start.x*profile.x)-CAP_Y*(start.y*profile.y);
    last = min(last,small4(arrive(gap,rate)));
    vec4 back = gap/max(vec4(0.00001),-rate);
    enter = max(enter,-small4(mix(back,vec4(100),step(vec4(0),rate))));
    if (enter>=last) return vec4(0);
    vec4 a = old_face(start+ray*enter,seed,lod);
    vec4 b = old_face(start+ray*last,seed+0.31,lod+0.45);
    a.rgb *= exp2(-absorb*enter);
    b.rgb *= exp2(-absorb*last);
    return phantom_pair(a,b,(last-enter)/radii.z);
}

vec3 inclusion(vec3 body, vec3 p, vec3 d, float reach, float seed, float lod,
               vec3 absorb, float haze) {
    if (buried==1) {
        vec4 ghost = old_table(p,d,reach,seed,lod,absorb);
        return mix(body,ghost.rgb,ghost.a*(0.68-0.23*haze));
    }
    // Fit the common inclined fracture to the width and actual depth
    // of this cell. Scale the refracted direction and path together.
    vec3 units = vec3(1.09,1.54,0.49)/radii;
    vec3 local = p*units+vec3(0,1.54,0);
    vec3 ray = d*units;
    vec4 veil = iris_veil(iris_cloud,iris_scratches,3.08,PEARL,0.89,
        local,normalize(ray),length(ray)*reach,vec3(1,0,0),seed,true,lod+0.29);
    vec3 tint = exp2(-0.52*absorb*reach);
    vec3 pearl = mix(veil.rgb,vec3(dot(veil.rgb,vec3(0.31,0.43,0.26))),0.28);
    float gap = smoothstep(0.13,0.86,veil.a);
    return mix(body,tint*pearl,veil.a*(0.24+0.36*gap-0.13*haze));
}
