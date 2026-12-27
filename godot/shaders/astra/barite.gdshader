shader_type spatial;
render_mode unshaded, cull_back;

uniform highp sampler2D shape_map : filter_nearest, repeat_disable;
uniform sampler2D satin : filter_linear_mipmap, repeat_enable;
uniform sampler2D seams : filter_linear_mipmap, repeat_enable;
uniform vec3 dye;
uniform vec3 other_dye;
uniform float phase;
uniform sampler2D scan : filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_map : filter_linear_mipmap, repeat_disable;
uniform vec2 rock_span = vec2(0.0);
uniform vec3 fresh;
uniform vec3 crust;
uniform float shift;
uniform int nearby;
uniform vec4 pivots[48];
uniform vec4 spins[48];
uniform vec4 bounds[48];
uniform vec4 profiles[48];
uniform bool loom = false;
uniform vec4 folds[3];
uniform vec4 knots[24];

varying flat vec3 radii;
varying flat vec4 cuts;
varying flat vec4 profile;
varying flat vec4 spin;
varying flat ivec3 neighbours;
varying flat mat3 pose;
varying flat vec4 scar0;
varying flat vec4 scar1;
varying flat vec4 scar2;
varying vec3 site;
varying vec4 cell;

#include "res://shaders/astra/barite_ray.gdshaderinc"
#include "res://shaders/astra/barite_contact.gdshaderinc"

const float INDEX = 1.64;
const vec3 PEARL = vec3(0.94,0.96,1.0);

void vertex() {
    int id = int(round(CUSTOM0.w));
    radii = texelFetch(shape_map,ivec2(0,id),0).xyz;
    cuts = texelFetch(shape_map,ivec2(1,id),0);
    profile = texelFetch(shape_map,ivec2(2,id),0);
    neighbours = ivec3(texelFetch(shape_map,ivec2(3,id),0).xyz);
    scar0 = texelFetch(shape_map,ivec2(5,id),0);
    scar1 = texelFetch(shape_map,ivec2(6,id),0);
    scar2 = texelFetch(shape_map,ivec2(7,id),0);
    spin = CUSTOM1;
    site = VERTEX;
    cell = CUSTOM0;
    mat3 m = mat3(MODELVIEW_MATRIX);
    pose = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
}

// Warm high bank, long cool window on the right, and their flags.
// The direction includes the finite distance to the lamp. This lets
// the edge of a reflected bank travel across a wide basal face.
float panel(vec3 r, vec3 axis, vec3 across, vec2 span, float blur) {
    vec2 w = abs(vec2(dot(r,across),dot(r,cross(axis,across))));
    vec2 k = 1.0-smoothstep(0.39*span,span+blur,w);
    float pane = k.x*k.y;
    return pane*(0.62+0.38*pane)*smoothstep(0.38,0.82,dot(r,axis));
}

vec3 room(vec3 r, float rough) {
    float warm = panel(r,vec3(-0.65,0.54,0.535),vec3(0.635,0,0.772),vec2(0.036,0.316),0.036+rough);
    float cold = panel(r,vec3(0.86,0.19,0.474),vec3(0.484,0,-0.875),vec2(0.024,0.43),0.025+rough);
    float high = panel(r,vec3(0.14,0.93,-0.34),vec3(0.921,0,0.386),vec2(0.56,0.095),0.052+rough);
    float rim = panel(r,vec3(-0.42,-0.24,-0.875),vec3(-0.90,0,0.434),vec2(0.062,0.42),0.058+rough);
    float silk = smoothstep(-0.13,0.92,r.y-0.18*r.x);
    float flags = 1.0-0.71*smoothstep(0.10,0.42,-r.y);
    vec3 fill = vec3(0.76,0.88,1.0)*(0.033+0.86*silk)*flags;
    return fill+(vec3(1,0.87,0.72)*(warm*6.6+rim*3.4)
              +vec3(0.69,0.90,1.0)*(cold*7.2+high*4.9))*(1.0-rough);
}

vec3 in_view(vec3 v) {
    return pose*spin_by(spin,v);
}

#include "res://shaders/astra/barite_quill.gdshaderinc"
#include "res://shaders/astra/barite_zones.gdshaderinc"

float margin(vec2 uv) {
    vec4 shoulder = cuts-uv.x*profile.x*CAP_X-uv.y*profile.y*CAP_Y;
    vec2 gap = radii.xy-abs(uv);
    return min(small4(shoulder),min(gap.x,gap.y));
}

// An older lamina cuts the refracted chord. Its patches move at their
// own depth, most visibly through the edge of a thick crystal.
vec3 silk(vec3 p, vec3 d, vec3 plane, float level, float len, float seed, float lod, vec3 colorant) {
    float divisor = dot(plane,d);
    if (abs(divisor)<0.0001) return vec3(0.0);
    float t = (level-dot(plane,p))/divisor;
    if (t<=0.0 || t>=len) return vec3(0.0);
    vec3 impact = p+d*t;
    vec2 coord = impact.xy+impact.z*vec2(0.25,1.12);
    vec4 veins = textureLod(satin,coord*1.12+vec2(seed,-seed),lod);
    vec4 fleck = textureLod(satin,coord*0.52-0.79*seed,lod+0.15);
    float sheet = smoothstep(0.49,0.82,0.74*veins.b+0.58*fleck.b-0.17);
    float airy = sheet*(veins.a*0.56+0.19*fleck.a+0.065);
    float reach = smoothstep(0.0,0.028,min(t,len-t));
    vec3 lit = in_view(reflect(normalize(d),normalize(plane)));
    float gleam = 0.18+0.79*smoothstep(-0.15,0.86,lit.y-0.35*lit.x);
    vec2 inclusion = coord*vec2(0.495,0.433)+vec2(seed,phase+0.71*seed);
    float fog = textureLod(seams,inclusion,lod).r;
    float sheen = pow(max(0.0,dot(lit,vec3(-0.42,0.46,0.78))),6.0);
    vec3 split = mix(vec3(0.71,0.87,1.0),vec3(1.0,0.88,0.59),veins.b);
    vec3 fissure = split*fog*(0.28+0.59*fleck.b)*(0.27+1.03*gleam+2.25*sheen);
    return exp2(-colorant*t)*(airy*PEARL*gleam+fissure)*reach;
}

void fragment() {
    int id = int(round(cell.w));
    vec3 p = cell.xyz;
    vec3 view = spin_by(undo(spin),transpose(pose)*VIEW);
    vec3 flat_n = normalize(spin_by(undo(spin),transpose(pose)*NORMAL));
    float pixel = max(length(dFdx(p)),length(dFdy(p)));
    float lod = clamp(log2(pixel*437.0),0.0,5.25);
    float seed = COLOR.r;
    float haze = COLOR.g;
    float wear = COLOR.b;
    float broken = 1.0-step(0.35,abs(UV.x-2.0));
    float lip = step(2.5,UV.x);
    float bevel = step(0.5,UV.x);
    vec2 tex = p.xy+p.z*vec2(0.77,-0.59);
    if (abs(flat_n.z)<0.37) {
        tex = abs(flat_n.y)>0.88 ? p.xz : vec2(p.z,p.y+0.36*p.x);
    }
    vec4 skin = textureLod(satin,tex*0.68+vec2(seed,phase),lod);
    vec4 wav = textureLod(satin,tex*0.214-seed,lod*0.38);
    vec2 ripple = (skin.rg-0.5)*(0.038+0.16*wear+0.37*broken)+(wav.rg-0.5)*0.061;
    ripple += p.xy/radii.xy*(0.007+0.033*wear)*(seed-0.45);
    vec3 n = normalize(flat_n+vec3(ripple,0.54*ripple.x));
    vec3 d = refract(-view,n,1.0/INDEX);
    vec4 bend = vec4(0.0);
    if (loom && id<3) bend = folds[id];
    vec4 hit = exit_table(p,d,bend);
    vec3 back = p+hit.w*d;
    vec3 reflection = reflect(d,hit.xyz);
    vec3 final_d = d;
    vec3 exit_n = hit.xyz;
    vec3 end = back;
    float distance_in = hit.w;
    float turn = 0.0;
    if (dot(d,hit.xyz)<0.793) {
        turn = 1.0;
        vec4 again = exit_table(back-0.00006*hit.xyz,reflection,bend);
        distance_in += again.w;
        exit_n = again.xyz;
        end += again.w*reflection;
        final_d = reflection;
    }
    vec3 outside = refract(final_d,-exit_n,INDEX);
    bool trapped = dot(outside,outside)<0.001;
    if (trapped) outside = reflect(final_d,exit_n);

    vec3 exit_site = site + spin_by(spin,end-p);
    float contact = 0.0;
    vec4 behind = vec4(0.0);
    bool young = abs(UV.y-2.0)<0.25;
    float polarity = 1.0-2.0*COLOR.a;
    vec3 colorant = mix(dye,other_dye,COLOR.a);
    if (UV.y>3.5) colorant = mix(dye,vec3(0.74,0.66,0.39),0.36);
    if (!young) behind = through(exit_site,spin_by(spin,outside),polarity,contact);
    vec3 sky = normalize(in_view(outside)+0.34*pose*exit_site);
    vec3 inward = normalize(in_view(reflection)+0.32*pose*site);
    vec3 wall = in_view(hit.xyz);
    float light = clamp(0.49+0.32*wall.y-0.21*wall.x+0.22*sky.y,0.04,1.0);
    vec3 incidence = normalize(in_view(reflect(-view,n))+0.56*pose*site);

    vec3 mid = p+0.53*hit.w*d;
    vec3 front = p;
    if (bend.y>0.0) {
        float remain;
        mid.xz -= fold_frame(mid.y,0.0,bend,remain).xy;
        back.xz -= fold_frame(back.y,0.0,bend,remain).xy;
        front.xz -= fold_frame(p.y,0.0,bend,remain).xy;
    }
    vec4 cloud = textureLod(satin,(mid.xy+mid.z*vec2(-0.52,0.97))*0.54+seed,lod+0.3);
    vec4 veil = textureLod(satin,vec2(back.x+0.52*back.z,back.y-0.32*back.z)*0.92-seed,lod+0.6);
    float layer = mid.y/radii.y;
    float frost = smoothstep(0.49,0.91,cloud.b+0.31*(veil.b-0.47));
    float foot = 1.0-smoothstep(-1.0,-0.24,layer+0.29*(cloud.b-0.5));
    float path = min(3.0,distance_in)*(0.91+0.54*seed+0.32*(cloud.b-0.52));
    float zone = margin(mid.xy)/radii.x+0.061*(cloud.b-0.48);
    float layer_step = smoothstep(0.01,0.12,zone)*(1.0-smoothstep(0.18,0.39,zone));
    float scale = young ? 6.10 : (UV.y>0.5 ? 2.13 : 1.0);
    if (UV.y>2.5) scale = 1.83;
    vec3 absorption = colorant*(1.19+0.35*frost+0.43*foot+0.65*layer_step)*scale;
    vec2 strata_length = strata(p,d,hit.w,back,reflection,distance_in-hit.w,seed,cloud,veil);
    float fraction = min(1.0,(strata_length.x+strata_length.y)/max(0.001,distance_in));
    float ore = strata_length.x+1.23*strata_length.y;
    vec3 density = absorption*path;
    if (layer_kind==1) {
        float stain = ore*(0.78+0.74*cloud.b+0.43*veil.a);
        density = density*(1.0-0.83*fraction)+vec3(0.83,6.51,15.2)*stain;
    }
    vec3 pass = exp2(-density);
    float flash = (0.25+0.75*light)*pow(max(0.0,1.0-abs(hit.z)),2.0);
    float bank = clamp(0.52+0.41*sky.y-0.19*sky.x+0.22*wall.y-0.16*wall.x,0.0,1.0);
    vec3 incoming = PEARL*(0.012+0.41*pow(bank,3.0)+0.029*veil.b+0.25*flash);
    incoming += room(sky,0.053)*(0.13+0.12*turn);
    incoming += room(inward,0.029)*(0.054+0.15*turn);
    if (trapped) incoming *= 0.21+0.71*light;
    vec3 body = pass*mix(incoming,behind.rgb,behind.a);
    float scattering = 1.0-exp2(-path*(0.025+0.23*haze+0.64*foot+frost*(0.028+0.93*haze)));
    vec3 milk = PEARL*(0.051+0.22*light+0.094*cloud.b+0.17*frost);
    body = mix(body,milk*mix(vec3(1.0),sqrt(pass),0.78),scattering*0.92);
    body += sqrt(pass)*(0.005+0.031*turn+0.096*flash);
    // Faint cream and dove-blue light in the almost colourless variety.
    if (big3(colorant)<1.02) {
        float warmth = smoothstep(0.19,0.85,0.60*cloud.b+0.26*light+0.29*seed);
        vec3 shell = mix(vec3(0.78,0.96,1.18),vec3(1.16,1.03,0.846),warmth);
        body *= shell;
        body += shell*scattering*(0.038+0.061*veil.a);
    }
    float inset = (radii.z-profile.z)*profile.w;
    float rear = abs(margin(back.xy)-inset);
    float ridge = exp2(-rear/(0.0018+0.67*pixel));
    float seam = exp2(-abs(rear-0.028*radii.x)/(0.00083+pixel*0.38));
    body += sqrt(pass)*PEARL*(0.21+0.53*light)*(0.43*ridge+0.13*seam)*(0.16+1.00*veil.b);
    float clear_path = hit.w;
    bool feather = id==0 && abs(plume.x)>0.5;
    if (feather) {
        float wind = TIME*1.48+6.283185*phase;
        float shadow;
        if (turn>0.0) {
            vec4 folded = quill_ray(back,reflection,distance_in-hit.w,pixel,wind,hit.w,clear_path,shadow);
            body = mix(body,folded.rgb,folded.a*0.84);
        }
        vec4 vane_color = quill_ray(p,d,hit.w,pixel,wind,0.0,clear_path,shadow);
        body *= 1.0-0.63*shadow;
        float fog = clamp(clear_path*(0.12+0.19*frost+0.21*foot),0.0,0.23);
        vec3 immersed = mix(vane_color.rgb,milk*sqrt(pass),fog);
        body = mix(body,immersed,vane_color.a);
    }
    if (!young) {
        // In the braid the laminae follow the crystal through each bend.
        vec3 along = bend.y>0.0 ? (back-front)/hit.w : d;
        vec3 basal = vec3((seed-0.49)*0.43,(phase-0.52)*0.195,1.0);
        float damage = 0.14+0.47*wear+0.86*haze;
        vec3 depths = silk(front,along,basal,(seed-0.52)*radii.z,clear_path,seed,lod,colorant);
        vec3 crossing = silk(front,along,vec3(0.05,0.78,1.0),(phase-0.47)*radii.y,
            clear_path,phase+seed,lod+0.5,colorant);
        body += depths*damage+crossing*haze;
        if (bend.y>0.0) {
            float joint = (mid.y-bend.x)/bend.y;
            float offset = abs(joint-clamp(round(joint),0.0,bend.z));
            float stress = exp2(-offset*(12.0+15.0*cloud.a));
            vec2 seam_uv = vec2(mid.y*0.34+seed,mid.x*1.33+phase);
            vec4 row = textureLod(satin,seam_uv,lod+0.51);
            float satin_line = smoothstep(0.25,0.81,row.a)*(0.16+0.62*row.b);
            body *= 0.81+0.26*row.b;
            body += sqrt(pass)*PEARL*((0.039+0.19*light)*satin_line
                +(0.21+stress)*cloud.a*(0.12+0.36*veil.b));
        }
    }
    if (ore>0.0001) {
        if (layer_kind==1) {
            float rust = 1.0-exp2(-ore*(2.5+7.05*cloud.a+3.1*veil.b));
            vec3 oxide = mix(vec3(0.23,0.036,0.009),vec3(0.72,0.29,0.049),cloud.b);
            body = mix(body,oxide*(0.20+0.67*light+0.52*veil.a),rust*0.58);
        } else {
            float fibrous = 1.0-exp2(-ore*(6.4+9.4*cloud.b+16.0*veil.a));
            vec3 nacre = PEARL*(0.13+0.32*light+0.26*cloud.b+0.27*veil.a);
            body = mix(body,nacre*(0.63+0.37*sqrt(pass)),fibrous*0.78);
        }
    }
    body /= 1.0+0.36*big3(body);

    float grazing = pow(1.0-clamp(dot(view,n),0.0,1.0),5.0);
    vec3 spec = room(incidence,0.006+wear*0.038+0.19*broken)*(0.063+0.25*grazing);
    float fine = exp2(-abs(margin(front.xy)-inset*1.0594)/(pixel*0.62+0.00091));
    float reflected = 0.17+0.78*smoothstep(-0.57,0.76,incidence.y-0.34*incidence.x);
    if (feather && abs(flat_n.z)>0.97) spec *= 0.65;
    vec3 lustre = mix(vec3(0.69,0.86,1.0),vec3(1.0,0.92,0.76),wav.b);
    spec += lustre*(grazing*0.073+(lip*0.081+bevel*0.015+fine*(0.088+0.27*skin.b))*reflected);
    spec /= 1.0+0.51*big3(spec);
    float chalk = skin.a*(0.012+0.066*wear)+broken*(0.23+skin.b*0.29);
    body = mix(body,PEARL*(0.052+0.36*light+0.21*skin.b),chalk);
    float socket = 0.0;
    if (rock_span.x>0.0) {
        vec4 strata = textureLod(rock_map,0.5+site.xz/rock_span,0.0);
        float top = polarity<0.0 ? strata.a : strata.r;
        float gap = polarity*(site.y-2.5*(top-0.5));
        if (strata.r<0.03) gap = 2.0;
        socket = 1.0-smoothstep(-0.032,young ? 0.14 : 0.28,gap+0.044*(skin.b-0.48));
    }
    body = mix(body,(0.041+0.19*veil.b+0.073*skin.a)*mix(sqrt(pass),PEARL,0.31),socket*0.64);
    if (young) {
        float crown = smoothstep(-0.64,0.92,layer);
        body = mix(body,(crust+vec3(0.087))*pass,0.49-0.31*crown);
        body *= 0.47+0.36*crown;
        spec *= 0.16+0.42*crown;
    }
    float shade = (1.0-0.72*contact)*(1.0-0.72*socket)*guest_shadow(site);
    ALBEDO = body*shade+spec*(1.0-0.53*chalk)*(0.33+0.67*shade);
}
