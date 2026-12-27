shader_type spatial;
render_mode cull_back, unshaded;

#include "res://shaders/astra/galena_light.gdshaderinc"
uniform sampler2D slip : repeat_enable, filter_linear_mipmap;
uniform sampler2D substrate : repeat_enable, filter_linear_mipmap;
uniform mat3 strata;
uniform vec3 shift;
uniform bool calcite = false;

varying vec3 site;
varying vec3 point;
varying flat vec3 facet_n;
varying flat vec4 spin;
varying flat float habit;
varying flat vec2 extent;
varying flat vec4 quality;

void vertex() {
    site = VERTEX;
    point = CUSTOM0.xyz;
    habit = CUSTOM0.w;
    extent = UV;
    quality = COLOR;
    spin = CUSTOM1;
    facet_n = NORMAL;
}

vec3 to_root(vec3 v) {
    return unspin(vec4(-spin.xyz,spin.w),v);
}

// Four non-equivalent faces of a tetrahedron and their inverses.
vec4 tetra(vec3 v) {
    return vec4(v.x+v.y+v.z,v.x-v.y-v.z,-v.x+v.y-v.z,-v.x-v.y+v.z);
}

float blende_exit(vec3 p, vec3 d, out vec3 n) {
    vec4 a = tetra(p);
    vec4 b = tetra(d);
    vec4 w = mix(vec4(-extent.y),vec4(habit),step(vec4(.0),b));
    vec4 t = (w-a)*sign(b+vec4(.0000001))/max(vec4(.000001),abs(b));
    float face = min(min(t.x,t.y),min(t.z,t.w));
    vec3 sides = (vec3(1.0)-p*sign(d))/max(abs(d),vec3(.000001));
    float cube = min(min(sides.x,sides.y),sides.z);
    if (cube<face) {
        n = normalize(step(sides,vec3(cube))*sign(d));
        return cube;
    }
    vec4 act = step(t,vec4(face))*sign(b);
    n = normalize(vec3(act.x+act.y-act.z-act.w,act.x-act.y+act.z-act.w,act.x-act.y-act.z+act.w));
    return face;
}

vec3 axes(vec3 p) {
    return vec3(p.x,-.5*p.x+.8660254*p.z,-.5*p.x-.8660254*p.z);
}

// Intersect three planes in one operation. Alternating slopes on the
// upper six planes give the scalenohedron its long triangular crown.
void triplet(vec3 p, vec3 d, float h, float v, float slope, float polarity,
        inout float distance, inout vec3 n) {
    vec3 den = d*polarity + slope*v;
    vec3 t = (.795 - p*polarity - slope*h)/max(vec3(.000001),den);
    t = mix(vec3(50.),t,step(vec3(.000001),den));
    float k = min(t.x,min(t.y,t.z));
    if (k<distance) {
        vec3 a = step(t,vec3(k))*polarity;
        n = normalize(vec3(a.x-.5*(a.y+a.z),slope,.8660254*(a.y-a.z)));
        distance = k;
    }
}

float calcite_exit(vec3 p, vec3 d, out vec3 n) {
    vec3 a = axes(p);
    vec3 b = axes(d);
    n = vec3(.0,1.0,.0);
    float hit = d.y>.00001 ? (habit*extent.y-p.y)/d.y : 55.;
    triplet(a,b,p.y,d.y,.795/habit, 1.,hit,n);
    triplet(a,b,p.y,d.y,.471/habit,-1.,hit,n);
    triplet(a,b,p.y,d.y,-.795/.78, 1.,hit,n);
    triplet(a,b,p.y,d.y,-.795/.78,-1.,hit,n);
    return hit;
}

// What the exiting ray sees. The background is the crystal group, the
// fractured matrix under it or the studio outside, without a screen fetch.
vec3 beyond(vec3 p, vec3 d, mat3 view, float blur) {
    float hit = 7.0;
    vec3 n = vec3(.0,1.0,.0);
    for (int i=0; i<8; i++) {
        vec4 c = centers[i];
        if (c.w<=.0) break;
        vec4 q = spins[i];
        vec3 r = unspin(q,p-c.xyz);
        vec3 v = unspin(q,d);
        vec3 inv = sign(v+vec3(.0000001))/max(vec3(.00001),abs(v));
        vec3 t = -r*inv;
        vec3 h = spans[i].xyz * abs(inv) * min(1.0,.3+c.w*.303);
        vec3 entry = t-h;
        vec3 exit_t = t+h;
        float near_t = max(entry.x,max(entry.y,entry.z));
        float last = min(exit_t.x,min(exit_t.y,exit_t.z));
        if (near_t<hit && last>max(near_t,.001)) {
            hit = max(near_t,.0);
            n = unspin(vec4(-q.xyz,q.w),-sign(v)*step(vec3(near_t),entry));
        }
    }
    float floor_t = max(0.,p.y/max(.06,-d.y));
    vec3 spot = p+d*floor_t;
    float height = textureLod(roof,.5+spot.xz*vec2(.375,.5),1.).r-.65;
    floor_t = max(0.,(p.y-height)/max(.06,-d.y));
    if (d.y<-.01 && height>-.52 && floor_t<hit && floor_t<1.6) {
        spot = p+floor_t*d;
        vec3 local = strata*spot+shift;
        vec3 chalk = textureLod(substrate,local.xz*vec2(.54,.58)*1.62,blur).rgb;
        return (.36+2.35*chalk*chalk)*ground_color;
    }
    if (hit<5.) {
        vec3 ray = reflect(d,n);
        return vec3(.041,.052,.065)+room(ray,p+d*hit,view,3.33)*vec3(.32,.37,.45);
    }
    vec3 env = room(d,p,view,blur);
    return mix(env,vec3(.035,.043,.071),smoothstep(.72,.975,-(view*d).z));
}

vec3 through(vec3 incoming, vec3 normal, float index, mat3 view) {
    vec3 p = point;
    vec3 d = unspin(spin,refract(incoming,normal,1.0/index));
    vec3 pass = vec3(1.);
    vec3 light = vec3(.0);
    float yellow = quality.b;
    vec3 tinted = mix(vec3(.413,1.24,3.82),vec3(1.05,3.17,6.27),yellow);
    vec3 honey = mix(vec3(.247,.079,.014),vec3(.104,.022,.006),yellow);
    vec3 cleavage = calcite ? vec3(.806,-.311,.502) : vec3(.707107,.707107,.0);
    for (int j=0;j<3;j++) {
        vec3 n;
        float t;
        if (calcite) t = calcite_exit(p,d,n);
        else t = blende_exit(p,d,n);
        t = clamp(t,.0001,6.0);
        vec3 from = p;
        vec3 mid = p+d*(.49*t);
        p += d*t;
        // A cloud inside the path. Density grows in the old basal
        // layers. A thin internal cleavage only contributes when crossed.
        vec2 st = mid.xz*.34+mid.y*vec2(.147,.063)+quality.r;
        vec4 cloud = textureLod(slip,st,2.1);
        float veil = smoothstep(.49,.81,cloud.b+.187*quality.g+.11*(cloud.a-.43));
        float level = mid.y/habit;
        float basal = 1.-smoothstep(.02,.84,level);
        float length_in = t*extent.x;
        float shell = smoothstep(.47,.85,length(mid)+.21*cloud.b);
        vec3 sigma = tinted*(4.03+1.41*cloud.a+1.29*veil+1.17*(1.-shell));
        vec3 scatter = honey*(.061+.341*veil);
        if (calcite) {
            float density = .61+7.71*basal+4.32*veil+1.03*quality.g;
            sigma = mix(vec3(.57,.76,1.31),vec3(.86,.87,.96),quality.b)*density;
            vec3 tint = mix(vec3(.679,.55,.384),vec3(.439,.558,.662),quality.b);
            scatter = tint*(.28+.47*veil+.19*basal);
        }
        float start = dot(from,cleavage)+quality.r-.51;
        float cosine = dot(d,cleavage);
        float end = start+cosine*t;
        if (start*end<0.) {
            float distance = abs(start/cosine);
            vec3 cut = from+d*distance;
            vec4 flaw = textureLod(slip,cut.xz*.54+cut.y*vec2(.18,.32)+quality.r,2.52);
            float mirror = smoothstep(.427,.721,flaw.b+.095*flaw.a);
            mirror *= .22+.46*(1.-abs(cosine))+.39*abs(flaw.r-.5);
            vec3 sheen = calcite ? vec3(.69,.754,.831) : vec3(.389,.174,.046);
            light += pass*exp(-sigma*(distance*extent.x))*mirror*sheen;
            pass *= 1.-.52*mirror;
        }
        vec3 tr = exp(-sigma*length_in);
        vec3 face = to_root(n);
        float sky = clamp(.43+.62*face.y-.32*face.x+.27*face.z,.08,1.0);
        light += pass*(1.-tr)*scatter*(.54+.77*sky);
        pass *= tr;
        vec3 out_d = refract(d,-n,index);
        if (dot(out_d,out_d)>.1) {
            vec3 last = site+to_root(p-point)*extent.x;
            light += pass*beyond(last,to_root(out_d),view,1.83)*(calcite?.83:.68);
            pass *= .0;
            break;
        }
        // Total internal reflection: the next segment starts inside.
        d = reflect(d,n);
        p += d*.00009;
    }
    return light+pass*(calcite?vec3(.189,.215,.266):vec3(.492,.34,.156));
}

float contact(vec3 p) {
    float least = .09;
    for (int i=0;i<8;i++) {
        vec4 c = centers[i];
        if (c.w<=.0) break;
        float distance = gap_to(unspin(spins[i],p-c.xyz),spans[i].xyz,c.w);
        least = min(least,distance);
    }
    return mix(.29,1.,smoothstep(-.037,.067,least));
}

void fragment() {
    mat3 m = mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
    mat3 view = m*inversesqrt(dot(m[0],m[0]));
    vec3 eye = normalize(transpose(view)*VIEW);
    float index = calcite?1.56:2.31;
    vec3 n = normalize(facet_n);
    vec4 etch = texture(slip,point.xy*.33+point.z*vec2(.2,.07)+quality.r);
    vec3 grain = to_root(vec3(etch.rg-.5,etch.a-.46));
    n = normalize(n+grain*(.083+.157*quality.g)*smoothstep(.0,.13,dot(n,eye)));
    float cos_a = clamp(dot(eye,n),0.,1.);
    float f0 = (index-1.)/(index+1.);
    float fresnel = mix(f0*f0,1.,pow(1.-cos_a,5.));
    vec3 reflectance = beyond(site,reflect(-eye,n),view,1.06+1.6*quality.g);
    vec3 inside = through(-eye,n,index,view);
    float h = textureLod(roof,.5+site.xz*vec2(.375,.5),.0).r-.65;
    float foot = .18+.82*smoothstep(-.012,.108,site.y-h);
    float local = calcite ? .43+.57*smoothstep(-.09,.44,point.y/habit) : 1.;
    float ao = foot*local*quality.a*contact(site);
    float clean = smoothstep(.39,.71,etch.b+.14*etch.a+.16*quality.g);
    reflectance *= (calcite?.84:.77)*(1.-.41*clean)/(1.+.185*reflectance);
    vec3 radiance = mix(inside,reflectance,fresnel);
    ALBEDO = (radiance+vec3(.011,.009,.006))*ao;
}
