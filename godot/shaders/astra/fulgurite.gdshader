shader_type spatial;
render_mode cull_back, specular_disabled;

uniform sampler2D fields : filter_linear_mipmap, repeat_enable;
uniform sampler2D sand_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D wall : repeat_enable, filter_linear;
uniform vec3 dye;
uniform vec3 alloy;
uniform vec3 halo;
uniform vec4 band;
uniform vec3 sand;
uniform float phase;
uniform float etch;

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
    return vec3(0.68,0.81,1.0)*(0.039+sky*0.84+rim*1.03+6.9*b+9.6*c)
        + vec3(1.0,0.94,0.82)*8.9*a;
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
    return vec4(normalize(pp+h*dp)*(inside ? -1.0 : 1.0),h);
}

// Rotate all the way around the local ring and move along its axis.
// 'path' is a displacement from the actual entry, in specimen space.
vec4 sample_wall(vec3 p, vec3 path, vec3 t, float normal_radius) {
    if (profile.y<0.0) return vec4(normal_radius,0.64*normal_radius,0.42,1.0);
    vec3 a = p-t*dot(p,t);
    vec3 b = p+path-t*dot(p+path,t);
    float turn = atan(dot(cross(a,b),t),dot(a,b));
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
    vec3 pigment = dye;
    float variation = 0.41+0.76*strata.r+0.45*strata.b;
    if (dot(band.xyz,band.xyz)>0.1) {
        float a = dot(origin,band.xyz)+band.w;
        float b = dot(end,band.xyz)+band.w;
        float w = 0.069+0.49*abs(b-a);
        float shift = 0.5*(a+b)+0.13*(strata.a-0.5);
        float mix_dye = smoothstep(-w,w,shift);
        pigment = mix(dye,alloy,mix_dye);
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

vec3 glass(vec3 n, vec3 v, float shadow, float cut, float lod) {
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
    float scale = 17.4/(0.76+1.35*ro);
    vec3 density = absorption(site,first,scale*hit.w,lod-0.91);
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
        skin = sample_wall(p,far_inner-site,t,ro);
        vec3 far_n = normalize(radial+reach*side);
        vec3 glass_ray = refract(outgoing,-far_n,0.6849);
        float thick = max(0.0,skin.r-skin.g)/max(0.54,dot(far_n,glass_ray));
        far_point = far_inner+thick*glass_ray;
        density += absorption(far_inner,far_point,scale*thick*skin.a,lod);
        normal = far_n;
    }
    vec3 mid = mix(site,first,0.57);
    vec4 veil = textureLod(fields,proj(mid)*1.41,lod);
    vec3 trans = exp(-density);
    vec3 sky = to_view*outgoing;
    float beam = smoothstep(-0.49,0.92,dot(sky,vec3(0.77,0.49,-0.41))
            +dot(to_view*normal,vec3(0.66,-0.52,-0.21)));
    float grain = sand_light(far_point,normal,lod+0.38);
    float heat = smoothstep(0.19,0.67,skin.b)*smoothstep(0.08,0.78,skin.a);
    float pulse = smoothstep(0.28,0.76,veil.r+0.34*(veil.g-0.5));
    vec3 tint = mix(vec3(0.97,1.0,1.04),sand*2.39,0.31);
    vec3 behind = (0.25+1.02*grain)*tint*(0.13+0.94*beam*beam)*(0.55+0.69*pulse);
    vec3 studio = 0.071*reflection(sky,0.081)+vec3(0.012,0.011,0.024)+0.055*halo*halo;
    vec3 source = mix(studio,behind,heat);
    float film = smoothstep(0.26,0.53,veil.g-veil.b*0.49);
    vec3 light = trans*source+sqrt(trans)*(0.047+0.17*film*etch+0.096*beam);
    light += sqrt(sqrt(trans))*vec3(0.037,0.049,0.059)*etch;
    vec3 reflected = to_view*reflect(-v,n);
    float fresnel = 0.037+0.91*pow(clamp(1.0-dot(n,v),0.0,1.0),5.0);
    float blur = 0.039+0.039*cut+0.03*etch;
    vec3 sheen = reflection(reflected,blur);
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
    float lod = clamp(log2(max(1.0,length(fwidth(site))*615.0)),0.0,4.0);
    if (coat<0.999) {
        vec3 clean = normalize(n+(grain-0.5)*(0.012+0.087*etch+0.076*COLOR.b)+0.052*(broad-0.5));
        EMISSION = glass(clean,view,COLOR.g,COLOR.b,lod)*(1.0-coat);
    } else {
        EMISSION = vec3(0.0);
    }
}
