// The mesh writes depth once. Resolve the glass, including its rear
// surface and a possible internal reflection, in this same opaque pass.
uniform sampler2D growth : repeat_enable, filter_linear_mipmap;
uniform vec3 absorption;
#ifdef OL_BUD
#include "res://shaders/astra/common/sprout.gdshaderinc"
#endif
uniform bool pair = false;
uniform bool on_bone = false;
uniform bool coil = false;
uniform vec4 nearby[128];
varying vec3 local_p;
varying vec3 site;
varying flat mat3 frame;
varying flat vec4 spin;
varying flat int stone;
#include "res://shaders/astra/common/optics.gdshaderinc"
#include "res://shaders/astra/olivine_bed.gdshaderinc"
#include "res://shaders/astra/olivine_ray.gdshaderinc"

void vertex() {
    mat3 m=mat3(MODELVIEW_MATRIX);
    site=VERTEX;
    spin=CUSTOM1;
    local_p=CUSTOM0.xyz;
    stone=int(round(CUSTOM0.w));
    if (pair && stone!=1) {
        // A rigid motion about each shard's own centre. Both normals and
        // the refracting basis follow the tilt. The lower half is still.
        float k=float(stone);
        float age=TIME*(stone==0 ? 1.21 : 1.47+0.69*COLOR.r)+k*2.39+COLOR.g;
        float angle=sin(age)*(stone==0 ? 0.020 : 0.094);
        float c=cos(angle);
        float s=sin(angle);
        mat3 roll=mat3(vec3(c,s,0),vec3(-s,c,0),vec3(0,0,1));
        vec3 centre=anchors[stone].xyz;
        vec3 drift=vec3(0.012*sin(age),0.018*cos(age*0.93),0.006*sin(age*1.17));
        if (stone!=0) drift*=1.24;
        VERTEX=centre+roll*(VERTEX-centre)+drift;
        NORMAL=roll*NORMAL;
        m=m*roll;
    }
    frame=mat3(normalize(m*rotate_by(spin,vec3(1,0,0))),
               normalize(m*rotate_by(spin,vec3(0,1,0))),
               normalize(m*rotate_by(spin,vec3(0,0,1))));
}

#include "res://shaders/astra/olivine_sky.gdshaderinc"

float plane_at(vec3 p,vec3 ray,vec3 n,float offset) {
    float delta=dot(n,ray);
    return (offset-dot(n,p))/(delta+(delta<0.0 ? -0.00001 : 0.00001));
}

#include "res://shaders/astra/olivine_inside.gdshaderinc"
#ifdef OL_BLOOM
#include "res://shaders/astra/olivine_bloom.gdshaderinc"
#endif
#include "res://shaders/astra/common/rainbow.gdshaderinc"
#ifdef OL_TIDE
#include "res://shaders/astra/olivine_tide.gdshaderinc"
#endif

vec3 healed(vec3 body,vec3 p,vec3 ray,float limit,vec3 sigma,vec3 n,float offset,
            float key,float wear,float lod) {
    float t=plane_at(p,ray,n,offset);
    if (t<=0.0 || t>=limit) return body;
    vec3 hit=p+t*ray;
    vec3 u=normalize(cross(n,vec3(0,1,0)));
    vec3 v=cross(u,n);
    vec2 uv=vec2(dot(hit,u),dot(hit,v))*vec2(0.33,0.69)+key;
    vec4 leaf=textureLod(growth,uv,lod);
    vec3 facet=normalize(n+u*(leaf.r-0.50)*0.38+v*(leaf.g-0.50)*0.48);
    vec3 r=frame*reflect(ray,facet);
    float lit=0.07+0.76*smoothstep(-0.38,0.79,r.y-0.57*r.x);
    float broken=smoothstep(0.17,0.70,leaf.b+0.13*leaf.g);
    float edge=smoothstep(0.0,0.037,min(t,limit-t));
    float amount=clamp((leaf.a*0.96+leaf.b*0.09)*broken*edge*(0.39+wear),0.,0.9);
    // A lap of two fractures traps opaque oxide grains at its ragged
    // advancing edge. The thin pale lip and dark seam exchange contrast
    // as the fracture moves in and out of the reflected sky.
    vec4 rubble=textureLod(growth,uv*vec2(1.7,1.14)+key*0.49,lod+0.38);
    float seam=leaf.b+0.13*(rubble.b-0.45)-0.58;
    float width=0.009+0.005*lod;
    float fissure=1.0-smoothstep(width,width+0.026,abs(seam));
    float ledge=1.0-smoothstep(0.0,width+0.027,abs(seam+0.049));
    float section=smoothstep(0.22,0.63,rubble.b+0.23*wear);
    float oxide_mask=smoothstep(0.53,0.79,rubble.a+0.26*leaf.b+0.16*leaf.a);
    float ore=clamp(0.71*fissure*section+oxide_mask,0.,0.96);
    float gleam=ledge*section*(0.12+0.43*rubble.g);
    vec3 tint=exp2(-sigma*t)*vec3(0.99,0.98,0.82);
    vec3 face=mix(body,tint*(lit*lit*0.95+0.034),min(0.92,amount+gleam*edge));
    vec3 dust=vec3(0.048,0.027,0.012)+vec3(0.45,0.24,0.072)*pow(rubble.r,4.)*lit;
    float intact=smoothstep(0.0,0.06,min(t,limit-t));
    float weather=heart_mode==0 ? 0.69 : 0.36;
    return mix(face,tint*dust,ore*intact*weather);
}

// A ray which has actually left the stone can meet the exposed matrix
// or another crystal. Reject neighbours by sphere before slab testing.
vec4 beyond(vec3 origin,vec3 ray,int id,vec3 sigma) {
    float best=bed_limit(origin,ray,4.0);
    vec4 answer=vec4(0.0);
    if (best<4.0) answer=vec4(foot_colour(origin+ray*best),1.0);
    for (int j=0;j<8;j++) {
        int i=int(nearby[id*2+(j>>2)][j&3])-1;
        if (i<0) break;
        vec4 c=anchors[i];
        vec3 delta=origin-c.xyz;
        vec3 near_point=delta-ray*clamp(dot(delta,ray),-best,0.0);
        if (dot(near_point,near_point)>c.w*c.w) continue;
        vec3 p=rotate_by(reverse_spin[i],delta);
        vec3 d=rotate_by(reverse_spin[i],ray);
        vec3 inv=reciprocal(d);
        vec3 a=(-radii[i].xyz-p)*inv;
        vec3 b=(radii[i].xyz-p)*inv;
        float start=max(0.0,hi(min(a,b)));
        float limit=lo(max(a,b));
        if (start>=best || limit<=start) continue;
        if (pair && i<2) {
            vec4 cut=fracture[i*2];
            float dist=cut.w-dot(cut.xyz,p/radii[i].xyz);
            float speed=dot(cut.xyz,d/radii[i].xyz);
            if (speed>0.00001) limit=min(limit,dist/speed);
            else if (speed< -0.00001) start=max(start,dist/speed);
            else if (dist<0.) continue;
            if (start>=best || limit<=start) continue;
        }
        vec3 rear=(p+limit*d)/radii[i].xyz;
        float back=clamp(0.29+0.38*rear.y-0.18*rear.x-0.25*rear.z,0.04,0.79);
        best=start;
        answer=vec4(vec3(0.013)+back*exp2(-sigma*(limit-start+0.09)),1.0);
    }
    return answer;
}

float junction(int id) {
    float gap=1.0;
    for (int j=0;j<4;j++) {
        int i=int(nearby[id*2][j])-1;
        if (i<0) break;
        vec4 c=anchors[i];
        vec3 delta=site-c.xyz;
        if (dot(delta,delta)>1.35*c.w*c.w) continue;
#ifdef OL_TIDE
        vec3 signed_p=rotate_by(reverse_spin[i],delta)/radii[i].xyz;
        vec3 p=abs(signed_p);
        vec4 k=slopes[i];
        float r=mix(k.x,1.0,p.y*p.y)+k.y*signed_p.y;
        vec2 side=abs(signed_p.xz-k.zw*(1.0-p.y*p.y))/max(r,0.1);
        float g=max(max(side.x,side.y),p.y)-1.0;
        gap=min(gap,max(g,side.x+side.y-corner[i].x));
#else
        vec3 p=abs(rotate_by(reverse_spin[i],delta)/radii[i].xyz);
        vec4 k=slopes[i];
        vec4 h=vec4(p.x+p.z,p.y+k.x*p.x,p.y+k.y*p.z,p.y+k.z*p.x+k.w*p.z)-corner[i];
        float s=max(hi(p)-1.0,max(max(h.x,h.y),max(h.z,h.w))*0.77);
        gap=min(gap,s);
#endif
    }
    return 0.46+0.54*smoothstep(-0.07,0.21,gap);
}

void fragment() {
#ifdef OL_BUD
    if (grow_on>0.5 && (grow_h < -999.0 || site.y>grow_h)) discard;
#endif
    int id=stone;
    vec3 size=radii[id].xyz;
    vec3 p=local_p*0.99994;
    vec3 q=p/size;
    vec3 eye=normalize(transpose(frame)*VIEW);
    vec3 n=normalize(transpose(frame)*NORMAL);
#ifdef OL_TIDE
    vec4 k=slopes[id];
    if (abs(n.x)+abs(n.z)>0.001) {
        vec2 face=n.xz*size.xz;
        face/=max(abs(face.x),abs(face.y));
        if (min(abs(face.x),abs(face.y))>0.5) face/=corner[id].x;
        float rise_rate=2.0*q.y*(1.0-k.x-dot(k.zw,face))+k.y;
        n=normalize(vec3(face.x,-rise_rate,face.y)/size);
    }
#endif
    vec3 u=normalize(cross(abs(n.y)>0.88 ? vec3(0,0,1) : vec3(0,1,0),n));
    vec3 v=cross(n,u);
    float key=COLOR.r;
    float wear=COLOR.g;
    float chip=COLOR.b;
    float lip=COLOR.a;
    float cosine=clamp(dot(n,eye),0.0,1.0);
    float scale=1.0/size.x;
    vec2 pos=vec2(dot(p,u),dot(p,v))*scale;
    vec4 etch=texture(growth,pos*vec2(0.48,0.31)+vec2(key,UV.y));
    float pixel=clamp(min(length(dFdx(p)),length(dFdy(p)))*scale,0.0001,0.13);
    float lod=clamp(log2(262.*pixel),0.0,5.0);
    float matte=clamp(wear*(0.36+etch.b*0.59+etch.a*0.68)+chip*0.91,0.0,1.0);
    vec4 terrace=texture(growth,pos*vec2(0.94,0.115)+vec2(UV.y,key));
    float growth_steps=0.56*terrace.b+0.44*etch.b;
    float step_height=terrace.b*0.69+pos.y*0.29+etch.b*0.085;
    float lines=sin(step_height*53.0+UV.y*21.)*(1.0-smoothstep(0.014,0.055,fwidth(step_height)));
    float streak=(terrace.r-0.5)*smoothstep(0.22,0.62,growth_steps);
    vec3 rough=(u*(etch.r-0.5)+v*(etch.g-0.5))*(0.037+0.126*matte+0.31*chip);
#ifdef OL_TIDE
    float r=mix(k.x,1.0,q.y*q.y)+k.y*q.y;
    vec2 at=(q.xz-k.zw*(1.0-q.y*q.y))/r;
    vec4 pulled=textureLod(growth,vec2(at.x+0.83*at.y,q.y*0.119)+UV.y,lod);
    rough+=u*(pulled.r-0.5)*(0.071+0.18*matte);
    matte+=0.19*pulled.b;
#endif
    rough+=u*streak*(0.16+0.23*wear)*(1.0-abs(n.y));
    rough+=v*lines*0.012+u*(terrace.b-0.5)*0.064;
    rough+=q*(0.014+0.035*wear);
    n=normalize(n+rough*smoothstep(0.016,0.28,cosine));
    vec3 ray=refract(-eye,n,0.5988);
    vec4 wall=depart(p,ray,id);
    float bed=bed_limit(site,rotate_by(spin,ray),wall.w);
    bool buried=bed<wall.w;
    wall.w=min(wall.w,bed);
    vec3 rear=p+wall.w*ray;
    vec3 exit_n=wall.xyz;
    vec3 last=ray;
    float length2=0.0;
    float first_cos=dot(ray,exit_n);
    if (!buried && first_cos<0.803 && size.x>0.085) {
        last=reflect(ray,exit_n);
        vec4 back=depart(rear-0.001*size.x*exit_n,last,id);
        bed=bed_limit(site+rotate_by(spin,rear-p),rotate_by(spin,last),back.w);
        buried=bed<back.w;
        length2=min(back.w,bed);
        rear+=last*length2;
        exit_n=back.xyz;
    }
    float escape_cos=dot(last,exit_n);
    vec3 out_d=refract(last,-exit_n,1.67);
    float trapped=1.0-smoothstep(0.765,0.84,escape_cos);
    if (dot(out_d,out_d)<0.0001) out_d=reflect(last,exit_n);
    vec3 back_light=landscape(frame*out_d,frame*rear,wear);
    vec3 bounced=frame*reflect(last,exit_n);
    vec3 rear_n=frame*exit_n;
    float back=clamp(0.42+0.38*rear_n.y-0.31*rear_n.x+0.32*bounced.y-0.23*bounced.x+0.30*(frame*q).y,0.,1.);
    float direct=clamp(0.39+dot(frame*n,vec3(-0.56,0.67,0.2))+0.19*(frame*q).y,0.018,1.0);
    vec3 mid=(p+ray*wall.w*0.54)/size;
    vec4 fog=textureLod(growth,(mid.xy+mid.z*vec2(0.42,-0.31))*0.39+key,lod);
    vec4 dust=textureLod(growth,(rear.yz+rear.x*vec2(-0.32,0.65))*0.41*scale+UV.y,lod);
    float haze=0.67*fog.b+0.33*dust.b;
    float milk=clamp((0.03+wear*0.76)*smoothstep(0.23,0.91,haze+0.13*wear),0.0,1.0);
    // Fe-rich swirls and partially healed partings interrupt the broad
    // windows. Sample them at depth, not in the surface's UV frame.
    float density=1.09+0.29*(key-0.5)+1.16*(haze-0.44)+0.19*(wear-0.41);
    float enriched=smoothstep(0.37,0.79,0.63*dust.b+0.37*fog.b);
    vec3 mineral=mix(absorption,vec3(2.07,1.62,4.53),0.17+0.26*enriched);
    mineral*=1.0+0.19*smoothstep(0.24,0.86,0.84-mid.y+haze-0.29);
    if (heart_mode==3 && id==0) mineral=mix(mineral,vec3(2.31,1.11,4.92),0.37);
    if (coil) {
        mineral=mix(absorption,vec3(1.39,1.14,4.87),smoothstep(0.0,16.0,float(id))*0.79);
        mineral*=vec3(0.92+0.18*key,0.96+0.17*UV.y,1.0);
#ifdef OL_TIDE
    } else {
#else
    } else if (id!=0 && (!pair || id>1)) {
#endif
        float shift=smoothstep(0.31,0.90,UV.y);
        mineral=mix(absorption,vec3(0.87,1.24,5.6),shift*0.83);
        mineral=mix(mineral,vec3(2.94,1.18,4.35),0.73*(1.0-smoothstep(0.02,0.44,UV.y)));
        density*=0.86+0.53*key;
    }
    if (capped && (id==0 || size.x>0.23)) {
        mineral=honey(mineral,q,(p+ray*wall.w)/size,rear/size,wall.w,length2,haze);
    }
    vec3 sigma=mineral*max(0.46,density)*vec3(1.0+0.21*abs(eye.x),1.0+0.11*abs(ray.y),1.0-0.12*abs(ray.z));
    sigma*=pow(max(0.12,0.62*scale),0.74);
#ifdef OL_TIDE
    // Compression is strongest in the drawn neck, where the path
    // through a formerly thick window is now the shortest.
    float breadth=mix(k.x,1.0,mid.y*mid.y)+k.y*mid.y;
    float fold=size.x/(size.z*max(0.19,breadth));
    sigma*=clamp(pow(fold,0.81),1.0,5.7);
#endif
    sigma*=vec3(1.0-0.087*enriched,1.0+0.24*enriched,0.84+0.13*enriched);
    float thickness=wall.w+length2;
    vec3 transmission=exp2(-sigma*thickness);
    vec3 tint=exp2(-mineral*0.97);
    vec3 through=mix(back_light,back_light*(0.11+0.28*back)+vec3(0.27*back*back),trapped);
#ifdef OL_TIDE
    float grip=smoothstep(0.74,0.97,abs(rear.y/size.y));
    vec3 iron=vec3(0.126,0.091,0.052)*(0.31+back*1.6+0.78*dust.b);
    through=mix(through*0.81,iron,grip);
#endif
    vec3 exit_p=site+rotate_by(spin,rear-p);
    if (buried) through=foot_colour(exit_p)*vec3(0.76,0.84,0.53)+tint*(0.035+0.082*back);
    else if (trapped<0.998 && size.x>0.107) {
        vec4 context=beyond(exit_p,rotate_by(spin,out_d),id,sigma);
        through=mix(through,context.rgb,context.a*(1.0-trapped));
    }
    through=mix(through,vec3(0.046+0.27*direct+0.16*dust.b),milk*0.34);
    vec3 body=through*transmission;
    body+=tint*(1.0-transmission)*(0.028+0.27*back*back+0.096*milk)*(direct+0.35);
    float grain=(fog.a+0.54*dust.a)*(0.04+0.46*wear)*smoothstep(0.0,0.51,thickness*scale);
    body+=grain*(tint+vec3(0.10))*(direct+0.42);
    body+=milk*(vec3(0.029,0.031,0.01)+tint*0.06)*(direct+0.33);
#ifdef OL_TIDE
    body=drawn_iron(body,p,ray,wall.w,sigma,id,key,pixel);
#endif
    if (size.x>0.16) {
        body=healed(body,p,ray,wall.w,sigma,normalize(vec3(0.72-key,0.61,0.83)),
                (0.66*key-0.41)*size.x,key,wear,lod);
        body=healed(body,p,ray,wall.w,sigma,normalize(vec3(-0.58,0.93,0.28+UV.y*0.41)),
                (0.51-0.95*UV.y)*size.y,UV.y,wear,lod);
    }
#ifdef OL_BLOOM
    if (id==0) body=pressure_bloom(body,p,ray,wall.w,sigma,pixel);
#elif !defined(OL_TIDE) && !defined(OL_BUD)
    if (id==0 && (heart_mode==1 || heart_mode==2))
        body=deposit(body,p,ray,wall.w,sigma,pixel);
    if (id==0 && heart_mode==4) body=ghost(body,p,ray,wall.w,sigma,pixel);
    if (heart_mode==3 && id==0) body=hidden_horizon(body,p,ray,wall.w,sigma,pixel);
#endif
    if (chip>0.01) {
        vec2 st=pos*vec2(0.62,1.28)+vec2(0.33-key,UV.y-0.68);
        vec4 pit=textureLod(growth,st*vec2(0.92,1.23),lod);
        float arc=length(st)+0.141*etch.b+0.048*pit.b;
        vec4 splint=textureLod(growth,st*vec2(0.42,0.73)+0.17,lod);
        float step_edge=abs(fract(4.0*st.y+0.54*st.x+0.69*pit.b+0.57*splint.b)-0.5);
        float tier=1.0-smoothstep(0.01,0.12+pixel,step_edge);
        float crack=smoothstep(0.53,0.91,sin(arc*52.0+pit.r*3.1));
        float scale_frost=clamp(0.22+0.53*pit.b+0.37*etch.a,0.0,0.94);
        vec3 fresh=(vec3(0.089)+0.41*tint)*(direct+0.24)*(0.34+0.91*etch.b+crack*0.18+pit.a*0.34);
        fresh*=0.68+0.64*splint.b+0.55*(splint.r-0.5)+0.48*tier;
        body=mix(body,fresh,scale_frost);
    }
    float graze=pow(1.0-cosine,5.0);
    float f=0.056+0.43*graze;
    vec3 mirror=normalize(frame*(reflect(-eye,n)+p*0.54));
    // A wide, dull return from the etched terraces, sharp glints on
    // the ridges only. Keep the lamp from erasing an entire side face.
    float polish=clamp(1.14-0.34*matte-0.97*growth_steps+0.39*lip+lines*0.11,0.19,1.0);
    vec3 glass=studio(mirror,0.023+matte*0.091+chip*0.093)*f*polish;
    glass=shoulder(glass,0.068,0.174+0.18*lip);
    glass*=mix(vec3(0.90,0.90,0.78),vec3(1.0),lip);
    glass+=vec3(0.84,0.91,1.0)*(0.022*graze+lip*0.057+chip*0.019);
    if (irid_area>0.0 && chip<0.5 && lip<0.5) {
        vec3 film=rainbow(UV2,pos,cosine,vec3(etch.b,terrace.b,etch.a),key,0.89);
        glass+=film*(0.62+0.38*direct)*vec3(0.97,0.89,0.91);
    }
    float foot=1.0;
    if (host>=0) {
        vec3 bp=bed_inv*site;
        foot=0.24+0.76*smoothstep(-0.019,0.31*size.x,bp.y-upper_surface(bp));
    }
    if (!pair) foot*=junction(id);
#ifdef OL_TIDE
    foot*=1.0-0.64*smoothstep(0.61,0.94,abs(q.y));
#endif
    if (pair && id>=2) {
        // Free shards see two bright walls across the fracture. Return
        // olive light through their bodies where the exit faces a wall.
        vec3 across=normalize(anchors[0].xyz-anchors[1].xyz);
        float exposure=abs(dot(across,rotate_by(spin,out_d)));
        float facing=abs(dot(across,rotate_by(spin,n)));
        vec3 fill=mix(tint,vec3(0.78,0.83,0.36),0.38);
        body=body*0.92+fill*transmission*(0.018+0.17*exposure*exposure+0.046*facing);
        glass*=0.84;
    } else if (pair) {
        glass*=1.0-0.24*chip;
    } else if (id!=0) {
        glass*=0.55+0.45*smoothstep(0.09,0.37,size.x);
    }
    if (!pair && size.x<0.124) {
        float ore=smoothstep(0.046,0.124,size.x);
        if (on_bone) ore=0.89+0.11*ore;
        glass*=0.35+0.47*ore;
        body*=vec3(0.51,0.47,0.42)+ore*0.39;
    }
    vec3 lit=shoulder((1.0-f)*body+glass,0.44,0.42);
    // Keep the tiny sun incandescent without lifting the side panels.
    if (heart_mode==3 && id==0) lit+=0.68*max(vec3(0.0),body-vec3(0.65));
#ifdef OL_BUD
    lit+=sprout_light(site,graze,-ray)*exp2(-sigma*0.39*wall.w);
#endif
    ALBEDO=lit*foot;
}
