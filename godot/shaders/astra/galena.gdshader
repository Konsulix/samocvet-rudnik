shader_type spatial;
render_mode cull_back, unshaded;

#include "res://shaders/astra/galena_light.gdshaderinc"
uniform sampler2D slip : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D substrate : repeat_enable, filter_linear_mipmap;
uniform mat3 strata;
uniform vec3 shift;
uniform vec4 axes_to_tips[4];
uniform float metal_tone = 0.5;
uniform bool has_split = false;
uniform vec4 clefts[9]; // lower corners of the missing {100} plates
uniform float bloom_extent = 0.0;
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
    if (dir.y>=-.058) return sky;
    float t = max(.0,-origin.y/dir.y);
    vec3 p = origin+t*dir;
    vec3 ground = textureLod(roof,.5+p.xz*vec2(.375,.5),1.).rgb;
    t = (ground.r-.65-origin.y)/dir.y;
    if (t<=.0 || t>first || t>2.) return sky;
    p = origin+t*dir;
    vec2 uv = p.xz*vec2(.375,.5);
    ground = textureLod(roof,.5+uv,1.36).rgb;
    float weight = smoothstep(.18,.51,ground.r)*(1.-smoothstep(.324,.5,max(abs(uv.x),abs(uv.y))));
    weight *= 1.-smoothstep(.041,.183,abs(ground.r-.65-p.y));
    vec3 spot = strata*p+shift;
    vec3 chalk = textureLod(substrate,spot.xz*vec2(.54,.58)*1.62,blur+1.+t*1.1).rgb;
    vec3 bed = ground_color*(.41+4.06*chalk*chalk)*(1.-.72*ground.g);
    if (weight>.62) first = t;
    return mix(sky,bed,.73*weight);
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
        if (finish>start && start>0.0005 && start<first) {
            first = start;
            hit_normal = unspin(vec4(-q.xyz,q.w),n);
            alpha = smoothstep(0.0,0.047+start*0.09*blur,finish-start);
        }
    }
    ao = mix(0.083,1.0,smoothstep(-0.09,0.92,gap));
    vec3 sky = room(rd,ro,view,blur);
    if (alpha>0.0) {
        vec3 bounce = reflect(rd,hit_normal);
        vec3 radiance = room(bounce,ro+rd*first,view,blur+1.24);
        float open = smoothstep(-0.21,0.14,dot(bounce,surface)+0.13*first);
        vec3 reflected = vec3(0.017,0.025,0.038)+radiance*vec3(0.36,0.42,0.51)*mix(0.15,0.9,open);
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
        vec3 wall = vec3(.018,.021,.027)+room(next,hit,view,blur+1.)*vec3(.28,.321,.41);
        sky = mix(sky,wall,.96*smoothstep(.001,.08,outside-limit));
    }
    return sky;
}

void fragment() {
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
    vec2 fine_uv = p*3.1+phase;
    if (owner< -1.5) {
        vec2 barbs = vec2(UV.x-.82*abs(UV.y),UV.y);
        fine_uv = barbs*vec2(2.81,.238)+offset;
    }
    vec4 fine = texture(slip,fine_uv);
    float film = .67*broad.b+.43*field.b+.19*fine.b-.11;
    float age = smoothstep(.30,.87,film+.38*worn-.17);
    age *= (1.0-.89*fresh)*(1.0-.34*bevel);
    float patina = smoothstep(.244,.789,film+phase*.14)*bloom_extent*(1.0-fresh);
    // The thin ridge of each pinion is a younger silver edge.
    patina *= 1.-.74*step(.987,COLOR.b);
    vec2 slope = .51*(broad.rg-.5)+.78*(field.rg-.5)+.35*(fine.rg-.5);
    float weather = (.13+.87*worn)*age;
    float mature = smoothstep(.033,.83,worn);
    vec2 ripple = vec2(broad.ba-.5)*(.027+.132*worn) + (field.ba-.5)*.034;
    float scratch = (.31*field.a+.41*broad.a+.28*fine.a)-.46;
    vec2 warp = UV*(.026+.127*worn) + ripple + slope*(.065+.151*mature+.211*weather);
    if (owner< -1.5) {
        warp += vec2(1.,-.82*sign(UV.y))*(fine.r-.5)*.216;
    }
    warp += vec2(scratch,field.b-.47)*vec2(.06,.029);
    warp *= 1.0 - .48*fresh-.61*bevel;
    warp += fault*vec2(.17*phase-.07,.043-.102*phase);
    vec3 n = normalize(local_n+across*warp.x+cross(local_n,across)*warp.y);
    float cosine = clamp(dot(n,eye),0.0,1.0);
    float fresnel = pow(1.0-cosine,5.0);
    vec3 d = reflect(-eye,n);
    float blur = .82+2.26*worn+2.86*weather+.47*patina;
    blur *= 1.0-.54*fresh-.37*bevel;
    float ao;
    float closest;
    vec3 incident = reflect_group(site,d,local_n,view,blur,ao,closest);
    float group_ao;
    incident = returned_light(incident,d,closest,blur,group_ao);
    float exposure = 1.;
    if (fault>.5) incident = self_mirror(incident,d,view,blur,exposure);
    vec3 lead = mix(vec3(.391,.43,.486),vec3(.408,.512,.71),metal_tone);
    lead = mix(lead,vec3(.613,.659,.733),fresh);
    vec3 f0 = mix(lead,vec3(.184,.20,.245),weather*.87);
    float depth = film + .21*(1.0-cosine)+.14*scratch+.079*(seed_shift-.5);
    vec3 oxide = mix(vec3(.241,.094,.325),vec3(.052,.12,.438),smoothstep(.437,.679,depth));
    oxide = mix(oxide,vec3(.048,.293,.407),smoothstep(.721,.971,depth));
    f0 = mix(f0,oxide,patina*.948);
    f0 *= 1.0-.527*cleave*(1.-fresh);
    vec3 spec = mix(f0,vec3(.93),fresnel);
    float fold = clamp(.996+(.13+.47*mature)*scratch-.324*weather+.21*(broad.a-.44),.45,1.31);
    vec2 plane = .5+site.xz*vec2(.375,.5);
    float top = textureLod(roof,plane,.16).r-.65;
    float root = mix(1.0,smoothstep(-.014,.078,site.y-top)*.80+.20,ground_amount);
    float above = textureLod(roof,plane+local_n.xz*vec2(.006,.008),.29).b*2.8022-.5;
    float shade = smoothstep(.031,.149,above-site.y)*smoothstep(.06,.68,local_n.y);
    root *= 1.0-.52*shade;
    if (owner>=-.5 && fault<.5) root *= root_shadow(site);
    root *= group_ao;
    float visibility = root*ao*COLOR.a;
    float up = smoothstep(.19,.91,(view*n).y);
    incident *= (.715+.159*fault+.21*bevel) / (1.0+.25*incident);
    incident += vec3(.224,.246,.305)*up;
    float skim = smoothstep(.47,.88,(view*n).y)*smoothstep(.11,.52,1.-cosine);
    incident += vec3(.23,.211,.242)*skim;
    vec3 radiance = spec*visibility*fold*exposure*(incident+.037+.073*weather);
    // Open seams lose their direct reflection first. Keep a little
    // diffuse return from the matrix and the surrounding dull lead.
    vec3 fill = mix(ground_color,vec3(.034,.042,.059),smoothstep(.028,.55,site.y));
    radiance += fill*.145*COLOR.a*(1.-root*ao);
    radiance /= 1.0+(.71-.51*bevel)*radiance;
    ALBEDO = radiance;
}
