uniform int variety;
uniform sampler2D deposits : filter_linear_mipmap,repeat_enable;
#include "res://shaders/astra/obsidian_echo.gdshaderinc"

// Two depths of silvered vesicles bow around a void in a scrying mirror.
// The long axis of the pupil stays with the rock. The iris contracts
// towards the light, with a much slower drift even at rest.
vec3 oracle(vec3 start,vec3 ray,float path,vec3 axes,vec3 density,float seed) {
    float width=min(axes.x,axes.y);
    float radius=width*(0.529+0.047*sin(1.7*seed))+(axes.x>axes.y ? 0.044 : 0.0);
    vec3 core=vec3(0.055*sin(seed*1.3),0.084,-0.062);
    vec3 p=(start-core)/radius;
    float wall=path/radius;
    vec3 aspect=vec3(1.0,1.08,1.97);
    vec3 o=p*aspect;
    vec3 d=ray*aspect;
    float a=dot(d,d);
    float near=-dot(o,d)/a;
    vec3 sep=o+near*d;
    float dist=length(sep);
    float cap=sqrt(max(0.0,1.0-dist*dist)/a);
    float t=near-cap;
    vec3 hit=p+t*ray;
    float bound=smoothstep(0.0,0.07,min(t,wall-t));
    float edge=max(0.003,min(0.06,0.53*fwidth(dist)));
    bound*=1.0-smoothstep(0.94-edge,1.0,dist);
    vec2 shift=seed*vec2(0.817,0.227);
    vec3 n=normalize(hit*aspect*aspect+vec3(0.0001));
    float tilt=0.31*sin(seed*1.82);
    vec2 ridge=vec2(cos(tilt),sin(tilt));
    vec2 q=vec2(dot(hit.xy,ridge),dot(hit.xy,ridge.yx*vec2(-1,1)));
    q+=0.12*ray.xy*hit.z;
    float r=length(q);
    float spin=atan(q.y,q.x+0.00001)*0.15915494;
    // Periodic angular coordinates, one wrapped turn. Coarse bundles
    // and fine sheaves part near the ragged edge of the opening.
    vec4 veil=textureLod(melt,vec2(spin,r*0.22)+shift,2.1);
    vec4 rough=texture(melt,hit.xy*0.71-shift);
    float drift=TIME*(TAU/7.5)+seed;
    float sun=smoothstep(-0.43,0.38,ray.x+0.24*ray.y);
    float aperture=0.104+0.091*sun+0.151*smoothstep(-0.74,0.76,sin(drift));
    float cut=abs(q.x)*(1.0+0.11*abs(q.y))-aperture*(1.0-2.51*q.y*q.y);
    cut+=(rough.g-0.5)*0.044;
    float curl=0.046*(veil.r-0.5)+0.011*(rough.r-0.5);
    // Sample the lower lens only if its near face is still on the
    // chord. Its bundles slide behind the first ones on oblique views.
    float deep_t=near-sqrt(max(0.0,0.80-dist*dist)/a);
    float deep_bound=smoothstep(0.0,0.07,min(deep_t,wall-deep_t))*
            (1.0-smoothstep(0.78,0.894,dist));
    vec2 sub=(p+ray*deep_t).xy;
    float phi=atan(sub.y,sub.x+0.00001)*0.15915494;
    float stretch=r-0.53*(aperture-0.21)*(1.0-smoothstep(0.22,0.81,r));
    vec2 uv=vec2(stretch*0.24,spin+curl);
    // Derive the footprint before the polar seam rather than taking
    // texture gradients across a full revolution.
    float mip=min(log2(max(1.0,143.0*length(fwidth(q))/max(0.26,r))),4.7);
    vec4 bundle=textureLod(deposits,uv+shift,mip);
    vec4 layer=textureLod(melt,uv*vec2(0.52,4.0)-shift,mip+1.41);
    vec4 depth=textureLod(deposits,vec2(length(sub)*0.52,2.0*phi+0.5*curl)-shift,mip+0.87);
    float strand=clamp(0.42+2.16*(bundle.a-0.5)+1.03*(layer.g-0.5),0.0,1.1);
    float thread=clamp(0.32+2.71*(depth.a-0.5)+0.89*(depth.b-0.5),0.0,1.0);
    thread*=deep_bound*exp(-density.y*radius*(deep_t-t)*0.54);
    float rag=r+0.18*(veil.b-0.5)+0.16*(bundle.b-0.5)+0.092*(rough.g-0.5);
    float band=1.0-smoothstep(0.53,0.96,rag);
    float lip=exp(-19.0*abs(cut-0.044-0.087*strand));
    float silk=0.09+0.54*strand+0.82*strand*strand+0.47*thread;
    float pupil=smoothstep(-0.022,0.024,cut+0.056*(strand-0.5));
    float cool=smoothstep(-0.51,0.36,sin(seed*0.63));
    vec3 copper=mix(vec3(1.13,0.44,0.122),vec3(1.03,0.77,0.265),0.5+0.5*sin(seed));
    vec3 silver=mix(vec3(0.154,0.65,0.567),vec3(0.442,0.64,1.06),0.5+0.5*cos(0.83*seed));
    vec3 metal=mix(copper,silver,cool);
    vec3 ochre=mix(vec3(0.237,0.049,0.008),vec3(0.023,0.092,0.124),cool);
    vec3 rich=mix(ochre,metal,smoothstep(0.08,0.97,silk+0.24*thread));
    vec3 outer=mix(vec3(0.021,0.057,0.081),vec3(0.17,0.30,0.264),veil.g);
    vec3 fibers=mix(outer,rich,smoothstep(0.01,0.87,band+veil.r-0.51));
    float bank=smoothstep(-0.52,0.69,dot(n,vec3(0.46,-0.89,0.14)));
    vec3 flash=reflect(ray,n);
    float lamp=exp(-19.0*dot(flash.xy-vec2(-0.42,0.53),flash.xy-vec2(-0.42,0.53)));
    float grazing=exp(-11.0*abs(flash.y+0.54*flash.x+0.17));
    float sheen=0.26+0.69*bank+0.61*grazing;
    vec3 light=fibers*silk*(0.65+0.53*band)*sheen;
    light+=mix(copper,vec3(0.8,0.85,0.931),0.22+cool*0.43)*(0.21+0.82*silk)*lip;
    light+=metal*(0.075+0.56*thread)*smoothstep(0.4,0.71,rag);
    light*=pupil*(1.0-smoothstep(0.72,1.01,rag));
    light+=vec3(0.76,0.89,1.0)*lamp*(0.23+0.55*rough.g)*smoothstep(0.35,0.94,flash.z);
    vec3 absorb=exp(-mix(density,vec3(density.y),0.68)*radius*max(0.0,t)*0.37);
    return light*absorb*bound;
}

vec3 interior(int id,vec3 body,vec3 p,vec3 d,float len,float scale,vec3 density,vec3 inward) {
    if (variety==8) return body+aftershock(id,p,d,len,density*scale,inward);
    if (id!=0) return body;
    vec3 axes=spans[id].xyz;
    vec3 start=rotate_q(spins[id],p*axes);
    vec3 ray=rotate_q(spins[id],inward);
    return body+oracle(start,ray,len*scale,axes,density,cores[id].w);
}
