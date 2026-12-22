shader_type spatial;
render_mode cull_back, specular_disabled, diffuse_burley;

uniform highp sampler2D boundaries : filter_nearest, repeat_disable;
uniform sampler2D striae : filter_linear_mipmap, repeat_enable;
uniform sampler2D veils : filter_linear_mipmap, repeat_enable;
uniform sampler2D fractures : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 up;
uniform vec3 blue;
uniform vec3 transmitted;
uniform vec4 centers[10];
uniform vec4 axis_x[10];
uniform vec4 axis_y[10];
uniform vec4 axis_z[10];
uniform float phase;
uniform float unit_size = 1.0;
uniform bool on_bone = false;
uniform bool zoned;
uniform bool solar;

varying flat mat3 frame;
varying flat vec4 spin;
varying vec4 local;
varying vec3 site;
varying vec3 view_offset;
varying float contact;

#include "res://shaders/astra/common/optics.gdshaderinc"
#include "res://shaders/astra/common/zoned.gdshaderinc"
#include "res://shaders/astra/common/rainbow.gdshaderinc"
#include "res://shaders/astra/common/limonite.gdshaderinc"
#include "res://shaders/astra/azurite_hour.gdshaderinc"

void vertex() {
    spin = CUSTOM1;
    local = CUSTOM0;
    site = VERTEX;
    view_offset = mat3(MODELVIEW_MATRIX)*VERTEX;
    mat3 axes = mat3(rotate_by(spin,vec3(1,0,0)),rotate_by(spin,vec3(0,1,0)),rotate_by(spin,vec3(0,0,1)));
    frame = mat3(MODELVIEW_MATRIX)*axes*(1.0/length(MODELVIEW_MATRIX[0].xyz));
    float ao = 1.0;
    for (int i=0; i<10; i++) {
        vec4 c = centers[i];
        if (c.w<=0.0) break;
        if (abs(UV.x-float(i))<0.25) continue;
        vec3 p = site-c.xyz;
        vec4 a = axis_x[i], b = axis_y[i], d = axis_z[i];
        vec3 q = abs(vec3(dot(p,a.xyz),dot(p,b.xyz),dot(p,d.xyz)))-vec3(a.w,b.w,d.w);
        float dist = length(max(q,vec3(0.0)))+min(0.0,hi(q));
        ao = min(ao,smoothstep(-0.02*unit_size,0.058*unit_size+0.39*c.w,dist));
    }
    float foot = smoothstep(-0.059,0.24,dot(site,up)/unit_size);
    if (on_bone) {
        // A tooth can grow down into air below the level of the skull.
        // Measure the exposed edge from its own root in that case.
        float rise = 0.5+0.5*local.y/max(0.0001,abs(local.w));
        foot = max(foot,0.93*smoothstep(0.12,0.87,rise));
    }
    contact = (0.25+0.75*ao)*(0.43+0.57*foot);
}

// The saturated interior absorbs the whole ray after a short distance.
// Walk only to the first exit, including a bevel or a freshly cut face.
float chord(int row, vec3 point, vec3 dir, vec3 side, out vec3 exit_normal, out float lit) {
    vec4 measures = texelFetch(boundaries,ivec2(0,row),0);
    int end = int(measures.w+0.5);
    float t = 0.41;
    lit = 0.27*unit_size;
    exit_normal = dir;
    for (int i=1; i<=23; i++) {
        if (i>end) break;
        vec4 plane = texelFetch(boundaries,ivec2(i,row),0);
        float gap = plane.w-dot(point,plane.xyz);
        // The studio's upper rear light can enter the neighbouring
        // bevel even when the eye ray runs down the full, opaque stem.
        float sun = dot(plane.xyz,side);
        if (sun>0.01 && gap>0.00006*unit_size) lit = min(lit,gap/sun);
        float rate = dot(dir,plane.xyz);
        if (rate<=0.0001) continue;
        float len = gap/rate;
        if (len<t) {
            t = len;
            exit_normal = plane.xyz;
            if (t<=0.0007) break;
        }
    }
    return max(0.0,t);
}

// Return the light leaving the first surface. The interior has no
// alpha layers. Broad faces are opaque, the narrow path is blue glass.
vec3 polish(vec3 normal, vec3 eye, vec2 uv, vec2 fan, vec4 attr, out vec3 diffuse,
            out vec3 altered, out float rough) {
    vec3 n = transpose(frame)*normal;
    float height = abs(local.w);
    vec3 p = local.xyz;
    float strand = attr.r + 0.076*uv.x;
    vec2 chart = abs(n.y)>0.69 ? p.xz : vec2(p.x*n.z-p.z*n.x,p.y);
    vec2 q = chart*vec2(1.48,0.86)/unit_size+vec2(strand,phase);
    vec4 tex = texture(striae,q);
    float level = clamp(0.5+0.5*p.y/height,0.0,1.0);
    float slope = dot(normal,vec3(0.31,0.72,0.56));
    float cos_v = max(0.0,dot(normal,eye));
    float sky = 0.27+0.73*max(0.0,slope);
    float value = 0.49+0.93*attr.r;
    float rise = dot(site,up);
    float age = attr.g;
    vec3 reflected = reflect(-eye,normal);
    vec3 base = blue*value;
    rough = 0.172+0.13*age;
    altered = normal;
    if (local.w<0.0) {
        // Fine velvet on the rock. Omit the plane table, deep march
        // and face deposits for individual sub-millimetre terminations.
        float foot = mix(0.32,1.0,smoothstep(0.04,0.91,level));
        float ripple = smoothstep(0.52,0.81,tex.b+0.21*(tex.g-0.5));
        vec3 scatter = mix(base,transmitted,0.113*level*level+0.089*ripple);
        scatter *= foot*contact*(0.29+0.36*sky);
        vec3 glint = bank_light(reflected)*(0.014+0.046*pow(1.0-cos_v,4.0));
        float frost = 0.19*tex.r+0.17*(attr.g-0.5);
        rough += 0.041+0.18*ripple;
        if (solar) {
            scatter *= 0.46+0.28*sky+0.33*ripple;
            glint *= 0.21+0.92*ripple;
        }
        altered = normalize(normal+frame*vec3(tex.r-0.5,tex.b-0.5,tex.g-0.5)*frost*1.14);
        diffuse = scatter*0.49;
        return scatter*0.41+glint*foot*contact*(0.65+0.57*tex.r);
    }
    float bevel = 1.0-smoothstep(0.001,0.011+min(0.082,0.52*fwidth(uv.y)),1.0-uv.y);
    float scar = attr.b;
    float fissure = 0.0;
    float shelf = 0.0;
    vec3 etch = texture(veils,q.yx*1.72).rgb;
    float pits = max(0.0,1.0-tex.a);
    float furrow = (tex.r-0.5)+0.26*(tex.g-0.5);
    float wear = 0.29+age*0.97;
    vec3 bow = p/max(0.12*unit_size,height);
    vec3 lamella = texture(striae,q*vec2(2.4,0.34)+strand).rgb;
    float seam = smoothstep(0.58,0.82,lamella.g+0.18*(tex.r-0.5));
    float terrace = 0.5+0.5*sin(61.0*q.y+6.6*tex.g+phase);
    vec3 bump = frame*vec3(furrow*0.15+0.061*(etch.r-0.5),0.037*(tex.b-0.5),0.025*(etch.g-0.5));
    bump += frame*vec3((lamella.r-0.46)*0.20,terrace*0.018,seam*0.075);
    bump += (0.042*wear+0.10*bevel)*frame*bow;
    if (scar>0.5) {
        vec2 split = vec2(q.x+q.y*0.68,q.y-q.x*0.23);
        vec4 shards = texture(striae,split*3.2);
        float breakage = texture(fractures,split*1.07).g;
        fissure = 1.0-smoothstep(0.089,0.23,breakage+0.082*(tex.r-0.5));
        shelf = smoothstep(0.30,0.48,breakage+0.27*(shards.g-0.46));
        bump += frame*(shards.rgb-0.5)*vec3(0.38,0.39,0.21);
        bump += frame*vec3(shelf*0.11-fissure*0.19,shelf*0.13,0.12*fissure);
    }
    altered = normalize(normal+bump*wear);
    cos_v = clamp(dot(eye,altered),0.0,1.0);
    rough += pits*0.29+0.13*scar+0.11*seam;
    vec3 dir = transpose(frame)*refract(-eye,altered,0.568);
    vec3 back;
    vec3 incoming = transpose(frame)*vec3(-0.541,0.706,-0.457);
    float lit;
    float distance_in = chord(int(round(uv.x)),p,dir,incoming,back,lit);
    float path = min(distance_in,0.13);
    vec3 in_ray = p+dir*(path*0.53);
    vec2 inland = vec2(in_ray.x+in_ray.z*0.64,in_ray.y-in_ray.z*0.44)/unit_size;
    vec3 flecks = texture(veils,inland*1.66+vec2(phase,attr.r)).rgb;
    vec3 mineral = texture(striae,inland*vec2(1.61,0.52)+strand*3.47).rgb;
    float silky = 0.56*mineral.b+0.37*flecks.r+0.21*mineral.g;
    float mist = age*smoothstep(0.47,0.86,silky)+pits*0.49;
    float fluorescence = max(0.0,dot(frame*back,vec3(-0.69,0.4,-0.58)));
    // Two paths through the same absorbing body: backlit facets and
    // lateral entry through a bevel. A cloudy lamella shortens both.
    float density = (12.0+5.0*age+7.0*mist+9.0*mineral.g)/unit_size;
    float border = exp2(-distance_in*density);
    float edge_light = exp2(-lit*density);
    float light = 0.22+0.78*fluorescence;
    float grain = 0.74+0.33*mineral.g+0.4*(tex.g-0.46)+0.28*(flecks.g-0.4);
    vec3 color = base*(0.66+0.49*level)*(0.43+0.76*sky)*grain;
    color *= 0.84+0.27*lamella.b+0.14*seam+0.052*terrace;
    float depth = exp2(-min(distance_in,lit*1.35)*density*0.38);
    color *= 0.118+0.72*depth;
    // The last fraction of the ray catches the far cleavage. It moves
    // against the surface striations when the card turns.
    vec3 exit_p = (p+dir*distance_in)/unit_size;
    vec2 cleave = vec2(exit_p.x+0.62*exit_p.z,exit_p.y-0.39*exit_p.x);
    vec3 silk = texture(striae,cleave*vec2(2.7,0.82)+strand).rgb;
    float gleam = smoothstep(0.35,0.81,silk.g+0.38*(silk.r-0.5));
    color += transmitted*depth*(0.02+0.19*gleam)*(0.18+0.82*fluorescence);
    color += transmitted*(light*border*(0.45+0.62*tex.b)+0.012*mist);
    color += transmitted*edge_light*(0.04+level*level*0.32)*(0.36+0.93*mineral.g);
    color += vec3(0.012,0.021,0.055)*mist*mist;
    if (solar) color *= 0.34+0.24*grain+0.21*lamella.b;
    if (zoned) {
        vec3 dye = vec3(0.0);
        float milk = growth_zones(0.5+0.5*in_ray.y/height,mineral.b,attr.r,
            vec3(0.10,0.32,0.72),vec3(0.014,0.077,0.31),dye);
        color += dye*(0.26+0.39*tex.g)*(0.82+0.36*depth);
        color *= 1.0-0.29*milk;
    }
    if (scar>0.5) {
        color += transmitted*(0.021+0.091*shelf+0.039*tex.b);
        color += vec3(0.05,0.076,0.107)*(shelf+flecks.r)*tex.b;
        color *= 1.0-0.69*fissure;
        rough += 0.16*fissure-0.13*shelf;
    }
    if (blue_hour) {
        color += evening(site,frame*dir,distance_in,mineral);
    }
    float rust = 0.0;
    if (limonite) {
        rust = stain_crystal(site,rise,0.32,scar,bevel,sky,vec3(1),vec3(2.0),0.013,1.0,color);
        rough += 0.39*rust;
    }
    vec3 ray = normalize(reflect(-eye,altered)+view_offset*0.26);
    // Keep fine glints on the cleavage steps. Wide lamp reflections
    // roll off to cool blue instead of bleaching a whole tablet.
    float grazing = pow(1.0-cos_v,4.0);
    float fresnel = 0.026+0.33*grazing;
    vec3 glint = bank_light(ray)*fresnel;
    glint *= vec3(0.43,0.68,1.0)/(1.0+2.3*glint.g);
    glint *= 0.53+0.64*gleam+0.24*terrace;
    float bounce = smoothstep(0.29,0.51,ray.y+0.36*ray.x);
    glint += vec3(0.004,0.011,0.034)*bounce;
    glint += vec3(0.023,0.047,0.086)*grazing*(0.44+0.79*seam);
    float fleck = smoothstep(0.27,0.77,0.18*etch.r+0.64*tex.b+0.31*lamella.g);
    glint += vec3(0.067,0.119,0.21)*bevel*(0.09+0.92*bounce)*fleck;
    glint *= 0.33+0.71*fleck+0.47*seam+0.21*bevel;
    if (solar) glint *= 0.58;
    if (irid_area>0.0) {
        float strength = mix(0.52,0.191,smoothstep(0.093,0.63,irid_area));
        glint += vec3(0.77,0.93,0.94)*rainbow(fan,q,cos_v,tex.rgb,attr.r,strength);
    }
    glint *= 1.0-0.76*rust;
    color *= contact;
    diffuse = color*0.44;
    return color*0.44+glint*(0.13+0.87*contact);
}

void fragment() {
    vec3 body;
    vec3 tip;
    float rough;
    EMISSION = polish(NORMAL,VIEW,UV,UV2,COLOR,body,tip,rough);
    NORMAL = tip;
    ALBEDO = body;
    SPECULAR = 0.142;
    ROUGHNESS = clamp(rough,0.09,0.84);
    AO = contact;
}
