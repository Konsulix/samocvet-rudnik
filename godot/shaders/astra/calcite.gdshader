shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, blend_mix;

uniform sampler2D bed_profile : repeat_disable, filter_linear;
uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform sampler2D terraces : repeat_enable, filter_linear_mipmap;
uniform sampler2D ore_bands : repeat_disable, filter_linear;
uniform vec3 ore_low;
uniform vec3 ore_span = vec3(1.0);
uniform int ore_kind;
uniform float vug_height;
#include "res://shaders/astra/skull_volume.gdshaderinc"
uniform bool floating = false;
uniform float calcite_density;
uniform vec3 water;
uniform vec3 rim_tint;
uniform vec4 ink_pattern;
uniform mat3 plume;
uniform float axis_height;
uniform vec3 focus;
uniform int deposit;
uniform int group;
uniform sampler2D growth : repeat_enable, filter_linear_mipmap;
uniform float flank;
#include "res://shaders/astra/common/phantom.gdshaderinc"
#include "res://shaders/astra/common/rainbow.gdshaderinc"
#include "res://shaders/astra/common/zoned.gdshaderinc"
#include "res://shaders/astra/common/dendrite.gdshaderinc"
#include "res://shaders/astra/common/iris_veil.gdshaderinc"

varying vec3 site;
varying vec4 cell;
varying flat vec4 spin;
varying flat mat3 frame;
varying float contact;

#include "res://shaders/astra/common/optics.gdshaderinc"
#include "res://shaders/astra/calcite_hull.gdshaderinc"
#include "res://shaders/astra/calcite_lode.gdshaderinc"
#include "res://shaders/astra/calcite_ray.gdshaderinc"
#include "res://shaders/astra/calcite_strata.gdshaderinc"
#include "res://shaders/astra/common/enhydro.gdshaderinc"
#define ECLIPSE_MOTION 1.0
#include "res://shaders/astra/common/eclipse.gdshaderinc"
#include "res://shaders/astra/common/limonite.gdshaderinc"

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m*rotate_by(CUSTOM1,vec3(1,0,0))),
                 normalize(m*rotate_by(CUSTOM1,vec3(0,1,0))),
                 normalize(m*rotate_by(CUSTOM1,vec3(0,0,1))));
    site = VERTEX;
    cell = CUSTOM0;
    spin = CUSTOM1;
    int owner = int(round(UV.x));
    contact = proximity(site,owner);
    if (group==6) {
        // Frame bars overlap at the corners. The end of one lies exactly
        // on the long face of its neighbour. Inset the raster surface
        // about each bar's own centre. The distant ends retreat more than
        // the sides. Keep the original site and cell for both optical rays.
        VERTEX = mix(site,cores[owner].xyz,0.0025);
    }
}

// Depth and colour of one mode. Stop at a rock contact or allow one
// internal reflection, then integrate the buried growth along the chord.
#include "res://shaders/astra/common/planet.gdshaderinc"

vec4 trace_mode(vec3 v,vec3 n,vec3 metric,int owner,vec3 surface,
                float radius,mat3 a,mat3 b,mat3 c,float pixel,inout float disc) {
    vec3 wave = entering(-v,n,metric);
    vec3 d = normalize(wave*metric);
    vec3 p = cell.xyz*0.99992;
    float salt = surface.x;
    float wear = surface.y;
    vec4 liquid = vec4(0);
    float gain = 1.0;
    float gas = 0.0;
    float wet_depth = 0.0;
    if (owner==0 && cavity.w>0.0) {
        // Each mode sees its own displaced image of the same pocket.
        vec3 incoming = d;
        liquid = fluid(p,-incoming,salt,rim_tint,d,gain,wet_depth,gas);
        if (liquid.a>0.0 && rock_hit(site,rotate_by(spin,incoming),wet_depth*radius,false).x>=wet_depth*radius) {
            vec3 k = d/metric;
            wave = k*inversesqrt(dot(k,d));
        } else {
            d = incoming;
            liquid = vec4(0);
        }
    }
    vec4 far = escape(p,d,owner,a,b,c);
    vec3 step_root = rotate_by(spin,d);
    float rock = rock_hit(site,step_root,far.w*radius,false).x/radius;
    bool buried = rock<far.w;
    float depth = min(rock,far.w);
    vec3 first = p+d*depth;
    vec3 last = first;
    vec3 normal_v = far.xyz;
    vec3 last_dir = d;
    float tir = 0.0;
    float bounce = 0.0;
    float back = 0.0;
    vec3 exit_dir = into_air(wave,normal_v,tir);
    if (!buried && tir>0.5) {
        bounce = 1.0;
        wave = reflected_wave(wave,normal_v,metric);
        last_dir = normalize(wave*metric);
        vec4 second = escape(first-normal_v*0.00027,last_dir,owner,a,b,c);
        vec3 start = site+step_root*(radius*depth);
        float ground = rock_hit(start,rotate_by(spin,last_dir),second.w*radius,false).x/radius;
        buried = ground<second.w;
        back = min(ground,second.w);
        last = first+last_dir*back;
        normal_v = second.xyz;
        exit_dir = into_air(wave,normal_v,tir);
    }
    vec3 probe = site+rotate_by(spin,last-p)*radius;
    vec4 through = vec4(0);
    if (buried) {
        through = vec4(underfoot(probe,vec2(0)),1.0);
    } else if (tir<0.5) {
        vec3 outgoing = rotate_by(spin,exit_dir);
        through = scene_ray(probe,outgoing,owner);
        if (owner==0 && bone_origin.w>0.0) through = exit_bone(probe,outgoing,through);
    }
    vec3 mid = p+0.5*d*depth;
    vec3 cloud = textureLod(veils,(mid.xy+mid.z*vec2(0.61,-0.39))*0.278+salt,1.28).rgb;
    vec3 dust = textureLod(veils,(first.zy+first.x*vec2(-0.49,0.28))*0.41-salt,0.81).rgb;
    vec3 near = mix(p,mid,0.63);
    vec3 silk = textureLod(veils,(near.xy+near.z*vec2(-0.31,0.82))*0.341+wear,0.54).rgb;
    float mottling = 0.47*cloud.r+0.32*silk.r+0.21*dust.g;
    vec3 offset = vec3(salt-0.5,0.9*ink_pattern.x,0.6*ink_pattern.w)*0.25;
    float r = 0.53+0.19*salt+0.16*(cloud.r-0.5)*wear;
    vec2 kernel = layers(p-offset,d,a,b,c,r);
    vec2 shell = layers(p-offset,d,a,b,c,r+0.023+0.061*silk.r);
    float inner = segment(kernel,depth);
    if (bounce>0.0) inner += 0.73*segment(layers(first-offset,last_dir,a,b,c,r),back);
    float total = depth+0.73*back;
    float base = floating ? 0.0 : 1.0-smoothstep(-0.22,0.83,(site.y-dot(site.xz,vec2(shelf.z,-shelf.w)))/radius);
    float depth_scale = (radius*1.78+0.224)*calcite_density*(0.62+0.54*salt)*(0.56+0.91*mottling);
    float length_v = total*depth_scale;
    float shadow = smoothstep(0.0,0.35,total);
    float core_length = inner*depth_scale;
    float margin = max(0.0,length_v-core_length);
    vec3 absorption = -log2(water);
    float shift = 0.0;
    if (anomaly>=0.0) absorption = eclipse_density(v,d,absorption,shift);
    float milk = 0.0;
    if (deposit==3) {
        float level = 0.5+0.5*mid.y/cell.w;
        milk = growth_zones(level,cloud.r,salt,0.41*absorption+vec3(0.17),0.28*absorption,absorption);
    }
    vec3 optical_depth = absorption*core_length-log2(rim_tint)*margin;
    vec3 filter_v = exp2(-optical_depth);
    vec3 tint = mix(rim_tint,water,clamp(inner/max(0.001,total),0.0,1.0));
    vec3 look = frame*exit_dir;
    vec3 face = frame*normal_v;
    vec3 mirror = frame*reflect(last_dir,normal_v);
    float key = clamp(0.48+0.31*face.y-0.19*face.x+0.27*mirror.y+0.18*(frame*mid).y
                      +0.21*(cloud.g-0.5),0.015,1.0);
    float sky = clamp(0.43+0.41*look.y-0.29*look.x+0.13*face.y,0.0,1.0);
    float clear = smoothstep(0.39,0.72,lo(water));
    float strength = (0.011+0.72*sky*sky)*(0.30+0.70*bounce);
    strength *= 1.0-clear*(0.62-0.31*cloud.g);
    vec3 outside = mix(vec3(0.018,0.021,0.038),mix(vec3(0.99,0.94,0.87),vec3(0.66,0.83,0.96),clear),strength);
    vec3 catch_v = bank_light(normalize(mirror+frame*last*0.31));
    outside += catch_v*(0.028+0.083*bounce)+vec3(0.034,0.041,0.048)*tir;
    vec3 scene = mix(outside,through.rgb,through.a);
    float deposition = 1.0-exp2(-length_v*1.29);
    float scatter = (0.041+0.405*key*key+0.040*dust.g)*(1.0-0.46*through.a);
    scatter *= 1.0-0.72*clear;
    vec3 body = scene*filter_v+deposition*tint*scatter*(0.64+0.52*filter_v);
    vec3 glint = mix(vec3(1.0,0.946,0.89),tint,0.37);
    float fog = smoothstep(0.67,1.07,0.53*cloud.r+0.47*silk.r+0.36*wear+0.4*base);
    fog = 1.0-exp2(-length_v*(0.034*wear+0.36*base*wear+fog*(0.12+0.75*wear)));
    float alpha = 0.18+(0.31-0.25*clear)*deposition+0.24*bounce+0.36*fog;
    alpha = mix(alpha,1.0,through.a);
    float fringe = max(0.0,segment(shell,depth)-segment(kernel,depth));
    float ledge = smoothstep(0.35,0.76,cloud.g+0.15*dust.g);
    body += glint*min(0.45,fringe)*(0.023+0.23*ledge)*(0.4+0.6*wear);
    body += glint*(dust.b*0.145+silk.b*0.061)*shadow*(0.12+wear);
    if ((deposit==1 || deposit==4 || deposit==5) && (owner==0 || radius>0.18)) {
        // A fixed earlier rhombohedron, independent of the exit face.
        // For nails the first triplet alone is an unbounded prism.
        mat3 old = group==3 ? b : a;
        float size = 0.54+0.19*salt;
        vec2 span = slab(p-offset,d,old,size);
        vec4 front = relic(p,d,offset,span.x,depth,old,size,optical_depth/total);
        vec4 rear = relic(p,d,offset,span.y,depth,old,size,optical_depth/total);
        vec4 layer = phantom_pair(front,rear,span.y-span.x);
        float mask = layer.a*(owner==0 ? 0.83 : 0.53);
        body = mix(body,layer.rgb+0.23*body,mask);
        alpha = mix(alpha,1.0,mask);
    } else if (owner==0 && (deposit==2 || deposit==6)) {
        // The same fixed inclusion, sampled along each mode's own first
        // segment. The six cleavage planes, bevels, cuts and bed limit depth.
        vec3 start = (p-focus)*plume+vec3(0,0.53*axis_height,0);
        vec3 ray = d*plume;
        vec3 across = vec3(1,0,0);
        vec4 layer;
        if (deposit==2) {
            layer = dendrite(start,ray,depth,across,axis_height,pixel);
        } else {
            float lod = clamp(log2(pixel*194.0),0.4,4.6);
            layer = iris_veil(veils,growth,axis_height,vec3(1.0,0.92,0.76),0.85,
                              start,ray,depth,across,salt,true,lod);
        }
        vec3 transmission = exp2(-optical_depth*(depth*0.5/total));
        body = mix(body,layer.rgb*transmission,layer.a);
        fog *= 1.0-0.8*layer.a;
        alpha = mix(alpha,1.0,layer.a);
    } else if (deposit==3) {
        vec3 start = (site-cores[0].xyz)/cores[0].w;
        float snow = white_band(start,step_root,depth*radius/cores[0].w,cloud.r);
        snow = mix(snow,1.0,0.51*milk);
        vec3 chalk = mix(vec3(0.92,0.942,1.0),rim_tint,0.16)*(0.21+0.43*key+0.29*dust.g);
        body = mix(body,0.22*body+chalk,snow*0.84);
        alpha = mix(alpha,1.0,snow);
    }
    if (owner==0 && liquid.a>0.0) {
        vec3 wet_filter = exp2(-optical_depth*wet_depth/max(0.001,total));
        body = mix(body,body*gain*0.52+(liquid.rgb+gas*glint)*wet_filter,liquid.a);
        alpha = mix(alpha,1.0,liquid.a);
    } else if (owner==0 && anomaly>=0.0) {
        body = eclipse(body,p,d,depth,1.0,optical_depth,tint,fog,shift,salt);
    }
    if (limonite) {
        float rise = site.y-(textureLod(bed_profile,0.5+site.xz/shelf.xy,0.0).r*255.0-106.0)/84.0;
        float cover = stain_crystal(site,rise,radius,wear*surface.b,surface.b,key,tint,
                                    absorption,min(depth,0.095),fog,body);
        alpha = mix(alpha,1.0,cover);
    }
    body += fissure(p,d,depth,salt,wear,glint);
    if (group==4) {
        if (owner==0 && (deposit==0 || deposit==4 || deposit==5)) {
            vec4 leaf = cleavage(p,d,depth,a,salt,wear);
            body = mix(body,leaf.rgb,leaf.a);
            alpha = mix(alpha,1.0,leaf.a);
        }
        float stairs = 0.063+0.21*smoothstep(0.43,0.76,cloud.r+0.18*silk.g);
        body += glint*min(0.49,fringe)*stairs;
        body += fissure(p.zyx,d.zyx,depth,0.9*salt+0.19,wear+0.22,glint)*0.92;
    }
    body = mix(body,glint*(0.13+0.29*key+0.07*silk.g)*(1.0-0.49*through.a),0.78*fog);
    if (planet_id>0 && owner==planet_host) {
        float mask_planet = planet_trace(body,site,rotate_by(spin,d),rotate_by(spin,-v),depth*radius,optical_depth);
        disc = max(disc,mask_planet);
        alpha = mix(alpha,1.0,mask_planet);
    }
    return vec4(body,alpha);
}

void fragment() {
    mat3 inv = transpose(frame);
    vec3 n = normalize(inv*NORMAL);
    vec3 v = normalize(inv*VIEW);
    int owner = int(round(UV.x));
    float wear = COLOR.g;
    vec3 tangent = normalize(cross(n,abs(n.y)>0.98 ? vec3(1,0,0) : vec3(0,1,0)));
    vec3 vertical = cross(n,tangent);
    vec2 xy = vec2(dot(cell.xyz,tangent),dot(cell.xyz,vertical));
    vec2 shift = vec2(COLOR.a,COLOR.r);
    vec3 pits = texture(terraces,xy*vec2(0.33,0.22)+shift).rgb;
    vec3 frost = texture(terraces,xy*vec2(0.104,0.088)+shift.yx-0.24).rgb;
    float scar = 1.0-smoothstep(0.02,0.077,abs(COLOR.b-0.37));
    float chalk = smoothstep(0.48,0.98,pits.b+frost.b*0.47+wear*0.32+scar*0.26);
    vec2 bend = xy*(COLOR.a-0.48)*(0.012+0.051*wear);
    bend += (frost.rg-0.50196)*(0.027+0.131*wear*wear);
    bend += (pits.rg-0.50196)*(0.022+0.142*wear*wear+0.31*chalk+0.119*scar);
    n = normalize(n+(tangent*bend.x+vertical*bend.y)*smoothstep(0.08,0.31,dot(n,v)));
    mat3 a = primary(owner);
    mat3 b = triplet(axes[3*owner+1].xyz);
    mat3 c = triplet(axes[3*owner+2].xyz);
    // M = diag(1/ne²,1/no²,1/ne²), local Y along the optic axis.
    float pixel = max(length(dFdx(cell.xyz)),length(dFdy(cell.xyz)));
    float disc = 0.0;
    vec4 glass = trace_mode(v,n,vec3(0.36378),owner,COLOR.rgb,UV.y,a,b,c,pixel,disc);
    if (owner==0 || UV.y>0.231) {
        vec4 second = trace_mode(v,n,vec3(0.45286,0.36378,0.45286),owner,COLOR.rgb,UV.y,a,b,c,pixel,disc);
        glass = mix(glass,second,0.445);
    }
    vec3 r = frame*reflect(-v,n);
    vec3 at = studio_normal(site-vec3(0,0.49,0));
    vec3 bank = bank_light(normalize(r+0.59*at));
    float grazing = pow(1.0-clamp(dot(v,n),0.0,1.0),5.0);
    float ridge = smoothstep(0.74,0.9,COLOR.b);
    vec3 spec = bank*(0.047+0.14*grazing);
    if (group==4) spec *= 0.68;
    spec *= max(0.06,1.0-0.67*chalk-0.31*wear-0.23*scar);
    spec += vec3(0.62,0.74,0.88)*(0.17*grazing+ridge*(0.051+0.21*max(0.0,r.y)));
    spec += vec3(0.49,0.58,0.67)*(0.13*chalk+0.081*scar+0.17*length(bend))*(0.81+0.49*r.y);
    if (irid_area>0.0) {
        vec3 film = rainbow(UV2,xy,dot(n,v),frost,COLOR.r,0.84);
        spec += mix(film,vec3(hi(film)),0.13);
    }
    // Keep the reflection, but roll off the white studio light over the disc.
    if (disc>0.0) spec /= 1.0+9.0*disc*hi(spec);
    float h = floating ? 0.0 : textureLod(bed_profile,0.5+site.xz/shelf.xy,0.0).r;
    float height = floating ? 1.0 : site.y-(h*255.0-106.0)/84.0;
    float shade = (0.39+0.61*contact)*(0.34+0.66*smoothstep(-0.015,0.17,height));
    float alpha = clamp(glass.a+0.58*hi(spec)+0.4*grazing+0.31*chalk,0.16,1.0);
    if (ore_kind!=0) {
        // Suppress the straight-through copy of the ore in the
        // underlay. Fade outside its support to leave the sky intact.
        vec3 dir = rotate_by(spin,-v);
        vec3 delta = site-ore_low-0.5*ore_span;
        float distance = -dot(delta,dir);
        float radius = length((delta+dir*distance)/ore_span);
        float gate = smoothstep(0.0,0.18,distance)*(1.0-smoothstep(0.43,0.92,radius));
        alpha = mix(alpha,0.994,gate*0.94);
    }
    ALPHA = alpha;
    ALBEDO = (glass.rgb*shade+spec*(0.63+0.37*shade))/(0.14+0.86*alpha);
}
