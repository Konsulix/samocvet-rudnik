shader_type spatial;
// One opaque surface resolves transmission, one internal reflection,
// any inclusion and finally the moving white reflection of the front face.
render_mode unshaded, cull_back;

varying vec3 site;
varying vec3 local_p;
varying flat vec4 spin;
varying flat mat3 frame;
uniform sampler2D jardin : repeat_enable, filter_linear_mipmap;
uniform float phase;
uniform vec3 absorption;
uniform int heart;
uniform bool zoned = false;
uniform int phantom_style;
uniform bool young = false;

#define ECLIPSE_MOTION 1.0
#include "res://shaders/astra/common/crystal.gdshaderinc"
#include "res://shaders/astra/common/rainbow.gdshaderinc"
#include "res://shaders/astra/common/zoned.gdshaderinc"
#include "res://shaders/astra/common/sprout.gdshaderinc"
#include "res://shaders/astra/emerald_bed.gdshaderinc"
#include "res://shaders/astra/emerald_ray.gdshaderinc"
#include "res://shaders/astra/skull_volume.gdshaderinc"

void vertex() {
    mat3 m=mat3(MODELVIEW_MATRIX);
    local_p=CUSTOM0.xyz;
    spin=CUSTOM1;
    site=VERTEX;
    frame=mat3(normalize(m*rotate_by(spin,vec3(1,0,0))),
               normalize(m*rotate_by(spin,vec3(0,1,0))),
               normalize(m*rotate_by(spin,vec3(0,0,1))));
}

// The reflected banks have finite width. Reflections cross the side
// and the flat table at different angles as the card turns.
vec3 studio(vec3 r,float blur) {
    float a=panel(r,vec3(-0.74,0.47,0.48),vec3(0.544,0,0.839),vec2(0.075,0.39),blur);
    float b=panel(r,vec3(0.91,0.26,0.32),vec3(0.331,0,-0.944),vec2(0.046,0.49),blur);
    float c=panel(r,vec3(0.05,0.94,-0.34),vec3(0.995,0,0.09),vec2(0.61,0.064),blur*0.84);
    float d=panel(r,vec3(-0.819,0.22,-0.53),vec3(-0.544,0,0.839),vec2(0.04,0.53),blur*0.61);
    float e=panel(r,vec3(0.32,0.77,0.554),vec3(0.865,0,-0.5),vec2(0.41,0.024),blur*0.58);
    float sky=smoothstep(-0.21,0.58,r.y)+0.87*smoothstep(0.50,0.95,-r.z);
    return vec3(1.0,0.944,0.83)*(7.17*a+5.23*e+0.013)+vec3(0.68,0.89,1.0)*(7.76*b+6.01*c+6.42*d+0.19*sky);
}

float segment(float t,float reach) {
    return smoothstep(0.0,0.047,min(t,reach-t));
}

float meet(vec3 p,vec3 ray,vec3 n,float offset) {
    float r=dot(ray,n);
    return (offset-dot(n,p))/(r+(r<0.0 ? -0.00001 : 0.00001));
}

#include "res://shaders/astra/emerald_garden.gdshaderinc"

// A healed fissure has dark islands, a glassy lip and scattered sparks.
// The intersection moves with the refracted chord, not with surface UVs.
vec3 feather(vec3 body, vec3 p, vec3 ray, float reach, vec3 dye, float seed,
             vec3 n, float offset, float scale, float amount, float lod) {
    float t=meet(p,ray,n,offset);
    if (t<=0.0 || t>=reach) return body;
    vec3 at=p+ray*t;
    vec3 along=normalize(cross(vec3(0,1,0),n));
    vec3 across=cross(normalize(n),along);
    vec2 uv=vec2(dot(at,along),dot(at,across)*1.51)*scale+seed;
    vec4 leaf=textureLod(jardin,uv,lod);
    vec3 step_n=normalize(n+vec3(leaf.rg*0.24-0.12,0.0));
    vec3 gloss=frame*reflect(ray,step_n);
    float gap=abs(dot(ray,step_n));
    float speck=clamp(leaf.a-0.018,0.0,1.0);
    float base=segment(t,reach)*amount*smoothstep(0.05,0.22,gap);
    float mirror=0.1+0.67*smoothstep(0.03,0.76,gloss.y-0.41*gloss.x);
    float streak=1.0-smoothstep(0.004,0.074,abs(leaf.b-0.46));
    float lip=(speck*0.89+0.046*streak+0.023*leaf.b)*mirror;
    float dark=smoothstep(0.36,0.83,speck+0.24*leaf.g)*(1.0-mirror);
    vec3 dust=exp2(-dye*t*0.81)*vec3(0.76,0.97,0.90);
    return body*(1.0-base*min(0.75,0.73*dark+0.17*speck))+dust*base*lip*(0.54+0.64*(1.0-gap));
}

void fragment() {
    if (grow_on>0.5 && grow_h < -999.0) discard;
    int id=int(round(UV.x));
    float radius=UV.y;
    float h=habit[id].x;
    float seed=COLOR.r;
    float wear=COLOR.g;
    float nick=step(0.49,COLOR.b)*(1.0-step(0.83,COLOR.b));
    float bevel=step(0.84,COLOR.b);
    vec3 p=local_p*0.99992;
    vec3 n=normalize(transpose(frame)*NORMAL);
    vec3 eye=normalize(transpose(frame)*VIEW);
    vec3 u=normalize(cross(abs(n.y)>0.88 ? vec3(0,0,1) : vec3(0,1,0),n));
    vec3 v=cross(n,u);
    vec2 face=vec2(dot(p,u),dot(p,v));
    vec4 skin=texture(jardin,face*vec2(0.41,0.31)+vec2(seed,COLOR.a));
    float cosine=clamp(dot(eye,n),0.0,1.0);
    float pixel=clamp(min(length(dFdx(p)),length(dFdy(p))),0.0002,0.096);
    float lod=clamp(log2(186.0*pixel),0.0,4.0);
    float etch=clamp(wear*(0.24+skin.b+skin.a*0.81)+nick,0.0,1.0);
    // Filter the two spacings separately. Unresolved striations used
    // to turn a long softbox reflection into a dotted line on a turn.
    float spacing=fwidth(face.x);
    float step_v=sin(face.x*231.0+2.9*skin.b+seed*3.1)*(1.0-smoothstep(0.005,0.015,spacing));
    step_v+=0.63*sin(face.x*98.0+skin.b*7.0)*(1.0-smoothstep(0.013,0.033,spacing));
    vec3 distortion=(u*(skin.r-0.5)+v*(skin.g-0.5))*(0.012+0.084*etch+0.34*nick);
    distortion+=u*step_v*(0.002+0.005*wear)*(1.0-abs(n.y));
    distortion+=vec3(p.x,p.y/h,p.z)*(0.018+0.063*wear);
    n=normalize(n+distortion*smoothstep(0.018,0.23,cosine));
    vec3 ray=refract(-eye,n,0.633);
    vec3 sigma=absorption*vec3(1.0-0.10*abs(ray.y),1.0+0.183*abs(eye.y),1.0-0.25*abs(ray.y));
    float change=0.0;
    if (heart==10 && id==0) sigma=eclipse_density(eye,ray,sigma,change);
    float gain=1.0;
    float wet_depth=0.0;
    float gas=0.0;
    vec4 drop=vec4(0.0);
    vec3 water_ray=ray;
    if (heart==9 && id==0) {
        drop=fluid(p,-water_ray,seed,exp2(-sigma*0.52),ray,gain,wet_depth,gas);
    }
    vec4 first=depart(p,ray,id);
    vec3 path=rotate_by(spin,ray)*radius;
    float bed=bed_limit(site,path,first.w);
    bool buried=bed<first.w;
    float reach=min(first.w,bed);
    vec3 q=p+ray*reach;
    vec3 exit_n=first.xyz;
    vec3 last=ray;
    vec3 rear=q;
    float leg=0.0;
    float tir=buried ? 0.0 : 1.0-smoothstep(0.735,0.815,dot(exit_n,ray));
    bool on_bone=bone_origin.w>0.0;
    if (tir>0.0 && radius>=(on_bone ? 0.058 : 0.15) && !young) {
        vec3 bounce=reflect(ray,exit_n);
        vec4 back=depart(q-0.0009*exit_n,bounce,id);
        float ground=bed_limit(site+path*reach,radius*rotate_by(spin,bounce),back.w);
        leg=min(back.w,ground);
        if (tir>0.47) {
            buried=ground<back.w;
            last=bounce;
            exit_n=back.xyz;
            rear=q+leg*bounce;
        }
    }
    vec3 exit_p=site+radius*rotate_by(spin,rear-p);
    vec3 escape=refract(last,-exit_n,1.58);
    float trapped=1.0-smoothstep(0.738,0.82,dot(last,exit_n));
    if (dot(escape,escape)<0.001) escape=reflect(last,exit_n);
    vec4 through=vec4(0.0);
    if (buried) through=vec4(bed_light(exit_p),1);
    else if (trapped<0.999 && !young && radius>0.125) through=beyond(exit_p,rotate_by(spin,escape),id,sigma);
    if (on_bone && radius>0.036 && trapped<0.999) {
        // The root penetrates the cleft. Start just inside the rear wall.
        vec3 start=exit_p-min(0.048,0.31*radius*reach)*rotate_by(spin,last);
        through=exit_bone(start,rotate_by(spin,escape),through);
    }

    // Non-uniform absorption along the path. Long chords and a second
    // mirrored leg are deeper green than the lip of the same prism.
    vec3 mid=p+ray*reach*0.53;
    vec2 sample_plane=abs(n.x)>0.68 ? mid.zy-mid.x*vec2(0.4,0.09) : mid.xy+mid.z*vec2(0.33,-0.19);
    vec4 cloud=texture(jardin,sample_plane*0.31+seed);
    vec4 trail=texture(jardin,(rear.zy+rear.x*vec2(0.61,0.33))*0.40+COLOR.a);
    vec4 mist=texture(jardin,face*vec2(0.62,0.27)-seed);
    float haze=0.48*cloud.b+0.31*trail.b+0.21*mist.b;
    if (on_bone) haze=mix(0.445,haze,0.46);
    float y=0.5+0.5*mix(mid.y,p.y,0.39)/h;
    float basal=rooted ? 1.0-smoothstep(0.08,0.435,y+0.12*(cloud.b-0.51)) : 0.0;
    float white=basal*0.36;
    if (zoned) {
        white+=growth_zones(y,cloud.b,seed,vec3(-1.78,-0.66,-0.72),vec3(0.89,0.54,-0.62),sigma);
        sigma=max(vec3(0.19),sigma*(1.0-0.49*white));
    }
    float shade=0.77+0.42*radius+0.32*(seed-0.5)+0.21*(wear-0.36)+0.89*(haze-0.47);
    vec3 dye=sigma*max(0.24,shade+0.15*basal);
    if (on_bone) dye*=0.73-0.18*through.a;
    float thickness=reach+leg*tir*0.86;
    vec3 transmit=exp2(-dye*thickness);
    vec3 tint=exp2(-sigma*0.94);
    vec3 exit_dir=normalize(frame*(escape+0.69*radius*rear));
    vec3 b=frame*exit_n;
    vec3 lit=frame*reflect(last,exit_n);
    float back=clamp(0.29+0.39*b.y-0.26*b.x+0.36*lit.y-0.29*lit.x+0.33*(frame*vec3(rear.x,rear.y/h,rear.z)).y,0.02,1.0);
    float key=clamp(0.41+dot(frame*n,vec3(-0.46,0.53,0.18))+0.18*(frame*p).y,0.045,1.0);
    float edge=4.0*tir*(1.0-tir);
    float sky=smoothstep(0.18,0.48,exit_dir.y-exit_dir.x*0.5);
    float bank=1.0-smoothstep(0.067,0.49,abs(exit_dir.x+0.49-0.35*exit_dir.y));
    float light=0.022+0.76*back*back+0.34*sky+0.31*bank;
    vec3 incoming=vec3(light)+(1.0-trapped)*(0.33-0.19*wear)*studio(exit_dir,0.113);
    incoming=mix(incoming,through.rgb,through.a*(buried ? 1.0 : 1.0-trapped));
    float milk=clamp((0.08+0.79*wear)*smoothstep(0.34,0.81,haze+0.21*wear)+0.69*white,0.0,1.0);
    incoming=mix(incoming,vec3(0.076+0.28*key+0.17*trail.b),clamp(0.34*milk+0.46*edge,0.0,0.76));
    vec3 body=transmit*incoming;
    body+=tint*(1.0-transmit)*(0.033+0.25*back*back+0.098*milk+0.06*sky)*(0.31+key);
    float field=max(0.0,cloud.a+trail.a*0.72+mist.a*0.66-0.04)*(0.09+0.46*wear);
    if (on_bone) field*=0.37;
    body+=(vec3(0.054,0.071,0.052)+tint)*field*(0.32+key)*smoothstep(0.0,0.33,thickness);
    body+=(vec3(0.012,0.023,0.019)+tint*0.075)*milk*(0.31+0.78*key);
    if (radius>0.17 && !young) {
        body=feather(body,p,ray,reach,dye,seed,vec3(-0.76+seed,0.58,0.85),0.27-0.51*seed,0.27,0.24+wear*1.03,lod);
        body=feather(body,p,ray,reach,dye,COLOR.a,vec3(0.57,1.0,0.29),h*(0.63-0.98*COLOR.a),0.56,0.24+wear*0.87,lod);
    }
    if (id==0 && heart>0 && heart<9) body=garden_gene(body,p,ray,reach,h,dye,seed,pixel,lod);
    if (id==0 && heart==10) body=eclipse(body,p,ray,reach,1.0,dye*reach,tint,milk,change,seed);
    if (drop.a>0.0 && wet_depth<reach) {
        body=mix(body,body*gain+(drop.rgb+gas*(1.0-0.58*milk))*exp2(-dye*wet_depth),drop.a);
        body=halite_grain(body,p,water_ray,reach,wet_depth,dye,gas);
    }
    if (limonite) {
        float depth=min(reach*0.15,0.027+0.037*nick);
        vec3 at=site+depth*path;
        stain_crystal(at,at.y-elevation(at),radius,nick,bevel,key,tint,dye,depth,milk,body);
    }
    float graze=pow(1.0-cosine,5.0);
    float fresnel=0.051+0.51*graze;
    vec3 mirror=normalize(frame*(reflect(-eye,n)+p*radius*0.59));
    vec3 gloss=studio(mirror,0.033+wear*0.062+0.167*nick)*fresnel*(1.0-0.27*etch-0.24*nick);
    gloss+=vec3(0.91,0.95,1.0)*(0.052*graze+bevel*0.041+0.037*nick+0.051*length(distortion));
    if (irid_area>0.0) gloss+=rainbow(UV2,face,cosine,skin.rgb,seed,0.375);
    if (nick>0.0) {
        // Hackly, frosted fracture with a narrow fresh lip. Deeper breaks
        // expose successively larger curved steps behind the glassy ridges.
        vec2 st=face*vec2(0.47,1.42)+vec2(seed,COLOR.b);
        vec4 grit=textureLod(jardin,st,lod);
        vec2 arm=face+vec2(0.41-0.89*seed,0.78+0.26*seed);
        float arc=length(arm*vec2(1.0,1.65))+0.084*grit.b+0.015*skin.b;
        float terrace=sin(arc*47.0+1.6*grit.g);
        float step_lip=smoothstep(0.54,0.98,terrace)+0.71*grit.a;
        float rough=clamp(0.19+0.56*grit.b+0.35*grit.a+0.43*abs(skin.g-skin.r),0.0,0.91);
        vec3 fresh=vec3(0.068)+tint*(0.36+0.26*grit.b);
        fresh*=(0.22+key)*(0.47+0.76*skin.b+0.18*step_lip);
        if (heart==1 && id==0) rough*=0.69;
        body=mix(body,fresh,rough)+vec3(0.029,0.032,0.031)*step_lip*key;
    }
    float foot=rooted ? smoothstep(-0.025,0.57*radius,site.y-elevation(site)) : 1.0;
    if (on_bone) foot=0.28+0.72*smoothstep(-0.84,-0.05,p.y/h);
    ALBEDO=((1.0-fresnel)*body+gloss)*(0.27+0.73*foot);
    if (grow_on>0.5) {
        float pulse=step(0.0,bud_flash)*(1.0-smoothstep(2.71,4.23,bud_flash));
        float hot=max(pulse,smoothstep(0.0,0.38,grow_heat));
        vec3 light_bud=sprout_light(site,graze+nick,VIEW*mat3(VIEW_MATRIX*MODEL_MATRIX));
        ALBEDO+=light_bud*mix(0.14+0.29*seed,1.0,hot);
    }
}
