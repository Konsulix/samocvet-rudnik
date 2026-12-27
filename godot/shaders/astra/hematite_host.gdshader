shader_type spatial;
render_mode cull_back, specular_disabled, diffuse_burley;

// Poly Haven rock_boulder_cracked (CC0), sampled as surface relief. The
// block carries its own three local pigments and sediment orientation.
uniform sampler2D boulder : filter_linear_mipmap, repeat_enable;
uniform sampler2D fractures : filter_linear_mipmap, repeat_enable;
uniform vec3 fresh : source_color;
uniform vec3 rind : source_color;
uniform vec3 ochre : source_color;
uniform vec3 strata;
uniform vec4 fault;
uniform float phase;
uniform float level;
#include "res://shaders/astra/hematite_shadow.gdshaderinc"

varying vec3 site;
varying vec3 plane;

void vertex() {
    site = VERTEX;
    plane = NORMAL;
}

vec3 stone(vec3 p, vec3 w) {
    return w.x*texture(boulder,p.zy).rgb+w.y*texture(boulder,p.xz).rgb+w.z*texture(boulder,p.xy).rgb;
}

vec3 bump(vec3 p, vec3 w) {
    vec2 a = texture(fractures,p.zy).rg-0.5;
    vec2 b = texture(fractures,p.xz).rg-0.5;
    vec2 c = texture(fractures,p.xy).rg-0.5;
    return vec3(0.,a.y,a.x)*w.x+vec3(b.x,0.,b.y)*w.y+vec3(c,0.)*w.z;
}

void fragment() {
    mat3 mv = mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
    mat3 view = mv*inversesqrt(dot(mv[0],mv[0]));
    vec3 n = normalize(plane);
    vec3 w = vec3(UV*UV,max(0.0,1.0-dot(UV,UV)));
    w = w*w+vec3(0.016);
    w /= max(dot(w,vec3(1.0)),0.001);
    float h = dot(strata,site);
    vec3 shift = vec3(phase,0.5*phase,1.8*phase);
    vec3 pos = site*(0.36+0.23*phase)+shift;
    vec3 coarse = stone(pos,w);
    vec3 grit = stone(2.94*pos+0.29*strata*h+0.34,w);
    vec3 fold = stone(pos*0.52+strata*(h*1.72)+0.712,w);
    float mineral = 0.62*coarse.g+0.38*grit.b;
    float crack = 1.0-smoothstep(0.24,0.5,coarse.g);
    float old = smoothstep(0.07,0.94,COLOR.r+1.55*(fold.g-0.55)+0.96*(mineral-0.51)+0.48*crack);
    float oxide = smoothstep(0.21,0.37,coarse.r-coarse.b+0.21*crack+0.15*(grit.r-grit.b-0.27));
    float bed = h*13.0+1.03*fold.g+0.23*coarse.g+0.064*grit.r+phase*28.0;
    float cleavage = smoothstep(0.91,1.0,sin(bed*2.7+1.12*sin(2.23*bed)));
    float veins = smoothstep(0.62,0.91,fold.g*0.78+0.3*grit.g+0.11*cleavage);
    float fleck = smoothstep(0.67,0.84,grit.g);
    float contact = contacts(site,n,transpose(view)*normalize(vec3(-0.49,0.78,0.58)));
    float top = smoothstep(level-0.24,level+0.075,site.y+0.14*(grit.r-0.5));
    // Rust collects in a cross-cutting fault. A small slip has left
    // the opposite wall lighter, where the weathered skin sheared off.
    float part = dot(fault,vec4(site,1.0))+0.061*(fold.g-0.55)+0.024*(grit.g-0.53);
    float spread = max(0.0025,0.64*fwidth(part));
    float fault_line = 1.0-smoothstep(0.001-spread,0.005+spread,abs(part));
    float stain = 1.0-smoothstep(0.001,0.049,abs(part));
    float slip = smoothstep(0.003,0.015,part)*(1.0-smoothstep(0.015,0.056,part));
    // Keep the average darkening once the seams are smaller than a pixel.
    float seam = pow(0.5+0.5*cos(17.3*bed+phase*31.0),6.0);
    seam = mix(seam,0.2256,smoothstep(0.055,0.18,fwidth(bed)));
    seam *= smoothstep(0.51,0.79,fold.r)*smoothstep(0.39,0.61,grit.g);
    float iron = clamp(0.16*old*oxide+0.51*crack+top*(0.18+0.33*oxide)+0.36*cleavage,0.0,1.0);
    vec3 pigment = mix(fresh,rind,0.96*old*(1.0-0.38*slip));
    pigment = mix(pigment,ochre,min(1.0,iron+0.45*stain));
    pigment = mix(pigment,fresh*1.04,clamp(0.24*fleck+0.36*veins,0.0,0.69));
    float value = 0.88+1.39*(coarse.g-0.54)+1.54*(grit.g-0.54)+0.51*(fold.g-0.54);
    value *= (1.0-0.69*crack)*(0.77+0.34*COLOR.g)*(1.0-0.29*seam);
    value *= 1.0-0.57*fault_line+0.12*slip;
    vec3 grain = bump(pos,w)+0.52*bump(2.94*pos+0.29*strata*h+0.34,w);
    grain -= n*dot(grain,n);
    NORMAL = normalize(NORMAL+view*grain*(2.25+0.78*old));
    ALBEDO = pigment*clamp(0.31*value,0.032,0.53)*mix(0.045,1.0,contact)*COLOR.a;
    METALLIC = 0.0;
    ROUGHNESS = 0.96;
}
