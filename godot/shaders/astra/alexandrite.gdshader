shader_type spatial;
// Resolve a bent path in one opaque surface. No screen grab or alpha stack.
render_mode unshaded, cull_back;

uniform float lamp : hint_range(0.0,1.0) = 0.0;
uniform float tone;
uniform sampler2D lattice : repeat_enable, filter_linear_mipmap;
#include "res://shaders/astra/alex_bed.gdshaderinc"
#include "res://shaders/astra/alex_ray.gdshaderinc"
#include "res://shaders/astra/alex_interior.gdshaderinc"

varying vec3 site;
varying vec3 local_p;
varying flat vec4 spin;
varying flat mat3 frame;
uniform float phase;
uniform float water_scale = 1.0;
uniform int ghost_style;
uniform bool zoned = false;
#define ECLIPSE_MOTION 1.0
#include "res://shaders/astra/common/crystal.gdshaderinc"
#include "res://shaders/astra/common/phantom.gdshaderinc"
#include "res://shaders/astra/common/rainbow.gdshaderinc"
#include "res://shaders/astra/common/zoned.gdshaderinc"
#include "res://shaders/astra/common/sprout.gdshaderinc"
#include "res://shaders/astra/common/dendrite.gdshaderinc"

// The old crystal has its own termination. Test each surface in place,
// even when the refracted ray is parallel to the broad pinacoid.
vec4 old_face(vec3 v, vec4 h, float salt, float travel, vec3 sigma) {
    vec3 a = abs(v);
    float below = 1.0-v.y;
    float gap = min(below,min(h.x-a.x-v.y,h.y-a.z-v.y));
    gap = min(gap,h.w-a.x-a.z-v.y);
    float edge = min(1.0-max(a.x,a.z),h.z-a.x-a.z);
    vec2 uv = v.xy+v.z*vec2(0.47,0.38);
    vec4 carpet = textureLod(growth,uv*0.48+salt,0.0);
    vec4 tuft = textureLod(growth,uv*1.67+vec2(salt,-salt),0.0);
    vec3 grain = vec3(carpet.b,tuft.b,tuft.a);
    bool green = ghost_style==3;
    vec3 hue = green ? vec3(0.21,0.49,0.075) : vec3(0.74,0.92,1.0);
    vec4 dust = phantom_layer(below,gap,edge,grain,hue,1.0);
    if (green) {
        float island = dot(grain,vec3(0.45,0.42,0.19))+0.22*carpet.a+0.18*v.x-0.15*v.y;
        dust.rgb *= 0.18+0.84*tuft.g;
        dust.a = max(dust.a*0.48,0.94*smoothstep(0.36,0.61,island));
    } else {
        dust.a *= 0.69*(1.0-smoothstep(0.45,1.4,below));
    }
    dust.rgb *= exp2(-sigma*0.72*max(travel,0.0));
    return dust;
}

#include "res://shaders/astra/common/planet.gdshaderinc"

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    site = VERTEX;
    local_p = CUSTOM0.xyz;
    spin = CUSTOM1;
    frame = mat3(normalize(m*spin_by(spin,vec3(1,0,0))),
                 normalize(m*spin_by(spin,vec3(0,1,0))),
                 normalize(m*spin_by(spin,vec3(0,0,1))));
}

float alex_panel(vec3 r,vec3 pole,vec2 size,float blur) {
    vec3 u = normalize(cross(pole,vec3(0,1,0)));
    vec3 v = cross(pole,u);
    vec2 dist = abs(vec2(dot(u,r),dot(v,r)));
    vec2 side = 1.0-smoothstep(size,size+blur,dist);
    return side.x*side.y*smoothstep(0.22,0.64,dot(r,pole));
}

// Finite softboxes register as moving polygons on broad crystal faces.
vec3 studio(vec3 r,float blur) {
    float a = alex_panel(r,vec3(-0.74,0.53,0.415),vec2(0.074,0.37),blur);
    float b = alex_panel(r,vec3(0.89,0.25,0.38),vec2(0.051,0.47),blur*0.81);
    float c = alex_panel(r,vec3(-0.08,0.91,-0.41),vec2(0.55,0.043),blur*0.94);
    float sky = smoothstep(-0.19,0.61,r.y)+0.75*smoothstep(0.46,0.86,-r.z);
    vec3 warm = mix(vec3(1.0,0.962,0.88),vec3(1.17,0.69,0.33),lamp);
    vec3 cool = mix(vec3(0.70,0.87,1.0),vec3(1.0,0.80,0.59),lamp);
    float rim = alex_panel(r,vec3(-0.84,0.14,-0.52),vec2(0.033,0.53),blur*0.68);
    float slit = alex_panel(r,vec3(0.44,0.77,0.44),vec2(0.32,0.025),blur*0.52);
    return (5.94*a+0.215*sky+3.46*slit)*warm + (5.96*b+6.1*c+5.0*rim+0.045)*cool;
}

// Effective Beer coefficients of the two illumination spectra. Facets
// sampling different axes cross over at slightly different lamp levels.
// A vanishingly thin edge transmits the incident light under either sun.
vec3 opacity(vec3 d,vec3 eye,float chromium) {
    vec3 axis = abs(d)*0.63+abs(eye)*0.37;
    float blue = clamp(tone*0.82+0.91*axis.x-0.69*axis.y+0.37*(chromium-0.5),0.0,1.0);
    vec3 day = mix(vec3(3.14,0.82,2.01),vec3(4.53,1.08,1.21),blue);
    vec3 ruby = mix(vec3(0.864,4.62,3.01),vec3(1.05,4.12,1.98),blue);
    // Along the two pleochroic axes the red window overtakes the
    // green at different incident powers. This stays monotone at all
    // orientations and returns the original spectra at both end stops.
    float split = axis.x-axis.y+0.38*(chromium-0.5);
    // Ease the steep response of strongly polarised faces near either end.
    float level = smoothstep(0.0,1.0,lamp);
    float power = level*exp2(clamp(4.35*split,-2.97,2.97));
    float change = power/(power+(1.0-level));
    vec3 sigma = mix(day,ruby,change);
    sigma.b *= 1.0-0.39*change*(1.0-change);
    return sigma*(0.75+0.29*axis.z+0.56*chromium);
}

vec2 cloud_at(vec3 p,float seed) {
    return texture(lattice,0.36*(p.xy+vec2(-0.73,0.56)*p.z)+seed).ba;
}

void fragment() {
    if (grow_on>0.5 && grow_h < -999.0) discard;
    int id = int(round(UV.x));
    float size = UV.y;
    vec3 dims = sizes[id].xyz;
    // Untracked secondary plates share a normalized optical profile.
    if (id==11 && centres[11].w==0.0) dims *= size;
    vec3 ratio = vec3(size)/dims;
    vec3 p = local_p*ratio*0.99992;
    float salt = COLOR.r;
    float wear = COLOR.g;
    float nick = smoothstep(0.32,0.95,COLOR.b);
    vec3 n = normalize(transpose(frame)*NORMAL);
    vec3 eye = normalize(transpose(frame)*VIEW);
    vec3 u = normalize(cross(abs(n.y)>0.88 ? vec3(0,0,1) : vec3(0,1,0),n));
    vec3 v = cross(n,u);
    vec2 face = vec2(dot(local_p,u),dot(local_p,v));
    vec4 skin = texture(lattice,face*vec2(0.55,0.63)+vec2(COLOR.a,salt));
    float etch = (0.12+wear)*(0.18+0.79*skin.b+0.29*length(face)) + nick;
    float cosine = clamp(dot(eye,n),0.0,1.0);
    vec3 bend = (skin.r-0.5)*u+(skin.g-0.5)*v;
    float cutline = face.y*201.0+4.3*skin.b+salt*4.7;
    float step_slope = sin(cutline)+0.49*sin(cutline*0.41+4.0*skin.b);
    bend = bend*(0.139*etch+0.26*nick)+local_p*(0.037+0.064*wear);
    bend += v*(0.0031+0.0071*wear)*step_slope*smoothstep(0.07,0.67,skin.b);
    n = normalize(n+bend*smoothstep(0.028,0.22,cosine));
    vec3 ray = refract(-eye,n,0.5714);
    vec4 drop = vec4(0.0);
    float gain = 1.0;
    float wet_depth = 0.0;
    float gas_light = 0.0;
    if (id==0 && cavity.w>0.0) {
        vec3 water_tint = exp2(-opacity(ray,eye,salt)*0.68);
        drop = fluid(local_p/water_scale,eye,salt,water_tint,ray,gain,wet_depth,gas_light);
        wet_depth *= water_scale;
    }
    vec3 d = ray*ratio;
    vec3 path = spin_by(spin,ray)*size;
    vec4 first = leave_crystal(p,d,ratio,id);
    float bed = floor_hit(site,path,first.w);
    bool buried = bed<first.w;
    first.w = min(first.w,bed);
    vec3 q = p+first.w*d;
    vec3 bounce = reflect(ray,first.xyz);
    float tir = buried ? 0.0 : 1.0-smoothstep(0.780,0.864,dot(first.xyz,ray));
    vec3 last = ray;
    vec3 exit_n = first.xyz;
    vec3 rear = q;
    float leg = 0.0;
    if (tir>0.0) {
        vec4 second = leave_crystal(q-0.00055*first.xyz*ratio,bounce*ratio,ratio,id);
        float ground = floor_hit(site+first.w*path,spin_by(spin,bounce)*size,second.w);
        leg = min(ground,second.w);
        if (tir>0.5) {
            buried = ground<second.w;
            last = bounce;
            exit_n = second.xyz;
            rear += bounce*ratio*leg;
        }
    }
    vec3 end = site+size*spin_by(spin,(rear-p)/ratio);
    vec3 onward = refract(last,-exit_n,1.75);
    float trapped = 1.0-smoothstep(0.786,0.864,dot(exit_n,last));
    if (dot(onward,onward)<0.001) onward = reflect(last,exit_n);
    vec3 sigma = opacity(ray,eye,salt);
    float shift = 0.0;
    if (anomaly>=0.0) sigma = eclipse_density(eye,ray,sigma,shift);
    vec4 through = vec4(0.0);
    if (buried) through = vec4(bed_light(end),1.0);
    else if (trapped<0.999) through = scene_hit(end,spin_by(spin,onward),id,sigma);

    // Different segments pass through different growth fronts. Include
    // the mirrored leg in absorption and in the suspended cloud field.
    vec3 middle = p+d*first.w*0.52;
    vec2 veil = cloud_at(middle,salt);
    vec2 deep = cloud_at(rear.zyx,-salt);
    vec2 shallow = cloud_at(p+d*first.w*0.19,salt+0.14);
    float stain = 0.52*veil.x+0.27*deep.x+0.21*shallow.x;
    float thickness = first.w+tir*leg*0.77;
    vec3 inner = abs(middle);
    float rim = max(max(inner.x,inner.y),max(inner.z,(inner.x+inner.y)/habit[id].x));
    float zoning = smoothstep(0.61,0.78,rim+0.083*veil.x);
    float base = free_plate ? 0.0 : 1.0-smoothstep(-0.024,0.74,(strata*site).y/size);
    float optical = (0.90+0.46*size)*(0.72+0.94*(stain-0.43)+0.17*wear+0.25*zoning+0.13*base);
    // Intersect an earlier growth front. Its displaced, partly dissolved
    // faces form small internal mirrors with their own parallax.
    vec3 shell = vec3(0.72+0.097*salt,0.74,0.64);
    vec3 seed = vec3(-0.12+0.23*salt,0.056,0.044);
    vec3 old = (p-seed)/shell;
    vec3 rate = d/shell;
    float entry = max(0.0,-limit(old,-rate,habit[id]));
    float leave = min(first.w,limit(old,rate,habit[id]));
    float old_length = max(0.0,leave-entry);
    vec3 wall = old+clamp(entry,0.0,first.w)*rate;
    vec3 exit_wall = old+clamp(leave,0.0,first.w)*rate;
    vec2 iron = texture(lattice,0.53*(wall.xy+vec2(-0.29,0.43)*wall.z)+salt).ba;
    float bands = sin(wall.y*43.0+0.78*iron.x)+0.53*sin(wall.y*103.0+salt);
    float zone = smoothstep(0.0,0.094,old_length)*smoothstep(0.06,0.72,iron.x);
    sigma *= mix(vec3(1.0),mix(vec3(0.80,1.09,0.92),vec3(1.11,0.93,0.86),lamp),zone);
    optical = max(0.20,optical+zone*(0.088+0.042*bands)+old_length*0.064);
    if (growth_type==2) {
        // A brief chromium-poor interval before the dark terminal cap.
        // Integrate the cap through both legs of a reflected path.
        vec3 axis = vec3(0.16*(tone-0.5),1.0,-0.076);
        float level = 0.405+0.115*(salt-0.5);
        float a = dot(p,axis);
        float b = dot(q,axis);
        float c = dot(q+bounce*ratio*leg,axis);
        float reflected_len = tir*leg*0.77;
        float tip = above_layer(a,b,level)*first.w+above_layer(b,c,level)*reflected_len;
        float collar = above_layer(a,b,level-0.091)*first.w
                     + above_layer(b,c,level-0.091)*reflected_len-tip;
        // Keep a blue transmission window under both spectra. The lamp
        // also opens the red window, separating violet tips from wine glass.
        vec3 ink = mix(vec3(5.9,3.68,0.92),vec3(2.06,5.73,0.78),lamp);
        sigma += ((ink-sigma)*tip-0.74*sigma*collar)/max(0.001,thickness);
    }
    if (zoned) {
        float z = 0.5+0.5*mix(middle.y,p.y,0.43);
        vec3 wine = vec3(-0.74,3.55,1.67);
        vec3 jade = vec3(2.94,-0.73,0.54);
        float pale = growth_zones(z,veil.x,salt,mix(wine,jade,lamp),mix(jade,wine,lamp)*0.43,sigma);
        sigma = max(vec3(0.22),sigma*(1.0-0.38*pale));
    }
    vec3 attenuation = exp2(-sigma*optical*thickness);
    vec3 tint = exp2(-sigma*0.96);
    float cloud = smoothstep(0.36,0.91,stain+wear*0.26+base*0.19)*(0.072+0.98*wear);
    vec3 out_n = frame*exit_n;
    vec3 reflected = frame*reflect(last,exit_n);
    float back = clamp(0.36+0.43*out_n.y-0.32*out_n.x+0.36*reflected.y-0.24*reflected.x
                       +0.32*(frame*(rear/ratio)).y,0.04,1.0);
    float key = clamp(0.30+dot(frame*n,vec3(-0.42,0.57,0.17))+0.25*(frame*local_p).y,0.04,1.0);
    float wrap = clamp(0.52+0.41*(frame*(middle/ratio)).y-0.17*(frame*(middle/ratio)).x+0.29*(veil.x-0.5),0.0,1.0);
    vec3 illuminant = mix(vec3(0.93,1.0,1.0),vec3(1.13,0.86,0.69),lamp);
    float critical = 4.0*tir*(1.0-tir);
    vec3 exit_light = studio(normalize(frame*(onward+0.41*rear/ratio)),0.121);
    vec3 escape_dir = normalize(frame*(onward+0.69*rear/ratio));
    float high_window = smoothstep(0.12,0.37,escape_dir.y-0.36*escape_dir.x);
    float strip = 1.0-smoothstep(0.14,0.49,abs(escape_dir.x+0.51-0.28*escape_dir.y));
    float light_pool = 0.032+0.67*back*back+0.26*high_window+0.23*strip;
    vec3 incoming = vec3(light_pool) + (0.36-0.23*wear)*(1.0-trapped)*exit_light;
    incoming = mix(incoming,through.rgb,through.a*(buried ? 1.0 : 1.0-trapped));
    float diffuse = (0.041+0.36*wrap)*(0.32+0.84*deep.x);
    incoming = mix(incoming,vec3(diffuse),clamp(0.035+0.19*wear+0.34*cloud+0.47*critical,0.0,0.80));
    vec3 body = attenuation*incoming;
    body += tint*(1.0-attenuation)*(0.019+0.22*back*back+0.089*cloud+0.047*wrap)*(0.29+key);
    float plane_light = 0.13+0.53*abs(wall.x)+0.44*abs(exit_wall.y);
    float record = zone*plane_light*(0.056+0.14*iron.y+0.089*max(0.0,bands));
    body += (vec3(0.045)+tint)*record*exp2(-sigma*entry*0.78);
    float field = (shallow.y+0.71*veil.y+0.52*deep.y)*(0.078+0.42*wear);
    body += (vec3(0.068)+tint*0.76)*field*(0.32+key)*smoothstep(0.0,0.24,thickness);
    body += (vec3(0.015)+tint*0.048)*cloud*(0.34+key);

    // A partly healed internal fracture with broken flashes along its lip.
    float split = internal_plane(p,d,vec3(-0.41+salt*0.57,1.0,0.47),-0.55+0.62*salt);
    vec3 seam = p+clamp(split,0.0,first.w)*d;
    vec4 fissure = texture(lattice,seam.xz*0.57+salt+0.29);
    float dust = inside_ray(split,first.w)*smoothstep(0.37,0.84,fissure.b+0.19*fissure.a);
    float flash = (0.048+0.64*fissure.a+0.45*abs(fissure.g-0.5))*(0.31+key);
    body += (tint+vec3(0.16))*dust*flash*wear*exp2(-sigma*max(0.0,split)*0.52);
    // A fan of small sealed cracks below the weathered break. The
    // displaced plane is clipped to the actual refracted segment.
    vec4 chip = scars[id*4+2];
    if (chip.w>=4.0) chip = scars[id*4];
    if (chip.w<4.0) {
        float layer = internal_plane(p,d,chip.xyz,chip.w-0.032-0.137*wear);
        vec3 mark = p+clamp(layer,0.0,first.w)*d;
        vec4 grains = texture(lattice,mark.xz*0.77+mark.y*vec2(0.48,-0.43)+salt);
        float tail = smoothstep(0.47,0.76,grains.b+0.23*grains.a)*inside_ray(layer,first.w);
        float facets = (0.017+0.12*abs(grains.r-grains.g)+0.32*grains.a)*(0.38+key);
        vec3 inclusion = exp2(-sigma*max(0.0,layer)*optical);
        body *= 1.0-0.32*wear*tail;
        body += (inclusion*0.64+tint*0.36)*tail*facets*wear;
    }
    if (anomaly>=0.0 && id==0) {
        body = eclipse(body,local_p,ray,first.w,dims.x/size,sigma*optical*first.w,
                       tint,cloud+0.21*wear,shift,salt);
    }
    if (ghost_style>=2 && id==0) {
        float front_t = -limit(old,-rate,habit[id]);
        float rear_t = limit(old,rate,habit[id]);
        if (rear_t>front_t) {
            vec4 near_dust = old_face(old+front_t*rate,habit[id],salt,front_t,sigma*optical);
            vec4 far_dust = old_face(old+rear_t*rate,habit[id],salt,rear_t,sigma*optical);
            near_dust.a *= inside_ray(front_t,first.w);
            far_dust.a *= inside_ray(rear_t,first.w);
            vec4 layer = phantom_pair(near_dust,far_dust,rear_t-front_t);
            body = mix(body,layer.rgb,layer.a);
        }
    }
    if (growth_type==1) body = snow_line(p,q,sigma*optical,first.w,id,body);
    if (core==4) {
        // A grazing face stretches the footprint along just one axis.
        // Use the short dimension to keep fine hairs from becoming ribbons.
        float pixel = clamp(0.68*min(length(dFdx(local_p)),length(dFdy(local_p))),0.001,0.027);
        vec3 source = transpose(frame)*normalize(vec3(-0.74,0.36,0.68));
        if (id==0) body = copper_rain(p/ratio,ray,first.w,sigma*optical,pixel,source,body);
    }
    if (id==0) {
        if (core==1) body = chatoyancy(p,d,eye,first.w,sigma*optical,salt,body);
        if (core==2) body = phantom(p,d,habit[id],first.w,sigma*optical,veil.x,body);
        if (core==3) {
            // In a rear mirror the same branch can appear once more,
            // through a longer and more strongly coloured column.
            if (tir>0.0) {
                vec3 echo = gold_fern(q,bounce*ratio,leg,sigma*optical,deep.x,vec3(0.0));
                body += echo*exp2(-sigma*optical*first.w)*(0.21*tir);
            }
            body = gold_fern(p,d,first.w,sigma*optical,veil.x,body);
        }
        if (core==5) body = iris_veil(p,d,first.w,sigma*optical,body);
        if (core==6) body = silver_wells(p,d,first.w,sigma*optical,body);
        if (core==7) {
            // From half-heights centred on the wedge to radii above its foot.
            // first.w already ends at the nearest facet, chip or rock.
            float radius_units = size/dims.x;
            float pixel = min(length(dFdx(local_p)),length(dFdy(local_p)))*radius_units;
            vec3 start = (local_p+vec3(0,1,0))*radius_units;
            vec4 tree = dendrite(start,ray,first.w*radius_units,vec3(1,0,0),2.0*radius_units,pixel);
            vec3 light = exp2(-sigma*optical*min(first.w*0.27,0.21));
            body = mix(body,tree.rgb*light,tree.a*(1.0-0.18*min(cloud,1.0)));
        }
    }
    if (drop.a>0.0 && wet_depth<first.w) {
        vec3 filter_color = exp2(-sigma*optical*wet_depth);
        drop.rgb += gas_light*(1.0-0.58*min(1.0,cloud));
        body = mix(body,body*gain+drop.rgb*filter_color,drop.a);
    }
    if (limonite) {
        float depth = min(0.19*first.w,0.032+0.046*nick);
        vec3 layer = site+path*depth;
        vec3 base_p = strata*layer;
        float z = textureLod(topography,0.5+base_p.xz/(2.52*crop.xy),0.0).r;
        float rise = base_p.y-(z<0.08 ? 0.0 : z-0.721569);
        stain_crystal(layer,rise,size,nick,smoothstep(0.06,0.74,COLOR.b),
                      key,tint,sigma*optical,depth,cloud,body);
    }
    if (planet_id>0 && id==planet_host) {
        planet_trace(body,site,spin_by(spin,ray),spin_by(spin,-eye),first.w*size,sigma*optical*first.w);
    }
    body *= illuminant;

    vec3 mirror = normalize(frame*(reflect(-eye,n)+local_p*size*0.69));
    float blur = 0.039+0.079*wear+0.133*nick;
    float grazing = pow(1.0-cosine,5.0);
    float fresnel = 0.056+0.47*grazing;
    vec3 gloss = studio(mirror,blur)*fresnel*(1.0-0.31*nick-0.15*min(etch,1.0));
    float etching = smoothstep(0.44,0.89,skin.b+0.44*skin.a)*wear*wear;
    gloss *= 1.0-0.46*etching;
    gloss += illuminant*(0.046*grazing+0.032*nick*skin.b+0.069*length(bend)
             +etching*(0.016+0.064*abs(skin.g-skin.r)));
    if (irid_area>0.0) gloss += rainbow(UV2,face,cosine,skin.rgb,salt,0.46);
    float foot = free_plate ? 1.0 : smoothstep(-0.059,0.36*size,(strata*site).y);
    float grit = 0.19+skin.b+0.35*skin.a+0.35*abs(skin.g-skin.r);
    body = mix(body,(vec3(0.053)+tint*0.28)*grit*(0.21+key),0.42*nick);
    ALBEDO = ((1.0-fresnel)*body+gloss)*(0.31+0.69*foot);
    if (grow_on>0.5) ALBEDO += sprout_light(site,grazing+nick,VIEW*mat3(VIEW_MATRIX*MODEL_MATRIX));
}
