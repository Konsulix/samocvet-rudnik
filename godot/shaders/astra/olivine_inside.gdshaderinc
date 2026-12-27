// Internal features use the camera's refracted segment in crystal space.
// No screen-space textures and no overlay geometry.
uniform bool capped = false;
uniform int heart_mode = 0;
uniform float phase;
uniform float handed;
uniform vec3 core;
uniform mat3 heart_frame;
#include "res://shaders/astra/common/zoned.gdshaderinc"

float gold_fraction(float a,float b,float level) {
    // Divided difference of the integral of a softened step. The result
    // is a path fraction even when the beam is almost parallel to a band.
    float hi0=max(a,b)-level;
    float lo0=min(a,b)-level;
    float width=hi0-lo0;
    float s=0.032;
    if (width<0.001) return smoothstep(-s,s,hi0);
    float h=clamp(hi0+s,0.0,2.0*s);
    float l=clamp(lo0+s,0.0,2.0*s);
    float ramp=(h*h-l*l)/(4.0*s);
    return clamp((ramp+max(hi0-s,0.0)-max(lo0-s,0.0))/width,0.0,1.0);
}

float layer_height(vec3 q) {
    return q.y+0.12*handed*q.x-0.058*q.z+0.074*abs(q.x)+0.038*abs(q.z);
}

vec3 honey(vec3 absorb,vec3 p,vec3 q,vec3 rear,float t1,float t2,float haze) {
    float a=layer_height(p);
    float b=layer_height(q);
    float c=layer_height(rear);
    float level=0.31+phase*0.24+0.135*(haze-0.51);
    float part=(gold_fraction(a,b,level)*t1+gold_fraction(b,c,level)*t2)/max(0.0001,t1+t2);
    float seam=gold_fraction(a,b,level-0.12)-gold_fraction(a,b,level-0.063);
    float lip=gold_fraction(a,b,level+0.064)-gold_fraction(a,b,level+0.12);
    vec3 cap=mix(absorb,vec3(0.81,1.55,5.76),part);
    // Age terraces in the honey transition, at the mean growth level
    // of both chords. The narrow transparent seam stays below the cap.
    float mean_y=0.5*((a+b)*t1+(b+c)*t2)/max(0.0001,t1+t2);
    float base=growth_zones(0.52+0.69*(mean_y-level),haze,phase,
              vec3(0.26,0.35,0.37),vec3(0.045,0.18,0.14),cap);
    cap=mix(cap,absorb,0.13*base);
    return cap*(1.0-0.23*seam)+vec3(0.26,0.48,0.56)*lip;
}

#if !defined(OL_TIDE) && !defined(OL_BLOOM) && !defined(OL_BUD)
#include "res://shaders/astra/common/iris_veil.gdshaderinc"
#include "res://shaders/astra/common/dendrite.gdshaderinc"
#include "res://shaders/astra/common/phantom.gdshaderinc"
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform sampler2D scratches : repeat_enable, filter_linear_mipmap;

// Common inclusions use radii, +Y from the foot. The cleavage axis is
// fixed in the host, so turning a stone reveals the edge of a deposit.
vec3 deposit(vec3 body,vec3 p,vec3 ray,float limit,vec3 sigma,float pixel) {
    vec3 size=radii[0].xyz;
    float w=size.x;
    float height=2.0*size.y/w;
    vec3 origin=p/w+vec3(0.0,0.5*height,0.0);
    vec3 across=normalize(vec3(heart_frame[0].x,0.0,heart_frame[0].z));
    vec4 ink;
    float depth=clamp(dot(core-p,ray),0.0,limit);
    if (heart_mode==1) {
        float lod=clamp(log2(194.0*pixel)+0.72*depth/w,0.46,4.6);
        ink=iris_veil(clouds,scratches,height,vec3(1.0,0.96,0.73),0.91,
                    origin,ray,limit/w,across,phase,true,lod);
    } else {
        ink=dendrite(origin,ray,limit/w,across,height,pixel);
    }
    vec3 path=exp2(-sigma*depth*(heart_mode==1 ? 0.39 : 0.78));
    float veil=smoothstep(0.16,1.42,depth/w);
    float cover=ink.a*(heart_mode==1 ? 0.79 : 0.97-0.26*veil);
    return mix(body,ink.rgb*path+body*(1.0-path)*0.15,cover);
}

// Earlier, off-centre olivine. Its original faces remain intact behind
// a later chip. The actual refracted segment truncates either crossing.
vec4 ghost_wall(vec3 q,vec3 dir,float optical,float pixel,vec3 sigma) {
    vec4 k=slopes[0];
    vec4 stop=corner[0];
    vec3 a=abs(q);
    float ridge=min(1.0-max(a.x,a.z),stop.x-a.x-a.z);
    float top=min(min(1.0,stop.y-k.x*a.x),min(stop.z-k.y*a.z,stop.w-dot(k.zw,a.xz)));
    float gap=max(0.0,top-q.y);
    float lod=clamp(log2(224.0*pixel)+optical,0.61,4.4);
    vec4 bits=textureLod(growth,(q.xy+vec2(0.47,0.31)*q.z)*vec2(0.43,0.72)+phase,lod);
    vec3 oxide=mix(vec3(1.0,0.89,0.59),vec3(0.68,0.27,0.065),smoothstep(0.39,0.67,phase));
    vec4 film=phantom_layer(1.0-q.y,gap,ridge,bits.bga,oxide,0.89);
    float shoulder=1.0-smoothstep(0.0,0.05+pixel*1.6,abs(gap-0.075));
    float light=0.63+0.37*abs(dir.y);
    film.rgb*=light*exp2(-sigma*optical*0.68)*(0.94+0.34*shoulder);
    film.a*=0.90-0.19*smoothstep(0.33,1.37,optical);
    return film;
}

vec3 ghost(vec3 body,vec3 p,vec3 ray,float limit,vec3 sigma,float pixel) {
    vec3 size=radii[0].xyz;
    float scale=0.61+phase*0.108;
    vec3 a=p-vec3(0.073*handed,-0.071,0.032)*size;
    vec4 near_hit=prism_bound(a/scale,-ray,0,false);
    float t=-near_hit.w*scale;
    if (t>=limit) return body;
    vec4 far_hit=prism_bound(a/scale,ray,0,false);
    float last=far_hit.w*scale;
    if (last<=max(t,0.0)) return body;
    vec4 front=vec4(0.0);
    vec4 back=vec4(0.0);
    if (t>0.0) front=ghost_wall((a+t*ray)/(scale*size),near_hit.xyz,t,pixel,sigma);
    if (last<limit) back=ghost_wall((a+last*ray)/(scale*size),far_hit.xyz,last,pixel,sigma);
    vec4 shell=phantom_pair(front,back,(min(limit,last)-max(0.0,t))/size.x);
    return mix(body,shell.rgb,shell.a);
}

// A little dawn trapped below ground. Three separate joints of iron
// make the distant ridge, the middle peaks and the near escarpment.
// They clip the buried sun and exchange depth as the stone is turned.
vec3 escarpment(vec3 body,vec3 p,vec3 ray,float limit,vec3 sigma,
                vec3 sun,vec3 plane,float z,float base,float order,float pixel) {
    float t=plane_at(p,ray,plane,z);
    if (t<=0.0 || t>=limit) return body;
    vec3 a=p+ray*t;
    float lod=clamp(log2(228.0*pixel),0.0,4.0);
    float h=a.x+phase*1.93+order*0.71;
    float steppe=textureLod(growth,vec2(h*0.15,order*0.294+phase),lod).b;
    vec4 grit=textureLod(growth,vec2(h*0.58,order*0.359+phase),lod);
    float crest=base+0.27*(steppe-0.44)+0.13*(grit.b-0.47)+0.084*abs(sin(h*4.6+order));
    crest+=0.18*abs(a.x-sun.x)-0.073*abs(sin(h*14.1+steppe));
    float above=a.y-crest;
    float edge=clamp(pixel,0.003,0.028);
    float cover=1.0-smoothstep(-edge,edge,above);
    float ragged=a.x*(0.98+0.19*order);
    float depth=-a.y-0.07*steppe;
    float end=1.0-smoothstep(0.33,0.90,length(vec2(ragged,depth*1.57)));
    end*=smoothstep(0.0,0.047,min(t,limit-t));
    vec4 stone_grit=textureLod(growth,a.xy*vec2(0.69,1.15)+order*0.61,lod);
    float band=1.0-smoothstep(0.0,0.031+edge,abs(above));
    float reach=exp2(-2.51*length(a.xy-sun.xy));
    vec3 tint=exp2(-sigma*t);
    float face=clamp(0.79+0.87*stone_grit.a+1.07*(stone_grit.b-0.42)+0.33*(grit.r-0.5),0.23,1.67);
    vec3 ridge=mix(vec3(0.55,0.243,0.079),vec3(0.045,0.037,0.023),order);
    vec3 light=vec3(1.0,0.49,0.11)*reach*band*(0.16+grit.a);
    float fold=abs(above+0.12+0.073*stone_grit.b);
    light+=vec3(0.97,0.56,0.19)*reach*(0.13+0.72*stone_grit.a)*
        (1.0-smoothstep(0.004,0.057+stone_grit.g*0.074,fold));
    float mist=smoothstep(0.0,0.29,above)*(1.0-smoothstep(0.035,0.34,above));
    vec3 b=body+tint*vec3(0.57,0.19,0.021)*mist*end*reach;
    return mix(b,tint*(ridge*face+light),cover*end);
}

vec3 hidden_horizon(vec3 body,vec3 at,vec3 d,float distance_max,vec3 dye_local,float pixel) {
    float width=radii[0].x;
    vec3 p=transpose(heart_frame)*(at-core)/width;
    vec3 ray=transpose(heart_frame)*d;
    p.x*=handed;
    ray.x*=handed;
    float limit=distance_max/width;
    vec3 sigma=dye_local*width;
    vec3 sun=vec3((phase-0.5)*0.46,0.081+phase*0.102,-0.256);
    vec3 o=p-sun;
    float r=0.189-0.042*phase;
    float t=-dot(o,ray);
    float near_t=clamp(t,0.0,limit);
    vec3 b=o+near_t*ray;
    float offset=length(b);
    float lod=clamp(log2(214.*pixel),0.0,5.0);
    vec4 veil=textureLod(growth,b.xy*vec2(0.29,1.36)+phase,lod);
    float y=b.y+0.027*(veil.b-0.5);
    float haze=exp2(-6.19*length(vec3(0.71*b.x,1.14*y,b.z)));
    float cover=smoothstep(-0.23,0.12,min(t,limit-t));
    vec3 tint=exp2(-sigma*0.59*near_t);
    float glow=clamp(haze*cover*(1.68+0.57*veil.b),0.,0.92);
    vec3 air=vec3(1.59,0.39,0.031)*(0.43+0.91*veil.b)+vec3(1.07,0.57,0.17)*haze;
    body=mix(body,air*tint,glow);
    // Exact first intersection with the hot sphere. The crack profiles
    // are evaluated only in front of this hit when viewing from the back.
    vec3 closest=o+t*ray;
    float disc=t-sqrt(max(0.0,r*r-dot(closest,closest)));
    if (t>0.0 && disc<limit && offset<r+pixel) {
        float hot=1.0-smoothstep(r-pixel,r+pixel,offset);
        vec3 amber=mix(vec3(3.21,0.61,0.056),vec3(4.71,2.30,1.16),smoothstep(-r,r,y));
        body=mix(body,amber*(0.49+0.68*veil.b)*exp2(-sigma*max(0.,disc)*0.39),hot);
        if (hot>0.5) limit=max(0.0,disc);
    }
    if (ray.z>0.0) {
        body=escarpment(body,p,ray,limit,sigma,sun,vec3(0.19,0.09,1),0.269,-0.23,0.97,pixel);
        body=escarpment(body,p,ray,limit,sigma,sun,vec3(0.063,-0.129,1),0.098,-0.127,0.59,pixel);
        return escarpment(body,p,ray,limit,sigma,sun,vec3(-0.14,0.065,1),-0.068,-0.038,0.11,pixel);
    }
    body=escarpment(body,p,ray,limit,sigma,sun,vec3(-0.14,0.065,1),-0.068,-0.038,0.11,pixel);
    body=escarpment(body,p,ray,limit,sigma,sun,vec3(0.063,-0.129,1),0.098,-0.127,0.59,pixel);
    return escarpment(body,p,ray,limit,sigma,sun,vec3(0.19,0.09,1),0.269,-0.23,0.97,pixel);
}
#endif
