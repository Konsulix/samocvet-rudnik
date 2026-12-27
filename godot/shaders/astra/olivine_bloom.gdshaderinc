// Conchoidal shells nucleated at a chromite inclusion. Work in units
// of one crystal half-width so curvature survives an uneven habit.
uniform int film_count;
uniform vec4 film_axes[15];  // growth direction, length, half-width
uniform vec4 film_shell[15]; // sphere centre and radius

// Intersect the actual octahedron first; it occludes the films behind it.
vec3 bloom_seed(vec3 body,vec3 p,vec3 ray,inout float stop_at,vec3 sigma,float pixel) {
    vec3 scale=vec3(0.208,0.146,0.166);
    vec3 o=p/scale;
    vec3 d=ray/scale;
    vec4 x=vec4(1,1,-1,-1);
    vec4 y=vec4(1,-1,1,-1);
    vec4 a=o.z+o.x*x+o.y*y;
    vec4 b=d.z+d.x*x+d.y*y;
    // Narrow truncations on the six tips expose a second set of facets.
    vec3 cap=vec3(0.71,0.82,0.68);
    vec3 speed=max(abs(d),vec3(1e-6));
    vec3 ends=(cap-o*sign(d))/speed;
    vec3 starts=-(cap+o*sign(d))/speed;
    float t=max(hi(starts),-first4(slabs(vec4(1),a,-b)));
    float far_t=min(lo(ends),first4(slabs(vec4(1),a,b)));
    if (t<=0.0 || t>=min(stop_at,far_t)) return body;
    stop_at=t;
    vec3 q=o+t*d;
    vec3 bevel=smoothstep(cap-0.052,cap-0.002,abs(q));
    vec3 plane=sign(q)/scale;
    vec3 n=normalize(plane*mix(smoothstep(vec3(0.),vec3(0.062),abs(q)),bevel,hi(bevel)));
    float lod=clamp(log2(826.0*pixel),0.0,6.0);
    vec4 chip=textureLod(growth,0.28*(q.xy+vec2(0.42,-0.83)*q.z)+phase,lod);
    n=normalize(n+vec3(chip.rg-0.5,chip.b-0.46)*(0.23+0.46*chip.a));
    vec3 r=frame*heart_frame*reflect(ray,n);
    float sky=smoothstep(-0.74,0.96,r.y-0.64*r.x);
    vec3 ore=vec3(0.026,0.018,0.014)+vec3(0.205,0.127,0.076)*sky*sky;
    ore*=0.36+1.29*chip.b+0.82*chip.a;
    ore+=vec3(0.67,0.48,0.21)*chip.a*smoothstep(0.41,0.89,chip.b);
    return exp2(-sigma*t)*(ore+studio(normalize(r+0.23*q),0.12)*0.16);
}

// t, radial and transverse coordinates on a patch, patch index.
vec4 shell_hit(vec3 p,vec3 ray,float limit,float pixel,int i) {
    vec4 shell=film_shell[i];
    vec4 axis=film_axes[i];
    vec3 o=p-shell.xyz;
    float mid=-dot(o,ray);
    vec3 b=o+mid*ray;
    float delta=shell.w*shell.w-dot(b,b);
    vec4 miss=vec4(limit,0,0,0);
    if (delta<=0.0) return miss;
    float dt=sqrt(delta);
    for (int j=0;j<2;j++) {
        float t=mid+(j==0 ? -dt : dt);
        if (t<=0.0 || t>=limit) continue;
        vec3 h=p+ray*t;
        if (h.z<shell.z+shell.w*0.19) continue;
        vec2 st=vec2(dot(h.xy,axis.xy),dot(h.xy,vec2(-axis.y,axis.x)))/axis.zw;
        float rho=max(st.x+0.24*st.y*st.y,abs(st.y)-0.96*st.x+0.78);
        if (st.x>0.0 && rho<1.08+pixel/axis.w) return vec4(t,st,float(i));
    }
    return miss;
}

vec3 sheen(vec3 body,vec3 p,vec3 ray,vec4 hit,vec3 sigma,float limit,float pixel) {
    int i=int(hit.w);
    vec4 axis=film_axes[i];
    vec3 h=p+hit.x*ray;
    vec3 n=normalize(h-film_shell[i].xyz);
    vec2 st=hit.yz;
    float key=hit.w*0.418+phase;
    float lod=clamp(log2(pixel*332.0),0.0,6.0);
    vec4 grain=textureLod(growth,st*vec2(0.39,0.22)+key,lod);
    float splay=st.y/(0.22+0.96*st.x);
    vec4 ribs=textureLod(growth,vec2(splay*0.47,st.x*0.13)+key,lod);
    float ed=clamp(pixel/axis.w,0.005,0.16);
    float front=st.x+0.24*st.y*st.y+0.12*(ribs.b-0.45)+0.17*(grain.b-0.46);
    float bank=abs(splay)+0.16*(grain.b-0.46)+0.048*grain.a;
    float rho=max(front,bank);
    float cover=1.0-smoothstep(0.984-ed*0.33,1.0+ed*0.33,rho);
    cover*=smoothstep(0.0,0.047,min(hit.x,limit-hit.x));
    float rim=1.0-smoothstep(0.004,0.026+ed*0.58,abs(rho-0.944));
    float arc=1.0-smoothstep(0.002,0.012+ed*0.52,abs(front-0.79+0.07*st.y));
    vec3 facet=normalize(n+vec3(grain.rg-0.5,0.0)*0.20+
            vec3(-axis.y,axis.x,0)*(ribs.b-0.47)*0.49);
    vec3 refl=frame*heart_frame*reflect(ray,facet);
    float angle=abs(dot(ray,facet));
    float light=smoothstep(-0.31,0.76,refl.y-0.74*refl.x+0.33*splay);
    // Air gap closes at the lip. Interference moves with incidence.
    float gap=0.08+0.56*(1.0-front)+0.14*splay+0.15*grain.b+0.11*ribs.b;
    vec3 oil=0.5+0.5*cos(vec3(16.1,19.5,23.4)*gap*(0.46+0.66*angle)+1.9*key);
    float gleam=smoothstep(0.18,0.73,0.69*ribs.b+0.39*grain.b+0.26*grain.a);
    vec3 colour=(0.17+oil*vec3(0.92,0.79,1.02))*(0.068+1.09*light)*(0.39+gleam);
    colour+=vec3(1.0,0.79,0.36)*(rim+0.55*arc+0.68*grain.a+0.29*ribs.a)*(0.11+light+0.55*gleam);
    colour+=studio(refl,0.13)*0.086;
    float oxidation=0.66*(1.0-gleam)+0.70*smoothstep(0.69,0.94,rho);
    vec3 tint=exp2(-sigma*hit.x*vec3(0.94,1.0,0.62));
    float silver=clamp(0.18+0.40*gleam+0.34*rim+0.14*arc+0.42*(1.0-angle),0.,0.91);
    vec3 filter_iron=exp2(-vec3(0.68,1.87,2.61)*oxidation);
    return mix(body,mix(body*filter_iron,colour*tint,silver),cover);
}

vec3 pressure_bloom(vec3 body,vec3 at,vec3 d,float distance_max,vec3 dye_local,float pixel) {
    float width=radius[0].x;
    vec3 p=transpose(heart_frame)*(at-core)/width;
    vec3 ray=transpose(heart_frame)*d;
    float reach=distance_max/width;
    vec3 sigma=dye_local*width;
    float limit=reach;
    body=bloom_seed(body,p,ray,limit,sigma,pixel);
    vec4 first=vec4(limit,0,0,0);
    vec4 second=first;
    // Keep the nearest two interfaces in depth order even on the back.
    for (int i=0;i<film_count;i++) {
        vec4 hit=shell_hit(p,ray,second.x,pixel,i);
        if (hit.x<first.x) {
            second=first;
            first=hit;
        } else if (hit.x<second.x) second=hit;
    }
    if (second.x<limit) body=sheen(body,p,ray,second,sigma,reach,pixel);
    if (first.x<limit) body=sheen(body,p,ray,first,sigma,reach,pixel);
    return body;
}
