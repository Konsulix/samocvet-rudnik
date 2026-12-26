shader_type spatial;
render_mode cull_back, specular_disabled;

uniform sampler2D fields : filter_linear_mipmap, repeat_enable;
uniform sampler2D sand_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_map : filter_linear_mipmap, repeat_enable;
uniform vec3 dye;
uniform vec3 sand;
uniform float phase;
uniform float etch;

varying vec3 site;
varying vec3 face;
varying vec4 center;
varying vec4 axis;
varying flat mat3 to_view;

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    to_view = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    site = VERTEX;
    face = NORMAL;
    center = CUSTOM0;
    axis = CUSTOM1;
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
    float wall = smoothstep(0.5,0.99,-r.z+0.33*r.x);
    float sky = smoothstep(-0.04,0.97,r.y-0.18*r.x);
    return vec3(0.68,0.81,1.0)*(0.039+sky*0.84+wall*1.03+6.9*b+9.6*c)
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

vec3 glass(vec3 n, vec3 v, vec3 flaw, float shadow, float cut) {
    vec3 t = normalize(axis.xyz);
    float ro = center.w;
    float ri = axis.w;
    vec3 p = site-center.xyz;
    vec3 d = refract(-v,n,0.6849);
    vec4 exit1 = chord(p,d,t,ro,ri);
    vec3 far_point = site+d*exit1.w;
    float tir = 1.0-smoothstep(0.683,0.786,dot(d,exit1.xyz));
    vec3 bounced = reflect(d,exit1.xyz);
    float path = exit1.w;
    vec3 outgoing = refract(d,-exit1.xyz,1.46);
    if (tir>0.0) {
        vec4 exit2 = chord(far_point-center.xyz-0.002*ro*exit1.xyz,bounced,t,ro,ri);
        path += tir*exit2.w;
        far_point += bounced*tir*exit2.w;
        outgoing = mix(outgoing,bounced,tir);
    }
    vec3 mid = site+0.59*d*exit1.w;
    vec3 veil = texture(fields,proj(mid)*1.61).rgb;
    float dist = path*(16.0+22.0*veil.r)/(0.33+3.4*ro);
    dist = mix(dist,0.43*dist+0.38,cut);
    vec3 trans = exp(-dye*dist*(0.52+1.02*flaw.g));
    vec3 sky = to_view*outgoing;
    float sun = 0.5+0.5*dot(sky,vec3(0.77,0.49,-0.41));
    float bed = texture(sand_map,proj(far_point)*1.53).b;
    float slope = dot(to_view*exit1.xyz,vec3(0.77,-0.52,-0.38));
    float beam = pow(smoothstep(0.36,0.97,sun-0.18+0.41*slope),2.0);
    float film = smoothstep(0.22,0.47,veil.g-veil.b*0.57);
    vec3 back = (0.22+1.09*bed)*mix(vec3(0.047,0.039,0.034),vec3(1.31,1.28,1.27),beam);
    back += reflection(sky,0.075)*0.052;
    vec3 light = trans*back+sqrt(trans)*(0.044+0.16*film*etch+0.13*beam);
    vec3 reflected = to_view*reflect(-v,n);
    float fresnel = 0.041+0.91*pow(clamp(1.0-dot(n,v),0.0,1.0),5.0);
    float blur = 0.027+0.043*cut+0.035*etch;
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
    if (coat<0.999) {
        vec3 clean = normalize(n+(grain-0.5)*(0.012+0.087*etch+0.076*COLOR.b)+0.052*(broad-0.5));
        EMISSION = glass(clean,view,broad,COLOR.g,COLOR.b)*(1.0-coat);
    } else {
        EMISSION = vec3(0.0);
    }
}
