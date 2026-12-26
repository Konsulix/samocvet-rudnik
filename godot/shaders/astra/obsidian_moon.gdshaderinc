// A submerged night. Work in a single suspended pocket in specimen
// coordinates: a little sphere, its atmosphere and an inclined meniscus.
// All hit distances are measured along the transmitted ray.
float inside_span(float t,float wall) {
    return smoothstep(-0.02,0.055,min(t,wall-t));
}

vec3 moonwake(vec3 start,vec3 ray,float path,vec3 size,vec3 density,float seed) {
    float span=clamp(min(size.x*1.12,size.y*1.33),0.63,0.98);
    vec3 p=start/span;
    float end=path/span;
    float radius=0.186+0.026*sin(seed*3.1);
    vec3 center=vec3(0.13*sin(3.19*seed),0.213+0.026*sin(0.7*seed),-0.021);
    vec3 u=p-center;
    float closest=-dot(u,ray);
    vec3 sep=u+ray*clamp(closest,0.0,end);
    float r=length(sep);
    vec3 column=density*span;
    vec2 shift=vec2(0.11,0.36)*seed;
    float drift=TIME*0.012;
    vec4 mist=texture(melt,sep.xy*vec2(0.57,1.56)+shift+vec2(drift,0.0));
    vec3 halo=vec3(0.118,0.207,0.324)*(0.35+0.95*mist.r+0.28*mist.b);
    vec3 light=vec3(1.0,0.865,0.626);
    float depth=max(0.0,closest);
    vec3 absorb=exp(-0.23*column*depth);
    float bounded=inside_span(closest,end);
    vec3 air=halo*exp(-r*r*5.36)*bounded*absorb;
    air+=light*(0.37+0.37*mist.g)*exp(-21.0*abs(r-radius))*bounded*absorb;
    // The craggy margin of the water lies behind the near bank.
    float back=(-0.126-p.z)/min(-0.001,ray.z);
    vec3 far_point=p+ray*clamp(back,0.0,end);
    vec4 ridge=texture(melt,vec2(far_point.x*0.88,0.13)+shift);
    vec4 peak=texture(melt,vec2(far_point.x*2.9,0.79)-shift);
    float bank=0.037+0.44*abs(far_point.x)+0.13*ridge.r+0.064*peak.g-0.13;
    float slope=1.0-smoothstep(bank-0.006,bank+0.009,far_point.y);
    air*=1.0-0.85*slope*inside_span(back,end);
    float root=sqrt(max(0.0,radius*radius-r*r));
    float t=closest-root;
    vec3 normal=normalize((u+ray*t)+vec3(0.00001));
    vec3 sun=normalize(vec3(0.77*cos(seed*1.2),0.64,0.23+0.46*sin(seed)));
    float phase=smoothstep(-0.14,0.72,dot(normal,sun));
    vec2 moon_uv=normal.xy+vec2(-0.21,0.18)*normal.z;
    vec4 rock=texture(melt,moon_uv*0.45-shift);
    vec4 detail=texture(melt,moon_uv*1.07+shift);
    float dust=0.43+0.63*rock.r+0.39*rock.b+0.2*detail.g;
    vec3 sphere=(light*(0.47+phase*1.4)+halo*0.53)*dust;
    float edge=max(0.001,0.54*fwidth(r));
    float disk=(1.0-smoothstep(radius-edge,radius+edge,r))*inside_span(t,end);
    air=mix(air,sphere*exp(-0.27*column*max(0.0,t)),disk);
    // Rippled mercury-silver water. The source of the broken path of
    // light is the same sphere. Its angular size shrinks toward the lip.
    vec3 up=normalize(vec3(0.0,1.0,0.57));
    float v=dot(up,ray);
    float at=(-0.086-dot(up,p))/(v<0.0 ? min(v,-0.0003) : max(v,0.0003));
    vec3 lake=p+ray*clamp(at,0.0,end);
    vec4 a=texture(melt,lake.xz*vec2(0.76,3.8)+shift+vec2(drift,drift*2.26));
    vec4 b=texture(melt,lake.xz*vec2(1.54,8.7)-shift-vec2(drift,drift*2.59));
    vec3 n=normalize(up+vec3((a.r+b.g-1.0)*0.42,0.0,0.63*(b.b+a.g-1.0)));
    vec3 beam=reflect(ray,n);
    vec3 travel=center-lake;
    float gap=length(travel-beam*max(0.0,dot(beam,travel)));
    float reflection=1.0-smoothstep(0.035,radius+0.057,gap);
    float reach=exp(-3.71*abs(lake.x-center.x));
    float glitter=smoothstep(0.18,0.86,0.49*b.b+0.51*a.g);
    vec3 water=halo*(0.072+0.66*glitter*glitter)*reach;
    water+=light*(0.152*reach+0.86*reflection)*glitter*glitter;
    water*=exp(-column*(0.34*max(at,0.0)+0.032));
    float near_bank=0.63-0.24*a.r-0.31*lake.z;
    float basin=smoothstep(-0.14,-0.095,lake.z)*(1.0-smoothstep(near_bank-0.18,near_bank,abs(lake.x)));
    basin*=inside_span(at,end)*smoothstep(0.01,0.19,-v);
    return mix(air,water,basin)*smoothstep(-0.095,0.37,-ray.z);
}
