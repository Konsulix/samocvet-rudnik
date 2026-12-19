shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// Colour comes from the incident light multiplied by a conductor's
// reflectance. No screen read, transparent layer or transmission pass.
uniform sampler2D etch : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 solids[8];  // centres and half lengths of the primary crystals
uniform vec4 spins[8];
uniform vec4 cuts[8];    // habit, slope of {210}, corner truncation, spare
uniform vec3 up = vec3(0.,1.,0.);
uniform vec3 bed_tint = vec3(0.15,0.12,0.1);
uniform float gold = 0.6;
uniform bool peacock = false;
uniform vec4 nucleus;

varying vec3 site;
varying flat vec3 across;
varying flat float index_c;
varying vec4 growth;

void vertex() {
    site = VERTEX;
    across = normalize(mat3(MODELVIEW_MATRIX)*CUSTOM0.xyz);
    index_c = CUSTOM0.w;
    growth = CUSTOM1;
}

// Analytic photography tent. Two soft boxes with black flags, a warm
// overhead silk and a cold return strip reflected at oblique incidence.
// The sphere is finite, so opposite ends of one face see different light.
float window(float x, float a, float b, float penumbra) {
    return smoothstep(a-penumbra,a+penumbra,x) *
        (1.0-smoothstep(b-penumbra,b+penumbra,x));
}

vec3 tent(vec3 r, float blur) {
    float x = 0.936*r.x-0.351*r.y;
    float y = 0.936*r.y+0.351*r.x;
    float a = y-0.141*r.z;
    float b = x-0.42*r.z;
    float silk = smoothstep(0.13,0.79,a);
    float key = window(a,0.25,0.62,0.047+blur) * smoothstep(-0.20,0.15,r.z-0.36*x);
    key *= 1.0-0.75*smoothstep(0.26,0.62,a);
    float panel = window(b,-0.89,-0.38,0.051+blur) * smoothstep(-0.53,0.16,y+0.22*r.z);
    float bar = window(b,0.36,0.52,0.025+blur) * smoothstep(-0.47,0.55,r.z-0.2*y);
    float rim = window(y+0.28*x,-0.13,0.089,0.029+blur) * smoothstep(0.12,0.69,-r.z+0.32*x);
    float bounce = window(a,-0.73,-0.32,0.12+blur)*(0.65+0.45*x);
    float flag = window(a-0.31*x,0.72,0.86,0.018+blur);
    vec3 studio = vec3(0.042,0.046,0.051)+vec3(0.39,0.439,0.54)*silk;
    studio += vec3(1.0,0.968,0.86)*(1.96*key+1.28*panel+0.37*bounce);
    studio = mix(studio,vec3(0.043,0.046,0.081),flag*0.83);
    studio += vec3(0.83,0.93,1.15)*(3.76*bar+2.21*rim);
    studio += vec3(0.46,0.43,0.37)*smoothstep(0.12,0.92,-r.z);
    float black = window(x+0.46*y,-0.23,0.015,0.029+blur);
    studio *= 1.0-0.87*black;
    float line = window(a-0.18*x,-0.31,-0.235,0.014+blur)*smoothstep(-0.59,0.23,r.z);
    studio += vec3(1.71,1.88,2.38)*line;
    return studio*0.91/(1.0+0.45*studio);
}

vec3 inverse_rotate(vec4 q, vec3 v) {
    return v+2.0*cross(q.xyz,cross(q.xyz,v)-q.w*v);
}

// Near contacts eclipse the tent. Mirror the closest neighbouring
// crystal as an oriented box with its own planar highlights. The bevels
// and recesses are resolved on the primary ray only.
vec3 neighbours(vec3 dir, vec3 ro, mat3 view, vec3 sky, float haze, out float occlusion) {
    float nearest = 5.0;
    float gap = 2.0;
    vec3 hit_normal = vec3(0.,1.,0.);
    float edge = 0.0;
    for (int i=0; i<8; i++) {
        vec4 solid = solids[i];
        if (solid.w<=0.0) break;
        if (abs(float(i)-index_c)<0.25) continue;
        vec4 q = spins[i];
        vec3 p = inverse_rotate(q,ro-solid.xyz);
        vec3 d = inverse_rotate(q,dir);
        vec3 ap = abs(p);
        float dist = max(max(ap.x,ap.y),ap.z)-solid.w;
        vec4 cut = cuts[i];
        vec3 star = ap+cut.y*ap.yzx;
        dist = max(dist,max(max(star.x,star.y),star.z)-cut.z*solid.w);
        dist = max(dist,dot(ap,vec3(1.0))-cut.w*solid.w);
        gap = min(gap,dist/(0.18*solid.w+0.028));
        float halfspan = solid.w*cut.x;
        vec3 inv = sign(d+vec3(0.000003))/max(abs(d),vec3(0.0001));
        vec3 mid = -p*inv;
        vec3 r = abs(inv)*halfspan;
        vec3 near = mid-r;
        vec3 far = mid+r;
        float start = max(max(near.x,near.y),near.z);
        float finish = min(min(far.x,far.y),far.z);
        if (start>0.001 && start<nearest && finish>start) {
            nearest = start;
            vec3 normal = -sign(d)*step(vec3(start),near);
            hit_normal = inverse_rotate(vec4(-q.xyz,q.w),normal);
            edge = smoothstep(0.0,0.096+start*0.45,finish-start);
        }
    }
    occlusion = mix(0.059,1.0,smoothstep(-0.084,1.44,gap));
    float strength = edge*(1.0-smoothstep(0.04,1.42,nearest));
    vec3 out_dir = reflect(dir,hit_normal);
    vec3 reflected = normalize(view*(out_dir+0.36*(ro+nearest*dir)));
    vec3 return_light = vec3(0.027,0.024,0.019)+vec3(0.55,0.47,0.31)*
        tent(reflected,haze+0.047);
    return mix(sky,return_light,strength*0.981);
}

void fragment() {
    mat3 to_view = mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
    vec3 u = normalize(across);
    vec3 v = normalize(cross(NORMAL,u));
    float phase = COLOR.r;
    float wear = COLOR.g;
    float bevel = smoothstep(0.77,0.98,COLOR.b);
    float scar = window(COLOR.b,0.54,0.72,0.023);
    float hopper = window(COLOR.b,0.10,0.43,0.034);
    float size = growth.y;
    float offset = growth.w;
    vec2 uv = UV*growth.z*(0.37+0.21*min(size,0.88))+vec2(phase*1.94,offset*2.65);
    vec4 field = texture(etch,uv);
    vec4 crust = texture(etch,uv*vec2(0.39,0.47)+vec2(0.2,phase));
    vec4 fine = texture(etch,uv*2.27+offset);
    float lip = 1.0-smoothstep(0.0,0.17,growth.x);
    lip *= (1.0-hopper)*(1.0-bevel);
    float ridge = (field.r-0.5)+0.47*(crust.r-0.5)+0.23*(fine.r-0.5);
    float trace = (field.g-0.5)+0.53*(crust.g-0.5);
    float etching = (1.0-field.a)+0.43*(1.0-fine.a);
    float stain = smoothstep(0.36,0.79,0.92*crust.b+0.48*field.b-0.20);
    float pitting = smoothstep(0.15,0.82,etching)*(0.15+0.79*wear)*(0.23+0.74*stain);
    float fracture = (fine.b-0.5)*scar;
    float weather = smoothstep(0.35,0.91,0.57*field.b+0.53*crust.b+0.27*wear-0.11+0.18*etching);
    float grain = (fine.b-0.5)*(0.047+0.16*weather);
    float bow = (0.016+0.048*wear)*(0.33+offset);
    vec2 warp = UV*bow + vec2(0.048*(crust.b-0.5),0.032*(field.b-0.5));
    warp.x += (0.098+0.077*wear)*ridge+(0.034+0.016*wear)*trace;
    warp += vec2(grain+fracture,grain*0.63+fracture*0.54);
    warp += 0.052*lip*UV;
    vec3 n = normalize(NORMAL+(u*warp.x+v*warp.y)*(1.0-0.72*bevel));
    float halt = 0.0;
    if (index_c>9.5) {
        vec3 delta = site-nucleus.xyz;
        vec3 arm = delta-up*dot(delta,up);
        float extent = length(arm)/max(nucleus.w,0.01);
        float mark = extent + 0.046*(field.b-0.5)+0.031*(phase-0.5);
        mark += 0.068*sin(arm.x*2.7+arm.z*4.4+gold*3.1)+0.031*sin(arm.y*7.9);
        float waves = sin(34.0*mark+2.7*gold)+0.42*sin(73.0*mark);
        halt = smoothstep(0.27,1.41,waves)*smoothstep(0.22,0.54,mark);
        n = normalize(n+normalize(to_view*arm)*(0.116*waves-0.074*halt));
    }
    vec3 ray = reflect(-VIEW,n);
    vec3 local_ray = normalize(transpose(to_view)*ray);
    vec3 pos = to_view*site*inversesqrt(dot(to_view[0],to_view[0]))*0.51;
    vec3 sample_dir = normalize(ray+pos);
    float blur = 0.021+wear*0.038+weather*0.081+scar*0.059;
    vec3 sky = tent(sample_dir,blur);
    float height = dot(site,up);
    float ground = smoothstep(0.18,0.81,-dot(local_ray,up)-0.25*height);
    vec3 stone = bed_tint*(0.52+1.07*crust.b+0.68*field.g);
    sky = mix(sky,stone,0.74*ground);
    float contact = 1.0;
    sky = neighbours(local_ray,site,to_view,sky,blur,contact);
    float footing = smoothstep(-0.039,0.039+0.19*min(0.5,size),height);
    contact *= mix(0.25,1.0,footing)*COLOR.a;
    float fresnel = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),5.0);
    vec3 f0 = mix(vec3(0.911,0.573,0.163),vec3(0.966,0.811,0.381),
        clamp(gold*0.61+phase*0.32+0.13*offset,0.0,1.0));
    vec3 oxide = mix(vec3(0.48,0.26,0.089),vec3(0.171,0.116,0.085),weather);
    f0 = mix(f0,oxide,weather*wear*0.82);
    if (peacock) {
        float depth = 0.32*field.b+0.53*crust.b+0.15*length(UV)+0.12*phase+0.062*lip+0.085*offset-0.08;
        float film = smoothstep(0.51,0.67,depth)*(1.0-0.91*bevel);
        float angle = clamp(dot(n,VIEW),0.0,1.0);
        float t = clamp((depth-0.49)*2.03+0.12*(1.0-angle),0.0,1.0);
        vec3 metal = mix(vec3(0.75,0.34,0.134),vec3(0.36,0.139,0.198),smoothstep(0.1,0.42,t));
        metal = mix(metal,vec3(0.093,0.159,0.354),smoothstep(0.37,0.61,t));
        metal = mix(metal,vec3(0.071,0.323,0.341),smoothstep(0.63,0.92,t));
        f0 = mix(f0,metal,film);
    }
    f0 = mix(f0,vec3(0.43,0.24,0.101),0.74*halt);
    vec3 reflectance = mix(f0,vec3(1.0),fresnel);
    float relief = clamp(0.99+0.45*trace+0.38*ridge-0.64*pitting,0.19,1.42);
    vec3 radiance = reflectance*sky*contact*relief;
    NORMAL = n;
    ALBEDO = reflectance*contact*0.059;
    METALLIC = 1.0;
    ROUGHNESS = clamp(0.236+blur+0.103*weather+0.053*pitting-0.071*bevel,0.16,0.61);
    EMISSION = radiance;
}
