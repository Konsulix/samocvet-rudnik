shader_type spatial;
render_mode unshaded, cull_back;

const int CUTS = 21;
uniform vec4 cuts[252];
#include "res://shaders/astra/obsidian_contact.gdshaderinc"
uniform sampler2D melt : filter_linear_mipmap,repeat_enable;
#include "res://shaders/astra/obsidian_inclusions.gdshaderinc"
#include "res://shaders/astra/obsidian_moon.gdshaderinc"
uniform float patina;
varying vec3 local;
varying flat mat3 frame;
varying float occlusion;
varying float clearance;

void vertex() {
    int id=int(UV.x+0.5);
    vec4 q=spins[id];
    local=unwind(curls[id],to_frame(q,VERTEX-cores[id].xyz)/spans[id].xyz);
    float gap;
    occlusion=close_to_bed(VERTEX,-1,gap)*close_to_glass(VERTEX,id);
    clearance=gap;
    mat3 m=mat3(MODELVIEW_MATRIX);
    frame=mat3(normalize(m*rotate_q(q,vec3(1,0,0))),
               normalize(m*rotate_q(q,vec3(0,1,0))),
               normalize(m*rotate_q(q,vec3(0,0,1))));
}

// The exit root has a positive outward derivative. Squaring the support
// equation adds a second sheet. Discard its roots and keep the first exit.
vec4 traverse(int id, vec3 point, vec3 ray) {
    vec3 n=vec3(0.0,0.0,-1.0);
    float t=5.0;
    float len=length(point);
    float proj=dot(point,ray);
    float off=dot(point,point)-proj*proj;
    for (int i=0;i<CUTS;i++) {
        vec4 cut=cuts[id*CUTS+i];
        float v=dot(cut.xyz,ray);
        float k=cut.w;
        if (v+abs(k)<=0.0) continue;
        float g=max(1.0-dot(cut.xyz,point),k*len+0.0004);
        float a=v*v-k*k;
        float h=g+v*proj;
        float delta=h*h+a*off;
        if (delta<=0.0 || abs(a)<0.000001) continue;
        float at=(v*g+k*k*proj-k*sqrt(delta))/a;
        if (at>0.0 && at<t && (g-v*at)*k>=-0.000001) {
            t=at;
            n=cut.xyz+k*normalize(point+t*ray);
        }
    }
    return vec4(n,t);
}

float strip(vec3 r, vec3 dir, vec3 across, vec2 size, float blur) {
    vec2 p=vec2(dot(r,across),dot(r,cross(dir,across)));
    vec2 mask=1.0-smoothstep(size,size+blur,abs(p));
    return mask.x*mask.y*smoothstep(0.15,0.64,dot(r,dir));
}

// Broad sloping banks, a narrow return light and an unlit flag at front.
vec3 studio(vec3 r, float blur) {
    float daylight=smoothstep(-0.2,0.84,r.y+0.33*r.x);
    float edge=smoothstep(0.36,0.82,abs(r.x+0.24*r.y));
    float high=strip(r,vec3(-0.545,0.655,0.523),vec3(0.694,0.0,0.72),vec2(0.37,0.116),blur+0.052);
    float side=strip(r,vec3(0.88,0.12,0.461),vec3(0.465,0.0,-0.885),vec2(0.054,0.62),blur+0.068);
    float rim=strip(r,vec3(0.15,0.81,-0.565),vec3(0.967,0,0.255),vec2(0.59,0.16),blur+0.062);
    float kicker=strip(r,vec3(-0.975,-0.073,-0.207),vec3(-0.207,0,0.978),vec2(0.084,0.48),blur+0.048);
    float venetian=1.0-smoothstep(0.036,0.12+blur,abs(r.y-0.21*r.x+0.42));
    vec3 ambient=vec3(0.051,0.062,0.088)+vec3(0.29,0.353,0.455)*(0.32+daylight)*(edge+daylight)
            +vec3(0.75,0.85,1.0)*pow(max(0.0,-r.z),4.0);
    float v=r.y+0.48*r.x;
    float overcast=smoothstep(-0.02,0.64,v)*(1.0-smoothstep(0.59,0.70+blur,v));
    float return_light=(1.0-smoothstep(0.0,0.32+blur,abs(r.x-0.38*r.y+0.53)))*smoothstep(-0.6,0.3,r.y);
    ambient+=vec3(0.64,0.78,1.0)*(overcast*1.52+return_light*1.08+0.3*smoothstep(-0.16,0.45,-v))*max(0.0,r.z);
    return ambient+vec3(0.88,0.95,1.0)*(high*(2.25+8.1*max(r.y-0.31,0.0))+rim*4.5)
            +vec3(0.63,0.81,1.0)*side*6.2+vec3(1.0,0.834,0.679)*(kicker*3.6+venetian*edge*0.48);
}

// Ray-space proxies for what is behind a thin lip. A second intersection
// in specimen space keeps seams, other flakes and the ledge visible in
// transmission without a framebuffer copy or another transparent pass.
vec2 interval(vec3 p,vec3 d,float r) {
    float a=dot(d,d);
    float b=dot(p,d);
    float c=dot(p,p)-r*r;
    float h=b*b-a*c;
    if (h<=0.0 || b>=sqrt(h)) return vec2(20.0,0.0);
    return vec2(max(0.0,(-b-sqrt(h))/a),smoothstep(0.0,0.22,h/a));
}

vec3 beyond(vec3 base,vec3 start,vec3 dir,int owner) {
    float near=12.0;
    vec3 out_light=base;
    if (bed_axes.y>0.0) {
        vec3 p=to_frame(bed_spin,start-bed_origin);
        vec3 d=to_frame(bed_spin,dir);
        vec2 s=interval(p/bed_axes,d/bed_axes,1.05);
        if (s.x<near) {
            near=s.x;
            vec3 q=p+d*s.x;
            vec2 uv=vec2(q.x+0.38*q.y,q.z-0.77*q.y);
            vec3 lava=textureLod(ash,uv*0.39,1.55).rgb;
            float sky=clamp(0.44+0.42*q.y/bed_axes.y,0.09,0.92);
            vec3 rock=bed_tint.rgb*(0.24+lava*2.7)*sky*(0.37+0.63*smoothstep(0.0,0.35,s.x));
            out_light=mix(base,rock,s.y);
        }
    }
    for (int slot=0;slot<11;slot++) {
        int j=slot<owner ? slot : slot+1;
        if (j>=neighbors) break;
        vec3 p=to_frame(spins[j],start-cores[j].xyz)/spans[j].xyz;
        vec3 d=to_frame(spins[j],dir)/spans[j].xyz;
        vec2 s=interval(p,d,spans[j].w<0.0 ? 0.99 : 0.91);
        if (s.x<near) {
            near=s.x;
            vec3 n=normalize(p+s.x*d);
            float key=smoothstep(0.18,0.88,n.y-0.52*n.x);
            vec3 glint=vec3(0.058,0.078,0.105)*(key+0.061);
            out_light=mix(out_light,glint,s.y);
        }
    }
    return out_light;
}

void fragment() {
    int id=int(UV.x+0.5);
    int facet=int(UV.y+0.5);
    vec4 cut=cuts[id*CUTS+min(facet,CUTS-1)];
    vec4 size=spans[id];
    vec3 p=normalize(local)*UV2.y;
    vec2 uv=vec2(p.x+0.48*p.z,p.y-0.54*p.z);
    vec2 off=cores[id].w*vec2(0.832,-0.463);
    vec4 slow=texture(melt,uv*0.38+off);
    vec4 skin=texture(melt,uv*0.91-off);
    vec4 grain=texture(melt,uv.yx*2.35+off);
    float worn=patina*mix(0.28,1.0,smoothstep(0.17,0.82,slow.r+0.28*skin.g));
    float tiny=step(float(CUTS)-0.5,float(facet));
    float edge=1.0-smoothstep(0.0,0.122,UV2.x);
    float tooth=clamp(0.93*edge+tiny+0.65*(skin.g-0.5),0.0,1.0);
    float seed=cores[id].w+float(facet)*16.763;
    float rind=step(-0.01,-size.w)*(1.0-step(0.5,float(facet)));
    vec3 axis=mix(normalize(cut.xyz+vec3(0,0,0.0001)),normalize((NORMAL*frame)*size.xyz),max(tiny,rind));
    vec3 anchor=axis+0.63*vec3(sin(seed),cos(1.24*seed),0.57*cos(5.5*seed));
    if (variety==0 && facet<2 && size.w>0.0) {
        // The blow that detached the main flake started on its lip.
        vec2 impact=vec2(sin(seed),cos(seed));
        anchor.xy=impact*(0.89+0.12*axis.y)+0.23*axis.xy;
        anchor.z=axis.z*0.81;
    }
    vec3 delta=(p-anchor)*size.xyz;
    vec3 normal=normalize(NORMAL);
    vec3 ripple=normalize(frame*delta);
    ripple-=normal*dot(normal,ripple);
    float r=length(delta)+0.044*(slow.r-0.5)+0.009*(slow.g-0.5);
    float speed=35.0+10.0*sin(3.0*seed);
    float ring=r*speed+2.7*sin(6.7*r+seed);
    float clarity=(1.0-smoothstep(0.9,3.8,fwidth(ring)));
    float ripples=(0.045*sin(ring)+0.026*sin(2.18*ring+seed)+0.009*sin(4.65*ring)*clarity)
            *(0.5+slow.b)*(0.38+0.62*clarity);
    vec3 polish=0.036*(slow.rbg-0.5)+0.014*(skin.grb-0.5);
    vec3 abrasion=(0.011+0.101*tooth)*worn*(skin.bag-0.5+0.58*(grain.bag-0.5));
    normal=normalize(normal+ripple*ripples*(1.0-0.89*rind)+frame*(polish+abrasion)*(1.0+1.23*rind));
    float incidence=clamp(dot(normal,VIEW),0.0,1.0);
    float fresnel=0.041+0.89*pow(1.0-incidence,5.0);
    vec3 refl=reflect(-VIEW,normal);
    vec3 refr=refract(-VIEW,normal,1.0/1.49);
    vec3 d=(refr*frame)/size.xyz;
    vec4 curl=curls[id];
    d.x-=2.0*curl.w*p.y*d.y;
    d.z-=dot(2.0*curl.xy*p.xy+curl.z*p.yx,d.xy);
    float scale=1.0/length(d);
    d*=scale;
    vec4 hit=traverse(id,p,d);
    float path=hit.w*scale;
    vec2 back=p.xy+hit.w*d.xy;
    hit.xy-=(2.0*curl.xy*back+curl.z*back.yx)*hit.z;
    hit.y-=2.0*curl.w*back.y*hit.x;
    vec3 wall=normalize(frame*(hit.xyz/size.xyz));
    vec3 out_ray=refract(refr,-wall,1.49);
    float internal=1.0-step(0.5,dot(out_ray,out_ray));
    vec3 travel=mix(out_ray,reflect(refr,wall),internal);
    vec2 middle=(p+0.5*hit.w*d).xy;
    float haze=texture(melt,middle*0.33+off).r;
    vec3 density=vec3(7.91,10.05,13.07)*abs(size.w)*(0.74+0.51*haze);
    // The light behind a transmitting lip is mostly the dark card,
    // with oblique views into a much brighter bank of studio lights.
    float backfill=0.155+0.23*smoothstep(-0.94,-0.26,travel.z);
    vec3 through=(vec3(0.049,0.042,0.038)+studio(travel,0.16)*backfill)*(1.0-0.72*internal);
    vec3 trans=exp(-path*density);
    if (trans.r>0.006 && internal<0.5) {
        vec3 u=p+d*hit.w;
        u.z+=bow(curl,u.xy);
        u.x+=curl.w*u.y*u.y;
        vec3 start=cores[id].xyz+rotate_q(spins[id],u*size.xyz);
        through=beyond(through,start,rotate_q(spins[id],travel*frame),id);
    }
    vec3 body=mix(vec3(0.00088,0.00068,0.00092),through,trans);
    if (variety==5 && id==0) {
        vec3 start=rotate_q(spins[id],p*size.xyz);
        body+=moonwake(start,rotate_q(spins[id],refr*frame),path,size.xyz,density,cores[id].w);
    } else if (variety>0) {
        body=included(body,p,d,hit.w,density*scale,size.xyz,cores[id].w,-refr*frame);
    }
    float blur=0.012+worn*(0.017+0.058*tooth);
    vec3 reflected=normalize(refl+0.32*(frame*(p*size.xyz)));
    vec3 spec=studio(reflected,blur)*fresnel;
    if (variety==0) {
        // A low, oblique softbox for pitch-black glass. At normal
        // incidence the percussion waves run through its penumbra.
        float rake=reflected.x-0.64*reflected.y;
        float fill=smoothstep(-0.02-blur,0.17,rake)*
                (1.0-smoothstep(0.17,0.56+blur,rake));
        fill+=0.68*smoothstep(-0.69,-0.43,rake)*
                (1.0-smoothstep(-0.43,-0.29+blur,rake));
        float bank=smoothstep(-0.43,0.36,reflected.y+0.51*reflected.x);
        spec+=vec3(0.69,0.79,0.94)*(0.41+1.14*bank)*fill*fresnel*
                smoothstep(0.52,0.95,reflected.z);
    }
    float bevel=1.0-smoothstep(0.0,0.009+0.48*fwidth(UV2.x),UV2.x);
    float scuff=smoothstep(0.42,0.8,skin.r+0.41*(skin.b-0.5));
    float chip=abs(skin.a-0.5)+0.53*abs(grain.a-0.5);
    spec*=mix(1.0,0.64+0.56*grain.b,worn*(0.4+0.6*tooth));
    spec+=vec3(0.85,0.92,1.0)*(0.14+0.86*scuff)*(
            bevel*(0.017+0.20*max(0.0,normal.y+0.26)) +
            worn*(0.042*chip+tooth*(0.008+0.12*chip)));
    spec=spec/(1.0+1.19*spec);
    ALBEDO=spec*(0.033+0.967*occlusion)+(1.0-fresnel)*body*occlusion;
    if (size.w<0.0) {
        // The last patches of hydrated glass remain attached to the skin
        // of a nodule. Erode them back from the new percussion scars.
        vec3 grit=texture(ash,0.49*uv+off).rgb;
        float stain=0.39*slow.r+0.27*slow.g+0.2*skin.b+0.14*grain.b;
        float weather=clamp(0.46+0.19*patina+0.31*rind,0.0,1.0);
        float cover=(0.63+0.29*weather)*stain+0.24*grit.r;
        float rise=clearance/max(size.y,0.19);
        float crust=smoothstep(0.32,0.41,cover-0.51*rise);
        float dry=smoothstep(0.37,0.85,cover-0.14*rise);
        float key=clamp(0.41+0.53*normal.y-0.22*normal.x+0.24*normal.z,0.18,1.0);
        vec3 scale_color=(bed_tint.rgb*0.46+vec3(0.125,0.122,0.118))*
                (0.32+1.34*grit)*key*(0.31+0.69*occlusion);
        ALBEDO=mix(ALBEDO,scale_color,max(0.47*dry,crust));
    }
}
