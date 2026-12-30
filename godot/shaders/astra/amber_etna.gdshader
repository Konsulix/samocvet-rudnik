shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;
// Adapted from the Simeto caldera. Each horizon has its own depth;
 // only the chord through the resin is visible to the camera.
#include "res://shaders/astra/amber_optics.gdshaderinc"
const int guest = 1;
// The volume inside the amber. Each inclusion has its own local frame.
// Distances t are always in physical resin units, including after scaling.

uniform mat3 setting;
uniform vec3 etna_center;
uniform float etna_span;
uniform vec4 variation;
uniform sampler2D organ : repeat_disable, filter_linear_mipmap;
uniform sampler2D skin : repeat_enable, filter_linear_mipmap;


// Colour is premultiplied. Absorption applies from the front interface
// to the actual intersection, not the full path to the opposite rind.
vec4 fossil(vec3 lit, float opacity, float t, vec3 loss) {
    vec3 clear = exp(-loss*max(0.0,t));
    vec3 mist = vec3(0.055,0.015,0.0015)*(1.0-clear);
    return vec4((lit*clear+mist)*opacity,opacity);
}

vec4 cover(vec4 near_hit, vec4 far_hit) {
    return near_hit+(1.0-near_hit.a)*far_hit;
}

float safe_div(float value, float divisor) {
    return value / ((divisor<0.0?-1.0:1.0)*max(abs(divisor),0.0001));
}

float inside(float t, float far_t) {
    return step(0.0,t)*step(t,far_t);
}

// Quadratic intersection with an oriented ellipsoid in inclusion space.
// Returns the outward normal and near distance. A negative w is a miss.
vec4 lens(vec3 p, vec3 d, vec3 anchor, vec3 scale) {
    vec3 o = (p-anchor)/scale;
    vec3 r = d/scale;
    float a = dot(r,r);
    float b = dot(o,r);
    float k = b*b-a*(dot(o,o)-1.0);
    if(k<0.0) return vec4(0,0,1,-1);
    float t = (-b-sqrt(k))/a;
    return vec4(normalize((o+r*t)/scale),t);
}



// The skyline, the two shores and the eruption stand at separate depths.
// Cut off each horizon inside the resin. No border survives at the limb.
float edge(vec2 p) {
    return 1.0-smoothstep(0.565,0.773,length(p*vec2(0.95,1.08)));
}

float slope_hit(vec3 p, vec3 r, float z, vec2 etna_slope) {
    return safe_div(z-p.z-dot(p.xy,etna_slope),r.z+dot(r.xy,etna_slope));
}

vec4 shoreline(vec3 p, vec3 d, float end, float near_bank, float lod, vec3 loss) {
    float t = slope_hit(p,d,mix(-0.31,0.195,near_bank),vec2(0.10-0.18*near_bank,0.26*near_bank-0.11));
    if(inside(t,end)==0.0) return vec4(0);
    vec3 q = p+t*d;
    vec2 uv = q.xy*vec2(0.56818,-0.56818)+0.5;
    uv.x += (variation.z-0.5)*mix(0.17,0.053,near_bank);
    vec2 bank = textureLod(organ,uv,lod).rg;
    float cutout = mix(bank.y,bank.x,near_bank);
    float ash = textureLod(skin,q.xy*1.35+variation.zy,lod).b;
    vec3 tint = mix(vec3(0.29,0.093,0.029),vec3(0.006,0.002,0.001),near_bank);
    float thin = edge(q.xy)*smoothstep(-0.57,-0.41,q.y-0.074*ash);
    return fossil(tint*(0.24+1.48*ash),cutout*thin*(0.77+0.23*near_bank),t,loss);
}

vec4 caldera(vec3 p, vec3 d, float end, float lod, vec3 key, vec3 loss) {
    // Elliptical cone with a broken, open vent. Molten channels have
    // cylindrical coordinates and continue around the mountain.
    vec3 v = p-vec3(-0.071,0.10,-0.086);
    vec3 r = d;
    r.z *= 1.95;
    v.z *= 1.95;
    float tilt = 1.37+0.35*variation.y;
    float k = 0.079-v.y*tilt;
    float a = dot(r.xz,r.xz)-r.y*r.y*tilt*tilt;
    float b = dot(r.xz,v.xz)+r.y*tilt*k;
    float c = dot(v.xz,v.xz)-k*k;
    float h = b*b-a*c;
    if(h<=0.0) return vec4(0);
    float t = safe_div(-b-sqrt(h),a);
    vec3 q = v+t*r;
    if(inside(t,end)==0.0||q.y>0.02||q.y< -0.417) return vec4(0);
    float u = fract(atan(q.z,q.x+0.00001)/6.2831853+variation.z);
    float depth = -q.y*2.35;
    vec2 uv = vec2(u,depth);
    vec4 gravel = textureLod(skin,uv*vec2(2.4,0.56)+variation.yz,lod);
    float crack = textureLod(organ,uv,lod+0.38).a;
    float rim = q.y+0.031*(gravel.b-0.52)+0.004*gravel.g;
    if(rim>0.0) return vec4(0);
    vec3 n = normalize(vec3(q.x,tilt*length(q.xz),1.95*q.z));
    float light = clamp(0.27+0.71*dot(key,n)+gravel.r*0.25,0.0,1.0);
    float grooves = textureLod(skin,vec2(3.2*u+0.026*depth,0.21*depth),lod).b;
    float rock = (0.13+0.77*light)*pow(max(0.0,0.46*gravel.a+grooves),3.0);
    vec3 basalt = vec3(0.009,0.004,0.003)+vec3(0.091,0.063,0.043)*rock;
    float fire = pow(crack,1.09)*1.54*max(0.0,0.96-depth);
    fire += 0.72*exp(98.0*rim);
    vec3 magma = vec3(1.34,0.34,0.064)*fire;
    float coast = smoothstep(-0.394,-0.313,q.y+0.029*(gravel.b-0.5));
    return fossil(basalt+magma,coast*edge((p+t*d).xy),t,loss);
}

vec4 ashfall(vec3 p, vec3 d, float end, float lod, vec3 loss) {
    float t = slope_hit(p,d,-0.062,vec2(-0.11,0.106));
    vec3 q = p+t*d;
    if(inside(t,end)==0.0||q.y< -0.08) return vec4(0);
    vec2 xy = q.xy+vec2(0.071,0.0);
    vec2 uv = xy*vec2(0.56818,-0.56818)+0.5;
    vec2 wind = vec2((variation.x-0.44)*0.46,(variation.y-0.62)*0.50);
    uv += wind*max(xy.y-0.1,0.0)*vec2(0.44,0.64);
    float spatter = textureLod(organ,uv,lod).b;
    float a = xy.y-0.092;
    xy.x -= (0.59+variation.w*0.72)*a*a;
    vec4 billows = textureLod(skin,xy*vec2(1.22,0.97)+variation.zw,lod);
    float puff = textureLod(skin,xy*2.64+variation.xy,lod).b;
    float cloud = 0.59*billows.b+0.29*puff+0.12*billows.a;
    float puff_radius = 0.069+smoothstep(-0.04,0.37,a)*0.158;
    float width = abs(xy.x+0.126*(puff-0.44)+0.183*a*(cloud-0.5));
    float density = smoothstep(-0.039,0.062,puff_radius-width+0.48*(cloud-0.5));
    density *= smoothstep(-0.005,0.08,a)*(1.0-smoothstep(0.305,0.524,a+0.29*(cloud-0.5)));
    vec3 smoke = mix(vec3(0.009,0.004,0.002),vec3(0.28,0.094,0.045),cloud*cloud);
    float core = exp(-9.0*abs(a)-15.0*width)*smoothstep(-0.036,0.016,a);
    float hot = max(0.0,1.0-1.6*abs(a))+0.60*(puff-0.48);
    float heat = clamp(1.37*spatter*hot+0.96*core,0.0,1.0);
    vec3 spark = vec3(3.1,1.48,0.38)*(0.45+heat);
    vec4 veil = fossil(smoke,(0.73+0.23*puff)*density,t,loss);
    vec4 plume = fossil(spark,heat*edge(q.xy),t,loss);
    return cover(plume,veil);
}

vec4 horizon(vec3 p, vec3 d, float end, vec3 loss) {
    vec3 anchor = vec3(0.232+0.063*variation.y,0.173+0.089*variation.x,-0.246);
    vec3 r = vec3(0.067+0.045*variation.z);
    vec4 sun = lens(p,d,anchor,r);
    vec3 sphere = p+sun.w*d;
    float vapour = textureLod(skin,sphere.xy*vec2(0.41,3.8)+variation.yx,2.0).b;
    float veil = 0.72+0.24*smoothstep(0.15,0.65,vapour);
    float t = safe_div(dot(anchor-p,d),dot(d,d));
    float disk_radius = length(p+t*d-anchor)/r.x;
    // A soft solar limb viewed through a band of ash and flowing resin.
    float limb = 1.0-smoothstep(0.911,1.0,disk_radius);
    vec4 disc = fossil(vec3(3.19,2.83,0.99),inside(sun.w,end)*veil*limb,sun.w,loss);
    float halo = exp(-1.6*abs(disk_radius-1.0))*inside(t,end);
    return cover(disc,fossil(vec3(2.1,1.06,0.28),halo*0.38,t,loss));
}

vec4 inlet(vec3 p, vec3 d, float end, float lod, vec3 loss) {
    float t = slope_hit(p,d,-0.078,vec2(-0.12,0.618));
    vec3 q = p+t*d;
    if(inside(t,end)==0.0||q.y> -0.209) return vec4(0);
    vec4 ripple = textureLod(skin,vec2(q.x*0.42,q.y*5.8)+variation.wx,lod);
    float line = q.x+0.072+0.25*(ripple.b-0.5);
    float glint = exp(-15.0*abs(line))*smoothstep(0.29,0.66,ripple.a);
    vec3 light = vec3(0.058,0.019,0.004)*(0.26+ripple.b)+glint*vec3(1.93,0.85,0.17);
    float mask = edge(q.xy)*smoothstep(-0.545,-0.407,q.y+0.07*ripple.b);
    return fossil(light,mask*0.88,t,loss);
}

vec4 memory(vec3 p, vec3 d, float end, vec3 key, vec3 loss, float pixel) {
    float lod = max(0.0,log2(max(1.0,518.0*pixel)));
    float mirror = variation.x>0.50?1.0:-1.0;
    p.x*=mirror;
    d.x*=mirror;
    key.x*=mirror;
    vec4 sky = horizon(p,d,end,loss);
    vec4 ridge = shoreline(p,d,end,0.0,lod,loss);
    vec4 vapour = ashfall(p,d,end,lod,loss);
    vec4 mount = caldera(p,d,end,lod,key,loss);
    vec4 water = inlet(p,d,end,lod,loss);
    vec4 forest = shoreline(p,d,end,1.0,lod,loss);
    vec4 scene = d.z<0.0?
        cover(forest,cover(mount,cover(water,cover(vapour,cover(ridge,sky))))):
        cover(sky,cover(ridge,cover(vapour,cover(mount,cover(water,forest)))));
    return scene*smoothstep(0.095,0.43,abs(normalize(d).z));
}

vec3 with_fossil(vec3 p, vec3 ray, float path, vec3 color, float mist, out float visible) {
    vec3 origin = transpose(setting)*(p-etna_center)/etna_span;
    vec3 direction = transpose(setting)*ray/etna_span;
    vec3 key = transpose(setting)*transpose(frame)*normalize(vec3(-0.49,0.73,0.48));
    float pixel = clamp(length(fwidth(origin)),0.0007,0.043);
    vec4 scene = memory(origin,direction,path,key,dye*0.51,pixel);
    float middle = clamp(-origin.z/(direction.z+0.00001),0.0,path);
    visible = scene.a>0.55 ? middle : path;
    return mix(scene.rgb+color*(1.0-scene.a),color,0.087*mist);
}

#include "res://shaders/astra/amber_resin.gdshaderinc"
