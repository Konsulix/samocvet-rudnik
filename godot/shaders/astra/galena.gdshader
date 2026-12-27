shader_type spatial;
render_mode cull_back, unshaded;

#include "res://shaders/astra/galena_light.gdshaderinc"
#include "res://shaders/astra/common/sprout.gdshaderinc"
uniform sampler2D slip : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D substrate : repeat_enable, filter_linear_mipmap;
uniform mat3 strata;
uniform vec3 shift;
uniform vec4 axes_to_tips[4];
uniform float metal_tone = 0.5;
uniform bool perforated = false;
uniform bool has_split = false;
uniform vec4 clefts[9]; // lower corners of the missing {100} plates
#include "res://shaders/astra/common/rainbow.gdshaderinc"
uniform float seed_shift;

varying vec3 site;
varying flat vec3 local_n;
varying flat vec3 across;
varying flat float owner;

void vertex() {
    site = VERTEX;
    local_n = NORMAL;
    across = CUSTOM0.xyz;
    owner = CUSTOM0.w;
}

vec4 corners(vec3 a) {
    float s = a.x+a.y+a.z;
    return vec4(s,vec3(s)-2.0*a);
}

// Estimate the footprint of a reflection on the same height field as
// the contact shadows. Rough faces see the filtered colour of the rock.
vec3 ground_hit(vec3 sky, vec3 origin, vec3 dir, float blur, inout float first) {
    if (ground_amount<.5 || dir.y>=-.058) return sky;
    float t = max(.0,-origin.y/dir.y);
    vec3 p = origin+t*dir;
    vec3 ground = textureLod(roof,.5+p.xz*roof_scale,1.).rgb;
    t = (ground.r-.65-origin.y)/dir.y;
    if (t<=.0 || t>first || t>2.) return sky;
    p = origin+t*dir;
    vec2 uv = p.xz*roof_scale;
    ground = textureLod(roof,.5+uv,1.36).rgb;
    float weight = smoothstep(.18,.51,ground.r)*(1.-smoothstep(.324,.5,max(abs(uv.x),abs(uv.y))));
    weight *= 1.-smoothstep(.041,.183,abs(ground.r-.65-p.y));
    vec3 spot = strata*p+shift;
    vec3 chalk = textureLod(substrate,spot.xz*vec2(.91,.97),blur+1.+t*1.1).rgb;
    vec3 bed = ground_color*(.46+4.33*chalk*chalk)*(1.-.72*ground.g);
    if (weight>.62) first = t;
    return mix(sky,bed+.13*sky,.61*weight);
}

// Rough reflections only. Fit a cone along each calcite tooth or a
// sphere to a blende grain. The same distances give the contact shadow.
vec3 returned_light(vec3 sky, vec3 dir, float first, float blur, out float ao) {
    float least = 5.;
    float strength = .0;
    vec3 hue = vec3(.0);
    for (int i=0;i<4;i++) {
        vec4 c = guests[i];
        if (c.w<=.0) break;
        vec3 v = c.xyz-site;
        least = min(least,dot(v,v)/(c.w*c.w));
        vec4 tip = axes_to_tips[i];
        float side = dot(dir,tip.xyz);
        float size2 = dot(tip.xyz,tip.xyz);
        float u = (dot(dir,v)*side-dot(tip.xyz,v))/max(.00001,size2-side*side);
        u = clamp(u,.0,.96);
        v += tip.xyz*u;
        float d = dot(dir,v);
        if (d<.0 || d>first+c.w || d>1.3) continue;
        float width = c.w*(1.-.75*u);
        float cone = width + d*(.039+.016*blur);
        float off = length(v-d*dir);
        float cover = (1.-smoothstep(.49*width,1.31*cone,off))*width/cone;
        cover *= (1.-smoothstep(.17,1.31,d))*smoothstep(.0,c.w,d);
        if (cover>strength) {
            strength = cover;
            hue = size2>.0001 ? vec3(.48,.463,.412)*(.61+u) :
                mix(vec3(.39,.142,.024),vec3(.159,.033,.014),tip.w);
        }
    }
    ao = .19+.81*smoothstep(.57,2.31,least);
    return mix(sky,hue,.87*strength);
}

// Take one more specular bounce in the eight largest neighbouring
// crystals. Combine the cube slabs with the four pairs of {111} planes.
vec3 reflect_group(vec3 ro, vec3 rd, vec3 surface, mat3 view, float blur, out float ao, out float first) {
    first = 8.0;
    float alpha = 0.0;
    vec3 hit_normal = vec3(0.0,1.0,0.0);
    float gap = 1.0;
    for (int i=0; i<8; i++) {
        vec4 c = centers[i];
        if (c.w<=0.0) break;
        if (abs(owner-float(i))<0.24) continue;
        vec4 box = spans[i];
        vec4 q = spins[i];
        vec3 p = unspin(q,ro-c.xyz);
        vec3 d = unspin(q,rd);
        float dist = gap_to(p,box.xyz,c.w);
        float plate = tablets[i]*box.x;
        if (plate>0.) dist = max(dist,(abs(p.x+p.y+p.z)-plate)*.57735);
        gap = min(gap,dist/(0.023+0.32/box.w));
        vec3 inv = sign(d+vec3(0.0000001))/max(vec3(.00001),abs(d));
        vec3 mid = -inv*p;
        vec3 radius = abs(inv)*box.xyz;
        vec3 near = mid-radius;
        vec3 far = mid+radius;
        float start = max(max(near.x,near.y),near.z);
        float finish = min(min(far.x,far.y),far.z);
        if (finish<=max(0.001,start) || start>=first) continue;
        vec3 n = -sign(d)*step(vec3(start),near);
        if (c.w<2.48) {
            vec4 r = corners(d/box.xyz);
            vec4 v = sign(r+vec4(0.0000001))/max(vec4(.00001),abs(r));
            vec4 center_t = -corners(p/box.xyz)*v;
            vec4 half_t = c.w*abs(v);
            vec4 a = center_t-half_t;
            vec4 b = center_t+half_t;
            float begin = max(max(a.x,a.y),max(a.z,a.w));
            if (begin>start) n = normalize(sign(p+d*begin)/box.xyz);
            start = max(start,begin);
            finish = min(finish,min(min(b.x,b.y),min(b.z,b.w)));
        }
        if (plate>0.) {
            float plane = d.x+d.y+d.z;
            float v = sign(plane+.0000001)/max(.00001,abs(plane));
            float at = -(p.x+p.y+p.z)*v;
            float half_t = plate*abs(v);
            if (at-half_t>start) n = vec3(-.57735*sign(plane));
            start = max(start,at-half_t);
            finish = min(finish,at+half_t);
        }
        if (finish>start && start>0.0005 && start<first) {
            first = start;
            hit_normal = unspin(vec4(-q.xyz,q.w),n);
            alpha = smoothstep(0.0,0.047+start*0.09*blur,finish-start);
        }
    }
    ao = mix(.29,1.0,smoothstep(-.16,.83,gap));
    vec3 sky = room(rd,ro,view,blur);
    if (alpha>0.0) {
        vec3 bounce = reflect(rd,hit_normal);
        vec3 radiance = room(bounce,ro+rd*first,view,blur+1.24);
        float open = smoothstep(-0.21,0.14,dot(bounce,surface)+0.13*first);
        vec3 reflected = vec3(.046,.060,.082)+radiance*vec3(.49,.54,.63)*mix(.34,.95,open);
        sky = mix(sky,reflected,alpha*(1.0-smoothstep(0.22,1.5,first)));
    }
    return ground_hit(sky,ro,rd,blur,first);
}

// A step can mirror another wall of its own fracture. Follow the
// connected empty interval, starting at the deepest applicable cut when
// the ray travels outwards. The first unbroken plane ends the interval.
vec3 self_mirror(vec3 sky, vec3 ray, mat3 view, float blur, out float exposure) {
    vec3 hand = vec3(clefts[0].w,1.,1.);
    vec4 q = spins[0];
    vec3 p = unspin(q,site-centers[0].xyz)*hand/spans[0].xyz;
    vec3 d = unspin(q,ray)*hand;
    vec3 inv = sign(d+vec3(.0000001))/max(vec3(.00001),abs(d));
    vec3 cap = (sign(d)-p)*inv;
    float outside = min(min(cap.x,cap.y),cap.z);
    vec3 axis = vec3(.0,1.,.0);
    float limit = .0;
    for (int i=0;i<9;i++) {
        vec4 cut = clefts[d.z>0.0?8-i:i];
        if (abs(cut.w)<.5) continue;
        vec3 delta = cut.xyz-p;
        vec3 t = delta*inv;
        vec3 a = mix(vec3(-5.),t,step(vec3(.0),d));
        vec3 b = mix(t,vec3(5.),step(vec3(.0),d));
        float start = max(max(a.x,a.y),a.z);
        float end = min(min(b.x,b.y),b.z);
        if (start<limit+.002 && end>limit) {
            limit = end;
            axis = step(b,vec3(end));
        }
    }
    float depth = clamp(1.-max(max(p.x,p.y),p.z),.0,.95);
    exposure = 1.-.65*depth;
    if (limit<outside-.001 && limit>.0003) {
        vec3 n = unspin(vec4(-q.xyz,q.w),hand*axis);
        vec3 next = reflect(ray,n);
        vec3 hit = site+ray*limit*spans[0].x;
        vec3 wall = vec3(.046,.061,.084)+room(next,hit,view,blur+.85)*vec3(.37,.435,.54);
        sky = mix(sky,wall,.96*smoothstep(.001,.08,outside-limit));
    }
    return sky;
}

void fragment() {
    if (grow_on>.5 && (grow_h< -999. || site.y>grow_h)) discard;
    mat3 m = mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
    mat3 view = m*inversesqrt(dot(m[0],m[0]));
    vec3 eye = normalize(transpose(view)*VIEW);
    float phase = COLOR.r;
    float worn = COLOR.g;
    float bevel = smoothstep(.83,.90,COLOR.b);
    float fresh = smoothstep(.15,.193,COLOR.b)*(1.0-smoothstep(.48,.57,COLOR.b));
    float cleave = has_split && abs(owner)<.2 ? 1.0 : .0;
    float fault = cleave*fresh*(1.0-smoothstep(.23,.29,COLOR.b));
    vec2 offset = vec2(phase,seed_shift);
    vec2 p = UV*(.62 + .18*phase) + offset;
    vec4 field = texture(slip,p);
    vec4 broad = texture(slip,p*.387+offset.yx);
    vec4 fine = texture(slip,p*3.1+phase);
    // The terrace map is a small perturbation of a single optical plane.
    // Keep broad reflections coherent even on the oldest cubic faces.
    float film = .67*broad.b+.43*field.b+.19*fine.b-.11;
    float age = worn*(1.0-.82*fresh)*(1.0-.5*bevel);
    float patina = irid_area>0.0 && (UV2.y>0.0 || irid_area>=.9999) ? 1. : 0.;
    vec2 slope = .27*(broad.rg-.5)+.72*(field.rg-.5)+.12*(fine.rg-.5);
    float scratch = (.42*field.a+.42*broad.a+.16*fine.a)-.46;
    vec2 warp = UV*(.006+.026*age) + (broad.ba-.5)*(.004+.012*age);
    warp += slope*(.008+.038*age) + vec2(scratch,field.b-.47)*vec2(.014,.005);
    warp *= 1.0-.43*fresh-.73*bevel;
    warp += fault*vec2(.13*phase-.06,.032-.084*phase);
    vec3 n = normalize(local_n+across*warp.x+cross(local_n,across)*warp.y);
    float cosine = clamp(dot(n,eye),0.0,1.0);
    float fresnel = pow(1.0-cosine,5.0);
    vec3 d = reflect(-eye,n);
    float blur = .77+1.08*age+.31*field.b+.17*patina;
    blur *= 1.0-.28*fresh;
    float ao;
    float closest;
    vec3 incident = reflect_group(site,d,local_n,view,blur,ao,closest);
    float group_ao;
    incident = returned_light(incident,d,closest,blur,group_ao);
    float exposure = 1.;
    if (perforated && abs(owner)<.2) {
        vec3 p0 = abs(unspin(spins[0],site-centers[0].xyz)/spans[0].xyz);
        exposure = .38+.62*smoothstep(.28,1.02,max(p0.x,max(p0.y,p0.z)));
    }
    if (fault>.5) incident = self_mirror(incident,d,view,blur,exposure);
    vec3 lead = mix(vec3(.497,.527,.591),vec3(.293,.413,.59),metal_tone);
    lead = mix(lead,vec3(.744,.782,.85),fresh*.88);
    vec3 f0 = lead*(1.-age*.156);
    if (patina>.5) {
        vec3 wave = rainbow(UV2,UV*1.94+offset,cosine,field.bag,seed_shift,1.);
        float full = step(.9999,irid_area);
        float mask = mix(smoothstep(-.13,.14,UV2.y-UV2.x+.19*(field.b-.5)),1.,full);
        float path = film+.17*(1.-cosine)+.12*scratch+.079*(seed_shift-.5);
        vec3 oxide = mix(vec3(.183,.092,.331),vec3(.057,.133,.411),smoothstep(.36,.659,path));
        oxide = mix(oxide,vec3(.065,.306,.41),smoothstep(.702,.903,path));
        oxide += wave*vec3(.075,.098,.117)+wave.b*vec3(.043,.021,.054);
        f0 = mix(f0,oxide,mask*(.78+.153*smoothstep(.12,.72,film))*(1.0-.92*fresh));
    }
    f0 *= 1.0-.192*cleave*(1.-fresh);
    vec3 spec = mix(f0,vec3(.87),fresnel);
    float fold = clamp(1.0+(.21+.29*age)*scratch+.091*(broad.b-.46),.816,1.168);
    fold += (.008+.033*age)*(smoothstep(.46,.51,field.a)-.5);
    float root = 1.;
    if (ground_amount>.5) {
        vec2 plane = .5+site.xz*roof_scale;
        float top = textureLod(roof,plane,.16).r-.65;
        root = smoothstep(-.014,.078,site.y-top)*.80+.20;
        float above = textureLod(roof,plane+local_n.xz*vec2(.006,.008),.29).b*2.8022-.5;
        float shade = smoothstep(.031,.149,above-site.y)*smoothstep(.06,.68,local_n.y);
        root *= 1.0-.29*shade;
    }
    if (owner>=-.5 && fault<.5) root *= root_shadow(site);
    root *= group_ao;
    float visibility = root*ao*COLOR.a;
    // A very narrow bevel can hit just one MSAA sample. Let it pick
    // up the room softly, without drawing a white dotted outline.
    incident = mix(incident,vec3(.28,.335,.415)+.55*incident,bevel);
    vec3 radiance = spec*fold*visibility*exposure*(incident+.031);
    vec3 fill = mix(ground_color,vec3(.055,.078,.115),smoothstep(.031,.37,site.y));
    radiance += fill*.261*COLOR.a*(1.-root*ao);
    // A gentle shoulder keeps the shape of the softboxes at a glancing angle.
    radiance = radiance*(.54+.35*smoothstep(vec3(.39),vec3(2.),radiance))/(1.0+.76*radiance);
    if (grow_on>.5) radiance += sprout_light(site,fresnel,eye);
    ALBEDO = radiance;
}
