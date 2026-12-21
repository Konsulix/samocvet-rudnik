shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// Colour comes from the incident light multiplied by a conductor's
// reflectance. No screen read, transparent layer or transmission pass.
uniform sampler2D etch : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 solids[8];  // centres and half lengths of the primary crystals
uniform vec4 spins[8];
uniform vec4 cuts[8];    // proxy width, slope, plane intercept, {111} cut
uniform vec3 up = vec3(0.,1.,0.);
uniform vec3 bed_tint = vec3(0.15,0.12,0.1);
uniform float gold = 0.6;
uniform bool free_crystal = false;
uniform bool peacock = false;
uniform vec4 nucleus;
uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform float phase;
#include "res://shaders/astra/common/limonite.gdshaderinc"

#include "res://shaders/astra/common/rainbow.gdshaderinc"
#include "res://shaders/astra/common/zoned.gdshaderinc"
#include "res://shaders/astra/common/sprout.gdshaderinc"
uniform bool zoned = false;
uniform float eclipse_id = -1.0;
uniform sampler2D growth : repeat_enable, filter_linear_mipmap;
uniform float flank;
const vec4 spin = vec4(0.,0.,0.,1.);
const mat3 frame = mat3(1.);
#include "res://shaders/astra/common/optics.gdshaderinc"
#define ECLIPSE_MOTION 1.0
#include "res://shaders/astra/common/eclipse.gdshaderinc"

varying vec3 site;
varying flat vec3 across;
varying flat float index_c;
varying vec4 details_v;

void vertex() {
    // Collapse hidden buds before rasterization. Keep early depth testing
    // on all the opaque crystal faces that use this material.
    if (grow_on>0.5 && grow_h < -999.0) VERTEX = vec3(0.0);
    site = VERTEX;
    across = normalize(mat3(MODELVIEW_MATRIX)*CUSTOM0.xyz);
    index_c = CUSTOM0.w;
    details_v = CUSTOM1;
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
    float rail = x-0.18*y+0.26*r.z;
    float frame_line = window(rail,0.51,0.655,0.012+blur);
    float edge_light = window(rail,-0.025,0.036,0.014+blur)*smoothstep(-0.74,0.57,y);
    studio *= 1.0-0.73*frame_line;
    studio += vec3(1.7,1.58,1.38)*edge_light;
    studio *= 1.0-0.87*black;
    float line = window(a-0.18*x,-0.31,-0.235,0.014+blur)*smoothstep(-0.59,0.23,r.z);
    studio += vec3(1.71,1.88,2.38)*line;
    return studio*0.865/(1.0+0.405*studio);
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
        vec4 cut = cuts[i];
        vec3 star = ap+cut.y*ap.yzx;
        float dist = max(max(star.x,star.y),star.z)-cut.z*solid.w;
        if (cut.x>0.92) dist = max(dist,max(max(ap.x,ap.y),ap.z)-solid.w);
        dist = max(dist,0.57735*(dot(ap,vec3(1.0))-cut.w*solid.w));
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
            edge = smoothstep(0.0,0.081+haze*0.43+start*0.45,finish-start);
            edge *= smoothstep(0.001,0.018+solid.w*0.051,start);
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
    float facet_phase = COLOR.r;
    float wear = COLOR.g;
    float bevel = smoothstep(0.77,0.98,COLOR.b);
    float scar = window(COLOR.b,0.54,0.72,0.023);
    float hopper = window(COLOR.b,0.10,0.43,0.034);
    float size = details_v.y;
    float offset = details_v.w;
    vec2 uv = UV*details_v.z*(0.37+0.21*min(size,0.88))+vec2(facet_phase*1.94,offset*2.65);
    vec4 field = texture(etch,uv);
    vec4 crust = texture(etch,uv*vec2(0.39,0.47)+vec2(0.2,facet_phase));
    vec4 fine = texture(etch,uv*2.27+offset);
    float lip = 1.0-smoothstep(0.0,0.17,details_v.x);
    lip *= (1.0-hopper)*(1.0-bevel);
    float ridge = (field.r-0.5)+0.47*(crust.r-0.5)+0.23*(fine.r-0.5);
    float trace = (field.g-0.5)+0.65*(crust.g-0.5);
    // Difference the height field in face coordinates. A pit exposes
    // two tiny walls that reflect opposite sides of the light tent.
    vec2 sample_step = max(vec2(0.0019),fwidth(uv)*0.43);
    vec2 walls = vec2(texture(etch,uv+vec2(sample_step.x,0.)).a,
        texture(etch,uv+vec2(0.,sample_step.y)).a)-field.a;
    walls *= 0.0025/max(sample_step,vec2(0.0025));
    float etching = (1.0-field.a)+0.43*(1.0-fine.a);
    float stain = smoothstep(0.36,0.79,0.92*crust.b+0.48*field.b-0.20);
    float pitting = smoothstep(0.15,0.82,etching)*(0.15+0.79*wear)*(0.23+0.74*stain);
    float fracture = (fine.b-0.5)*scar*0.37;
    float weather = smoothstep(0.35,0.91,0.57*field.b+0.53*crust.b+0.27*wear-0.11+0.18*etching);
    float grain = (fine.b-0.5)*(0.045+0.16*weather);
    float steps = (crust.g-0.51)*(0.72+0.56*offset);
    float tool = 0.49+0.41*offset+0.24*facet_phase;
    float bow = (0.016+0.048*wear)*(0.33+offset);
    vec2 warp = UV*bow + vec2(0.048*(crust.b-0.5),0.032*(field.b-0.5));
    warp.x += tool*((0.136+0.077*wear)*ridge+(0.046+0.038*wear)*trace);
    warp += walls*(0.078+0.327*wear)*(0.34+0.73*stain);
    warp.y += 0.028*steps;
    warp += vec2(grain+fracture,grain*0.63+fracture*0.54);
    warp += 0.052*lip*UV;
    vec3 n = normalize(NORMAL+(u*warp.x+v*warp.y)*(1.0-0.72*bevel));
    float halt = 0.0;
    float radial_level = 0.0;
    if (index_c>9.5) {
        vec3 delta = site-nucleus.xyz;
        vec3 arm = delta-up*dot(delta,up);
        float extent = length(arm)/max(nucleus.w,0.01);
        radial_level = extent;
        float mark = extent + 0.046*(field.b-0.5)+0.031*(facet_phase-0.5);
        mark += 0.068*sin(arm.x*2.7+arm.z*4.4+gold*3.1)+0.031*sin(arm.y*7.9);
        float waves = sin(34.0*mark+2.7*gold)+0.42*sin(73.0*mark);
        halt = smoothstep(0.27,1.41,waves)*smoothstep(0.22,0.54,mark);
        n = normalize(n+normalize(to_view*arm)*(0.076*waves-0.052*halt));
    }
    vec3 ray = reflect(-VIEW,n);
    vec3 local_ray = normalize(transpose(to_view)*ray);
    vec3 pos = to_view*site*inversesqrt(dot(to_view[0],to_view[0]))*0.51;
    vec3 sample_dir = normalize(ray+pos);
    float blur = 0.017+wear*0.037+weather*0.09+scar*0.061;
    vec3 stain_zone = vec3(0.0);
    float base_zone = 0.0;
    if (zoned && (index_c < 8.0 || index_c>9.5)) {
        float level = radial_level;
        if (index_c<8.0) {
            vec4 host = solids[int(index_c+0.5)];
            level = 0.5+0.43*dot(site-host.xyz,up)/host.w;
        }
        base_zone = growth_zones(level,crust.b,gold,vec3(0.94,1.35,0.76),vec3(-0.02,-0.13,-0.25),stain_zone);
        blur += 0.18*base_zone+0.088*max(stain_zone.x,0.0);
    }
    vec3 sky = tent(sample_dir,blur);
    float height = dot(site,up);
    float ground = smoothstep(0.18,0.81,-dot(local_ray,up)-0.25*height);
    vec3 stone = bed_tint*(0.52+1.07*crust.b+0.68*field.g);
    if (!free_crystal) sky = mix(sky,stone,0.74*ground);
    float contact = 1.0;
    sky = neighbours(local_ray,site,to_view,sky,blur,contact);
    float footing = smoothstep(-0.039,0.039+0.19*min(0.5,size),height);
    contact *= (free_crystal ? 1.0 : mix(0.25,1.0,footing))*COLOR.a;
    float fresnel = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),5.0);
    vec3 f0 = mix(vec3(0.843,0.501,0.112),vec3(0.974,0.743,0.267),
        clamp(gold*0.61+facet_phase*0.32+0.13*offset,0.0,1.0));
    vec3 patina = mix(vec3(0.48,0.26,0.089),vec3(0.171,0.116,0.085),weather);
    f0 = mix(f0,patina,weather*wear*0.82);
    if (zoned) {
        f0 = mix(f0,vec3(0.34,0.19,0.092),base_zone*0.87);
        f0 = min(f0*exp(-stain_zone),vec3(1.0));
    }
    if (peacock && (UV2.y>0.0 || irid_area>=0.9999)) {
        float depth = 0.29*field.b+0.55*crust.b+0.156*length(UV)+0.125*facet_phase+0.079*lip+0.089*offset-0.065;
        float edge = UV2.y-UV2.x+0.12*ridge+0.24*(crust.b-0.5);
        float film = irid_area>=0.9999 ? 1.0 : smoothstep(-0.08,0.08,edge);
        float angle = clamp(dot(n,VIEW),0.0,1.0);
        float t = clamp((depth-0.49)*2.03+0.12*(1.0-angle),0.0,1.0);
        vec3 metal = mix(vec3(0.75,0.34,0.134),vec3(0.372,0.129,0.221),smoothstep(0.1,0.42,t));
        metal = mix(metal,vec3(0.072,0.139,0.453),smoothstep(0.37,0.61,t));
        metal = mix(metal,vec3(0.067,0.367,0.354),smoothstep(0.63,0.92,t));
        vec3 fire = rainbow(UV2,UV*vec2(1.35,0.38),angle,field.rgb,offset,0.34);
        f0 = mix(f0,metal,film)+fire;
    }
    f0 = mix(f0,vec3(0.43,0.24,0.101),0.53*halt);
    vec3 reflectance = mix(f0,vec3(1.0),fresnel);
    float relief = clamp(0.99+0.49*trace+0.42*ridge+0.138*steps-0.62*pitting,0.19,1.47);
    vec3 radiance = reflectance*sky*contact*relief;
    NORMAL = n;
    ALBEDO = reflectance*contact*0.059;
    METALLIC = 1.0;
    ROUGHNESS = clamp(0.236+blur+0.103*weather+0.053*pitting-0.071*bevel,0.16,0.61);
    if (limonite) {
        vec4 deposit = oxide(site,max(height,0.0),size,scar,lip);
        ALBEDO = mix(ALBEDO,deposit.rgb*contact*relief,deposit.a);
        METALLIC = 1.0-deposit.a;
        ROUGHNESS = mix(ROUGHNESS,0.86,deposit.a);
        radiance *= 1.0-deposit.a;
    }
    if (anomaly>=0.0 && (nucleus.w>0.0 || abs(index_c-eclipse_id)<0.25)) {
        vec4 host = solids[int(eclipse_id)];
        vec3 incident = -normalize(transpose(to_view)*VIEW);
        // The sun is a disk. Project one coherent reflection across its
        // seed crystals and all blades, with the same phase at each seam.
        if (nucleus.w>0.0) host = vec4(nucleus.xyz,nucleus.w*0.68);
        vec3 entry = site-host.xyz;
        if (nucleus.w>0.0) entry -= incident*host.w;
        radiance = eclipse(radiance,entry,incident,host.w*3.0,host.w,
            vec3(0.0),f0,0.0,gold,anomaly);
    }
    if (grow_on>0.5) radiance += sprout_light(site,lip,VIEW*mat3(VIEW_MATRIX*MODEL_MATRIX));
    EMISSION = radiance;
}
