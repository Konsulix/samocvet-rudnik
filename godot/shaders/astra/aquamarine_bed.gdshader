shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D profile : repeat_disable, filter_linear;
uniform vec3 pigment;
uniform vec3 crust;
uniform vec3 cleave;
uniform vec4 fabric;
uniform vec4 bed;
uniform float bed_shift;

varying vec3 site;
varying flat vec3 facet;
varying flat mat3 to_view;

void vertex() {
    site = VERTEX;
    facet = NORMAL;
    mat3 m = mat3(MODELVIEW_MATRIX);
    to_view = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
}

vec3 chip(vec2 p) {
    vec2 g = texture(relief,p).rg*vec2(2.0,-2.0)+vec2(-1,1);
    vec3 rgb = texture(stone,p).rgb;
    return vec3(g,dot(rgb,vec3(0.26,0.65,0.09)));
}

void fragment() {
    vec3 n = normalize(facet);
    vec3 p = site*0.52+bed_shift;
    vec3 w = n*n;
    w *= w;
    w /= max(0.0001,dot(w,vec3(1)));
    vec3 a = chip(p.yz);
    vec3 b = chip(p.xz);
    vec3 c = chip(p.xy);
    vec3 grad = vec3(w.y*b.x+w.z*c.x, w.x*a.x+w.z*c.y, w.x*a.y+w.y*b.y);
    float rock = dot(w,vec3(a.z,b.z,c.z));
    vec2 xy = vec2(p.x-0.64*p.z,p.y+0.53*p.z);
    vec3 cloud = texture(grain,xy*0.92).rgb-0.5;
    vec3 salt = texture(grain,xy*4.29+bed_shift).rgb-0.5;
    vec3 sand = texture(grain,(p.zy+p.x*vec2(0.28,-0.36))*14.6).rgb-0.5;
    vec2 map = texture(profile,0.5+site.xz/bed.xy).rg;
    float height = site.y-dot(site.xz,bed.zw);
    float shade = map.g*smoothstep(-0.25,-0.065,height-(max(0.25,map.r)-0.5)/0.87);
    float rind = smoothstep(-0.21,0.043,height+0.32*cloud.r+0.17*salt.g);
    float seam = dot(vec4(site,1.0),fabric)+0.089*cloud.r+0.025*salt.g;
    float joint = dot(site,vec3(-fabric.z,0.42,fabric.x))+0.084*cloud.g+0.018*salt.r-0.18;
    float parting = 1.0-smoothstep(0.002,0.019+fwidth(seam),abs(seam));
    float crack = 1.0-smoothstep(0.001,0.009+0.36*fwidth(joint),abs(joint));
    float lip = 1.0-smoothstep(0.0,0.04,abs(seam-0.047+0.018*cloud.g));
    float stain = (1.0-smoothstep(0.012,0.116,abs(joint)))*smoothstep(-0.19,0.27,salt.r+cloud.r);
    float fleck = 0.63*salt.g+0.48*cloud.r+0.29*sand.g+0.24*(COLOR.a-0.5);
    float feldspar = smoothstep(0.088,0.32,fleck+0.075*rind+0.21*lip);
    float light = clamp(0.092+3.46*rock+0.27*fleck,0.17,1.46);
    vec3 base = mix(pigment,crust,clamp(rind*(0.62+0.64*cloud.g)+0.23*salt.r,0.0,1.0));
    base = mix(base,vec3(0.149,0.047,0.014),0.66*stain);
    base = mix(base,cleave,clamp(feldspar*0.78+0.47*lip,0.0,1.0));
    light *= (0.73+0.49*COLOR.a+0.21*sand.r)*(1.0-0.74*crack-0.75*parting);
    float polished = 0.0;
    if (COLOR.r>0.5) {
        // Fresh cleavelandite. Broken edges are opaque, broad sheets
        // transmit a little of the warmer colour beneath their feet.
        float face = COLOR.b;
        float root = smoothstep(-0.061,0.132,height-(max(0.16,map.r)-0.5)/0.87);
        float across = dot(site.xz,vec2(cos(UV.y),sin(UV.y)));
        float step_edge = across*54.0+COLOR.g+0.11*salt.g;
        float twinning = smoothstep(0.08,0.58,cos(6.283*step_edge));
        twinning *= 1.0-smoothstep(0.25,0.74,fwidth(step_edge));
        float flake = 0.74+0.31*salt.g+0.26*cloud.r+0.19*COLOR.g+0.12*sand.g;
        float rust = smoothstep(0.1,0.48,cloud.r+0.37*sand.r+0.28*salt.g-0.143*face);
        base = mix(crust,cleave,0.44+0.54*root-0.21*stain)*flake;
        base = mix(base,vec3(0.33,0.106,0.041),rust*0.57);
        light = mix(0.58+1.31*rock,0.91+0.16*twinning,face)*(0.43+0.64*root)*(1.0-0.38*parting);
        shade *= 0.87-0.55*root;
        polished = 0.15+0.63*face+0.16*twinning;
    } else {
        // Keep the large fracture planes legible through the fine grains.
        // Fresh, upward facets see the sky. A broken heel receives bounce
        // light and a little reflected ochre from the oxidised seam.
        float bounce = smoothstep(-0.49,0.015,height+0.11*cloud.r);
        float plane = clamp(0.82+0.21*n.y-0.085*n.x+0.11*salt.g,0.63,1.08);
        light *= plane*(0.78+0.22*bounce);
        base *= mix(vec3(1.05,0.96,0.92),vec3(1.0),bounce);
    }
    grad += 0.21*vec3(sand.r,sand.g,sand.r-sand.g);
    NORMAL = normalize(to_view*(n+(grad-n*dot(n,grad))*(1.12-0.84*polished)));
    ALBEDO = base*light*(1.0-0.94*shade)*(0.79+0.17*polished);
    ROUGHNESS = clamp(0.86+0.24*salt.g-0.35*polished,0.44,0.986);
    SPECULAR = (0.091+0.16*polished)*(1.0-0.88*shade);
}
