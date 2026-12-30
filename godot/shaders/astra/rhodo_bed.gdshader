shader_type spatial;
render_mode unshaded, cull_back;
#include "res://shaders/astra/rhodo_ground.gdshaderinc"
uniform sampler2D rock_normal : repeat_enable, filter_linear_mipmap;
uniform sampler2D fractures : repeat_enable, filter_linear_mipmap;
uniform vec4 strata;
uniform vec3 gangue;
varying vec3 site;
varying vec3 face;
varying flat mat3 frame;

void vertex() {
    site = VERTEX;
    face = NORMAL;
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
}

void fragment() {
    vec3 n = normalize(face);
    vec3 w = n*n;
    w *= w*w;
    w /= dot(w,vec3(1));
    vec3 uv = site*0.68+seed_shift.xyx;
    vec3 pat = w.x*texture(outcrop,uv.zy).rgb+w.y*texture(outcrop,uv.xz).rgb+w.z*texture(outcrop,uv.xy).rgb;
    vec2 mx = texture(rock_normal,uv.zy).xy-0.502;
    vec2 my = texture(rock_normal,uv.xz).xy-0.502;
    vec2 mz = texture(rock_normal,uv.xy).xy-0.502;
    vec3 bump = w.x*vec3(0.0,mx.y,mx.x)+w.y*vec3(my.x,0.0,my.y)+w.z*vec3(mz,0.0);
    // The pore network is projected in oblique coordinates across all
    // three breaks. The manganese vein emerges through the rusty rind.
    vec2 cleft = vec2(uv.x-uv.z*0.71,uv.y+uv.z*0.47);
    vec3 detail = texture(outcrop,cleft*4.31-seed_shift).rgb;
    float split = texture(fractures,cleft*1.41+pat.rg*0.061).g;
    float cavity = 1.0-smoothstep(0.28,0.58,split);
    float bed = dot(site,strata.xyz)-strata.w;
    float trace = bed+0.205*(pat.r-0.51)+0.085*(detail.r-0.51)+0.085*(split-0.59);
    float band = abs(trace);
    float crust_edge = 1.0-smoothstep(0.011,0.094,abs(trace+0.035));
    float seam = (1.0-smoothstep(0.003,0.021+0.014*COLOR.g,band))*smoothstep(0.35,0.49,detail.r);
    float echo = 1.0-smoothstep(0.001,0.012,abs(trace+0.077+0.19*(pat.g-0.39)));
    float grain = smoothstep(0.12,0.79,COLOR.r-0.37*trace+(detail.b-0.31)*1.03+(pat.b-0.31)*1.74);
    float exposed = clamp(grain+0.29*(split-0.5)-0.47*crust_edge,0.0,1.0);
    vec3 color = mix(crust,fresh,exposed);
    color = mix(color,gangue,0.64*seam+0.22*echo);
    float val = 0.32+0.61*relief_light(0.73*pat.g+0.49*detail.g-0.094);
    val *= (1.0-0.69*cavity)*(0.98-0.29*crust_edge+0.45*seam);
    vec3 f = frame*normalize(n+1.49*bump);
    float flatness = smoothstep(-0.24,0.68,f.y);
    float key = max(0.0,dot(f,vec3(-0.54,0.71,0.45)));
    float fill = max(0.0,dot(f,vec3(0.86,0.26,0.44)));
    float rim = max(0.0,dot(f,vec3(0.42,0.57,-0.70)));
    vec3 lamps = vec3(0.124,0.14,0.163)*(1.0+0.86*flatness)
            + vec3(0.83,0.735,0.67)*key + vec3(0.18,0.24,0.35)*fill + vec3(0.68,0.68,0.85)*rim;
    float occlusion = mix(1.0,umbra(site),smoothstep(-0.22,0.22,n.y+0.13)*smoothstep(-0.46,-0.078,site.y));
    float spec = pow(max(0.0,dot(f,normalize(VIEW+vec3(-0.54,0.71,0.45)))),15.0);
    ALBEDO = (color*val*lamps + vec3(0.019,0.018,0.016)*spec*(0.21+grain)*(1.0-cavity))*occlusion;
}
