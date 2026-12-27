// Conchoidal shells nucleated at a chromite inclusion. Work in units
// of one crystal half-width so curvature survives an uneven habit.
uniform int film_count;
uniform vec4 film_axes[15];  // growth direction, length, half-width
uniform vec4 film_shell[15]; // sphere centre and radius

// Intersect the actual octahedron first; it occludes the films behind it.
vec3 bloom_seed(vec3 body,vec3 p,vec3 ray,inout float stop_at,vec3 sigma) {
    vec3 scale=vec3(0.167,0.118,0.144);
    vec3 o=p/scale;
    vec3 d=ray/scale;
    vec4 x=vec4(1,1,-1,-1);
    vec4 y=vec4(1,-1,1,-1);
    vec4 a=o.z+o.x*x+o.y*y;
    vec4 b=d.z+d.x*x+d.y*y;
    float t=-first4(slabs(vec4(1),a,-b));
    float far_t=first4(slabs(vec4(1),a,b));
    if (t<=0.0 || t>=min(stop_at,far_t)) return body;
    stop_at=t;
    vec3 n=normalize(sign(o+t*d)/scale);
    vec3 r=frame*heart_frame*reflect(ray,n);
    float sky=smoothstep(-0.74,0.96,r.y-0.64*r.x);
    vec3 ore=vec3(0.013,0.007,0.006)+vec3(0.138,0.067,0.038)*sky*sky;
    return exp2(-sigma*t)*(ore+studio(r,0.12)*0.18);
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
        float rho=length(vec2(2.0*st.x-1.0,st.y*(1.32-0.54*st.x)));
        if (rho<1.066+pixel/axis.w) return vec4(t,st,float(i));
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
    vec4 grain=textureLod(growth,st*vec2(0.29,0.12)+key,lod);
    vec2 uv=vec2(2.0*st.x-1.0,st.y*(1.32-0.54*st.x));
    float ed=clamp(pixel/axis.w,0.005,0.16);
    float rho=length(uv)+0.155*(grain.b-0.46)+0.066*grain.a;
    float cover=1.0-smoothstep(0.984-ed,1.0+ed,rho);
    cover*=smoothstep(0.0,0.047,min(hit.x,limit-hit.x));
    float rim=1.0-smoothstep(0.014,0.055+ed,abs(rho-0.927));
    float arc=1.0-smoothstep(0.002,0.021+ed,abs(rho-0.76+0.07*uv.y));
    vec3 facet=normalize(n+vec3(grain.rg-0.5,0.0)*0.17);
    vec3 refl=frame*heart_frame*reflect(ray,facet);
    float angle=abs(dot(ray,facet));
    float light=smoothstep(-0.41,0.69,refl.y-0.74*refl.x+0.26*uv.y);
    // Air gap closes at the lip. Interference moves with incidence.
    float gap=(0.22+0.59*(1.0-rho*rho)+0.22*st.x+0.17*st.y+0.11*grain.b);
    vec3 oil=0.5+0.5*cos(vec3(16.1,19.5,23.4)*gap*(0.39+0.65*angle)+1.2*key);
    vec3 colour=(0.19+0.89*oil)*(0.136+1.23*light);
    colour+=vec3(1.0,0.83,0.52)*(rim+0.42*arc+0.66*grain.a)*(0.53+light);
    colour+=studio(refl,0.18)*0.074;
    float oxidation=smoothstep(0.62,0.91,rho);
    vec3 tint=exp2(-sigma*hit.x*vec3(0.94,1.0,0.57));
    float silver=clamp(0.37+0.36*grain.b+0.44*rim+0.14*arc+0.41*(1.0-angle),0.,0.94);
    vec3 filter_iron=exp2(-vec3(0.51,1.67,2.1)*oxidation);
    return mix(body,mix(body*filter_iron,colour*tint,silver),cover);
}

vec3 pressure_bloom(vec3 body,vec3 at,vec3 d,float distance_max,vec3 dye_local,float pixel) {
    float width=radius[0].x;
    vec3 p=transpose(heart_frame)*(at-core)/width;
    vec3 ray=transpose(heart_frame)*d;
    float reach=distance_max/width;
    vec3 sigma=dye_local*width;
    float limit=reach;
    body=bloom_seed(body,p,ray,limit,sigma);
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
