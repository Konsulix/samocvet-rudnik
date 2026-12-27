uniform int variety;
uniform sampler2D deposits : filter_linear_mipmap,repeat_enable;

// Two depths of silvered vesicles bow around a void in a scrying mirror.
// The long axis of the pupil stays with the rock. The iris contracts
// towards the light, with a much slower drift even at rest.
vec3 oracle(vec3 start,vec3 ray,float path,vec3 axes,vec3 density,float seed) {
    float width=min(axes.x,axes.y);
    float radius=width*(0.515+0.047*sin(1.7*seed));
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
    float bound=smoothstep(-0.02,0.07,min(t,wall-t));
    float edge=max(0.003,min(0.06,0.53*fwidth(dist)));
    bound*=1.0-smoothstep(0.94-edge,1.01+edge,dist);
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
    float drift=TIME*0.84+seed;
    float sun=smoothstep(-0.43,0.38,ray.x+0.24*ray.y);
    float aperture=0.132+0.089*sun+0.124*smoothstep(-0.74,0.76,sin(drift));
    float cut=abs(q.x)*(1.0+0.37*abs(q.y))-aperture*(1.0-2.27*q.y*q.y);
    cut+=(rough.g-0.5)*0.044;
    float curl=0.046*(veil.r-0.5)+0.011*(rough.r-0.5);
    vec2 uv=vec2(r*0.24,spin+curl);
    vec4 bundle=texture(deposits,uv+shift);
    vec4 layer=texture(melt,uv*vec2(0.52,4.0)-shift);
    vec4 depth=texture(deposits,vec2(r,spin+0.029*dot(ray.xy,q)+0.55*curl)*vec2(0.52,2.0)-shift);
    float strand=clamp(0.41+2.36*(bundle.a-0.5)+1.15*(layer.g-0.5),0.0,1.1);
    float thread=clamp(0.28+2.05*(depth.a-0.5)+0.9*(layer.b-0.5),0.0,1.0);
    float rag=r+0.18*(veil.b-0.5)+0.16*(bundle.b-0.5)+0.092*(rough.g-0.5);
    float band=1.0-smoothstep(0.53,0.96,rag);
    float lip=exp(-19.0*abs(cut-0.044-0.087*strand));
    float silk=0.11+0.63*strand+0.89*strand*strand+0.57*thread;
    float pupil=smoothstep(-0.022,0.024,cut+0.056*(strand-0.5));
    vec3 amber=mix(vec3(0.29,0.061,0.012),vec3(1.19,0.65,0.155),smoothstep(0.18,0.84,silk));
    vec3 outer=mix(vec3(0.021,0.066,0.064),vec3(0.15,0.29,0.25),veil.g);
    vec3 fibers=mix(outer,amber,smoothstep(0.03,0.87,band+veil.r-0.51));
    float bank=smoothstep(-0.52,0.69,dot(n,vec3(0.46,-0.89,0.14)));
    vec3 flash=reflect(ray,n);
    float lamp=exp(-19.0*dot(flash.xy-vec2(-0.42,0.53),flash.xy-vec2(-0.42,0.53)));
    float grazing=exp(-11.0*abs(flash.y+0.54*flash.x+0.17));
    float sheen=0.19+0.8*bank+0.76*grazing;
    vec3 light=fibers*silk*(0.38+0.98*band)*sheen;
    light+=vec3(1.0,0.64,0.27)*(0.35+0.91*silk)*lip;
    light*=pupil*(1.0-smoothstep(0.68,1.01,rag));
    light+=vec3(0.76,0.89,1.0)*lamp*(0.26+0.68*rough.g)*smoothstep(0.35,0.94,flash.z);
    vec3 absorb=exp(-mix(density,vec3(density.y),0.68)*radius*max(0.0,t)*0.37);
    return light*absorb*bound;
}

vec3 interior(int id,vec3 body,vec3 p,vec3 d,float len,float scale,vec3 density,vec3 inward) {
    if (id!=0) return body;
    vec3 axes=spans[id].xyz;
    vec3 start=rotate_q(spins[id],p*axes);
    vec3 ray=rotate_q(spins[id],inward);
    return body+oracle(start,ray,len*scale,axes,density,cores[id].w);
}
