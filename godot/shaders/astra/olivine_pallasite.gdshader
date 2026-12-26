shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D cells : repeat_disable, filter_nearest;
uniform sampler2D growth : repeat_enable, filter_linear_mipmap;
uniform float depth;
uniform float span;
uniform vec3 dye;
varying vec3 site;
varying flat float window_id;
varying flat mat3 frame;
varying flat vec4 spin;
#include "res://shaders/astra/common/optics.gdshaderinc"
#include "res://shaders/astra/olivine_sky.gdshaderinc"

void vertex() {
    mat3 m=mat3(MODELVIEW_MATRIX);
    site=CUSTOM0.xyz;
    window_id=CUSTOM0.w;
    spin=CUSTOM1;
    frame=mat3(normalize(m*rotate_by(spin,vec3(1,0,0))),
               normalize(m*rotate_by(spin,vec3(0,1,0))),
               normalize(m*rotate_by(spin,vec3(0,0,1))));
}

vec2 region(vec2 q) {
    return textureLod(cells,q/span+vec2(0.5),0.0).rg*vec2(255.0,1);
}

void fragment() {
    vec3 p=site;
    vec3 eye=normalize(transpose(frame)*VIEW);
    vec3 n=normalize(transpose(frame)*NORMAL);
    vec3 q=p;
    float hand=sign(n.z);
    float key=COLOR.r;
    float wear=COLOR.b;
    vec2 pos=p.xy*1.52+vec2(key,COLOR.g);
    vec4 skin=texture(growth,pos);
    float edge=clamp(COLOR.a*1.78,0.,1.);
    n=normalize(n+vec3(skin.rg-0.50,0.0)*(0.024+0.086*wear+0.101*edge)+vec3(p.xy-UV,0)*0.20);
    float cosine=clamp(dot(n,eye),0.0,1.0);
    vec3 ray=refract(-eye,n,0.5988);
    float t=min(2.0,(depth+abs(p.z))/max(0.008,-hand*ray.z));
    vec2 hit=region(q.xy+ray.xy*t);
    bool metal=abs(hit.r-window_id)>0.42;
    if (metal) {
        float a=0.0;
        float b=t;
        for (int i=0;i<5;i++) {
            float mid=(a+b)*0.5;
            if (abs(region(p.xy+ray.xy*mid).r-window_id)>0.42) b=mid;
            else a=mid;
        }
        t=0.5*(a+b);
    }
    vec3 rear=p+ray*t;
    vec3 mid=p+ray*t*0.51;
    float pixel=clamp(min(length(dFdx(p)),length(dFdy(p))),0.00015,0.043);
    float lod=clamp(log2(1127.0*pixel),0.0,5.0);
    vec4 growth_band=textureLod(growth,1.19*(mid.xy+vec2(0.37,-0.21)*mid.z)+key,lod);
    vec4 fracture=textureLod(growth,1.71*(rear.xy+vec2(-0.58,0.51)*rear.z)-COLOR.g,lod);
    float haze=0.55*growth_band.b+0.45*fracture.b;
    vec3 k=mix(dye,vec3(0.73,1.44,6.09),smoothstep(0.24,0.73,key));
    k=mix(k,vec3(3.21,1.19,4.87),0.86*(1.0-smoothstep(0.02,0.25,key)));
    float scale=(0.61+COLOR.g*0.75+0.52*(haze-0.45))*(1.14-0.35*edge);
    vec3 sigma=k*scale*4.83;
    vec3 tint=exp2(-k*0.99);
    vec3 trans=exp2(-sigma*t);
    vec3 normal=normalize(vec3(rear.xy-UV,-hand*0.56));
    vec3 out_d=refract(ray,-normal,1.67);
    if (dot(out_d,out_d)<0.001) out_d=reflect(ray,normal);
    vec3 daylight=landscape(frame*out_d,frame*rear,wear);
    float key_light=clamp(0.43+dot(frame*n,vec3(-0.61,0.72,0.11)),0.0,1.0);
    if (metal) {
        float reflectance=smoothstep(-0.48,0.57,(frame*reflect(ray,n)).y);
        daylight=vec3(0.017,0.016,0.013)+vec3(0.53,0.39,0.21)*reflectance*fracture.g;
    }
    vec3 body=trans*(daylight+vec3(0.082))+(1.0-trans)*tint*(0.14+0.42*haze)*(0.47+key_light);
    float feather=(growth_band.a+0.71*fracture.a)*(0.24+0.56*wear);
    body+=feather*(0.51*tint+vec3(0.13))*smoothstep(0.0,0.09,t);
    float f=0.061+0.76*pow(1.0-cosine,5.0);
    vec3 mirror=normalize(frame*(reflect(-eye,n)+p*0.68));
    vec3 gloss=studio(mirror,0.043+wear*0.087+edge*0.05)*f;
    float seam=region(p.xy).g;
    float joint=1.0-0.67*smoothstep(0.81,1.0,seam);
    ALBEDO=((1.0-f)*body+gloss*(0.76-0.36*edge))*joint;
}
