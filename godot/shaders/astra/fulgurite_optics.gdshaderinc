#include "res://shaders/astra/common/zoned.gdshaderinc"
#include "res://shaders/astra/common/rainbow.gdshaderinc"
uniform vec4 film_plane;
uniform sampler2D fields : filter_linear_mipmap, repeat_enable;
uniform sampler2D sand_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D wall : repeat_enable, filter_linear;
#ifdef NEGATIVE_PLATE
uniform sampler2D plate : repeat_disable, filter_linear;
uniform vec3 plate_uv;
#endif
uniform vec3 base_dye;
uniform vec3 alloy;
uniform vec3 halo;
uniform vec4 stratum;
uniform vec3 sand;
uniform float phase;
uniform float etch;
uniform int vesicles;
uniform vec4 pockets[14];
uniform int leader_count;
uniform vec4 leader[17];
uniform vec3 metal;
uniform bool suspended = false;

varying vec3 site;
varying vec3 face;
varying vec4 center;
varying vec4 axis;
varying vec4 profile;
varying flat mat3 to_view;

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    to_view = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    site = VERTEX;
    face = NORMAL;
    center = CUSTOM0;
    axis = CUSTOM1;
    profile = vec4(UV,UV2);
    if (suspended) {
        // Keep the entire optical system in the rigid piece's rest
        // frame. Only the transformed eye and lamps rotate relative to it.
        float shard = 1.0-step(0.0,CUSTOM2.w);
        float lag = abs(CUSTOM2.w);
        float t = (0.84+0.29*shard)*TIME + lag + phase;
        float angle = (0.018+0.163*shard)*sin(t*0.86);
        float a = sin(angle);
        float b = cos(angle);
        mat3 turn = mat3(vec3(b,a,0.0),vec3(-a,b,0.0),vec3(0.0,0.0,1.0));
        vec3 swing = vec3(0.012*sin(t),0.019*cos(t*0.92+lag),0.011*sin(t*0.69));
        VERTEX = CUSTOM2.xyz+turn*(site-CUSTOM2.xyz)+swing*(1.0+1.12*shard);
        NORMAL = turn*face;
        to_view = to_view*turn;
    }
}

vec2 proj(vec3 p) {
    return p.xy + p.z*vec2(-0.49,0.83) + phase;
}

float box_light(vec3 r, vec3 w, vec3 x, vec2 h, float fuzzy) {
    vec2 d = abs(vec2(dot(r,x),dot(r,cross(w,x))));
    vec2 e = 1.0-smoothstep(h,h+fuzzy,d);
    return e.x*e.y*smoothstep(0.1,0.72,dot(r,w));
}

vec3 reflection(vec3 r, float m) {
    float a = box_light(r,vec3(-0.64,0.58,0.50),vec3(0.616,0,0.788),vec2(0.44,0.086),m);
    float b = box_light(r,vec3(0.93,0.20,0.31),vec3(0.316,0,-0.949),vec2(0.051,0.52),m);
    float c = box_light(r,vec3(-0.24,0.43,-0.87),vec3(0.96,0,-0.265),vec2(0.65,0.096),m);
    float rim = smoothstep(0.5,0.99,-r.z+0.33*r.x);
    float sky = smoothstep(-0.04,0.97,r.y-0.18*r.x);
    float horizon = smoothstep(0.02,0.21,r.y)*smoothstep(0.0,0.55,0.66-r.y);
    return vec3(0.69,0.83,1.0)*(0.024+sky*0.48+rim*0.49+5.9*b+6.3*c)
        + vec3(1.0,0.945,0.855)*(6.6*a+0.16*horizon);
}

// Edge-on rays can pass exactly through the axis at a broken tip.
vec3 radial_unit(vec3 r) {
    return r*inversesqrt(max(dot(r,r),1.0e-14));
}

float ring_turn(vec3 a, vec3 b, vec3 t) {
    float x = dot(a,b);
    float y = dot(cross(a,b),t);
    if (abs(x)<1.0e-12) return sign(y)*1.57079633;
    return atan(y,x);
}

// Local annulus intersection. The centre, radii and tangent follow the
// changing section of the fulgurite, even across a tilted, splintered rim.
vec4 chord(vec3 p, vec3 d, vec3 t, float ro, float ri) {
    vec3 dp = d-t*dot(t,d);
    vec3 pp = p-t*dot(t,p);
    float a = max(dot(dp,dp),0.0001);
    float b = dot(dp,pp);
    float c = dot(pp,pp);
    float disc = b*b+a*(ri*ri-c);
    float far_wall = (sqrt(max(0.0,b*b+a*(ro*ro-c)))-b)/a;
    float bore = (-b-sqrt(max(0.0,disc)))/a;
    bool inside = disc>0.0 && bore>0.0001;
    float h = clamp(inside ? bore : far_wall,ro*0.026,ro*2.85);
    return vec4(radial_unit(pp+h*dp)*(inside ? -1.0 : 1.0),h);
}

// Rotate all the way around the local ring and move along its axis.
// 'path' is a displacement from the actual entry, in specimen space.
vec4 sample_wall(vec3 p, vec3 path, vec3 t, float normal_radius) {
    if (profile.y<0.0) return vec4(normal_radius,0.64*normal_radius,0.42,1.0);
    vec3 a = p-t*dot(p,t);
    vec3 b = p+path-t*dot(p+path,t);
    float turn = ring_turn(a,b,t);
    float steps = dot(path,t)*47.0;
    float height = clamp(steps,-profile.z,profile.w);
    vec2 uv = vec2((profile.x+turn)/6.2831853,(profile.y+height)/1024.0);
    vec4 hit = textureLod(wall,uv,0.0);
    hit.a *= 1.0-smoothstep(0.0,2.1,abs(steps-height));
    return hit;
}

// Colour accumulates along the path through the glass. A warped
// interface separates different sands crossed by a single discharge.
vec3 absorption(vec3 origin, vec3 end, float length_v, float lod) {
    vec3 mid = mix(origin,end,0.55);
    vec4 strata = textureLod(fields,proj(mid)*0.63,lod);
    vec3 pigment = base_dye;
    float variation = 0.41+0.76*strata.r+0.45*strata.b;
    if (dot(stratum.xyz,stratum.xyz)>0.1) {
        float a = dot(origin,stratum.xyz)+stratum.w;
        float b = dot(end,stratum.xyz)+stratum.w;
        float w = 0.069+0.49*abs(b-a);
        float shift = 0.5*(a+b)+0.13*(strata.a-0.5);
        // The two sands meet in a single transition. Map the measured
        // chord to the common tip zone [0.72, 0.82], without milky bands.
        growth_zones(0.77+0.05*shift/w,0.5,0.5,vec3(0.0),alloy-base_dye,pigment);
        variation *= 1.0-0.68*(1.0-smoothstep(0.0,w+0.043,abs(shift)));
    }
    return pigment*(length_v*variation);
}

float sand_light(vec3 p, vec3 n, float lod) {
    vec3 w = n*n;
    vec3 s = p*1.81+phase;
    vec3 grain = vec3(textureLod(sand_map,s.zy,lod).b,textureLod(sand_map,s.xz,lod).b,
            textureLod(sand_map,s.xy,lod).b);
    return dot(w,grain);
}

// The glass / gas critical angle makes a dark mirror around a clear
// centre. Each inclusion is tested only along the refracted segment.
vec3 bubbles(vec3 d, float reach, vec3 density, vec3 body, float pixel) {
    float depth = reach;
    float radius = 0.0;
    float mask = 0.0;
    vec3 n = vec3(0.0);
    for (int i=0;i<14;i++) {
        if (i>=vesicles) break;
        vec4 cell = pockets[i];
        vec3 delta = cell.xyz-site;
        float z = dot(delta,d);
        vec3 closest = d*z-delta;
        float rim = dot(closest,closest);
        float square = cell.w*cell.w;
        if (z>0.0 && z<depth && rim<square) {
            radius = cell.w;
            float offset = sqrt(max(square-rim,0.0));
            depth = max(0.0,z-offset);
            n = (closest-d*offset)/radius;
            mask = smoothstep(0.0,pixel*radius,square-rim);
        }
    }
    if (radius>0.0) {
        float c = -dot(d,n);
        vec3 glint = to_view*reflect(d,n);
        vec3 tint = exp(-density*clamp(depth/reach,0.0,1.0));
        float tir = 1.0-smoothstep(0.69,0.76,c);
        vec3 gleam = tint*(reflection(glint,0.12)*0.43+0.006);
        float bead = smoothstep(0.88,1.0,dot(to_view*n,vec3(0.46,-0.43,0.77)));
        vec3 lens = mix(body*0.35+0.013*tint,gleam,tir)+bead*0.78*tint;
        body = mix(body,lens,mask*smoothstep(0.18,1.26,radius/pixel));
    }
    return body;
}

// The visible leader is geometry in the bore. Test its axis separately
// when looking through an exposed wall or into a curved reflection.
float leader_hit(vec3 p, vec3 d, float reach, float pixel) {
    float cover = 0.0;
    for (int i=1;i<17;i++) {
        if (i>=leader_count) break;
        vec4 a = leader[i-1];
        vec4 b = leader[i];
        vec3 edge = b.xyz-a.xyz;
        vec3 delta = a.xyz-p;
        float slope = dot(edge,d);
        float extent = max(0.000001,dot(edge,edge)-slope*slope);
        float u = clamp((dot(delta,d)*slope-dot(delta,edge))/extent,0.0,1.0);
        vec3 mid = delta+edge*u;
        float dist = dot(mid,d);
        if (dist>0.0 && dist<reach) {
            vec3 diff = mid-d*dist;
            float radius = 0.82*mix(a.w,b.w,u);
            float blur = pixel+0.027*dist;
            float weight = radius/(radius+0.30*blur);
            cover = max(cover,weight*(1.0-smoothstep(radius*radius,(radius+blur)*(radius+blur),dot(diff,diff))));
        }
    }
    return cover;
}

#ifdef NEGATIVE_PLATE
// Negative has no cylindrical axis. R/G are the lower and upper faces,
// B is the signed distance to the hole, A the depth of vitrification.
// The two clearances distinguish a free exit from a wall buried in sand.
vec2 clearance(vec3 p) {
    vec4 hull = textureLod(plate,(p.xy-plate_uv.xy)*plate_uv.z,0.0);
    float face_v = min(p.z-hull.r,hull.g-p.z);
    return vec2(min(face_v,hull.b),max(hull.a,0.046-face_v));
}

float boundary(vec3 p) {
    vec2 gap = clearance(p);
    return min(gap.x,gap.y);
}

vec3 plate_glass(vec3 n, vec3 v, float shadow, float cut, float lod, float pixel) {
    vec3 d = refract(-v,n,0.6849);
    float reach = 0.0;
    float last = 0.012;
    vec2 hit = vec2(0.0);
    // Bracket and interpolate the first exit of the refracted segment.
    for (int i=1;i<=9;i++) {
        float u = float(i);
        float dist = u*(0.016+0.0039*u);
        vec2 prev = hit;
        hit = clearance(site+d*dist);
        float gap = min(hit.x,hit.y);
        if (gap<=0.0) {
            float t = last/(last-gap);
            reach = mix(reach,dist,t);
            if (i>1) hit = mix(prev,hit,t);
            break;
        }
        last = gap;
        reach = dist;
    }
    vec3 end = site+d*reach;
    vec3 delta = vec3(0.011,0.0,0.0);
    vec3 exit_n = vec3(boundary(end-delta.xyy)-boundary(end+delta.xyy),
                       boundary(end-delta.yxy)-boundary(end+delta.yxy),
                       boundary(end-delta.yyx)-boundary(end+delta.yyx));
    exit_n = radial_unit(exit_n+0.002*d);
    vec3 out_d = refract(d,-exit_n,1.46);
    float tir = 1.0-smoothstep(0.68,0.78,dot(d,exit_n));
    vec3 sky = to_view*mix(out_d,reflect(d,exit_n),tir);
    vec4 flow = textureLod(fields,proj(mix(site,end,0.57))*1.16,lod);
    float buried = smoothstep(-0.02,0.02,hit.x-hit.y);
    vec3 density = absorption(site,end,reach*11.7,lod-0.79);
    density *= 0.71+0.42*flow.a+0.48*tir*(1.0-buried);
    vec3 trans = exp(-density);
    vec3 window = 0.18*reflection(sky,0.13)+vec3(0.013,0.014,0.024)+0.067*halo*halo;
    float caustic = smoothstep(0.23,0.96,dot(to_view*exit_n,vec3(0.61,-0.5,-0.58))+0.5*(flow.g-0.5));
    float speck = sand_light(end,exit_n,lod);
    vec3 grit = mix(vec3(0.94,1.0,1.06),sand*2.39,0.26)*(0.26+speck)*(0.15+0.81*caustic);
    vec3 light = mix(window,grit,buried)*trans+sqrt(trans)*(0.041+0.096*flow.b+0.16*caustic);
    if (leader_count>0 && buried<0.5 && tir<0.5) {
        light = mix(light,metal*trans,leader_hit(end,out_d,0.57,pixel));
    }
    vec3 spec = reflection(to_view*reflect(-v,n),0.065+0.08*cut+0.048*etch);
    float fresnel = 0.043+0.71*pow(clamp(1.0-dot(n,v),0.0,1.0),5.0);
    return mix(light*shadow,spec*sqrt(shadow)*0.54,fresnel);
}
#endif

vec3 glass(vec3 n, vec3 v, float shadow, float cut, float lod, float pixel) {
#ifdef NEGATIVE_PLATE
    if (profile.y < -2.5) return plate_glass(n,v,shadow,cut,lod,pixel);
#endif
    vec3 t = normalize(axis.xyz);
    float ro = center.w;
    float ri = axis.w;
    vec3 p = site-center.xyz;
    vec3 d = refract(-v,n,0.6849);
    vec4 hit = chord(p,d,t,ro,ri);
    vec4 skin = sample_wall(p,d*hit.w,t,ro);
    float limit = smoothstep(0.08,0.89,skin.a);
    // Correct the first intersection for the changing thickness on the
    // far side, keeping the entry point within the shell.
    float radius = length(p-t*dot(p,t));
    float outside = max(radius+0.001,mix(ro,skin.r,limit*0.68));
    float inside = min(radius-0.001,mix(ri,skin.g,limit*0.68));
    hit = chord(p,d,t,outside,max(inside,0.0005));
    vec3 first = site+d*hit.w;
    vec3 far_point = first;
    vec3 normal = hit.xyz;
    vec3 outgoing = refract(d,-normal,1.46);
    float tir = 1.0-smoothstep(0.712,0.774,dot(d,normal));
    float scale = 20.3/(0.65+1.63*ro);
    vec3 density = absorption(site,first,scale*hit.w,lod-0.91);
    float conductor_span = 0.0;
    vec3 inlet = density;
    if (tir>0.0) {
        vec3 bounced = reflect(d,normal);
        vec4 again = chord(first-center.xyz-0.003*ro*normal,bounced,t,outside,inside);
        vec3 second = first+bounced*again.w;
        density += absorption(first,second,scale*again.w*tir,lod-0.72);
        far_point = mix(first,second,tir);
        vec3 through = refract(bounced,-again.xyz,1.46);
        if (dot(through,through)<0.001) through = reflect(bounced,again.xyz);
        outgoing = mix(outgoing,through,tir);
        normal = mix(normal,again.xyz,tir);
        skin = mix(skin,sample_wall(p,second-site,t,ro),tir);
    } else if (dot(first-center.xyz,normal)<0.0 && profile.y>0.0) {
        // Cross the hollow bore in air. The far side may itself be open.
        vec3 radial = first-center.xyz-t*dot(first-center.xyz,t);
        vec3 side = outgoing-t*dot(t,outgoing);
        float reach = clamp(-2.0*dot(radial,side)/max(0.001,dot(side,side)),0.0,ro*5.0);
        vec3 far_inner = first+reach*outgoing;
        conductor_span = reach;
        skin = sample_wall(p,far_inner-site,t,ro);
        vec3 far_n = radial_unit(radial+reach*side);
        vec3 glass_ray = refract(outgoing,-far_n,0.6849);
        float thick = max(0.0,skin.r-skin.g)/max(0.54,dot(far_n,glass_ray));
        far_point = far_inner+thick*glass_ray;
        density += absorption(far_inner,far_point,scale*thick*skin.a,lod);
        normal = far_n;
    }
    vec3 mid = mix(site,first,0.57);
    vec4 veil = textureLod(fields,proj(mid)*1.41,lod);
    // Folded streaks in the melt, sampled at the midpoint of the
    // refracted segment. Their direction follows the axis of the tube.
    vec3 radius_v = mid-center.xyz;
    vec3 a = p-t*dot(p,t);
    vec3 b = radius_v-t*dot(radius_v,t);
    float theta = profile.x+ring_turn(a,b,t);
    vec2 stria = vec2(0.51*profile.y/47.0+dot(t,mid-site),theta*0.477465);
    vec4 flow = textureLod(fields,stria+phase+0.034*veil.rb,lod*0.67);
    density *= 0.78+0.44*flow.a;
    vec3 trans = exp(-density);
    vec3 sky = to_view*outgoing;
    float face_sun = dot(to_view*normal,vec3(0.72,-0.58,-0.141));
    float sun = dot(sky,vec3(0.81,0.47,-0.29));
    float beam = smoothstep(0.036,1.24,sun+face_sun+0.28*(flow.r-0.5));
    float heat = smoothstep(0.16,0.82,skin.b)*smoothstep(0.09,0.79,skin.a);
    float grain = 0.5;
    if (heat>0.0) grain = sand_light(far_point,normal,lod+0.13);
    float pulse = smoothstep(0.17,0.77,veil.r+0.32*(flow.g-0.5));
    vec3 tint = mix(vec3(0.97,1.0,1.04),sand*2.39,0.29);
    vec3 behind = (0.32+0.9*grain)*tint*(0.077+1.32*beam*beam)*(0.39+0.98*pulse);
    float window = smoothstep(0.54,0.96,dot(sky,vec3(-0.74,0.34,-0.58)));
    vec3 studio = 0.13*reflection(sky,0.109)+vec3(0.013,0.014,0.024)+0.067*halo*halo;
    vec3 source = mix(studio,behind,heat);
    source += vec3(0.81,0.93,1.0)*window*0.68;
    float film = smoothstep(0.33,0.63,veil.g-veil.b*0.39);
    vec3 light = trans*source+sqrt(trans)*(0.037+0.108*film*etch+0.086*beam);
    light += sqrt(sqrt(trans))*vec3(0.012,0.021,0.025)*etch;
    if (vesicles>0 && ro>0.071) light = bubbles(d,hit.w,density,light,pixel);
    vec3 spec = reflect(-v,n);
    float fresnel = 0.042+0.83*pow(clamp(1.0-dot(n,v),0.0,1.0),5.0);
    float blur = 0.042+0.069*cut+0.041*etch;
    vec3 sheen = reflection(to_view*spec,blur);
    if (profile.y < -1.5) sheen *= 0.39;
    float reflection_span = 0.0;
    if (dot(n,p)<0.0 && profile.y>0.0) {
        vec3 side = spec-t*dot(t,spec);
        float reach = clamp(-2.0*dot(p,side)/max(0.001,dot(side,side)),0.0,ro*5.0);
        vec4 opposite = sample_wall(p,spec*reach,t,ro);
        vec3 pigment = exp(-density*0.64);
        sheen = mix(sheen,0.21*sheen+0.32*pigment,0.81*opposite.a);
        reflection_span = reach;
    }
    // One segment search shared by the two cases. At most 16 leader
    // segments and 14 gas cavities are visited by any fragment.
    if (leader_count>0 && max(conductor_span,reflection_span)>0.0) {
        bool direct = conductor_span>0.0;
        float coverage = leader_hit(direct ? first : site,direct ? outgoing : spec,
                direct ? conductor_span : reflection_span,pixel);
        if (direct) light = mix(light,0.68*metal*exp(-inlet),coverage);
        else sheen = mix(sheen,0.96*metal,0.68*coverage);
    }
    return mix(light*shadow,sheen*sqrt(shadow),fresnel);
}

void fragment() {
    vec3 n = normalize(face);
    vec3 view = transpose(to_view)*VIEW;
    vec2 uv = proj(site);
    vec3 broad = texture(fields,uv*0.67).rgb;
    vec3 grain = texture(fields,uv*5.09).rgb;
    vec3 p = site*1.81+phase;
    vec3 w = n*n;
    w *= w;
    w /= max(0.001,w.x+w.y+w.z);
    vec4 g0 = texture(sand_map,p.xy);
    vec4 g1 = texture(sand_map,p.zy);
    vec4 g2 = texture(sand_map,p.xz);
    vec2 g = w.z*g0.ba+w.x*g1.ba+w.y*g2.ba;
    vec3 slope = w.z*vec3(g0.rg-0.5,0.0)+w.x*vec3(0.0,g1.gr-0.5)
            +w.y*vec3(g2.r-0.5,0.0,g2.g-0.5);
    vec2 relief = texture(rough_map,uv*1.31).rg-0.5;
    bool pebble = COLOR.b>0.38 && COLOR.b<0.44;
    float coat = pebble ? 1.0 : smoothstep(0.56,0.82,COLOR.r + (broad.g-0.5)*0.45
            + (grain.b-0.5)*0.45 + (g.y-0.5)*0.29);
    float warmth = clamp(0.38+0.65*(broad.b-0.35)+0.27*(grain.g-0.5)+0.39*(COLOR.a-0.42),0.0,1.0);
    vec3 crust = mix(sand*vec3(0.19,0.135,0.102),sand*1.08,warmth);
    crust *= clamp(0.91+1.47*(g.x-0.49)+0.77*(grain.b-0.5),0.18,1.75);
    crust = mix(crust,sand*1.47,0.42*smoothstep(0.74,0.96,g.y));
    ALBEDO = crust*coat*COLOR.g*mix(0.36,1.0,COLOR.g);
    vec3 grad = vec3(relief.x,-relief.y,0.6*relief.x)*1.17+slope*1.34;
    NORMAL = normalize(to_view*(n+(grad-n*dot(n,grad))*(pebble ? 0.49 : 1.0)));
    ROUGHNESS = 0.94;
    SPECULAR = 0.06;
    float pixel = max(0.00005,0.67*length(fwidth(site)));
    float lod = clamp(log2(max(1.0,pixel*912.0)),0.0,4.0);
    if (coat<0.999) {
        vec3 clean = normalize(n+(grain-0.5)*(0.012+0.057*etch+0.041*COLOR.b)+0.052*(broad-0.5));
        vec3 body = glass(clean,view,COLOR.g,COLOR.b,lod,pixel);
        if (irid_area>0.0) {
            float radius = abs(dot(film_plane.xyz,site)+film_plane.w);
            if (radius<1.53 || irid_area>=0.9999) {
                vec3 oxide = rainbow(vec2(radius,1.0),uv*1.63,abs(dot(clean,view)),
                        broad,fract(phase),0.32/(0.68+0.76*irid_area));
                vec3 silver = vec3(dot(oxide,vec3(0.26,0.59,0.15)));
                body += mix(silver,oxide,0.79)*(0.31+0.71*COLOR.g);
            }
        }
        EMISSION = body*(1.0-coat);
    } else {
        EMISSION = vec3(0.0);
    }
}
