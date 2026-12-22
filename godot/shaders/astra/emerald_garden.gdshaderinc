// The radius is one, with Y along the c axis. Every test is clipped
// against the first glass segment (including the rock and all fresh cuts).
uniform vec3 beryl_side;
uniform float wheel_level;
uniform vec4 halite;
uniform mat3 salt_axes;

// The daughter crystal lies wholly within the main wet cavity. Trace
// both ends of its chord in the same pocket basis as the gas and water.
vec3 halite_grain(vec3 body,vec3 p,vec3 ray,float reach,float wet,vec3 dye,float gas) {
    vec3 start=transpose(pocket_basis)*(rotate_by(spin,p)-pocket_origin);
    vec3 origin=transpose(salt_axes)*(start-halite.xyz);
    vec3 d=transpose(salt_axes)*transpose(pocket_basis)*rotate_by(spin,ray);
    vec3 inv=reciprocal(d);
    vec3 mid=-origin*inv;
    vec3 width=abs(inv)*halite.w;
    float a=hi(mid-width);
    float b=lo(mid+width);
    if (b<=a || a<wet || a>=reach) return body;
    vec3 entry=(origin+d*a)/halite.w;
    vec3 n=normalize(-sign(d)*step(vec3(a),mid-width));
    vec3 local=abs(entry)*(1.0-abs(n));
    float lip=smoothstep(0.53,0.99,hi(local));
    float thin=smoothstep(0.0,0.64*halite.w,b-a);
    vec3 glossy=studio_normal(pocket_basis*salt_axes*reflect(d,n));
    vec3 face_normal=studio_normal(pocket_basis*salt_axes*n);
    vec3 back=(origin+d*b)/halite.w;
    float step_v=0.5+0.5*sin(23.0*back.x+17.1*back.y+9.1*back.z);
    float lamp=0.31+0.54*face_normal.y+0.32*face_normal.z-0.31*face_normal.x;
    vec3 mineral=vec3(1.0,0.94,0.73)*(0.13+0.51*max(0.0,lamp)+0.84*lip+0.18*step_v);
    mineral+=bank_light(glossy)*0.27;
    return mix(body,body*0.28+mineral*exp2(-dye*a*0.59),thin*(0.78-0.24*min(gas,1.0)));
}
uniform sampler2D silk_map : repeat_enable, filter_linear_mipmap;
#include "res://shaders/astra/common/phantom.gdshaderinc"
#include "res://shaders/astra/common/iris_veil.gdshaderinc"
#include "res://shaders/astra/common/dendrite.gdshaderinc"

mat3 pocket_frame() {
    return mat3(beryl_side,vec3(0,1,0),cross(beryl_side,vec3(0,1,0)));
}

// Carbonaceous seams, not a surface asterism. The rays start at the
// corners of an early hexagon and fan out as the sector expands.
vec3 trapiche(vec3 body, vec3 p, vec3 ray, float reach, vec3 dye, float h,
              float seed, float lod) {
    float plane=wheel_level;
    float t=meet(p,ray,vec3(0.016,1,-0.032),plane);
    if (t<=0.0 || t>=reach) return body;
    vec3 q=p+ray*t;
    vec4 dust=textureLod(jardin,q.xz*0.68+seed,lod);
    vec4 grain=textureLod(jardin,q.xz*1.78-seed,lod+0.58);
    q.xz+=vec2(seed-0.47,0.59-seed)*0.141;
    q.xz+=0.038*(dust.rg-0.5)+0.014*(grain.rg-0.5);
    vec3 coord=abs(hex_axes(q));
    float spoke=lo(coord);
    float radius=hi(coord);
    float inner=0.16+0.22*seed;
    float margin=radius-inner;
    float f=0.69*dust.b+0.24*grain.g+0.26*dust.a;
    float distance=spoke-(0.009+0.057*max(0.0,margin)+0.041*f);
    float edge=max(distance,-margin);
    float ink=min(edge,abs(margin)-0.016-0.024*grain.b);
    float ring=1.0-smoothstep(-0.006,0.024,ink+0.065*(f-0.54));
    float border=1.0-smoothstep(0.001,0.053,abs(ink-0.032));
    float fan=1.0-smoothstep(0.017,0.145,edge);
    float sector=smoothstep(0.002,0.19,edge);
    vec3 black=vec3(0.003,0.010,0.007)*(0.4+1.5*grain.b);
    black+=vec3(0.164,0.099,0.032)*grain.a*grain.a*(0.39+0.91*dust.r);
    vec3 branch=body*(0.59+0.34*sector+0.31*f);
    branch+=vec3(0.068,0.24,0.089)*border*(0.34+0.92*f);
    branch+=vec3(0.046,0.17,0.083)*sector*(1.0-smoothstep(0.55,0.91,radius));
    branch=mix(branch,branch*(0.092+0.23*grain.a)+black,clamp(ring*0.81+fan*0.18,0.0,1.0));
    if (margin< -0.082) branch=body*0.48+vec3(0.006,0.053,0.029)*grain.b;
    return mix(body,branch,segment(t,reach)*(1.0-smoothstep(0.79,0.93,radius))*exp2(-0.21*t*dye.g));
}

// The displaced lamellae of a hanging well of malachite. A copper
// wave leaves the deepest one, runs up all four and vanishes at the lip.
vec3 stone_tide(vec3 body,vec3 origin,vec3 ray,float reach,vec3 dye,
                float h,float seed,float lod) {
    mat3 m=transpose(pocket_frame());
    vec3 p=m*origin;
    vec3 d=m*ray;
    float clock=TIME*0.68+phase;
    float flow=clock+sin(clock*0.51)*0.49;
    float height=min(1.63,h*0.91);
    for (int i=0;i<4;i++) {
        float k=float(i);
        vec3 n=vec3(-0.19+0.076*k,0.12-0.045*k,1.0);
        float t=meet(p,d,n,-0.43+0.282*k);
        if (t<=0.0 || t>=reach) continue;
        vec3 q=p+d*t;
        vec2 st=vec2(q.x,q.y/height-0.13);
        st-=vec2(0.13*cos(k*0.71+clock*0.56),0.065*sin(clock*0.41-k*0.91));
        st.x+=0.12*st.y+0.074*sin(st.y*6.1+flow*0.67+seed*3.0);
        st.y+=0.058*sin(st.x*8.15-flow*0.38);
        vec4 grit=textureLod(jardin,st*0.52+0.43*k+seed,lod);
        vec2 arc=st/max(0.001,length(st));
        float bend=0.084*arc.x*arc.y+0.047*sin(4.3*arc.x+5.4*arc.y+0.6*flow);
        float r=length(st)+bend+0.063*(grit.b-0.48);
        float home=0.174+0.173*k+0.066*sin(flow-k*1.196-arc.x*0.64);
        float dist=r-home;
        float alpha=1.0-smoothstep(0.057,0.139,abs(dist)+0.029*grit.g);
        if (alpha<=0.0) continue;
        float fine=0.5+0.5*sin(r*149.0+grit.r+2.7*sin(r*46.0)+k);
        float shell=0.5+0.5*cos(31.0*dist-0.61*k+0.56*fine);
        float rim=1.0-smoothstep(0.002,0.026,abs(dist-0.031+grit.b*0.01));
        float fire=pow(0.5+0.5*cos(r*8.71-2.0*flow+arc.x*1.6),7.0);
        vec3 malachite=mix(vec3(0.003,0.021,0.017),vec3(0.081,0.91,0.43),shell*shell*(0.46+0.43*fine));
        malachite*=0.28+0.62*grit.b+0.59*grit.a;
        malachite+=rim*mix(vec3(0.22,0.49,0.36),vec3(1.87,0.56,0.09),fire)*(0.48+0.82*grit.b);
        malachite+=fire*vec3(0.49,0.164,0.027)*(0.098+0.9*grit.a);
        body=mix(body,malachite*exp2(-dye*t*0.34),alpha*segment(t,reach)*0.94);
    }
    return body;
}

// An impossible succession of backlit mountain ridges on thin dark
// fractures. Each one crosses the ray at a different depth. The horizon
// stays level when the stone rolls and the light moves behind the ridges.
vec3 hidden_horizon(vec3 body,vec3 origin,vec3 ray,float reach,vec3 dye,
                  float h,float seed,float lod) {
    vec3 p=rotate_by(spin,origin);
    vec3 d=rotate_by(spin,ray);
    vec3 zenith=vec3(studio_normal(vec3(1,0,0)).y,studio_normal(vec3(0,1,0)).y,0);
    zenith=normalize(zenith+vec3(0.00001));
    vec3 side=cross(zenith,vec3(0,0,1));
    float clock=TIME*0.39+phase;
    float level=0.242+0.12*sin(clock*0.78);
    float source=0.46*sin(clock+1.6*seed);
    float size=clamp(h*0.91,0.84,1.35);
    for (int i=0;i<5;i++) {
        float j=float(i);
        float t=meet(p,d,vec3(0.075-0.034*j,-0.15+0.058*j,1.0),-0.55+0.244*j);
        if (t<=0.0 || t>=reach) continue;
        vec3 q=p+d*t;
        vec2 xy=vec2(dot(q,side),dot(q,zenith)/size);
        float l=xy.x;
        vec4 fog=textureLod(jardin,xy*vec2(0.63,1.12)+seed-vec2(clock*0.081,0.0),lod+0.36);
        float window=1.0-smoothstep(0.60,1.02,length(xy*vec2(1.06,1.0))+0.21*(fog.b-0.58));
        if (window<=0.0) continue;
        float x=l*(1.17-0.095*j)+seed*5.3-j*2.7;
        vec4 ridge=textureLod(jardin,vec2(x*0.61,0.205*j),lod);
        float peak=0.39-j*0.208+0.162*sin(x*3.51+1.24*sin(x*2.36));
        peak+=0.28*(ridge.b-0.5)+0.051*(ridge.g-0.5)+0.025*cos(x*21.4);
        float gap=xy.y-peak;
        float lit=exp2(-3.9*abs(l-source))*exp2(-3.6*abs(gap-level));
        vec3 color;
        float alpha;
        if (i==0) {
            float dist=length(vec2(l-source,(xy.y-level-0.093)*size));
            float sun=exp2(-4.0*dist);
            float disk=1.0-smoothstep(0.073,0.108,dist);
            float raylet=1.0+0.26*sin(34.0*l+17.0*xy.y+3.74*fog.b-clock);
            color=vec3(0.18,0.52,0.56)*fog.b+vec3(4.6,1.26,0.29)*sun*raylet;
            color+=vec3(3.2,2.4,1.26)*disk;
            alpha=0.53+0.44*sun;
        } else {
            float rock=1.0-smoothstep(-0.011,0.025,gap);
            float edge=1.0-smoothstep(0.001,0.029,abs(gap));
            // Cool silhouettes recede into mist. Only the crest catches gold.
            float mist=exp2(-abs(gap)*(gap>0.0 ? 9.0 : 19.0))*(0.29+0.43*fog.b);
            vec3 shade=mix(vec3(0.086,0.36,0.44),vec3(0.003,0.021,0.035),sqrt((j-1.0)/3.0));
            color=shade*(0.53+0.67*fog.b)+vec3(0.29,0.68,0.67)*mist;
            color+=vec3(1.44,0.63,0.18)*(0.17+1.74*lit)*(1.13-0.16*j)*edge;
            alpha=clamp(0.94*rock+0.80*mist+0.58*edge,0.0,1.0);
        }
        body=mix(body,color*exp2(-dye*t*0.21),alpha*window*segment(t,reach));
    }
    return body;
}

// The same hexagonal outline, captured partway through growth. A flat
// lid and a broken frill are deposited on both sides of the old crystal.
vec4 old_beryl(vec3 q,float top,float r,float t,float reach,vec3 dye,float seed,float lod) {
    if (t<=0.0 || t>=reach) return vec4(0.0);
    float below=top-q.y;
    float rim=abs(hi(abs(hex_axes(q)))-r);
    vec4 leaf=textureLod(jardin,(q.xy+vec2(0.41,-0.46)*q.z)*0.84+seed,lod);
    vec3 dust=vec3(leaf.b,leaf.r,leaf.a*0.68);
    vec3 hue=phantom_style==0 ? vec3(0.627,0.875,0.647) : vec3(0.058,0.19,0.028);
    vec4 ghost=phantom_layer(below,below+0.07*(leaf.b-0.44),rim,dust,hue,0.95);
    float ragged=0.25+0.78*smoothstep(0.12,0.76,leaf.b+0.28*leaf.a);
    ghost.a*=segment(t,reach)*(0.71+0.26*ragged);
    if (phantom_style==1) {
        ghost.a=max(ghost.a,segment(t,reach)*ragged*smoothstep(-0.2,0.62,below));
        ghost.rgb*=0.21+0.95*leaf.r;
    }
    ghost.rgb*=exp2(-dye*t*0.61);
    return ghost;
}

vec3 phantom_prism(vec3 body,vec3 p,vec3 d,float reach,float h,vec3 dye,float seed,float lod) {
    float radius=0.48+0.138*seed;
    float top=h*(0.26+0.16*seed);
    vec3 q=p-vec3(0.14*seed-0.06,0.0,0.04);
    vec3 a=hex_axes(q);
    vec3 b=hex_axes(d);
    float enter=-lo(ends(a,-b,radius));
    float leave=lo(ends(a,b,radius));
    float u=meet(q,d,vec3(0,1,0),top);
    float v=meet(q,d,vec3(0,1,0),-0.82*h);
    enter=max(enter,min(u,v));
    leave=min(leave,max(u,v));
    if (enter>=leave) return body;
    vec4 front=old_beryl(q+d*enter,top,radius,enter,reach,dye,seed,lod);
    vec4 back=old_beryl(q+d*leave,top,radius,leave,reach,dye,seed,lod);
    vec4 pair=phantom_pair(front,back,leave-enter);
    return mix(body,pair.rgb,pair.a);
}

#include "res://shaders/astra/common/loom.gdshaderinc"
#include "res://shaders/astra/common/rutile.gdshaderinc"

vec3 garden_gene(vec3 body,vec3 p,vec3 ray,float reach,float h,vec3 dye,float seed,float pixel,float lod) {
    if (heart==1) return trapiche(body,p,ray,reach,dye,h,seed,lod);
    vec3 start=p+vec3(0,h,0);
    if (heart==2) {
        vec4 wire=loom(start,ray,reach,pixel,frame,dye*0.31,TIME);
        return mix(body,wire.rgb,wire.a);
    }
    if (heart==3) return stone_tide(body,p,ray,reach,dye,h,seed,lod);
    if (heart==4) return hidden_horizon(body,p,ray,reach,dye,h,seed,lod);
    if (heart==5) return phantom_prism(body,p,ray,reach,h,dye,seed,lod);
    if (heart==6) {
        vec4 tree=dendrite(start,ray,reach,beryl_side,h*2.0,pixel);
        return mix(body,tree.rgb*exp2(-dye*min(0.17,0.25*reach)),tree.a);
    }
    if (heart==7) {
        vec4 iris=iris_veil(veils,silk_map,2.0*h,vec3(0.62,0.94,1.0),1.42,
                           start,ray,reach,beryl_side,seed,true,lod);
        return mix(body,iris.rgb*exp2(-dye*min(0.135,0.23*reach)),iris.a);
    }
    if (heart==8) {
        vec4 thread=rutile(start,ray,reach,pixel,frame,0.36);
        return mix(body,thread.rgb*exp2(-dye*min(0.17,0.25*reach)),thread.a);
    }
    return body;
}
