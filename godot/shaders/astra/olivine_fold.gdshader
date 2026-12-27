shader_type spatial;
render_mode unshaded, cull_back;

// The prism is a chain of convex intervals. Passing a joint changes the
// local axes, not the refractive index. Only the outside faces reflect.
uniform vec4 side_axis[25];
uniform vec4 deep_axis[25];
uniform vec4 joints[26];
uniform vec4 runs[25];
uniform vec4 crowns[18];
uniform int last_run;
uniform float bevel;
uniform float width;
uniform float phase;
uniform float wear;
uniform vec3 dye;
uniform sampler2D growth : repeat_enable, filter_linear_mipmap;
varying vec3 site;
varying flat int section;
varying flat mat3 frame;
const vec4 spin=vec4(0,0,0,1);
#include "res://shaders/astra/common/optics.gdshaderinc"
#include "res://shaders/astra/olivine_sky.gdshaderinc"
#include "res://shaders/astra/olivine_bed.gdshaderinc"

void vertex() {
    mat3 m=mat3(MODELVIEW_MATRIX);
    frame=mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    section=int(round(UV.y));
    site=VERTEX;
}

float signed_dist(vec3 p,vec4 plane) {
    return dot(p,plane.xyz)-plane.w;
}

vec2 xz_at(vec3 p,int i) {
    return vec2(signed_dist(p,side_axis[i]),signed_dist(p,deep_axis[i]));
}

// Use the two joint planes as coordinates so the growth marks meet
// exactly even where the compressed inside of a bend is much shorter.
vec3 crystal_at(vec3 p,int i) {
    vec2 uv=xz_at(p,i);
    float a=signed_dist(p,joints[i]);
    float b=-signed_dist(p,joints[i+1]);
    return vec3(uv.x,(runs[i].x+runs[i].y*a/max(1e-5,a+b))/width,uv.y);
}

float towards(vec3 p,vec3 ray,vec4 plane) {
    float speed=dot(plane.xyz,ray);
    return speed<0.00001 ? 32.0 : -signed_dist(p,plane)/speed;
}

vec4 walls(vec3 p,vec3 ray,int i,vec2 xz,vec2 d) {
    vec4 r=vec4(d,d.x+d.y,d.x-d.y);
    vec4 s=vec4(xz,xz.x+xz.y,xz.x-xz.y);
    vec4 t=(vec4(1,1,bevel,bevel)-s*sign(r))/max(abs(r),vec4(1e-6));
    float stop_at=min(min(t.x,t.y),min(t.z,t.w));
    vec4 side=step(t,vec4(stop_at))*sign(r);
    vec3 n=side_axis[i].xyz*(side.x+side.z+side.w)+deep_axis[i].xyz*(side.y+side.z-side.w);
    if (i==0 || i==last_run) {
        int base=(i==0 ? 0 : 9);
        for (int j=0;j<9;j++) {
            vec4 cut=crowns[base+j];
            float hit=towards(p,ray,cut);
            if (hit<stop_at) { stop_at=hit; n=cut.xyz; }
        }
    }
    return vec4(n,stop_at);
}

// Integral of a linear ramp. Evaluate the difference at both endpoints
// of the ray, including segments that cross an entire narrow growth band.
float ramp_integral(float u) {
    float x=clamp(u,0.0,1.0);
    return 0.5*x*x+max(0.0,u-1.0);
}

float fraction(float a,float b,float start,float size) {
    vec2 u=(vec2(a,b)-start)/size;
    return abs(u.x-u.y)<0.001 ? clamp(u.x,0.0,1.0) :
            (ramp_integral(u.x)-ramp_integral(u.y))/(u.x-u.y);
}

vec4 traverse(vec3 p,vec3 ray,inout int id,inout vec3 depth) {
    float t=0.0;
    vec3 n=vec3(0,1,0);
    for (int k=0;k<25;k++) {
        vec2 xz=xz_at(p,id);
        vec2 d=vec2(dot(ray,side_axis[id].xyz),dot(ray,deep_axis[id].xyz));
        vec4 wall=walls(p,ray,id,xz,d);
        vec4 low=-joints[id];
        vec4 high=joints[id+1];
        float a=towards(p,ray,low);
        float b=towards(p,ray,high);
        float end=max(t,min(wall.w,min(a,b)));
        vec2 l=xz+t*d;
        vec2 h=xz+end*d;
        float g=l.x+0.18*l.y;
        float f=h.x+0.18*h.y;
        float iron=fraction(g,f,-0.43,0.046)-fraction(g,f,-0.29,0.062);
        float vein=fraction(g,f,0.36,0.093)-fraction(g,f,0.68,0.047);
        float stress=clamp(0.38*length(runs[id].zw)+0.48*dot((l+h)*0.5,runs[id].zw),0.0,1.0);
        vec3 sigma=mix(dye,vec3(0.96,1.68,5.51),max(vein*0.81,stress));
        sigma+=vec3(0.74,2.1,2.61)*iron;
        depth+=sigma*(end-t);
        t=end;
        if (wall.w<=min(a,b)) { n=wall.xyz; break; }
        if (a<b) {
            if (id==0) { n=low.xyz; break; }
            id--;
        } else {
            if (id==last_run) { n=high.xyz; break; }
            id++;
        }
    }
    return vec4(normalize(n+vec3(1e-8)),t);
}

void fragment() {
    int id=section;
    vec3 q=crystal_at(site,id);
    vec3 n=normalize(transpose(frame)*NORMAL);
    vec3 eye=normalize(transpose(frame)*VIEW);
    float cosine=clamp(dot(eye,n),0.0,1.0);
    vec3 x=normalize(side_axis[id].xyz);
    vec3 z=normalize(deep_axis[id].xyz);
    vec2 uv=vec2(q.x*0.47+q.z*0.36,q.y*0.115)+phase;
    vec4 etch=texture(growth,uv);
    float pixel=clamp(min(length(dFdx(site)),length(dFdy(site)))/width,0.0001,0.13);
    float lod=clamp(log2(262.*pixel),0.0,5.0);
    float chip=COLOR.r;
    float matte=clamp(wear*(0.39+etch.b*0.56+etch.a*0.63)+chip*0.91,0.,1.);
    vec3 grain=x*(etch.r-0.5)+z*(etch.g-0.5);
    vec3 rough=grain*(0.029+0.14*matte+0.39*chip)+(x*q.x+z*q.z)*(0.022+0.04*wear);
    vec3 facet=normalize(n+rough*smoothstep(0.02,0.29,cosine));
    vec3 p=site-0.00008*n;
    vec3 ray=refract(-eye,facet,0.5988);
    vec3 depth=vec3(0);
    vec4 hit=traverse(p,ray,id,depth);
    vec3 rear=p+hit.w*ray;
    vec3 exit_n=hit.xyz;
    vec3 last=ray;
    float path=hit.w;
    if (dot(last,exit_n)<0.803) {
        last=reflect(ray,exit_n);
        rear-=0.00013*exit_n;
        vec4 back=traverse(rear,last,id,depth);
        rear+=last*back.w;
        exit_n=back.xyz;
        path+=back.w;
    }
    vec3 r=refract(last,-exit_n,1.67);
    float trapped=1.0-smoothstep(0.765,0.84,dot(last,exit_n));
    if (dot(r,r)<0.0001) r=reflect(last,exit_n);
    vec3 light=landscape(frame*r,frame*rear,wear);
    vec3 bounce=frame*reflect(last,exit_n);
    vec3 vn=frame*exit_n;
    float back=clamp(0.43+0.38*vn.y-0.31*vn.x+0.32*bounce.y-0.22*bounce.x+0.29*(frame*site).y,0.,1.);
    float direct=clamp(0.39+dot(frame*facet,vec3(-0.56,0.67,0.2))+0.19*(frame*site).y,0.018,1.0);
    vec4 fog=textureLod(growth,uv*vec2(0.76,1.37)+0.12*rear.xy+phase,lod);
    vec4 dust=textureLod(growth,rear.yz*1.41+rear.xx*0.63-phase,lod);
    float haze=0.64*fog.b+0.36*dust.b;
    float milk=clamp((0.08+wear*0.71)*smoothstep(0.23,0.91,haze+0.13*wear),0.,1.);
    float density=(0.97+0.48*(haze-0.44)+0.14*(wear-0.41))*pow(0.62/width,0.78);
    vec3 transmission=exp2(-depth*density);
    vec3 tint=exp2(-depth*(0.97/max(0.0001,path)));
    light=mix(light,light*(0.11+0.28*back)+vec3(0.25*back*back),trapped);
    light=mix(light,vec3(0.046+0.27*direct+0.16*dust.b),milk*0.34);
    vec3 body=light*transmission;
    body+=tint*(1.0-transmission)*(0.026+0.27*back*back+0.096*milk)*(direct+0.35);
    body+=(fog.a+0.54*dust.a)*(0.04+0.46*wear)*(tint+vec3(0.10))*(direct+0.42);
    body+=milk*(vec3(0.029,0.031,0.01)+tint*0.06)*(direct+0.33);
    if (chip>0.5) body=mix(body,(vec3(0.068)+0.46*tint)*(direct+0.24)*(0.32+etch.b+0.26*etch.a),0.63);
    float graze=pow(1.0-cosine,5.0);
    float f=0.063+0.63*graze;
    vec3 mirror=normalize(frame*(reflect(-eye,facet)+site*0.54));
    vec3 glass=studio(mirror,0.027+matte*0.084+chip*0.093)*f*(1.0-0.32*matte);
    vec3 gaps=vec3(1.0-abs(q.x),1.0-abs(q.z),bevel-abs(q.x)-abs(q.z));
    float seam=(COLOR.g>0.5 ? lo(gaps) : (gaps.x+gaps.y+gaps.z-lo(gaps)-hi(gaps)));
    float lip=1.0-smoothstep(0.003,0.018+pixel,seam);
    glass+=vec3(0.84,0.91,1.0)*(0.047*graze+lip*0.047+chip*0.021);
    vec3 local=bed_inv*site;
    float contact=0.16+0.84*smoothstep(-0.03,0.53*width,local.y-upper_surface(local));
    ALBEDO=((1.0-f)*body+glass)*contact;
}
