// Only the selected, exposed crystal runs the extra ray intersection.
#include "res://shaders/astra/common/phantom.gdshaderinc"
#include "res://shaders/astra/common/iris_veil.gdshaderinc"
uniform int phantom_id = -1;
uniform int veil_id = -1;
uniform sampler2D veil_clouds : repeat_enable, filter_linear_mipmap;
uniform sampler2D veil_scratches : repeat_enable, filter_linear_mipmap;

// Before the final growth the crystal had only its two polar forms.
// The opposite sides hold different amounts of pale sulphide dust.
vec4 blende_shell(vec3 p, int id, float size, float salt, float lod) {
    vec4 wall=tetra(p);
    vec4 dist=min(plus_t[id]*size-wall,minus_t[id]*size+wall)*.57735;
    vec2 nearest=min(dist.xy,dist.zw);
    float ridge=min(max(nearest.x,nearest.y),min(max(dist.x,dist.z),max(dist.y,dist.w)));
    vec3 speck=textureLod(flux,p.xy*.81+vec2(-.43,.57)*p.z+salt,lod+.38).rgb;
    float summit=size*plus_t[id].x-wall.x;
    vec4 layer=phantom_layer(summit*.57735,summit*.57735,ridge,speck,vec3(1.,.81,.61),size);
    float rim=1.-smoothstep(.009,.058,ridge+.023*(speck.r-.5));
    layer.rgb*=.34+.31*rim;
    layer.a=max(layer.a*.65,.58*rim)*(.64+.55*speck.r);
    return layer;
}

vec3 early_blende(vec3 body, vec3 point, vec3 ray, float reach, int id,
                  vec3 dye, float salt, float lod, float haze) {
    float size=.448+.103*salt;
    vec3 p=unwarp(point,habits[id].x);
    vec3 d=unwarp(ray,habits[id].x);
    vec4 slope=tetra(d);
    vec4 inverse_rate=1./max(abs(slope),vec4(.00001));
    vec4 offset=tetra(p)*sign(slope);
    vec4 upper=mix(minus_t[id],plus_t[id],step(vec4(0.),slope));
    vec4 lower=minus_t[id]+plus_t[id]-upper;
    float front=max4((-lower*size-offset)*inverse_rate);
    float rear=min4((upper*size-offset)*inverse_rate);
    float span=min(reach,rear)-max(0.,front);
    if (span<=0.) return body;
    vec4 a=blende_shell(p+d*front,id,size,salt,lod);
    vec4 b=blende_shell(p+d*rear,id,size,salt,lod+.63);
    a.a*=smoothstep(.0,.072,front);
    b.a*=smoothstep(.0,.072,reach-rear);
    b.rgb*=exp2(-.51*dye*span);
    vec4 ghost=phantom_pair(a,b,span);
    vec3 over=exp2(-dye*(.074+.69*max(0.,front)));
    float reflection=colour==3 ? 1.57 : 1.09;
    return mix(body,body*.17+over*ghost.rgb*reflection,ghost.a*(.91-.33*haze));
}

vec3 healed_blende(vec3 body, vec3 point, vec3 ray, float reach, vec3 dye,
                   float salt, float lod, float haze) {
    // Measure the depth of the common veil in this grain's actual units.
    // Here Y runs vertically in specimen space, centred at the old core.
    float seed=.13+.73*salt;
    vec3 across=normalize(vec3(1.,0.,.61*(phase-.5)));
    vec3 u=normalize(across+vec3(0.,(seed-.5)*1.74+(seed>.5 ? .39 : -.39),0.));
    vec3 v=normalize(vec3(0.,1.,0.)-u*u.y+cross(across,vec3(0.,1.,0.))*(.17+seed*.42));
    vec3 plane=cross(u,v);
    float rate=dot(plane,ray);
    if (abs(rate)<.04) return body;
    float t=(.32*seed-.16-dot(point,plane))/rate;
    if (t<=0. || t>=reach) return body;
    vec4 feather=iris_veil(veil_clouds,veil_scratches,2.,vec3(.82,.71,.55),1.21,
            point+vec3(0.,1.06,0.),ray,reach,across,seed,true,lod+.63);
    vec3 over=exp2(-dye*(.053+.39*t));
    return mix(body,body*.44+feather.rgb*over*1.25,feather.a*(.84-.38*haze));
}
