shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D cells : repeat_disable, filter_nearest;
uniform sampler2D growth : repeat_enable, filter_linear_mipmap;
uniform float depth;
uniform float span;
uniform vec3 dye;
varying vec3 site;
varying float joint_distance;
varying flat float window_id;
varying flat mat3 frame;
varying flat vec4 spin;
#include "res://shaders/astra/common/optics.gdshaderinc"
#include "res://shaders/astra/olivine_sky.gdshaderinc"

void vertex() {
    mat3 m=mat3(MODELVIEW_MATRIX);
    site=CUSTOM0.xyz;
    joint_distance=step(0.00001,abs(abs(site.z)-depth*0.946));
    window_id=CUSTOM0.w;
    spin=CUSTOM1;
    frame=mat3(normalize(m*rotate_by(spin,vec3(1,0,0))),
               normalize(m*rotate_by(spin,vec3(0,1,0))),
               normalize(m*rotate_by(spin,vec3(0,0,1))));
}

vec4 region(vec2 q,float side) {
    vec2 uv=q/span+vec2(0.5);
    if (max(abs(uv.x-0.5),abs(uv.y-0.5))>=0.5) return vec4(0);
    uv.y=(uv.y+step(side,0.0))*0.5;
    return textureLod(cells,uv,0.0)*vec4(255.,0.4,1.,1.);
}

vec3 back_normal(vec4 cell,float side) {
    vec2 v=cell.ba*2.0-1.0;
    float r=dot(v,v);
    return vec3(2.*v,side*(1.0-r))/(1.0+r);
}

void fragment() {
    vec3 p=site;
    vec3 eye=normalize(transpose(frame)*VIEW);
    vec3 n=normalize(transpose(frame)*NORMAL);
    float hand=sign(n.z);
    float key=COLOR.r;
    float wear=COLOR.b;
    vec2 pos=p.xy*1.52+vec2(key,COLOR.g);
    vec4 skin=texture(growth,pos);
    float edge=clamp(COLOR.a*1.78,0.,1.);
    n=normalize(n+vec3(skin.rg-0.50,0.0)*(0.024+0.086*wear+0.101*edge)+vec3(p.xy-UV,0)*0.20);
    float cosine=clamp(dot(n,eye),0.0,1.0);
    vec3 ray=refract(-eye,n,0.5988);
    float start=min(2.0,(depth*0.946+abs(p.z))/max(0.008,-hand*ray.z));
    float t=start;
    vec4 hit=region(p.xy+ray.xy*t,-hand);
    // Refine from the inner rim to the actual rear crown. There is only
    // one atlas read for each candidate, even at a folded margin.
    for (int i=0;i<2;i++) {
        if (abs(hit.r-window_id)>0.42) break;
        vec3 n2=back_normal(hit,-hand);
        vec2 uv=(p.xy+t*ray.xy)/span+0.5;
        vec2 sample_xy=((floor(uv*512.)+0.5)/512.-0.5)*span;
        vec3 point=vec3(sample_xy,-hand*hit.g);
        float speed=dot(ray,n2);
        if (speed<0.042) break;
        t=clamp(dot(point-p,n2)/speed,start,2.0);
        hit=region(p.xy+ray.xy*t,-hand);
    }
    bool metal=abs(hit.r-window_id)>0.42;
    if (metal) {
        float a=0.0;
        float b=t;
        for (int i=0;i<5;i++) {
            float mid=(a+b)*0.5;
            if (abs(region(p.xy+ray.xy*mid,-hand).r-window_id)>0.42) b=mid;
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
    vec3 k=mix(dye,vec3(1.12,1.57,5.13),smoothstep(0.43,0.93,key));
    k=mix(k,vec3(2.56,1.39,4.61),0.76*(1.0-smoothstep(0.03,0.26,key)));
    k=mix(k,vec3(2.09,1.34,4.79),0.18);
    float scale=(0.82+COLOR.g*0.79+1.12*(haze-0.45))*(1.06-0.14*edge);
    vec3 sigma=k*vec3(1.0,1.08,0.88)*scale*4.91;
    vec3 tint=exp2(-k*0.99);
    vec3 trans=exp2(-sigma*t);
    vec3 normal=normalize(back_normal(hit,-hand)+vec3(rear.xy-UV,0)*0.38);
    vec3 out_d=refract(ray,-normal,1.67);
    if (dot(out_d,out_d)<0.001) out_d=reflect(ray,normal);
    vec3 daylight=landscape(frame*out_d,frame*rear,wear);
    float key_light=clamp(0.43+dot(frame*n,vec3(-0.61,0.72,0.11)),0.0,1.0);
    if (metal) {
        float reflectance=smoothstep(-0.48,0.57,(frame*reflect(ray,n)).y);
        daylight=vec3(0.017,0.016,0.013)+vec3(0.53,0.39,0.21)*reflectance*fracture.g;
    }
    vec3 body=trans*(daylight+vec3(0.031))+(1.0-trans)*tint*(0.055+0.24*haze)*(0.27+key_light);
    float feather=(growth_band.a+0.71*fracture.a)*(0.19+0.46*wear);
    body+=feather*(0.58*tint+vec3(0.083))*smoothstep(0.0,0.09,t);
    // Narrow iron films creep in from a cracked margin. Only the part
    // crossed before leaving this cell can interrupt the back light.
    vec3 plane=normalize(vec3(key-0.57,COLOR.g-0.33,0.66));
    float denom=dot(plane,ray);
    float distance_in=-dot(p-vec3(UV,0),plane)/(denom+(denom<0.?-0.0001:0.0001));
    if (distance_in>0.0 && distance_in<t) {
        vec3 a=p+ray*distance_in;
        vec2 st=(a.xy+a.z*vec2(0.52,-0.47))*vec2(0.94,1.34)+vec2(key,COLOR.g);
        vec4 vein=textureLod(growth,st,max(0.,lod-1.0));
        float narrow=1.0-smoothstep(0.009,0.027+pixel,abs(vein.b-0.61));
        float flake=smoothstep(0.38,0.86,vein.g+vein.a*0.48);
        float gap=smoothstep(0.0,0.04,min(distance_in,t-distance_in));
        vec3 iron=vec3(0.76,0.61,0.38)*exp2(-sigma*distance_in)*pow(vein.r,3.0);
        body=mix(body,iron,clamp((0.35*narrow+0.34*flake)*gap,0.,0.58));
    }
    float f=0.061+0.76*pow(1.0-cosine,5.0);
    vec3 mirror=normalize(frame*(reflect(-eye,n)+p*0.68));
    vec3 gloss=studio(mirror,0.043+wear*0.087+edge*0.05)*f*0.74;
    float joint=0.33+0.67*smoothstep(0.,0.57,joint_distance);
    ALBEDO=shoulder((1.0-f)*body+shoulder(gloss,0.091,0.20)*(0.76-0.36*edge),0.46,0.41)*joint;
}
