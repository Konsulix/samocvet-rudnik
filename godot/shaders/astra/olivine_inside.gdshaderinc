// Internal features use the camera's refracted segment in crystal space.
// No screen-space textures and no overlay geometry.
uniform bool capped = false;
uniform int heart_mode = 0;
uniform float phase;
uniform float handed;
uniform vec3 core;
uniform mat3 heart_frame;
uniform sampler2D oxide : repeat_disable, filter_linear_mipmap;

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
    return cap*(1.0-0.23*seam)+vec3(0.26,0.48,0.56)*lip;
}

// Four opposite pairs of planes cut out the chrome spinel octahedron.
vec3 chromite(vec3 body,vec3 origin,vec3 d,float reach,float scale,vec3 sigma,
              vec3 u,vec3 v,vec3 n,float seed) {
    mat3 axes=mat3(u,v,n);
    vec3 cuboid=vec3(1.37,0.89,0.78)*scale;
    vec3 p=transpose(axes)*origin/cuboid;
    vec3 ray=transpose(axes)*d/cuboid;
    vec4 x=vec4(1,1,-1,-1);
    vec4 y=vec4(1,-1,1,-1);
    vec4 start=p.z+p.x*x+p.y*y;
    vec4 rate=ray.z+ray.x*x+ray.y*y;
    float enter=-first4(slabs(vec4(1),start,-rate));
    float leave=first4(slabs(vec4(1),start,rate));
    if (enter>0.0 && enter<min(reach,leave)) {
        vec3 facet=axes*normalize(sign(p+enter*ray)/cuboid);
        vec3 refl=frame*reflect(d,facet);
        vec3 ink=vec3(0.036,0.026,0.022)*(0.48+seed+0.77*refl.y);
        return (ink+studio(refl,0.136)*0.14)*exp2(-sigma*enter);
    }
    return body;
}

// Two planes meet along an oblique hinge. Resolve the visible side of
// the crack and only then sample the deposit in its unfolded coordinates.
vec3 iron_fern(vec3 body,vec3 p,vec3 ray,float limit,vec3 sigma,float pixel) {
    vec3 inv=1.0/radius[0].xyz;
    vec3 o=(p-core)*inv;
    vec3 d=ray*inv;
    vec3 hinge=vec3(handed,0.21,0.0);
    vec3 n=vec3(-0.17*handed,phase*0.34-0.21,1.0);
    float t=plane_at(o,d,n+hinge*0.29,0.0);
    float side=1.0;
    if (dot(o+t*d,hinge)<0.0) {
        t=plane_at(o,d,n-hinge*0.29,0.0);
        side=-1.0;
        if (dot(o+t*d,hinge)>0.0) return body;
    }
    if (t<=0.0 || t>=limit) return body;
    vec3 hit=o+t*d;
    vec2 uv=vec2(hit.x*handed,hit.y)/vec2(1.85,1.76)+0.5;
    if (max(abs(uv.x-0.5),abs(uv.y-0.5))>0.50) return body;
    float lod=clamp(log2(262.*pixel),0.0,5.0);
    vec2 film=textureLod(oxide,uv,lod).rg;
    float bloom=textureLod(oxide,uv,lod+2.2).r;
    vec3 facet=normalize((n+hinge*(side*0.29))*inv);
    vec3 reflection=frame*reflect(ray,facet);
    float fleck=smoothstep(0.42,0.92,film.y/max(0.06,film.x));
    float bronze=smoothstep(0.19,0.92,reflection.y-reflection.x*0.52+fleck*0.44);
    vec3 bronze_light=vec3(1.01,0.49,0.127)*bronze*(0.06+0.73*fleck);
    vec3 magnetite=vec3(0.031,0.013,0.005)+bronze_light;
    float join=smoothstep(0.0,0.07,min(t,limit-t)*inv.x);
    vec3 rust=exp2(-vec3(0.6,2.4,3.8)*bloom*join);
    float cover=smoothstep(0.017,0.65,film.r)*join;
    return mix(body*rust,exp2(-sigma*t)*magnetite,cover);
}

// A lily pad is an extremely thin, partly healed disk around a grain
// of opaque chromite. Individual pads have distinct tilts and depths.
vec3 lily(vec3 body,vec3 p,vec3 ray,float limit,vec3 sigma,
          vec3 center,vec3 plane,float r,float seed,float pixel) {
    vec3 norm=normalize(plane);
    vec3 o=p-center;
    float t=plane_at(o,ray,norm,0.0);
    if (t<=0.0 || t>=limit) return body;
    vec3 u=normalize(cross(heart_frame[1],norm));
    vec3 v=cross(norm,u);
    vec3 at=(o+t*ray)/r;
    vec2 h=vec2(dot(at,u),dot(at,v));
    h+=vec2(seed*0.38-0.18,seed*0.19-0.075);
    h.y*=1.21;
    float x=length(h);
    if (x>1.28) return body;
    float grain_lod=clamp(log2(211.0*pixel/r),0.0,6.0);
    vec4 leaf=textureLod(growth,h*vec2(0.17,0.31)+seed,grain_lod);
    vec2 axis=vec2(sin(seed*8.6),cos(seed*8.6));
    float angle=dot(h,axis);
    float cut=dot(h,vec2(axis.y,-axis.x));
    float ed=clamp(pixel/r,0.006,0.092);
    float rho=x+0.19*(leaf.b-0.43)+0.054*leaf.a+0.053*sin(6.7*angle+0.37);
    float edge=1.0-smoothstep(0.96-ed,1.0+ed,rho);
    float notch=smoothstep(0.31,0.89,angle+leaf.b*0.52)*smoothstep(0.07,0.91,cut+leaf.a+0.55);
    float slit=(1.0-smoothstep(ed*0.28,ed+0.018,abs(cut+0.12*(leaf.b-0.5))))*step(0.0,angle);
    float disc=edge*(1.0-notch)*smoothstep(0.0,r*0.101,min(t,limit-t));
    float rim=(1.0-smoothstep(0.007,0.043+ed,abs(rho-0.934)))+0.31*slit;
    float line=1.0-smoothstep(0.004,0.014+ed,abs(rho-0.81+0.19*angle));
    float tilt=abs(dot(ray,norm));
    vec3 bend=normalize(norm+0.19*at+0.13*(leaf.g-0.50)*u);
    vec3 refl=frame*reflect(ray,bend);
    float lighting=smoothstep(-0.49,0.62,refl.y-refl.x*0.84+0.53*cut);
    float bands=(1.0-0.54*rho*rho+0.22*leaf.b+0.43*angle+0.094*leaf.a)*(0.42+0.68*tilt);
    vec3 oil=0.5+0.5*cos(vec3(8.97,11.68,15.28)*bands+seed*3.1);
    vec3 film=mix(vec3(0.06,0.09,0.072),vec3(0.85,0.81,0.66),lighting);
    film*=0.33+0.79*oil;
    float sparkle=0.11+0.89*smoothstep(-0.21,0.38,cut+0.23*angle+leaf.b*0.26);
    vec3 glint=vec3(1.0,0.94,0.81)*(1.04*rim+0.49*line+0.59*leaf.a)*sparkle;
    vec3 tint=exp2(-sigma*t);
    float silver=clamp(0.15+0.41*leaf.b+0.61*rim+0.61*leaf.a,0.0,0.98);
    body=mix(body,tint*(film+glint),disc*silver);
    return chromite(body,o,ray,limit,r*(0.133+0.051*seed),sigma,u,v,norm,seed);
}

vec3 pads(vec3 body,vec3 p,vec3 ray,float limit,vec3 sigma,float pixel) {
    vec3 u=heart_frame[0];
    vec3 v=heart_frame[1];
    vec3 w=heart_frame[2];
    float width=radius[0].x;
    float off=0.51+0.13*phase;
    vec3 low=core+width*(0.35*handed*u-(0.26+phase*0.21)*v-0.21*w);
    vec3 high=core+width*((phase-0.47)*handed*u+0.41*v-0.029*w);
    if (phase<0.76) body=lily(body,p,ray,limit,sigma,low,w-1.48*v+0.84*u,width*0.34,0.77-phase*0.51,pixel);
    if (phase>0.22) body=lily(body,p,ray,limit,sigma,high,w+0.94*v-1.15*handed*u,width*0.27,0.21+0.39*phase,pixel);
    return lily(body,p,ray,limit,sigma,core,w+v*(0.77+phase*0.81)+u*(phase-0.30)*1.4,
            width*off,0.41+0.53*phase,pixel);
}
