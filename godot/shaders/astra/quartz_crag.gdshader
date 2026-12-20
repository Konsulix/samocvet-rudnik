shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform sampler2D layers : repeat_enable, filter_linear_mipmap;
uniform sampler2D profile : repeat_disable, filter_linear;
uniform vec4 shelf;
uniform vec4 parting;
uniform vec4 fissure;
uniform vec3 rock_color;
uniform vec3 weathered;
uniform vec3 vein;
uniform float shift;
#include "res://shaders/astra/common/limonite_rock.gdshaderinc"

varying vec3 site;
varying vec3 plane;
varying flat mat3 to_view;

void vertex() {
    site = VERTEX;
    plane = NORMAL;
    mat3 m = mat3(MODELVIEW_MATRIX);
    to_view = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
}

// The same projection and frequency for the scan's colour and relief.
vec3 grit(vec2 p) {
    vec2 g = texture(relief,p).rg*vec2(2.0,-2.0)+vec2(-1,1);
    vec3 rgb = texture(stone,p).rgb;
    return vec3(g,dot(rgb,vec3(0.25,0.65,0.1)));
}

void fragment() {
    vec3 n = normalize(plane);
    vec3 p = site*0.51+shift;
    vec3 w = COLOR.rgb*COLOR.rgb;
    w *= w;
    w /= max(0.0001,dot(w,vec3(1)));
    vec3 a = grit(p.yz);
    vec3 b = grit(p.xz);
    vec3 c = grit(p.xy);
    vec3 grad = vec3(w.y*b.x+w.z*c.x, w.x*a.x+w.z*c.y, w.x*a.y+w.y*b.y);
    float grain = dot(w,vec3(a.z,b.z,c.z));
    vec2 uv = vec2(p.x-0.64*p.z,p.y+0.58*p.z);
    vec3 broad = texture(layers,uv*0.74).rgb-0.5;
    vec3 mid = texture(layers,uv*3.79).rgb-0.5;
    vec3 fine = texture(layers,vec2(p.z+0.38*p.x,p.y-0.59*p.x)*12.8).rgb;
    float height = site.y-dot(site.xz,shelf.zw);
    vec2 surface = texture(profile,0.5+site.xz/(2.52*shelf.xy)).rg;
    float shade = surface.g*smoothstep(-0.29,-0.10,height);
    float crust = smoothstep(-0.13,0.018,height+0.24*broad.r+0.068*mid.r);
    float dust = broad.g*0.52+mid.g*0.24+fine.g*0.17;
    float split = dot(vec4(site,1.0),parting)+0.091*broad.r+0.021*mid.r;
    float joint = dot(vec4(site,1.0),fissure)+0.082*broad.r+0.013*mid.g;
    float split_edge = 1.0-smoothstep(0.004,0.037+0.016*mid.r,abs(split));
    float crack = 1.0-smoothstep(0.004,0.017+fwidth(joint),abs(joint));
    float iron = (1.0-smoothstep(0.01,0.12,abs(joint)))*smoothstep(-0.13,0.52,broad.g+dust);
    float lip = 1.0-smoothstep(0.0,0.038,abs(split+0.047+0.038*mid.r));
    float seam = lip*smoothstep(-0.07,0.51,0.42*broad.r+0.72*mid.g+grain);
    float bed_side = smoothstep(-0.03,0.016,split);
    float pit = 1.0-smoothstep(0.03,0.45,COLOR.a);
    float flake = smoothstep(0.58,0.99,COLOR.a);
    vec3 base = rock_color*(0.68+0.34*bed_side+0.68*broad.r+0.49*mid.g);
    base = mix(base,weathered,clamp(crust*(0.47+0.79*dust)+0.22*mid.r,0.0,0.91));
    base = mix(base,vec3(0.139,0.045,0.015),iron*0.48);
    base = mix(base,vein,0.64*seam);
    float light = clamp(0.085+grain*4.44+0.22*dust,0.20,1.79);
    light *= (0.90+0.21*fine.g)*(1.0-0.42*crack-0.32*split_edge);
    light *= (1.0-0.65*pit+0.21*flake)*(1.0-0.93*shade);
    if (limonite) {
        stain_rock(-height,1.0-shade,shade,crack,broad,mid.g,pit,lip,iron,base,light);
    }
    ALBEDO = base*light;
    grad += 0.19*vec3(fine.r-0.5,fine.g-0.5,fine.r-fine.g);
    NORMAL = normalize(to_view*(n+(grad-n*dot(grad,n))*(1.01+0.11*crust)));
    ROUGHNESS = clamp(0.85+mid.g*0.19+pit*0.09,0.71,0.98);
    SPECULAR = 0.095*(1.0-shade);
}
