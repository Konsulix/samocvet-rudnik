#include "res://shaders/astra/common/rutile.gdshaderinc"
#include "res://shaders/astra/common/phantom.gdshaderinc"
#include "res://shaders/astra/common/rainbow.gdshaderinc"
#include "res://shaders/astra/common/zoned.gdshaderinc"

// The transported axes return reversed at the end of one circuit.
// Undo that half-turn for the *contents* and use whole texture periods
// along y. Values on corresponding vertices now agree at the join.
vec3 fold_map(vec3 q) {
    if (!looped) return q;
    float angle = .78539816*q.y;
    float c = cos(angle);
    float s = sin(angle);
    return vec3(c*q.x-s*q.z,q.y,s*q.x+c*q.z);
}

// The shared hairs lie in the same sheared coordinate system as the
// saddle. Three of the near needles are thicker. Resolve their curved
// surface at macro scale, with a different normal on every cylinder.
vec3 iron_fan(vec3 body, vec3 p, vec3 r, float travel, float seed, float lod,
              float density, vec3 k, vec3 light) {
    vec3 start = vec3(.5*(p.x-p.y),.5*(p.x+p.y),p.z+habit.w*(bend(p.xy)+.23));
    vec3 ray = vec3(.5*(r.x-r.y),.5*(r.x+r.y),r.z);
    // A unit is 72% of the half-width. Translate the foot to y=0.
    vec3 scale_v = vec3(1.,habit.y/habit.x,habit.z/habit.x)/.72;
    start = start*scale_v;
    float height = 2.*scale_v.y;
    start.y += scale_v.y;
    ray *= scale_v;
    float speed = length(ray);
    float reach = travel*speed;
    vec3 d = ray/max(.0001,speed);
    vec3 end = start+d*reach;
    if (max(start.y,end.y)<.06*height || min(start.y,end.y)>.96*height ||
            min(abs(start.x),abs(end.x))>1.16 && start.x*end.x>.0) return body;
    float aa = clamp(.00165*exp2(lod),.0014,.029);
    vec4 hair = rutile(start,d,reach,aa,axes,.38);
    vec3 beer = exp(-k*min(.31,density*.31*travel));
    body = mix(body,hair.rgb*beer*.78,hair.a);
    float nearest = reach;
    for (int i=0;i<3;i++) {
        int id = i*6;
        vec4 a = needles[id];
        vec3 line = stems[id].xyz;
        vec3 offset = start-a.xyz;
        vec3 perp = line-d*dot(line,d);
        float s = clamp(dot(offset,perp)/max(.00001,dot(perp,perp)),0.,1.);
        vec3 delta = line*s-offset;
        float t = dot(delta,d);
        if (t<=.0 || t>=nearest) continue;
        vec3 miss = t*d-delta;
        float radius = a.w*(1.34+.88*smoothstep(.0,.082,s))*(1.-.87*smoothstep(.13,1.,s));
        float distance_v = length(miss);
        if (distance_v>radius+aa) continue;
        vec3 axis = normalize(line);
        vec3 view_side = normalize(axis*dot(d,axis)-d);
        vec3 normal = normalize(axes*(miss+view_side*sqrt(max(.0000001,radius*radius-dot(miss,miss)))));
        vec3 key = normalize(vec3(-.72,.56,.47));
        float diffuse = smoothstep(.16,.88,dot(normal,key));
        float shine = max(.0,dot(reflect(axes*d,normal),key));
        float glint = pow(shine,12.)+.29*pow(shine,3.);
        vec3 metal = mix(rutile_shade,rutile_lit,diffuse);
        metal += rutile_flash*glint*(1.08+.47*seed+.24*light.y);
        float cover = 1.-smoothstep(max(.0,radius-aa),radius+aa,distance_v);
        cover *= min(1.,1.61*radius/aa)*smoothstep(.0,.064,min(t,reach-t));
        if (cover>.5) nearest = t;
        body = mix(body,metal*exp(-k*t*density*.76/speed),cover);
    }
    return body;
}

// An older rhomb enclosed by later growth. Project each of its two
// intersections separately. A ghost seen through a thick corner loses
// both contrast and its blue component on the way back to the eye.
vec4 old_shell(vec3 q, float radius, float t, vec3 k, float density, float seed) {
    vec2 gap = abs(vec2(radius)-abs(q.xy));
    float edge = min(gap.x,gap.y);
    vec3 grain = textureLod(silt,.31*q.xy+.11*q.z+seed,1.8).rgb;
    float foot = max(.0,.75-.5*(q.x+q.y));
    vec4 layer = phantom_layer(foot,edge,max(gap.x,gap.y),grain,vec3(.86,.724,.511),.59);
    float rim = 1.-smoothstep(.048,.186,edge);
    layer.a *= (.105+.73*rim)*smoothstep(.0,.073,t*density);
    layer.rgb *= exp(-k*(.84*t*density));
    return layer;
}

vec3 banded(vec3 color, vec3 p, vec3 r, float distance_v, float seed,
            float density, float noise_v, float incident, bool folded, vec3 k) {
    float radius = .537+.106*seed+.037*(noise_v-.5);
    vec3 extent = vec3(radius,radius,.49+.103*seed);
    if (!folded) {
        p.xy += vec2(.141,-.137)*(seed-.43);
        p.z += habit.w*(bend(p.xy)+.23);
    }
    vec3 inv = (step(vec3(0.),r)*2.-1.)/max(abs(r),vec3(.00001));
    vec3 mid = -p*inv;
    vec3 h = extent*abs(inv);
    vec3 lo = mid-h;
    vec3 hi = mid+h;
    float entry = max(lo.z,max(lo.x,lo.y));
    float exit_v = min(hi.z,min(hi.x,hi.y));
    float chord = min(distance_v,exit_v)-max(.0,entry);
    if (chord<=.0) return color;
    vec4 near = vec4(.0);
    vec4 far = vec4(.0);
    if (entry>.0) near = old_shell(p+r*entry,radius,entry,k,density,seed);
    if (exit_v<distance_v) far = old_shell(p+r*exit_v,radius,exit_v,k,density,seed);
    vec4 pair = phantom_pair(near,far,chord*density*2.7);
    return mix(color*.86,pair.rgb*(.41+.48*incident),pair.a);
}

// Integrate three points on the transmitted chord. Iron-rich brown
// seams separate a cloudy pale foot, a clear belt and a darker tip.
vec3 zoned_color(vec3 color, vec3 p, vec3 r, float reach, float seed, vec3 grain,
                 float depth, bool folded) {
    vec3 dye = vec3(0.);
    float milk = .0;
    for (int i=0;i<3;++i) {
        vec3 q = p+r*(reach*(.17+.33*float(i)));
        float level = folded ? .5+.5*fold_map(q).x : .5+dot(q.xy,vec2(.191,.309));
        milk += growth_zones(level,grain.r,seed,vec3(1.97,2.94,3.81),vec3(.69,1.61,2.39),dye);
    }
    float turn = 1.-exp(-3.28*depth);
    vec3 base = color*exp(-dye*turn*.34);
    vec3 pearl = vec3(.417,.247,.114)*(.479+.66*grain.g);
    return mix(base,pearl,.169*milk*turn);
}

// A continuous feathered front follows the terraces. Broad, coherent
// changes of thickness replace the old islands of oxidised surface.
vec3 tarnish(vec3 light, vec3 g, vec3 r, float cosine, float seed, float etch, inout vec3 body, vec2 uv) {
    vec2 coord = uv*.322+vec2(phase,seed*.39);
    float level = .5-.42*uv.x+.095*uv.y;
    float sweep = smoothstep(-.12,.13,irid_area-level);
    vec3 grain = vec3(.46+.12*g.b,.29+.053*g.r,.0);
    vec3 wave = rainbow(vec2(level,irid_area),coord,cosine,grain,.36*seed+.27*phase,.89);
    float strike = smoothstep(-.71,.89,r.y-.33*r.x+.53*r.z);
    vec3 spectrum = mix(wave,vec3(dot(wave,vec3(.28,.48,.24))),.28);
    vec3 film = spectrum*vec3(.156,.18,.247)*(.17+.49*strike+.19*(1.-cosine));
    body *= 1.-sweep*(.35-.12*etch);
    return light*(1.-.21*sweep)+film;
}
