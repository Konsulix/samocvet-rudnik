// Exit a drawn octagonal section. For four normals at once solve
// C+B*t+A*t*t >= 0. Choose the root with a negative derivative and use
// the conjugate form where subtracting similar numbers would lose it.
vec4 liquid_exit(vec3 p,vec3 d,vec4 k,vec4 x,vec4 z) {
    vec4 shift=k.z*x+k.w*z;
    vec4 bend=1.0-k.x-shift;
    vec4 a=bend*d.y*d.y;
    vec4 b=(2.0*bend*p.y+k.y)*d.y-x*d.x-z*d.z;
    vec4 c=max(vec4(1e-6),k.x+shift+bend*p.y*p.y+k.y*p.y-x*p.x-z*p.z);
    vec4 det=b*b-4.0*a*c;
    vec4 disc=sqrt(max(det,vec4(0.0)));
    vec4 fall=step(b,vec4(0));
    vec4 allowed=max(fall,step(a,vec4(-1e-8)))*step(vec4(0.0),det);
    // Select before division. Interpolating a useful root with an
    // unbounded one can cancel every significant bit on mobile GPUs.
    vec4 numerator=mix(disc+b,2.0*c,fall);
    vec4 divisor=mix(-2.0*a,disc-b,fall);
    return mix(vec4(32.0),numerator,allowed)/mix(vec4(1.0),max(divisor,vec4(1e-7)),allowed);
}

vec4 depart(vec3 start,vec3 ray,int id) {
    vec3 inv=1.0/radius[id].xyz;
    vec3 p=start*inv;
    vec3 d=ray*inv;
    vec4 k=slopes[id];
    float slope=1.0/corner[id].x;
    vec4 x=vec4(1,0,slope,slope);
    vec4 z=vec4(0,1,slope,-slope);
    vec4 a=liquid_exit(p,d,k,x,z);
    vec4 b=liquid_exit(p,d,k,-x,-z);
    float t=first4(min(a,b));
    float cap=(1.0-p.y*sign(d.y))/max(1e-6,abs(d.y));
    if (cap<t) return vec4(0,sign(d.y),0,max(0.,cap));
    vec4 lead=step(a,vec4(t))-step(b,vec4(t));
    vec2 h=vec2(dot(lead,x),dot(lead,z));
    float dy=2.0*(p.y+t*d.y)*(1.0-k.x-dot(h,k.zw))+k.y;
    return vec4(normalize(vec3(h.x,-dy,h.y)*inv+vec3(1e-8)),max(0.,t));
}

// A torn flake of the alloy has been drawn out with the glass. Clip
// the iron to the first path segment, then sample the damage along
// stretched grain coordinates on that internal fracture.
vec3 drawn_iron(vec3 body,vec3 p,vec3 ray,float limit,vec3 sigma,int id,float key,float pixel) {
    vec3 inv=1.0/radius[id].xyz;
    vec3 o=p*inv;
    vec3 d=ray*inv;
    vec4 k=slopes[id];
    vec3 plane=vec3(0.83*key-0.44,phase*0.23-0.12,1);
    float t=plane_at(o,d,plane,0.25*k.w);
    if (t<=0.0 || t>=limit) return body;
    vec3 hit=o+t*d;
    float r=mix(k.x,1.0,hit.y*hit.y)+k.y*hit.y;
    float x=(hit.x-k.z*(1.0-hit.y*hit.y))/max(0.16,r);
    vec2 uv=vec2(0.36*x,hit.y*0.114)+vec2(key,phase);
    float lod=clamp(log2(376.0*pixel),0.0,5.0);
    vec4 band=textureLod(growth,uv,lod);
    vec4 grit=textureLod(growth,uv*vec2(1.91,4.7),lod);
    float tongue=abs(hit.y)+0.57*(band.b-0.41)+0.29*(grit.b-0.46);
    float stain=smoothstep(0.18,0.96,tongue);
    float seam=abs(band.b-0.63+0.12*grit.b);
    float strands=(1.0-smoothstep(0.009,0.043+pixel,seam))*smoothstep(0.23,0.76,abs(hit.y));
    float flakes=smoothstep(0.57,0.93,grit.r+grit.a*0.76);
    float cover=clamp(smoothstep(0.63,0.89,tongue)+strands*0.81+flakes*stain,0.,0.97);
    float e=smoothstep(0.0,0.14,min(t,limit-t)*inv.z);
    vec3 m=normalize(plane*inv+(grit.rgb-0.47)*inv*0.79);
    vec3 refl=frame*reflect(ray,m);
    float high=smoothstep(-0.49,0.84,refl.y-0.67*refl.x+band.b-0.41);
    vec3 bronze=mix(vec3(0.067,0.041,0.023),vec3(0.78,0.57,0.32),high*high);
    bronze*=0.26+grit.g+0.91*flakes;
    bronze+=vec3(0.72,0.73,0.66)*strands*high+studio(refl,0.16)*0.054;
    vec3 stain_tint=exp2(-vec3(0.63,1.61,2.38)*stain*e);
    return mix(body*stain_tint,bronze*exp2(-sigma*t),cover*e);
}
