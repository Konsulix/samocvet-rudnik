shader_type spatial;
render_mode unshaded, cull_back;
#include "res://shaders/astra/rhodo_ground.gdshaderinc"
uniform sampler2D rock_normal : repeat_enable, filter_linear_mipmap;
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
    vec3 uv = site*0.94+seed_shift.xyx;
    vec3 pat = w.x*texture(outcrop,uv.zy).rgb+w.y*texture(outcrop,uv.xz).rgb+w.z*texture(outcrop,uv.xy).rgb;
    vec2 mx = texture(rock_normal,uv.zy).xy-0.502;
    vec2 my = texture(rock_normal,uv.xz).xy-0.502;
    vec2 mz = texture(rock_normal,uv.xy).xy-0.502;
    vec3 bump = w.x*vec3(0.0,mx.y,mx.x)+w.y*vec3(my.x,0.0,my.y)+w.z*vec3(mz,0.0);
    vec3 detail = texture(outcrop,vec2(uv.x-uv.z*0.72,uv.y+uv.z*0.65)*2.74-seed_shift).rgb;
    float val = relief_light(0.89*pat.g+0.24*detail.g-0.053);
    float bed = dot(site,strata.xyz)-strata.w;
    float trace = bed+0.23*(pat.r-0.51)+0.085*(detail.r-0.51);
    float band = abs(trace);
    float seam = (1.0-smoothstep(0.002,0.022,band))*smoothstep(0.37,0.61,detail.r);
    float grain = smoothstep(0.26,0.85,COLOR.r-0.21*trace+(detail.b-0.31)*1.48+(pat.b-0.31)*1.12);
    float rust = smoothstep(0.028,0.146,abs(trace+0.135));
    vec3 color = mix(crust,fresh,grain*(0.56+0.44*rust));
    color = mix(color,gangue,seam*(0.21+0.29*COLOR.g));
    vec3 f = frame*normalize(n+2.06*bump);
    float flatness = smoothstep(-0.24,0.68,f.y);
    float key = max(0.0,dot(f,vec3(-0.54,0.71,0.45)));
    float fill = max(0.0,dot(f,vec3(0.86,0.26,0.44)));
    float rim = max(0.0,dot(f,vec3(0.42,0.57,-0.70)));
    vec3 lamps = vec3(0.091,0.113,0.157)*(1.0+0.86*flatness)
            + vec3(0.83,0.735,0.67)*key + vec3(0.18,0.24,0.35)*fill + vec3(0.68,0.68,0.85)*rim;
    float occlusion = mix(1.0,umbra(site),smoothstep(-0.22,0.22,n.y+0.13)*smoothstep(-0.46,-0.078,site.y));
    float spec = pow(max(0.0,dot(f,normalize(VIEW+vec3(-0.54,0.71,0.45)))),15.0);
    ALBEDO = (color*val*lamps + vec3(0.012)*spec*(0.21+grain))*occlusion;
}
