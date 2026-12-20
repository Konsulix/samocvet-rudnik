shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, blend_mix;

uniform sampler2D striae : repeat_enable, filter_linear_mipmap;
uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D profile : repeat_disable, filter_linear;
uniform vec4 bed;
uniform bool free_crystal = false;
uniform vec3 rock_color;
uniform vec3 weathered;
uniform float phase;

uniform vec4 cores[16];
uniform vec4 spins[16];
uniform vec4 widths[16];
uniform vec4 crowns[16];
uniform vec4 cuts[16];
uniform vec4 breaks[16];
uniform vec4 traits[16];
uniform int count;
uniform int inclusion;
uniform float neck; // shared open section, in head radii. Zero outside the sceptre.
uniform float quartz_tint;
uniform bool zoned = false;
#include "res://shaders/astra/common/zoned.gdshaderinc"

#include "res://shaders/astra/quartz_optics.gdshaderinc"
uniform sampler2D growth : repeat_enable, filter_linear_mipmap;
uniform float flank;
uniform float channel_level;
uniform vec3 water_tint;
uniform int phantom_style; // Green, snow, silver, nested
#include "res://shaders/astra/common/enhydro.gdshaderinc"
#define ECLIPSE_MOTION 1.0
#include "res://shaders/astra/common/eclipse.gdshaderinc"
#include "res://shaders/astra/common/limonite.gdshaderinc"

#include "res://shaders/astra/common/rainbow.gdshaderinc"

void vertex() {
    frame = optical_frame(mat3(MODELVIEW_MATRIX),CUSTOM1);
    site = VERTEX;
    cell = CUSTOM0;
    spin = CUSTOM1;
}

// The red channel is elevation above the dip plane. Zero means air.
// Correct a first intercept by the local relief, on both legs of a turn.
float rock_hit(vec3 p, vec3 d, float limit) {
    if (free_crystal) return 50.0;
    float fall = dot(bed.zw,d.xz)-d.y;
    float start = p.y-dot(bed.zw,p.xz);
    if (fall<0.0002 || start-fall*limit>0.25 || start< -0.24) return 50.0;
    vec2 uv = 0.5+p.xz/(2.52*bed.xy);
    vec2 slope = d.xz/(2.52*bed.xy);
    float t = clamp(start/fall,0.0,limit);
    float a = textureLod(profile,uv+t*slope,0.0).r;
    t = clamp((start-(max(a,0.001)-0.5)/1.75)/fall,0.0,limit);
    float b = textureLod(profile,uv+t*slope,0.0).r;
    if (b<0.012) return 50.0;
    return max(0.0001,(start-(b-0.5)/1.75)/fall);
}

vec3 floor_color(vec3 p) {
    vec2 uv = p.xz*0.51+phase;
    float g = textureLod(stone,uv,1.6).g;
    float shade = textureLod(profile,0.5+p.xz/(2.52*bed.xy),0.0).g;
    float fleck = textureLod(veils,uv*3.79,1.9).g;
    return mix(rock_color,weathered,0.59*fleck)*(0.27+g*6.2)*(1.0-0.81*shade);
}

// Shorten a hexagonal interval against three half-spaces at a time.
vec2 trim(vec2 span, vec3 slack, vec3 speed) {
    vec3 inv = mix(vec3(-1),vec3(1),step(vec3(0),speed))/max(abs(speed),vec3(0.00001));
    vec3 t = slack*inv;
    vec3 positive = step(vec3(0),speed);
    span.x = max(span.x,hi(mix(t,vec3(-1000),positive)));
    span.y = min(span.y,lo(mix(vec3(1000),t,positive)));
    return span;
}

vec2 prism(vec3 p, vec3 d, vec3 width) {
    vec3 x = axes(p);
    vec3 u = axes(d);
    vec3 inv = mix(vec3(-1),vec3(1),step(vec3(0),u))/max(abs(u),vec3(0.00001));
    vec3 center = -x*inv;
    vec3 extent = width*abs(inv);
    return vec2(hi(center-extent),lo(center+extent));
}

vec2 cap_span(vec2 span, vec3 p, vec3 d, vec4 crown, float h) {
    vec3 off = axes(p-vec3(crown.x,0,crown.y));
    vec3 u = axes(d);
    span = trim(span,h-p.y-off*crown.z,d.y+u*crown.z);
    return trim(span,h-p.y+off*crown.w,d.y-u*crown.w);
}

// The two pieces share their axes. Map the opening between their local
// frames without changing ray direction, including on an internal bounce.
vec3 to_piece(vec3 p, int owner, int piece) {
    float from = owner==0 ? neck : traits[1].x;
    float to = piece==0 ? neck : traits[1].x;
    p.y -= from;
    p *= cores[owner].w/cores[piece].w;
    p.y += to;
    return p;
}

vec4 point_exit(vec3 p, vec3 d, int owner) {
    vec4 hit = escape(p,d,widths[owner],crowns[owner],cuts[owner],traits[owner].x);
    vec4 plane = breaks[owner];
    float speed = dot(plane.xyz,d);
    if (speed>0.00001) {
        float travel = max(0.0002,(plane.w-dot(plane.xyz,p))/speed);
        if (travel<hit.w) hit = vec4(plane.xyz,travel);
    }
    return hit;
}

float point_gap(vec3 p, int owner, float height) {
    vec4 plane = breaks[owner];
    float gap = rim_gap(p,widths[owner],crowns[owner],cuts[owner],height);
    if (plane.y>0.0) {
        vec4 r = widths[owner];
        vec4 crown = crowns[owner];
        vec3 a = axes(p-vec3(crown.x,0,crown.y));
        float side = lo(abs(r.xyz-abs(axes(p))));
        float tip = lo(abs(height-p.y-max(a*crown.z,-a*crown.w)));
        float chip = abs(cuts[owner].w-dot(cuts[owner].xyz,p));
        gap = min(gap,max(abs(plane.w-dot(plane.xyz,p)),min(chip,min(side,tip))));
    }
    return gap;
}

vec4 sceptre_exit(vec3 p, vec3 d, int owner) {
    float level = owner==0 ? neck : traits[1].x;
    int piece = p.y>=level ? 0 : 1;
    float travel = 0.0;
    if (abs(d.y)>0.00001) {
        float t = (level-p.y)/d.y;
        if (t>0.0) {
            vec3 aperture = to_piece(p+t*d,owner,1);
            if (hi(abs(axes(aperture)))<widths[1].x) {
                travel = t;
                piece = 1-piece;
            }
        }
    }
    vec3 start = to_piece(p+travel*d,owner,piece);
    vec4 hit = point_exit(start,d,piece);
    hit.w = travel+hit.w*cores[piece].w/cores[owner].w;
    return hit;
}

// Follow the outgoing ray to a neighbouring point, or to the actual bed.
// The XZ test rejects whole prisms before testing the individual facets.
// A single secondary intersection avoids recursive transparency layers.
vec4 beyond(vec3 p, vec3 d, int owner) {
    float limit = min(7.0,rock_hit(p,d,7.0));
    int found = -1;
    vec3 entry = vec3(0);
    vec3 exit_p = vec3(0);
    for (int i=0;i<16;++i) {
        if (i>=count) break;
        if (i==owner) continue;
        vec4 c = cores[i];
        vec4 q = spins[i];
        vec3 a = rotate_by(q,p-c.xyz)/c.w;
        vec3 v = rotate_by(q,d);
        float near_t = clamp(-dot(a.xz,v.xz)/max(0.00001,dot(v.xz,v.xz)),0.0,limit/c.w);
        vec2 lateral = a.xz+near_t*v.xz;
        if (dot(lateral,lateral)>1.42) continue;
        vec4 r = widths[i];
        vec2 t = prism(a,v,r.xyz);
        t.x = max(t.x,0.0);
        if (t.y<=t.x || t.x*c.w>=limit) continue;
        t = cap_span(t,a,v,crowns[i],traits[i].x);
        t = trim(t,a.y-axes(a)*r.w,axes(v)*r.w-v.y);
        t = trim(t,a.y+axes(a)*r.w,-axes(v)*r.w-v.y);
        if (neck>0.0 && i==0) t = trim(t,vec3(a.y-neck),vec3(-v.y));
        vec4 chip = cuts[i];
        float f = dot(v,chip.xyz);
        if (abs(f)>0.00001) {
            float cut = (chip.w-dot(a,chip.xyz))/f;
            if (f>0.0) t.y = min(t.y,cut);
            else t.x = max(t.x,cut);
        }
        vec4 plane = breaks[i];
        float speed = dot(v,plane.xyz);
        if (abs(speed)>0.00001) {
            float at = (plane.w-dot(a,plane.xyz))/speed;
            if (speed>0.0) t.y = min(t.y,at);
            else t.x = max(t.x,at);
        }
        if (t.y>t.x && t.x*c.w<limit) {
            found = i;
            limit = t.x*c.w;
            entry = a+v*t.x;
            exit_p = a+v*t.y;
        }
    }
    if (found<0) {
        if (limit<7.0) return vec4(floor_color(p+limit*d),1.0);
        return vec4(0);
    }
    vec4 r = widths[found];
    vec4 crown = crowns[found];
    vec4 prop = traits[found];
    vec3 ax = axes(exit_p);
    vec3 dist = r.xyz-abs(ax);
    vec3 n = normal_for(minimum_axis(dist)*sign(ax));
    vec3 x = axes(exit_p-vec3(crown.x,0,crown.y));
    if (lo(dist)>0.0001) {
        vec3 slopes = mix(vec3(-crown.w),vec3(crown.z),step(vec3(0),x));
        n = normalize(normal_for(minimum_axis(-x*slopes)*slopes)+vec3(0,1,0));
    }
    vec4 s = spins[found];
    if (abs(dot(exit_p,breaks[found].xyz)-breaks[found].w)<0.0001) n = breaks[found].xyz;
    vec3 rear = rotate_by(vec4(-s.xyz,s.w),n);
    vec3 light = frame*rotate_by(vec4(-spin.xyz,spin.w),reflect(d,rear));
    float edge = 1.0-smoothstep(0.004,0.076,point_gap(exit_p,found,prop.x));
    vec3 g = textureLod(veils,(entry.xy+vec2(0.71,0.43)*entry.z)*0.38+prop.y,1.3).rgb;
    float fog = smoothstep(0.13,0.81,g.r)*prop.z;
    vec3 col = SILVER*(0.024+0.148*fog+0.104*edge+0.045*g.g);
    col += studio(light)*(0.054+0.034*fog+0.061*edge);
    return vec4(col,smoothstep(0.0,0.11,length(exit_p-entry)));
}

// A feather of healed fracture on an inclined, finite plane. Intersect
// before evaluating its field: two faces show two displaced slices.
vec4 feather(vec3 p, vec3 d, float reach, vec3 across, float seed, bool iris, float lod) {
    float slope = (seed-0.5)*1.74;
    if (iris) slope += seed>0.5 ? 0.39 : -0.39;
    vec3 u = normalize(across+vec3(0,slope,0));
    vec3 v = normalize(vec3(0,1,0)-u*u.y+cross(across,vec3(0,1,0))*(0.17+seed*0.42));
    vec3 n = cross(u,v);
    vec3 origin = p-vec3(0,cell.w*(iris ? 0.53 : 0.31+seed*0.25),0);
    float den = dot(d,n);
    float t = (0.32*seed-0.16-dot(origin,n))/(den+(den<0.0 ? -0.0001 : 0.0001));
    float mask = smoothstep(0.0,0.075,min(t,reach-t))*smoothstep(0.04,0.31,abs(den));
    vec3 q = origin+d*clamp(t,0.0,reach);
    vec2 uv = vec2(dot(q,u),dot(q,v));
    vec3 frost = textureLod(veils,uv*vec2(0.22,0.29)+seed,lod).rgb;
    float lacy = textureLod(striae,uv*vec2(0.17,0.42)-seed,lod+0.87).b;
    uv.y += 0.31*uv.x*uv.x+0.21*(frost.r-0.5)+0.048*(frost.g-0.5);
    float width = iris ? 0.46+0.22*seed : 0.39;
    float radius = length(vec2(uv.x*(iris ? 0.76 : 0.93),uv.y/width));
    float torn = radius+0.38*(frost.g-0.5)+0.19*(lacy-0.5);
    mask *= 1.0-smoothstep(0.63,1.13,torn);
    float lip = 1.0-smoothstep(0.001,0.039,abs(torn-0.81));
    float split = 1.0-smoothstep(0.001,0.025,abs(uv.y+0.22*width-0.045*frost.g));
    float detail = 0.16*lip+0.38*split+1.07*lacy+0.32*frost.b;
    vec3 col = SILVER*(0.011+detail*0.48);
    if (iris) {
        float fringe = 0.66*uv.x+0.74*uv.y-0.49*radius+0.13*frost.r+0.067*frost.g;
        float hue = fringe*(0.55+0.48*abs(den))+seed*1.19+0.63*abs(den);
        vec3 fire = 0.5+0.49*cos(6.283185*(hue+vec3(0.02,0.695,0.36)));
        float gaps = smoothstep(0.24,0.82,0.60*frost.r+0.40*frost.g+0.36*lacy);
        col += fire*fire*(0.13+0.54*gaps)*(1.02-0.32*radius);
        mask *= min(0.93,0.29+0.79*gaps+0.35*detail);
    } else {
        mask *= min(1.0,0.16+1.55*detail);
    }
    return vec4(col,mask);
}

#include "res://shaders/astra/common/dendrite.gdshaderinc"
#include "res://shaders/astra/common/phantom.gdshaderinc"

vec4 green_dust(vec3 s, float rise, float buried, float ridge, float seed, float size, float lod) {
    float head = 1.0-smoothstep(0.02,0.18,buried);
    float summit = (1.0-smoothstep(0.016,0.16,ridge))*head;
    vec2 uv = vec2(s.x+0.59*s.z,s.y-0.48*s.z)/size;
    vec3 deposit = textureLod(veils,uv*0.41+seed,lod).rgb;
    vec3 moss = textureLod(veils,uv*1.46-seed,lod+0.90).rgb;
    float glint = textureLod(striae,uv*0.41,lod+0.64).b;
    float patches = 0.51*deposit.r+0.26*deposit.g+0.34*moss.g+0.23*glint;
    float hem = 1.0-smoothstep(0.0,0.13,abs(buried-0.18+0.049*deposit.g));
    float hanging = 1.0-smoothstep(0.75,1.74,rise+0.46*deposit.g);
    float dust = smoothstep(0.39,0.78,patches+0.14*head);
    float bright = smoothstep(0.35,0.89,patches+0.14*hem+0.11*head-0.055*rise);
    vec3 colour = mix(vec3(0.002,0.018,0.014),vec3(0.032,0.169,0.079),bright*bright);
    colour += vec3(0.29,0.46,0.125)*(0.26*glint+0.45*deposit.b+0.27*moss.b+0.20*summit);
    colour += vec3(0.063,0.108,0.061)*hem*bright;
    float worn = smoothstep(0.11,0.51,0.47*deposit.r+0.29*deposit.g+0.33*moss.g);
    float mask = clamp((0.25+0.60*head+0.37*hem+0.39*hanging)*dust+0.13*head,0.0,0.96);
    mask *= 0.19+0.81*worn;
    return vec4(colour,mask);
}

// Determine visibility at the actual deposit, never by sliding it onto
// the current exit plane or the bed hit of the refracted background ray.
vec4 ghost_surface(vec3 s, vec4 old, float top, float size, float seed, float lod) {
    float below = top-s.y;
    float clearance = min(s.y-max(neck,widths[0].w*hi(abs(axes(s)))),
        min(cuts[0].w-dot(s,cuts[0].xyz),breaks[0].w-dot(s,breaks[0].xyz)));
    if (below>2.0*size || clearance<=0.0) return vec4(0);
    if (!free_crystal) {
        vec3 pos = cores[0].xyz+rotate_by(spin,s)*cores[0].w;
        float bed_h = textureLod(profile,0.5+pos.xz/(2.52*bed.xy),0.0).r;
        clearance = min(clearance,(pos.y-dot(pos.xz,bed.zw)-(bed_h-0.5)/1.75)/cores[0].w);
    }
    vec3 x = axes(s-vec3(old.x,0,old.y));
    vec3 f = max(x*old.z,-x*old.w);
    float ridge = hi(f)-max(min(f.x,f.y),min(max(f.x,f.y),f.z));
    float gap = abs(below-hi(f));
    vec4 dust;
    if (phantom_style==0) {
        dust = green_dust(s,below/size,gap,ridge,seed,size,lod);
    } else {
        vec2 uv = (s.xy+s.z*vec2(0.71,-0.46))/size;
        vec3 grain = textureLod(veils,uv*0.89,lod).rgb;
        vec3 tint = phantom_style==1 ? vec3(1.0,0.98,0.91) : vec3(0.62,0.81,1.0);
        dust = phantom_layer(below,gap,ridge,grain,tint,size);
    }
    dust.a *= smoothstep(0.0,0.075,clearance)*(1.0-smoothstep(1.60,2.0,below/size));
    return dust;
}

vec4 quartz_phantom(vec3 p, vec3 d, vec4 r, vec4 crown, float seed, float size, float top, float lod) {
    vec4 old = vec4(crown.xy*size,crown.zw);
    vec2 h = cap_span(prism(p,d,r.xyz*size),p,d,old,top);
    if (h.y<=max(h.x,0.0)) return vec4(0);
    vec4 a = ghost_surface(p+h.x*d,old,top,size,seed,lod);
    vec4 b = ghost_surface(p+h.y*d,old,top,size,seed,lod);
    a.a *= smoothstep(0.0,0.042,h.x);
    b.a *= smoothstep(0.0,0.042,h.y);
    return phantom_pair(a,b,h.y-h.x);
}

// Iron-rich fissures and thin, more oxidised veils. The atlas stores only
// the branching deposit. A wider footprint gives a halo of fine sediment.
vec4 plume_sheet(vec3 p, vec3 d, float reach, vec3 u, vec3 origin, vec2 scale,
                 float id, float lod, float wash, out float depth) {
    vec3 n = cross(u,vec3(0,1,0));
    float den = dot(d,n);
    depth = reach;
    if (abs(den)<=0.05) return vec4(0);
    float t = dot(origin-p,n)/den;
    if (t<=0.0 || t>=reach) return vec4(0);
    float mask = smoothstep(0.0,0.052,min(t,reach-t))*smoothstep(0.05,0.38,abs(den));
    vec3 x = p+d*t-origin;
    vec2 h = vec2(dot(x,u),x.y)/scale+vec2(0.5,0);
    h.x += (0.50-traits[0].z)*0.32*h.y;
    if (any(lessThanEqual(h,vec2(0.0))) || any(greaterThanEqual(h,vec2(1.0)))) return vec4(0);
    vec2 tile = vec2(mod(id,2.0),floor(0.5*id));
    vec3 rust = textureLod(veils,h*vec2(0.89,0.73)+tile*0.207,lod).rgb;
    // Wisps sweep out from the main spine. Tear the edges into fine bands.
    h.x += wash*(0.095*(rust.r-0.5)+0.085*sin(6.7*h.y+id));
    float fade = min(min(h.x,1.0-h.x),min(h.y,1.0-h.y));
    mask *= smoothstep(0.012,0.093,fade);
    vec2 uv = (clamp(h,vec2(0.039),vec2(0.961))+tile)*0.5;
    float iron = textureLod(striae,uv,lod+0.68).a;
    float stain = textureLod(striae,uv,clamp(lod+3.1,4.2,6.0)).a;
    float lace = textureLod(striae,h*vec2(0.63,0.29)+rust.r*0.021+id*0.39,lod).b;
    float branch = smoothstep(0.036,0.62,iron);
    float veil = smoothstep(0.017,0.32,stain)*clamp(0.09+1.86*lace+0.39*rust.b,0.0,1.0);
    float dust = mix(0.32,0.91,wash)*veil;
    mask *= min(0.98,branch*(0.96-0.43*wash)+dust);
    float edge = max(0.0,iron-stain)*(1.0-branch);
    float age = 0.53*h.y+0.32*rust.g+0.28*rust.r-0.31*iron+0.23*wash;
    vec3 red = mix(vec3(0.067,0.002,0.001),vec3(0.55,0.064,0.009),smoothstep(0.06,0.52,age));
    float foil = smoothstep(0.49,0.89,age+0.26*lace+0.58*edge+0.13*rust.b);
    red = mix(red,vec3(1.23,0.57,0.072),foil);
    float light = 0.72+0.22*dot(frame*n,vec3(-0.49,0.56,0.48))+0.32*rust.g;
    depth = t;
    return vec4(red*mask*light*exp2(-0.52*t),mask);
}

// Order premultiplied layers along the ray. Crossing branches can hide
// more distant ones while open patches still show the veils behind them.
void order_oxide(inout vec4 a, inout float ta, inout vec4 b, inout float tb) {
    if (ta>tb) {
        vec4 c = a;
        a = b;
        b = c;
        float t = ta;
        ta = tb;
        tb = t;
    }
}

vec4 fire_plume(vec3 p, vec3 d, float reach, vec3 u, float seed, float lod) {
    vec3 w = cross(u,vec3(0,1,0));
    vec3 root = vec3(0,cell.w*(0.20+0.083*seed),0);
    float tile = min(3.0,floor(seed*4.0));
    vec3 stem = normalize(u+w*(seed-0.5)*0.78);
    vec3 left = normalize(0.61*u+0.79*w);
    vec3 right = normalize(0.67*u-0.74*w);
    float ta, tb, tc, te, tf;
    vec4 a = plume_sheet(p,d,reach,stem,root,vec2(2.07,cell.w*(0.69-0.092*seed)),tile,lod,0.0,ta);
    vec4 b = plume_sheet(p,d,reach,left,root-u*0.36-w*0.14,vec2(1.39,cell.w*0.48),mod(tile+1.0,4.0),lod,0.25,tb);
    vec4 c = plume_sheet(p,d,reach,right,root+u*0.34+w*0.22,vec2(1.47,cell.w*0.55),mod(tile+3.0,4.0),lod,0.51,tc);
    vec3 high = root+vec3(0,0.12*cell.w,0);
    vec4 e = plume_sheet(p,d,reach,normalize(u-0.23*w),high-u*0.26+w*0.43,
                         vec2(1.62,cell.w*0.49),mod(tile+2.0,4.0),lod,1.0,te);
    vec4 f = plume_sheet(p,d,reach,normalize(u+0.41*w),root+u*0.21-w*0.44,
                         vec2(1.71,cell.w*0.61),mod(tile+1.0,4.0),lod,0.83,tf);
    order_oxide(a,ta,b,tb);
    order_oxide(e,te,f,tf);
    order_oxide(c,tc,f,tf);
    order_oxide(c,tc,e,te);
    order_oxide(a,ta,e,te);
    order_oxide(a,ta,c,tc);
    order_oxide(b,tb,f,tf);
    order_oxide(b,tb,e,te);
    order_oxide(b,tb,c,tc);
    vec4 out_col = a+(1.0-a.a)*(b+(1.0-b.a)*(c+(1.0-c.a)*(e+(1.0-e.a)*f)));
    return vec4(out_col.rgb/max(0.0001,out_col.a),out_col.a);
}

uniform vec4 needles[28]; // origins and hair radii in prism units
uniform vec4 stems[28];   // chord vectors and optional break positions
uniform vec4 bends[28];   // deflection at the apex of a bow or kink

// Project onto the plane perpendicular to the refracted ray. A chord
// bounds each fibre, so only nearby hairs need a curved intersection.
vec4 silk(vec3 p, vec3 d, float reach, float pixel) {
    vec4 col = vec4(0.0);
    float nearest = reach;
    for (int i=0;i<28;++i) {
        vec4 a = needles[i];
        vec4 b = stems[i];
        vec4 bow = bends[i];
        vec3 delta = p-a.xyz;
        vec3 span = b.xyz-d*dot(b.xyz,d);
        vec3 projected = delta-d*dot(delta,d);
        float inv = 1.0/max(0.00001,dot(span,span));
        float t = clamp(dot(projected,span)*inv,0.0,1.0);
        vec3 miss = projected-span*t;
        if (dot(miss,miss)>2.0*(dot(bow.xyz,bow.xyz)+sq(pixel+a.w))) continue;

        float k = max(0.24,bow.w);
        float shape = bow.w>0.0 ? min(t/k,(1.0-t)/(1.0-k)) : 4.0*t*(1.0-t);
        float slope = bow.w>0.0 ? (t<k ? 1.0/k : -1.0/(1.0-k)) : 4.0-8.0*t;
        vec3 bend = bow.xyz-d*dot(bow.xyz,d);
        vec3 tangent = span+slope*bend;
        t = clamp(t+dot(miss-shape*bend,tangent)/max(0.00001,dot(tangent,tangent)),0.0,1.0);
        shape = bow.w>0.0 ? min(t/k,(1.0-t)/(1.0-k)) : 4.0*t*(1.0-t);
        vec3 at = b.xyz*t+bow.xyz*shape-delta;
        float depth = dot(at,d);
        if (depth<=0.0 || depth>=reach) continue;
        float dist = length(at-depth*d);
        float radius = a.w*(1.0-0.77*smoothstep(0.47,1.0,t));
        if (dist>=radius+pixel) continue;

        float aa = 1.0-smoothstep(max(0.0,radius-pixel),radius+pixel,dist);
        float coverage = aa*min(1.0,1.72*radius/pixel);
        coverage *= smoothstep(0.018,0.052,abs(b.w-t))*smoothstep(0.0,0.058,min(depth,reach-depth));
        coverage *= exp2(-depth*(0.39+0.32*traits[0].z));
        vec3 axis = normalize(frame*(b.xyz+slope*bow.xyz)+vec3(0.00001));
        float id = float(i);
        float sheen = 0.5+0.5*cos(6.7*t+id*3.4+1.9*sin(4.0*t+id));
        float flash = 1.0-abs(dot(axis,normalize(vec3(-0.74,0.32,0.71))));
        float thread = 1.0-smoothstep(0.0,0.75*radius+pixel,dist);
        vec3 metal = mix(vec3(0.31,0.066,0.009),vec3(1.12,0.43,0.047),sheen);
        metal += vec3(1.0,0.64,0.15)*thread*(0.23+1.74*flash*sheen);
        metal += vec3(1.0,0.85,0.46)*sq(sheen*flash)*1.48;
        // Preserve the light of subpixel strands across a dense spray.
        if (depth<nearest) {
            col.rgb = mix(col.rgb,metal,coverage);
            if (coverage>0.05) nearest = depth;
        } else {
            col.rgb += metal*coverage*(1.0-col.a);
        }
        col.a += coverage*(1.0-col.a);
    }
    return vec4(col.rgb/max(0.0001,col.a),col.a);
}

void fragment() {
    int owner = int(round(UV.x));
    float size = UV.y;
    float seed = COLOR.r;
    float haze = COLOR.g;
    float wear = COLOR.a;
    float clarity = 1.0-smoothstep(0.055,0.31,haze+0.12*wear);
    float bubbles = smoothstep(0.49,0.855,haze);
    float bevel = step(0.85,COLOR.b);
    float scar = step(0.21,COLOR.b)-bevel;
    mat3 inverse_frame = transpose(frame);
    vec3 n = normalize(inverse_frame*NORMAL);
    vec3 view = normalize(inverse_frame*VIEW);
    vec4 r = widths[owner];
    vec4 crown = crowns[owner];
    vec3 center = vec3(0,0.5*cell.w,0);
    vec3 p = mix(cell.xyz,center,0.0105);
    float pixel = clamp(0.53*length(fwidth(p)),0.0014,0.094);

    // Quartz growth striae run perpendicular to the c axis, and stop at
    // the prism / rhomb junction. Perturb both reflection and refraction.
    vec3 u = normalize(vec3(n.z+0.00001,0,-n.x));
    vec3 v = cross(n,u);
    vec2 uv = vec2(dot(cell.xyz,u),dot(cell.xyz,v));
    vec2 offset = vec2(seed,haze)+vec2(n.z*0.29,n.x*0.23);
    vec3 steps = texture(striae,uv*vec2(0.32,0.21)+offset).rgb;
    vec3 pits = texture(striae,uv.yx*0.49-offset).rgb;
    vec3 hill = texture(veils,uv*0.24+offset).rgb;
    float side = (1.0-smoothstep(0.04,0.22,abs(n.y)))*(1.0-bevel);
    float etched = smoothstep(0.60,1.03,0.49*wear+0.59*hill.r+0.34*scar);
    float ridge = (steps.r-0.502)*side;
    vec2 slope = vec2(steps.g,pits.g)-0.502;
    slope *= (0.024+wear*0.076+0.16*scar+0.12*etched);
    slope.y += ridge*(0.18+0.27*wear);
    vec2 bow = vec2(uv.x,uv.y-0.51*cell.w*side)*(0.004+0.023*wear)*(seed-0.41);
    slope += bow+(hill.rg-0.50)*(0.014+0.026*wear);
    vec3 relief = (u*slope.x+v*slope.y)*smoothstep(0.04,0.28,dot(n,view));
    // Fine corrugation is brighter in reflection than in transmission.
    // A broad bundle entering the quartz averages several striae steps.
    vec3 entry_n = normalize(n+relief*(0.39+0.29*wear));
    n = normalize(n+relief);

    vec3 d = refract(-view,entry_n,1.0/IOR);
    vec3 channel = p-vec3(0,channel_level*cell.w,0);
    vec4 drop = vec4(0.0);
    float gain = 1.0;
    float front_depth = 0.0;
    float gas_light = 0.0;
    if (owner==0 && cavity.w>0.0) {
        drop = fluid(channel,view,seed,water_tint,d,gain,front_depth,gas_light);
    }
    bool joined = neck>0.0 && owner<2;
    vec4 hit = joined ? sceptre_exit(p,d,owner) : point_exit(p,d,owner);
    vec3 travel = rotate_by(spin,d)*size;
    float floor_t = rock_hit(site,travel,hit.w);
    bool buried = floor_t<hit.w;
    if (buried) hit.w = floor_t;
    vec3 far_p = p+hit.w*d;
    vec3 mirror = reflect(d,hit.xyz);
    float bounce = buried ? 0.0 : 1.0-smoothstep(0.738,0.785,dot(hit.xyz,d));
    vec4 second = vec4(hit.xyz,0.0);
    vec3 turn = site+travel*hit.w;
    vec3 next = rotate_by(spin,mirror)*size;
    if (bounce>0.0) {
        vec3 start = far_p-0.0006*hit.xyz;
        second = joined ? sceptre_exit(start,mirror,owner) : point_exit(start,mirror,owner);
        float other = rock_hit(turn,next,second.w);
        if (other<second.w) {
            buried = true;
            second.w = other;
        }
    }
    vec3 back = far_p+mirror*(second.w*bounce);
    vec3 last = normalize(mix(d,mirror,bounce));
    vec3 rear = normalize(mix(hit.xyz,second.xyz,bounce)+last*0.0001);
    vec3 outgoing = refract(last,-rear,IOR);
    float trapped = 1.0-step(0.01,dot(outgoing,outgoing));
    if (trapped>0.0) outgoing = reflect(last,rear);
    vec3 exit_site = turn+next*(second.w*bounce);
    vec4 far_light;
    if (buried) far_light = vec4(floor_color(exit_site),1.0);
    else far_light = beyond(exit_site,rotate_by(spin,outgoing),owner);

    float reach = hit.w+second.w*bounce;
    float length_in_stone = reach*(0.15+1.6*size);
    vec3 mid = p+d*(0.5*hit.w);
    vec3 sample_a = p+d*(0.21*hit.w);
    vec3 field = texture(veils,(mid.xy+mid.z*vec2(0.63,-0.87))*0.31+seed).rgb;
    vec3 mist = texture(veils,(sample_a.zy+sample_a.x*vec2(0.61,0.57))*0.36-haze).rgb;
    vec3 rear_grain = texture(veils,(back.xy+back.z*vec2(-0.74,0.49))*0.31+seed).rgb;
    float height = mid.y/cell.w;
    float base = free_crystal ? 0.0 : (1.0-smoothstep(0.03,0.38,height+0.16*(field.r-0.5)));
    float drift = 0.42*field.r+0.38*mist.r+0.20*rear_grain.g;
    float plume = smoothstep(0.58,0.92,drift+0.22*haze+0.042*base);
    float water = length_in_stone*(0.45+0.43*field.r+0.31*mist.g);
    // Fine bubbles follow an earlier growth front. Estimate its distance
    // halfway through the refracted chord. Even milky points keep a clear tip.
    float milky = 0.0;
    if (bubbles>0.0) {
        vec3 summit_axes = axes(mid-vec3(crown.x,0,crown.y)*0.67);
        float height_on_cap = (mid.y+hi(max(summit_axes*crown.z,-summit_axes*crown.w)))/cell.w;
        float tier = height_on_cap+0.11*mist.r-0.18*field.r-0.19*seed;
        float band = 1.0-smoothstep(0.014,0.17,abs(tier-0.53));
        float snow = smoothstep(0.31,0.79,drift+0.19*mist.g);
        milky = bubbles*(0.021+0.11*plume+0.69*band*snow);
    }
    float density = 0.003+0.066*haze+0.83*base+plume*(0.085+0.86*haze);
    float fog = 1.0-exp2(-water*(density+milky));
    vec3 dye = mix(vec3(0.53,0.21,0.075),vec3(0.085,0.184,0.31),quartz_tint*quartz_tint);
    if (zoned) {
        float z = mix(height,p.y/cell.w,0.42);
        float foot_zone = growth_zones(z,field.r,seed,vec3(1.47,1.81,2.1),vec3(0.68,0.94,0.14),dye);
        fog = mix(fog,0.94,foot_zone*smoothstep(0.0,0.75,water));
    }
    float change = 0.0;
    // Both sceptre pieces share the phase, each in its own prism coordinates.
    bool anomalous = anomaly>=0.0 && (owner==0 || joined);
    if (anomalous) dye = eclipse_density(view,d,dye,change);
    vec3 trans = exp2(-water*dye);
    vec3 sky = frame*outgoing;
    vec3 turn_light = frame*mirror;
    vec3 wall = frame*rear;
    vec3 facing = frame*reflect(-view,n);
    vec3 pivot = frame*rotate_by(vec4(-spin.xyz,spin.w),site-vec3(0,0.61,0));
    vec3 room = studio(normalize(sky+0.32*pivot+0.17*(frame*(back-center))*size));
    float level = clamp(0.43+0.39*wall.y-0.20*wall.x+0.24*turn_light.y+0.29*(field.g-0.5),0.0,1.0);
    vec3 silk_light = mix(vec3(0.60,0.79,1.0),vec3(1.0,0.91,0.74),quartz_tint);
    vec3 deep = vec3(0.005,0.008,0.018)+silk_light*(0.004+0.046*level*level+0.014*rear_grain.g);
    deep += room*(0.057+0.061*bounce+0.029*trapped);
    vec3 body = trans*mix(deep,far_light.rgb,far_light.a);
    body += trans*studio(normalize(turn_light+0.42*pivot))*(0.012+0.018*bounce)*(0.6+0.63*field.r);
    float gap = point_gap(far_p,owner,cell.w);
    if (joined) {
        int piece = far_p.y>=(owner==0 ? neck : traits[1].x) ? 0 : 1;
        vec3 end_p = to_piece(far_p,owner,piece);
        // The open end of the shaft is not a reflecting rear edge.
        float top = traits[piece].x+(piece==1 ? 2.0 : 0.0);
        gap = point_gap(end_p,piece,top);
    }
    float edge = 1.0-smoothstep(0.0,0.059+0.68*pixel,gap);
    float seam = 1.0-smoothstep(0.0,0.013+pixel,abs(gap-0.059));
    float catch_light = 0.18+0.62*level+0.30*rear_grain.g+0.13*bounce;
    if (!buried) body += trans*SILVER*(sq(edge)*0.42+seam*0.062)*catch_light;
    float alpha = 0.63+0.24*bounce+0.32*far_light.a+0.20*fog;
    vec3 across = rotate_by(spins[owner],vec3(0,0,1));
    across = normalize(vec3(across.z+0.0001,0,-across.x));
    bool special = owner==0;
    bool iris = special && inclusion==3;
    float lod = clamp(log2(pixel*194.0),0.4,4.6);
    vec4 veil = feather(p,d,hit.w,across,seed,iris,lod);
    float film = veil.a*(iris ? 1.0 : (0.12+0.87*haze)*(1.0-0.85*clarity));
    body = mix(body,body*(iris ? 0.24 : 0.67)+veil.rgb*sqrt(trans),film);
    alpha += 0.31*film;
    if (special && inclusion==2 && phantom_style==0) {
        vec4 old = quartz_phantom(p,d,r,crown,seed,0.70,cell.w*(0.71+0.065*seed),lod);
        vec4 inner = quartz_phantom(p,d,r,crown,1.0-seed,0.46,cell.w*(0.48+0.086*seed),lod);
        body = mix(body,inner.rgb*1.15+0.068*body,inner.a);
        body = mix(body,old.rgb+0.080*body,old.a);
        fog *= 1.0-0.63*max(inner.a,old.a);
        alpha += 0.34*max(inner.a,old.a);
    }
    if (special && inclusion==2 && phantom_style!=0) {
        float head = cell.w*(0.71+0.083*seed);
        vec4 old = quartz_phantom(p,d,r,crown,seed,0.69,head,lod);
        if (phantom_style==3) {
            vec4 inner = quartz_phantom(p,d,r,crown,seed,0.48,head*0.78,lod);
            body = mix(body,inner.rgb*sqrt(trans),inner.a*0.76);
        }
        body = mix(body,old.rgb*sqrt(trans)+body*0.22,old.a);
        fog *= 1.0-0.84*old.a;
        alpha += 0.35*old.a;
    }
    if (special && inclusion==1) {
        vec4 gold = silk(p,d,hit.w,pixel);
        body = mix(body,gold.rgb*sqrt(trans),gold.a);
        fog *= 1.0-0.56*gold.a;
        alpha += 0.48*gold.a;
    }
    if (special && inclusion==4) {
        vec4 iron = fire_plume(p,d,hit.w,across,seed,lod);
        body = mix(body,iron.rgb+body*0.067,iron.a);
        fog *= 1.0-0.68*iron.a;
        alpha += 0.44*iron.a;
    }
    if (special && inclusion==5) {
        vec4 tree = dendrite(p,d,hit.w,across,cell.w,pixel);
        body = mix(body,tree.rgb*sqrt(trans),tree.a);
        fog *= 1.0-0.91*tree.a;
        alpha += 0.46*tree.a;
    }
    if (anomalous) {
        body = eclipse(body,channel,d,hit.w,1.0,water*dye,silk_light,fog,change,seed);
        alpha += 0.17;
    }
    vec3 milk = mix(SILVER,vec3(1.0,0.96,0.86),quartz_tint*0.58);
    float cloud = clamp(0.15+0.39*level+0.24*field.g-0.19*far_light.a,0.053,0.75);
    body = mix(body,milk*(cloud+0.145*milky),fog*(0.73+0.10*bubbles));
    body += SILVER*mist.b*water*0.15*(0.28+haze)*(1.0-0.88*clarity);
    if (drop.a>0.0) {
        vec3 filter_color = exp2(-dye*water*front_depth/max(reach,0.001));
        body = mix(body,body*gain+filter_color*(drop.rgb+gas_light*(1.0-0.58*fog)),drop.a);
        alpha = mix(alpha,0.97,drop.a);
    }
    if (limonite) {
        float depth = min(0.5*hit.w,0.083+0.15*scar);
        vec3 layer = site+travel*depth;
        float bed_height = textureLod(profile,0.5+layer.xz/(2.52*bed.xy),0.0).r;
        float rise = layer.y-dot(layer.xz,bed.zw)-(bed_height-0.5)/1.75;
        alpha += 0.32*stain_crystal(layer,rise,size,scar,bevel,level,silk_light,dye,depth,haze,body);
    }
    float frost = etched*(0.12+0.24*steps.b)+scar*(0.23+0.19*hill.r);
    if (!special && size<0.225) {
        float patchiness = smoothstep(0.38,0.74,0.58*hill.r+0.42*wear);
        frost += (1.0-smoothstep(0.13,0.225,size))*patchiness*(0.19+0.39*steps.b);
        frost = min(0.91,frost);
    }
    body = mix(body,milk*(0.23+0.29*hill.g+0.22*facing.y),frost);
    alpha += frost*0.42;

    float grazing = pow(1.0-clamp(dot(view,n),0.0,1.0),5.0);
    vec3 window = studio(normalize(facing+0.49*pivot));
    vec3 spec = window*(0.042+0.12*grazing)*(1.0-0.54*etched-0.16*scar);
    spec += SILVER*(0.112*grazing+bevel*(0.014+0.19*max(0.0,facing.y)));
    spec += SILVER*(abs(ridge)*(0.11+0.23*wear)+0.13*length(slope))*(0.37+0.64*hill.r)*(1.0-0.42*clarity);
    if (irid_area>0.0) spec += rainbow(UV2,uv,dot(view,n),hill,seed,0.92);
    spec *= 1.0-0.52*drop.a;
    body /= (1.0+0.38*hi(body));
    float cover = site.y-dot(site.xz,bed.zw);
    vec2 foot = texture(profile,0.5+site.xz/(2.52*bed.xy)).rg;
    float exposed = (cover-(foot.r-0.5)/1.75)/size;
    float contact = free_crystal ? 1.0 : smoothstep(-0.03,1.21,exposed+0.16*(hill.g-0.5));
    float shade = 0.24+0.76*contact;
    // The last millimetres contain fine matrix fragments in milky quartz.
    vec3 sediment = milk*(0.047+0.12*field.r)+rock_color*(0.24+0.51*mist.g);
    body = mix(body,sediment,(1.0-contact)*(0.43+0.38*foot.g));
    ALPHA = clamp(alpha+0.57*grazing+0.58*hi(spec),0.44,0.995);
    ALBEDO = (body*shade+spec*(0.56+0.44*shade))/(0.14+0.86*ALPHA);
}
