shader_type spatial;
render_mode unshaded, cull_back;

const int CUTS = 21;
uniform vec4 cuts[252];
uniform vec4 cores[12];
uniform vec4 spans[12];
uniform vec4 spins[12];
varying vec3 local;
varying flat mat3 frame;

vec3 rotate_q(vec4 q,vec3 p) {
    return p+2.0*cross(q.xyz,cross(q.xyz,p)+q.w*p);
}

void vertex() {
    int id=int(UV.x+0.5);
    vec4 q=spins[id];
    local=rotate_q(vec4(-q.xyz,q.w),VERTEX-cores[id].xyz)/spans[id].xyz;
    mat3 m=mat3(MODELVIEW_MATRIX);
    frame=mat3(normalize(m*rotate_q(q,vec3(1,0,0))),
               normalize(m*rotate_q(q,vec3(0,1,0))),
               normalize(m*rotate_q(q,vec3(0,0,1))));
}

// The exit root has a positive outward derivative. Squaring the support
// equation adds a second sheet. Discard its roots and keep the first exit.
vec4 traverse(int id, vec3 point, vec3 ray) {
    vec3 n=vec3(0.0,0.0,-1.0);
    float t=5.0;
    float len=length(point);
    float proj=dot(point,ray);
    float off=dot(point,point)-proj*proj;
    for (int i=0;i<CUTS;i++) {
        vec4 cut=cuts[id*CUTS+i];
        float v=dot(cut.xyz,ray);
        float k=cut.w;
        if (v+abs(k)<=0.0) continue;
        float g=max(1.0-dot(cut.xyz,point),k*len+0.0004);
        float a=v*v-k*k;
        float h=g+v*proj;
        float delta=h*h+a*off;
        if (delta<=0.0 || abs(a)<0.000001) continue;
        float at=(v*g+k*k*proj-k*sqrt(delta))/a;
        if (at>0.0 && at<t && (g-v*at)*k>=-0.000001) {
            t=at;
            n=cut.xyz+k*normalize(point+t*ray);
        }
    }
    return vec4(n,t);
}

float strip(vec3 r, vec3 dir, vec3 across, vec2 size, float blur) {
    vec2 p=vec2(dot(r,across),dot(r,cross(dir,across)));
    vec2 mask=1.0-smoothstep(size,size+blur,abs(p));
    return mask.x*mask.y*smoothstep(0.15,0.64,dot(r,dir));
}

// Broad sloping banks, a narrow return light and an unlit flag at front.
vec3 studio(vec3 r, float blur) {
    float daylight=smoothstep(-0.2,0.84,r.y+0.33*r.x);
    float edge=smoothstep(0.36,0.82,abs(r.x+0.24*r.y));
    float high=strip(r,vec3(-0.545,0.655,0.523),vec3(0.694,0.0,0.72),vec2(0.37,0.116),blur+0.052);
    float side=strip(r,vec3(0.88,0.12,0.461),vec3(0.465,0.0,-0.885),vec2(0.054,0.62),blur+0.068);
    float rim=strip(r,vec3(0.15,0.81,-0.565),vec3(0.967,0,0.255),vec2(0.59,0.16),blur+0.062);
    float kicker=strip(r,vec3(-0.975,-0.073,-0.207),vec3(-0.207,0,0.978),vec2(0.084,0.48),blur+0.048);
    float venetian=1.0-smoothstep(0.036,0.12+blur,abs(r.y-0.21*r.x+0.42));
    vec3 ambient=vec3(0.033,0.044,0.066)+vec3(0.33,0.435,0.623)*(0.18+daylight)*(edge+daylight)
            +vec3(0.75,0.85,1.0)*pow(max(0.0,-r.z),4.0);
    return ambient+vec3(0.88,0.95,1.0)*(high*(3.25+9.1*max(r.y-0.31,0.0))+rim*6.5)
            +vec3(0.63,0.81,1.0)*side*7.8+vec3(1.0,0.834,0.679)*(kicker*5.2+venetian*edge*0.68);
}

void fragment() {
    int id=int(UV.x+0.5);
    int facet=int(UV.y+0.5);
    vec4 cut=cuts[id*CUTS+facet];
    vec4 size=spans[id];
    vec3 p=local;
    float seed=cores[id].w+float(facet)*16.763;
    vec3 axis=normalize(cut.xyz);
    vec3 anchor=axis+0.63*vec3(sin(seed),cos(1.24*seed),0.57*cos(5.5*seed));
    vec3 delta=(p-anchor)*size.xyz;
    vec3 normal=normalize(NORMAL);
    vec3 ripple=normalize(frame*delta);
    ripple-=normal*dot(normal,ripple);
    float r=length(delta);
    float speed=34.0+9.0*sin(3.0*seed);
    float ring=r*speed+3.0*sin(6.7*r+seed);
    float ripples=0.024*sin(ring)+0.01*sin(2.18*ring+seed)+0.005*sin(4.65*ring);
    normal=normalize(normal+ripple*ripples);
    float incidence=clamp(dot(normal,VIEW),0.0,1.0);
    float fresnel=0.041+0.89*pow(1.0-incidence,5.0);
    vec3 refl=reflect(-VIEW,normal);
    vec3 refr=refract(-VIEW,normal,1.0/1.49);
    vec3 d=(refr*frame)/size.xyz;
    float scale=1.0/length(d);
    d*=scale;
    vec4 hit=traverse(id,p,d);
    float path=hit.w*scale;
    vec3 wall=normalize(frame*(hit.xyz/size.xyz));
    vec3 out_ray=refract(refr,-wall,1.49);
    float internal=1.0-step(0.5,dot(out_ray,out_ray));
    vec3 travel=mix(out_ray,reflect(refr,wall),internal);
    float haze=0.5+0.5*sin(p.x*7.3+p.z*6.7+sin(7.5*p.y)+seed*0.01);
    vec3 density=vec3(8.7,11.4,14.4)*size.w*(0.78+0.32*haze);
    vec3 through=(vec3(0.11,0.095,0.077)+studio(travel,0.23)*0.39)*(1.0-0.81*internal);
    vec3 trans=exp(-path*density);
    vec3 body=mix(vec3(0.00088,0.00068,0.00092),through,trans);
    vec3 spec=studio(normalize(refl+0.32*(frame*(p*size.xyz))),0.018)*fresnel;
    float bevel=1.0-smoothstep(0.0,0.012+0.52*fwidth(UV2.x),UV2.x);
    spec+=vec3(0.85,0.92,1.0)*bevel*(0.021+0.15*max(0.0,normal.y+0.26));
    ALBEDO=spec+(1.0-fresnel)*body;
}
