shader_type spatial;
// Quartz resolved as one opaque surface. No screen texture, alpha or sorting.
render_mode unshaded, cull_back;

uniform sampler2D fields : repeat_enable, filter_linear_mipmap;
uniform sampler2D plume_growth : repeat_enable, filter_linear_mipmap;
uniform sampler2D layers : repeat_enable, filter_linear_mipmap;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D profile : repeat_disable, filter_linear;
uniform mat3 slab;
uniform vec2 bed_extent;
uniform int kind;
uniform float mouth;
uniform float phase;
uniform float hue;
uniform float quartz_density;
uniform int zone;
uniform bool green_ghost = false;
uniform bool zoned = false;
uniform bool sceptre = false;
uniform bool free_crystal = false;
uniform int deposit_host = -3;
uniform bool has_iris = false;
uniform vec4 needle_base[13];
uniform vec4 needle_axis[13];
uniform float plume_slant;
uniform int total;
uniform vec4 anchors[12];
uniform vec4 frames[12];
uniform vec4 shapes[12];
uniform vec4 chips[60];
varying vec3 site;
varying vec4 local;
varying flat vec4 spin;
varying flat mat3 frame;

#include "res://shaders/astra/amethyst2_ray.gdshaderinc"
#include "res://shaders/astra/amethyst2_zones.gdshaderinc"

uniform float inner_level;
#define ECLIPSE_MOTION 1.0
#include "res://shaders/astra/common/crystal.gdshaderinc"
#include "res://shaders/astra/common/zoned.gdshaderinc"
#include "res://shaders/astra/common/rainbow.gdshaderinc"
#include "res://shaders/astra/common/sprout.gdshaderinc"
#include "res://shaders/astra/common/phantom.gdshaderinc"
#include "res://shaders/astra/common/dendrite.gdshaderinc"
#include "res://shaders/astra/common/iris_veil.gdshaderinc"

// The green variety settles on the upper rhombs of an earlier amethyst.
// Test both walls independently in crystal space, including chips and rock.
vec4 old_deposit(vec3 q, float top, float delay, float seed, vec3 loss, float t) {
    float below = top-q.y;
    if (below>1.5 || t<=0.0) return vec4(0);
    float clearance = q.y;
    for (int j=0; j<5; ++j) {
        if (float(j)>=shapes[0].w) break;
        clearance = min(clearance,chips[j].w-dot(chips[j].xyz,q));
    }
    if (!free_crystal) {
        vec3 pos = anchors[0].xyz+spin_by(spin,q)*anchors[0].w;
        vec3 bed_coord = mouth<0.0 ? unroll_arc(pos) : slab*pos;
        float bed_h = textureLod(profile,0.5+bed_coord.xz/bed_extent,0.0).r;
        clearance = min(clearance,(bed_coord.y+1.0-1.328125*bed_h)/anchors[0].w);
    }
    vec3 tr = K*triplet(q);
    vec3 f = max(tr,-tr-delay);
    float ridge = high(f)-max(min(f.x,f.y),min(max(f.x,f.y),f.z));
    vec2 uv = q.xy+q.z*vec2(0.47,0.38);
    vec3 grain = textureLod(fields,uv*0.68+seed,0.5).rba;
    vec3 tuft = textureLod(fields,uv*1.72-seed,0.5).gba;
    float light = smoothstep(0.21,0.81,0.51*grain.g+0.69*tuft.g+0.8*tuft.b);
    vec3 moss = mix(vec3(0.011,0.098,0.040),vec3(0.34,0.69,0.16),light);
    vec4 dust = phantom_layer(below,abs(below-high(f)),ridge,grain,moss,0.70);
    dust.rgb *= exp2(-loss*(0.05+0.32*t));
    dust.a *= smoothstep(0.0,0.07,clearance)*(1.0-smoothstep(1.11,1.5,below));
    return dust;
}

vec4 green_shell(vec3 p, vec3 d, float h, float delay, float seed, vec3 loss) {
    float top = inner_level+0.08*seed;
    float height = h<0.0 ? -(2.0*top-abs(h)) : top;
    vec3 start = p-UP*(top-abs(height));
    float a = -travel(start,-d,height,delay*0.70,AP*0.70);
    float b = travel(start,d,height,delay*0.70,AP*0.70);
    if (b<=max(a,0.0)) return vec4(0);
    vec4 near_side = old_deposit(p+a*d,top,delay*0.70,seed,loss,a);
    vec4 far_side = old_deposit(p+b*d,top,delay*0.70,seed,loss,b);
    return phantom_pair(near_side,far_side,b-a);
}

#include "res://shaders/astra/common/planet.gdshaderinc"

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    spin = CUSTOM1;
    frame = mat3(normalize(m*spin_by(spin,vec3(1,0,0))),
                 normalize(m*spin_by(spin,vec3(0,1,0))),
                 normalize(m*spin_by(spin,vec3(0,0,1))));
    site = VERTEX;
    local = CUSTOM0;
}

// A finite softbox seen by a facet or through an opposite window.
float quartz_panel(vec3 r,vec3 look,vec3 u,vec2 span,float width) {
    vec2 position = abs(vec2(dot(r,u),dot(r,cross(look,u))));
    vec2 mask = 1.0-smoothstep(span,span+width,position);
    float fade = 1.0-0.54*smoothstep(0.0,1.0,length(position/(span+width)));
    return mask.x*mask.y*fade*smoothstep(0.13,0.65,dot(r,look));
}

vec3 room(vec3 r,float blur) {
    float left = quartz_panel(r,vec3(-0.74,0.49,0.457),vec3(0.525,0,0.851),vec2(0.055,0.48),blur);
    float right = quartz_panel(r,vec3(0.955,0.188,-0.23),vec3(0.234,0,0.972),vec2(0.037,0.54),blur);
    float top = quartz_panel(r,vec3(-0.13,0.907,-0.396),vec3(0.95,0.0,-0.312),vec2(0.54,0.055),blur);
    float card = quartz_panel(r,vec3(0.25,-0.19,0.95),vec3(0.967,0,-0.255),vec2(0.058,0.43),blur*1.7);
    float bounce = quartz_panel(r,vec3(-0.83,0.10,-0.54),vec3(-0.545,0,0.837),vec2(0.12,0.28),blur*2.7);
    float sky = 0.13+0.97*smoothstep(-0.21,0.84,r.y)+0.4*max(0.0,-r.z);
    float strip = 1.0-smoothstep(0.04,0.17+blur,abs(r.y+0.19*r.x+0.086));
    return vec3(0.057,0.065,0.092)*(sky+strip*1.43) + vec3(1.0,0.957,0.91)*(left*6.37+card*1.35)
        + vec3(0.74,0.83,1.0)*(right*5.81+top*5.32+bounce*2.24);
}

void fragment() {
    if (grow_on>0.5 && grow_h< -999.0) discard;
    int id = int(round(UV.x));
    float size = UV.y;
    float h = local.w;
    float delay = COLOR.b*0.5;
    float seed = COLOR.r;
    float wear = COLOR.g;
    float scar = smoothstep(0.61,0.95,COLOR.a);
    float bevel = smoothstep(0.18,0.34,COLOR.a)*(1.0-scar);
    vec3 n = normalize(transpose(frame)*NORMAL);
    vec3 eye = normalize(transpose(frame)*VIEW);
    float incidence = clamp(dot(eye,n),0.0,1.0);
    vec3 p = local.xyz*0.99997;
    vec3 tangent = normalize(cross(abs(n.y)>0.88 ? vec3(1,0,0) : UP,n));
    vec3 bitangent = cross(n,tangent);
    vec2 face = vec2(dot(p,tangent),dot(p,bitangent));
    vec4 mark = texture(fields,face*vec2(0.371,0.314)+seed+0.61*n.xz);
    vec3 rolled = tangent*(mark.r-0.5)+bitangent*(mark.g-0.5);
    // Faint interrupted striae across a prism, aligned with its basal plane.
    vec4 terrace = texture(fields,face*vec2(0.203,0.918)+seed*0.86);
    float prism_wall = 1.0-smoothstep(0.09,0.47,abs(n.y));
    rolled += bitangent*(terrace.g-0.5)*prism_wall*0.61;
    float etch = (0.17+wear)*(0.26+0.94*mark.b)+0.19*bevel;
    vec3 bow = tangent*face.x+bitangent*(0.6*face.y);
    n = normalize(n+(rolled*(0.079*etch+scar*0.42)+bow*0.016*wear)*smoothstep(0.0,0.24,incidence));
    // Distance to the next facet. Filter the tiny bevel along the long
    // edges even when it projects to much less than a single pixel.
    vec3 edge_xyz = abs(triplet(p));
    float seam = AP-(dot(edge_xyz,vec3(1))-low(edge_xyz)-high(edge_xyz));
    float footprint = length(fwidth(p));
    float pixel = clamp(0.69*footprint,0.009,0.094);
    float lip = (1.0-smoothstep(0.0,pixel+0.016,seam))*prism_wall*smoothstep(0.066,0.18,size);
    vec3 d = refract(-eye,n,1.0/IOR);
    vec4 drop = vec4(0.0);
    float gain = 1.0;
    float front_depth = 0.0;
    float gas_light = 0.0;
    vec3 violet = mix(vec3(0.29,0.14,0.86),vec3(0.69,0.09,0.62),hue);
    if (id==0 && cavity.w>0.0) {
        drop = fluid(p-UP*inner_level,eye,seed,violet,d,gain,front_depth,gas_light);
    }
    vec4 hit = escape(p,d,h,delay,id);
    vec3 line = size*spin_by(spin,d);
    float bed = ground(site,line,hit.w);
    bool buried = bed<hit.w;
    if (buried) hit.w = bed;
    vec3 turn = p+d*hit.w;
    vec3 mirror = reflect(d,hit.xyz);
    float internal = buried ? 0.0 : 1.0-smoothstep(0.732,0.785,dot(hit.xyz,d));
    vec4 second = hit;
    if (internal>0.0) {
        second = escape(turn-0.0004*hit.xyz,mirror,h,delay,id);
        float other = ground(site+line*hit.w,size*spin_by(spin,mirror),second.w);
        if (other<second.w && internal>0.5) {
            buried = true;
            second.w = other;
        }
    }
    vec3 end = turn+mirror*second.w*internal;
    vec3 last = internal>0.5 ? mirror : d;
    vec3 back = internal>0.5 ? second.xyz : hit.xyz;
    vec3 out_dir = refract(last,-back,IOR);
    float trapped = 1.0-smoothstep(0.726,0.794,dot(last,back));
    if (dot(out_dir,out_dir)<0.001) out_dir = reflect(last,back);
    vec3 origin = site+size*spin_by(spin,end-p);
    float critical = 4.0*internal*(1.0-internal);
    vec3 mid = p+d*hit.w*0.51;
    vec2 cloud = particles(mid,seed);
    vec2 far = particles(end,seed);
    vec2 front = particles(p+d*hit.w*0.206,seed);
    vec2 settle = particles(turn+mirror*second.w*0.43,seed);
    float value = 0.39*zone_density(mid,h,delay,cloud.x,seed)
                + 0.34*zone_density(p+d*hit.w*0.206,h,delay,front.x,seed)
                + 0.27*zone_density(turn,h,delay,far.x,seed);
    float rear = zone_density(turn+mirror*second.w*0.43,h,delay,settle.x,seed);
    float path = hit.w+internal*second.w;
    float optical = hit.w*value+internal*second.w*rear;
    optical *= quartz_density*(0.77+0.47*seed)*(0.87+0.48*size);
    vec3 facets = triplet(mid);
    float tint = hue*0.69+0.23*seed+0.21*(cloud.x-0.5)+0.27*(high(facets)-high(-facets));
    tint = clamp(tint,0.0,1.0);
    vec3 dye = mix(vec3(1.57,2.49,0.471),vec3(1.04,2.98,0.541),tint);
    // The last pulse of growth traps a darker violet phantom beneath
    // the outer facets. Its outline comes from a second cut of the ray.
    float old_scale = 0.68+0.166*seed;
    float old_h = h*old_scale;
    vec3 older = p;
    if (h<0.0) older.y -= abs(h)*0.5*(1.0-old_scale);
    float low_t = max(0.0,-travel(older,-d,old_h,delay*old_scale,AP*old_scale));
    float high_t = min(hit.w,travel(older,d,old_h,delay*old_scale,AP*old_scale));
    float core = max(0.0,high_t-low_t);
    float filled = smoothstep(0.0,0.16,core);
    float phantom = filled*(1.0-smoothstep(0.14,0.53,core));
    optical *= 1.11-0.41*filled;
    optical += phantom*0.53+0.122*max(0.0,hit.w-core);
    if (mouth>0.0) optical *= 0.81;
    // The early shell is less strongly coloured. The roof of its volume
    // makes a broken band with varying optical thickness.
    vec3 boundary = older+clamp(low_t,0.0,hit.w)*d;
    vec3 sides = triplet(boundary);
    float summit = abs(old_h)-boundary.y-max(K*high(sides),K*high(-sides)-delay*old_scale);
    float roof = filled*(1.0-smoothstep(0.022,0.106,summit));
    optical *= 1.0-0.26*roof;
    if (zone==3 && id>=0 && id<4) {
        // A shorter, earlier episode in the neighbouring points. Follow
        // the oblique colour front through both legs of a reflected ray.
        float height = abs(h)*(id==0 ? 0.458+0.087*seed : 0.198+0.236*seed);
        float honey = hit.w*citrine(p,d,hit.w,height,seed);
        if (internal>0.0) honey += internal*second.w*citrine(turn,mirror,second.w,height,seed);
        float gold = honey/max(0.0001,path);
        if (id>0) gold *= 0.11+0.32*seed;
        dye = mix(dye,vec3(0.157,0.82,2.47),gold);
        optical += gold*path*0.478;
    }
    if (id==-2) optical *= 0.35+0.38*seed;
    float milk_band = 0.0;
    if (zoned) {
        float z = level_at(mid,h);
        dye *= 0.52;
        milk_band = growth_zones(z,cloud.x,seed,vec3(2.40,3.8,0.70),vec3(1.41,2.38,0.34),dye);
    }
    float shift = 0.0;
    if (anomaly>=0.0) dye = eclipse_density(eye,d,dye,shift);
    vec3 attenuation = exp2(-dye*optical);
    vec4 through = vec4(0.0);
    if (buried) through = vec4(ground_colour(origin),1.0);
    else if (trapped<0.999 && size>0.079) through = behind(origin,spin_by(spin,out_dir),id,dye);
    vec3 bank = frame*back;
    vec3 light = frame*out_dir;
    vec3 reflected = frame*reflect(last,back);
    float entry = clamp(0.42+0.44*bank.y-0.26*bank.x+0.18*reflected.y-0.22*reflected.x,0.0,1.0);
    float wrap = clamp(0.52+0.38*(frame*mid).y/abs(h)-0.25*(frame*mid).x+0.58*(far.x-0.5),0.0,1.0);
    vec3 windows = room(normalize(light+0.286*frame*(end-0.5*UP*abs(h))),0.087+0.069*wear);
    vec3 sky = vec3(0.034+0.816*entry*entry)+windows*(0.36+0.214*(1.0-wear))*(1.0-0.82*trapped);
    float glow = (0.22+0.55*cloud.x+0.39*far.x)*(0.037+0.24*wrap);
    float level = level_at(mid,h);
    float base = h<0.0 ? 0.0 : 1.0-smoothstep(0.12,0.405,level+0.23*(cloud.x-0.5));
    float cloudy = smoothstep(0.57,1.04,0.64*cloud.x+0.30*front.x+0.23*wear+0.29*base);
    float haze = clamp(0.015+0.09*wear+0.19*cloudy+0.047*internal,0.0,0.71);
    vec3 source = mix(sky,through.rgb,through.a*(buried ? 1.0 : (1.0-trapped)));
    source = mix(source,vec3(glow),haze+0.16*critical);
    vec3 body = source*attenuation;
    vec3 scatter = exp2(-dye*1.34);
    float soft = smoothstep(0.04,0.92,path);
    float bright = clamp(0.43+dot(frame*n,vec3(-0.39,0.51,0.135)),0.13,1.02);
    body += scatter*(1.0-attenuation)*(0.028+0.087*entry+0.14*wrap*wrap)*(0.26+bright);
    body += (scatter+vec3(0.13,0.134,0.15))*cloudy*soft*wear*(0.025+0.077*bright);
    body = mix(body,vec3(0.35,0.301,0.39)*(0.32+0.93*cloud.x+0.35*bright),min(0.76,base*(0.13+0.64*cloudy)));
    if (size>0.104) {
        body += fissure(p,d,hit.w,abs(h),dye*value,seed,wear);
        body += (scatter+vec3(0.18,0.09,0.11))*roof*(0.012+0.056*far.x+0.087*cloud.y);
    }
    float dust = 0.65*front.y+0.99*cloud.y+0.63*far.y;
    body += (vec3(0.23,0.18,0.20)+scatter*0.87)*soft*dust*(0.029+0.21*wear*wear)*(0.44+bright);
    if (zoned) body = mix(body,vec3(0.64,0.55,0.89)*(0.28+0.46*cloud.x+0.24*bright),0.75*milk_band*soft);
    if (zone==1 && id>=0 && id<3) {
        vec4 snow = snow_ghost(p,d,eye,h,delay,id,dye*value,seed,size);
        float strength = id==0 ? 1.0 : 0.21+0.51*seed;
        body = mix(body,snow.rgb,snow.a*strength);
    }
    if (zone==2 && id==0) {
        vec3 across = spin_by(frames[0],vec3(0,0,1));
        across = normalize(vec3(across.z+0.0001,0,-across.x));
        float lod = clamp(log2(clamp(0.53*footprint,0.0014,0.094)*194.0),0.4,4.6);
        vec4 iron = fire_plume(p,d,hit.w,across,seed,lod);
        body = mix(body,iron.rgb+body*0.067,iron.a);
    }
    if (zone>=4 && id>=0 && id<5) {
        float height = abs(h);
        float strength = id==0 ? 1.0 : 0.39+0.38*seed;
        if (zone==4) {
            vec4 bands = chevrons(p,d,hit.w,height,seed,pixel);
            body = body*(1.0-strength*bands.a)+strength*bands.rgb;
        }
        if (zone==5 && id==0) {
            // Pale suspended dust behind the needles separates even the
            // darkest rods from the saturated violet of the termination.
            float milk = smoothstep(0.17,0.51,mid.y/height)*(1.0-smoothstep(0.66,0.88,mid.y/height));
            body += milk*soft*(0.29+cloud.x)*vec3(0.21,0.16,0.23);
            vec4 ink = ink_spray(p,d,hit.w,pixel);
            body = body*(1.0-ink.a)+ink.rgb;
        }
        if (zone==6) {
            vec4 tide = moon_tide(p,d,hit.w,height,seed);
            body = mix(body,tide.rgb,strength*tide.a);
        }
        if (zone==7 && (id==0 || (id<3 && seed>0.38))) {
            vec3 side = spin_by(vec4(-spin.xyz,spin.w),vec3(0,0,1));
            side = normalize(vec3(side.x+0.001,0,side.z));
            vec3 u = cross(UP,side);
            vec3 hub = UP*height*(0.52+0.09*seed)+u*(seed-0.64)*0.46;
            float hand = dot(side,d)>0.0 ? -1.0 : 1.0;
            vec3 offset = (u*(0.35+0.21*seed)+UP*(0.077+0.057*seed)*height+side*0.29)*hand;
            vec4 a = rose_sun(p,d,hit.w,hub-offset,0.39,seed);
            vec4 b = rose_sun(p,d,hit.w,hub,0.59+0.12*seed,seed+0.21);
            vec4 c = rose_sun(p,d,hit.w,hub+offset,0.31,seed-0.34);
            vec4 e = rose_sun(p,d,hit.w,hub-u*(0.53-0.25*seed)+UP*0.083*height+side*0.27,0.24,seed);
            body = mix(body,a.rgb,a.a*strength);
            body = mix(body,b.rgb,b.a*strength);
            body = mix(body,c.rgb,c.a*strength);
            body = mix(body,e.rgb,e.a*strength);
        }
        if (zone==8) {
            vec3 forward = spin_by(vec4(-spin.xyz,spin.w),vec3(0,0,1));
            forward = normalize(vec3(forward.x+0.001,0,forward.z));
            mat3 basis = mat3(cross(UP,forward),UP,forward);
            vec4 flakes = gilt_mica(basis,transpose(basis)*(p-UP*height*0.51),transpose(basis)*d,hit.w,height,seed,pixel);
            body = body*(1.0-strength*flakes.a)+strength*flakes.rgb;
        }
    }
    if (id==-2) {
        float young = 0.28+0.57*cloud.x;
        body = mix(body,vec3(0.31,0.264,0.427)*(0.16+0.52*entry+0.31*bright),young);
    }
    vec3 extinction = dye*optical/max(path,0.001);
    if (id==deposit_host && hit.w>0.0) {
        // Use the entry segment only, already clipped by chips and the bed.
        vec3 face_dir = spin_by(frames[id],vec3(0,0.22,1));
        vec3 across = normalize(vec3(face_dir.z,0,-face_dir.x));
        float px = clamp(0.53*footprint,0.0014,0.094);
        vec3 trans = exp2(-extinction*min(0.35*hit.w,0.48));
        if (has_iris) {
            float lod = clamp(log2(px*194.0),0.4,4.6);
            vec4 veil = iris_veil(layers,plume_growth,abs(h),vec3(0.82,0.75,1.0),1.15,
                                  p,d,hit.w,across,seed,true,lod);
            body = mix(body,0.24*body+veil.rgb*trans,veil.a);
        } else {
            vec4 tree = dendrite(p,d,hit.w,across,abs(h),px);
            body = mix(body,tree.rgb*trans,tree.a);
            haze *= 1.0-0.91*tree.a;
        }
    }
    if (anomaly>=0.0 && (id==0 || (sceptre && id==1))) {
        // Both components see the same clock and colour wave. Stretch
        // the ink along the exposed shaft in its own local coordinates.
        float center = id==0 ? inner_level : 0.40*abs(h);
        float stretch = sceptre ? max(1.0,abs(h)*(id==0 ? 0.35 : 0.31)) : 1.0;
        vec3 scale = vec3(1.0,1.0/stretch,1.0);
        vec3 ray = d*scale;
        body = eclipse(body,(p-UP*center)*scale,normalize(ray),hit.w*length(ray),1.0,
                       extinction*hit.w,violet,haze,shift,seed);
    }
    if (id==0 && green_ghost) {
        vec4 moss = green_shell(p,d,h,delay,seed,extinction);
        body = mix(body,moss.rgb+0.09*body,moss.a);
    }
    if (drop.a>0.0 && front_depth<hit.w) {
        vec3 wet = (drop.rgb+gas_light*(1.0-haze))*exp2(-extinction*front_depth);
        body = mix(body,body*gain+wet,drop.a);
    }
    // Surface effects are restricted to reflected light and the chips.
    vec3 r = frame*reflect(-eye,n);
    float blur = 0.029+0.065*wear+0.16*scar;
    vec3 spec = room(normalize(r+0.68*size*frame*(p-0.50*abs(h)*UP)),blur);
    float grazing = pow(1.0-incidence,5.0);
    float fresnel = 0.045+0.43*grazing;
    spec *= fresnel*(1.06-0.22*etch-0.61*scar);
    spec += vec3(0.078,0.103,0.15)*grazing;
    spec += vec3(0.061,0.063,0.078)*(0.21*etch*length(rolled))*bright;
    spec += vec3(0.071,0.074,0.082)*wear*prism_wall*terrace.a*terrace.b*bright;
    if (irid_area>0.0) {
        // At full coverage the tiny points on a geode share the film.
        // Soften their reflected colour to preserve the violet bed.
        float strength = id<0 ? 0.24+0.36*smoothstep(0.035,0.15,size) : 0.96;
        spec += vec3(0.76,0.94,1.1)*rainbow(UV2,face,incidence,mark.rgb,seed,strength);
    }
    float rim = min(1.0,lip+0.69*bevel);
    float ridge = 0.28+0.44*mark.b+0.16*bright+0.25*grazing;
    spec = mix(spec,vec3(0.081,0.092,0.132)*ridge+min(spec,vec3(0.089)),rim);
    body = mix(body,clamp(body,vec3(0.009,0.005,0.021),vec3(0.148,0.115,0.194)),0.82*bevel);
    body = mix(body,(vec3(0.056,0.036,0.063)+scatter*0.21)*(0.35+1.4*mark.b+0.63*mark.a),0.57*scar);
    vec3 sample_pos = mouth<0.0 ? unroll_arc(site) : slab*site;
    float floor_value = free_crystal ? 0.0 : texture(profile,0.5+sample_pos.xz/bed_extent).r;
    float rise = sample_pos.y-(1.328125*floor_value-1.0);
    if (limonite) {
        float depth = min(0.5*hit.w,0.09+0.11*scar);
        float above = mouth==0.0 ? rise : p.y*size-0.07;
        stain_crystal(site+depth*line,above,size,scar,lip,bright,violet,extinction,depth,haze,body);
    }
    float foot = smoothstep(-0.034,0.045+0.47*size,rise);
    float occlusion = free_crystal ? 1.0 : 0.31+0.69*foot;
    if (mouth<0.0) {
        float outside = smoothstep(0.323,0.539,-sample_pos.y);
        occlusion = mix(occlusion,0.48+0.52*smoothstep(0.15,0.57,level),outside);
    }
    if (mouth>0.0) occlusion *= 0.306+0.99*smoothstep(-0.71,0.16,sample_pos.y);
    float grain = smoothstep(0.014,0.159,size);
    if (planet_id>0 && id==planet_host) {
        planet_trace(body,site,spin_by(spin,d),spin_by(spin,-eye),hit.w*size,dye*optical);
    }
    ALBEDO = ((1.0-fresnel)*body+spec*(0.51+0.49*grain))*occlusion*(0.83+0.17*grain);
    if (grow_on>0.5) ALBEDO += sprout_light(site,rim,VIEW*mat3(VIEW_MATRIX*MODEL_MATRIX));
}
