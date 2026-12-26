// Internal features use the camera's refracted segment in crystal space.
// No screen-space textures and no overlay geometry.
uniform bool capped = false;
uniform int heart_mode = 0;
uniform float phase;
uniform float handed;
uniform vec3 core;
uniform mat3 heart_frame;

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
    float level=0.31+phase*0.24+0.066*(haze-0.51);
    float part=(gold_fraction(a,b,level)*t1+gold_fraction(b,c,level)*t2)/max(0.0001,t1+t2);
    float seam=gold_fraction(a,b,level-0.12)-gold_fraction(a,b,level-0.063);
    float lip=gold_fraction(a,b,level+0.064)-gold_fraction(a,b,level+0.12);
    vec3 cap=mix(absorb,vec3(0.57,1.42,5.96),part);
    return cap*(1.0-0.31*seam)+vec3(0.23,0.42,0.59)*lip;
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
    h.y*=1.11;
    float x=length(h);
    if (x>1.18) return body;
    float grain_lod=clamp(log2(211.0*pixel/r),0.0,6.0);
    vec4 leaf=textureLod(growth,h*0.22+seed,grain_lod);
    vec2 axis=vec2(sin(seed*8.6),cos(seed*8.6));
    float angle=dot(h,axis);
    float cut=dot(h,vec2(axis.y,-axis.x));
    float ed=clamp(pixel/r,0.006,0.12);
    float rho=x+0.076*(leaf.b-0.43)+0.022*leaf.a+0.026*sin(11.0*angle+0.37);
    float edge=1.0-smoothstep(0.96-ed,1.0+ed,rho);
    float notch=smoothstep(-ed,ed,angle*0.23-abs(cut+0.066*leaf.b));
    float slit=1.0-smoothstep(ed,ed+0.034,abs(abs(cut+0.066*leaf.b)-angle*0.23));
    float disc=edge*(1.0-notch)*smoothstep(0.0,r*0.101,min(t,limit-t));
    float rim=(1.0-smoothstep(0.024,0.064+ed,abs(rho-0.96)))+0.44*slit;
    float line=1.0-smoothstep(0.005,0.018+ed,abs(rho-0.84+0.087*angle));
    float tilt=abs(dot(ray,norm));
    vec3 bend=normalize(norm+0.19*at+0.13*(leaf.g-0.50)*u);
    vec3 refl=frame*reflect(ray,bend);
    float lighting=smoothstep(-0.49,0.62,refl.y-refl.x*0.84+0.53*cut);
    float bands=(1.0-rho*rho+0.066*leaf.b+0.093*angle)*(0.35+0.65*tilt);
    vec3 oil=0.5+0.5*cos(vec3(8.97,11.68,15.28)*bands+seed*3.1);
    vec3 film=mix(vec3(0.14,0.16,0.121),vec3(0.83,0.82,0.67),lighting);
    film*=0.38+0.76*oil;
    float sparkle=0.18+0.82*smoothstep(-0.41,0.37,cut+0.22*angle);
    vec3 glint=vec3(1.0,0.92,0.66)*(1.04*rim+0.39*line)*sparkle;
    vec3 tint=exp2(-sigma*t);
    float silver=clamp(0.27+0.41*oil.g+0.63*rim+0.31*leaf.a,0.0,0.98);
    body=mix(body,tint*(film+glint),disc*silver);
    // Re-intersect a small dark crystal independently of the film.
    float nearest=-dot(o,ray);
    vec3 axis_hit=o+nearest*ray;
    float grain=length(axis_hit)/r;
    float rad=0.12+0.069*seed;
    if (grain<rad+ed && nearest>0.0 && nearest<limit) {
        float near_t=nearest-r*sqrt(max(0.0,rad*rad-grain*grain));
        vec3 facet=normalize(floor(normalize(o+near_t*ray)*1.6+0.5));
        vec3 mirror=frame*reflect(ray,facet);
        vec3 oxide=vec3(0.009,0.008,0.005)+studio(mirror,0.12)*0.088;
        body=mix(body,oxide*exp2(-sigma*near_t),1.0-smoothstep(rad-ed,rad+ed,grain));
    }
    return body;
}

vec3 pads(vec3 body,vec3 p,vec3 ray,float limit,vec3 sigma,float pixel) {
    vec3 u=heart_frame[0];
    vec3 v=heart_frame[1];
    vec3 w=heart_frame[2];
    float width=radius[0].x;
    float off=0.43+0.13*phase;
    vec3 low=core+width*(0.39*handed*u-0.54*v-0.22*w);
    vec3 high=core+width*(-0.41*handed*u+0.47*v-0.058*w);
    body=lily(body,p,ray,limit,sigma,low,w-1.11*v+0.44*u,width*0.31,0.77-phase*0.51,pixel);
    body=lily(body,p,ray,limit,sigma,high,w+0.48*v-0.95*handed*u,width*0.25,0.21+0.39*phase,pixel);
    return lily(body,p,ray,limit,sigma,core,w+v*(0.47+phase*0.48)+u*(phase-0.28),
            width*off,0.41+0.53*phase,pixel);
}
