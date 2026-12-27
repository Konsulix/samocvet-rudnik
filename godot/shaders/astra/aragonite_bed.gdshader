shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform sampler2D bedrock : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D rind : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 core;
uniform vec3 skin;
uniform mat3 strata;
uniform vec3 extent;
uniform vec3 slope;
uniform vec3 fault;
uniform float shift;
uniform vec4 roots[24];

varying vec3 pos;
varying vec3 plane;
varying flat mat3 to_eye;
varying float shade;

vec3 unroll(vec2 uv) {
    vec2 p = uv*2.0-1.0;
    vec3 n = vec3(p,1.0-abs(p.x)-abs(p.y));
    n.xy -= sign(p)*max(0.0,-n.z);
    return normalize(n);
}

void vertex() {
    pos = strata*VERTEX;
    plane = normalize(mix(unroll(UV),strata*NORMAL,0.37));
    mat3 m = mat3(MODELVIEW_MATRIX)*transpose(strata);
    to_eye = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    shade = 1.0;
    for (int i=0; i<24; i++) {
        vec4 r = roots[i];
        if (r.w<=0.0) break;
        vec3 q = VERTEX-r.xyz;
        float a = length(q)/r.w;
        shade = min(shade,smoothstep(0.37,1.69,a));
    }
}

vec3 stone(sampler2D source, vec3 p, vec3 w) {
    return texture(source,p.zy).rgb*w.x+texture(source,p.xz).rgb*w.y+texture(source,p.xy).rgb*w.z;
}

void fragment() {
    vec3 p = pos;
    vec3 norm = normalize(plane);
    vec3 w = pow(abs(norm),vec3(3.2));
    w /= max(0.0001,dot(w,vec3(1)));
    vec3 tex = stone(bedrock,p*0.52+shift,w);
    vec3 iron = stone(rind,p*0.62+shift*0.62,w);
    vec3 bump = stone(grain,p*0.62+shift*0.62,w)-0.5;
    vec3 coarse = stone(grain,p.zyx*0.31-shift*0.32,w.zyx)-0.5;

    // Keep bedding continuous around every corner. The two scans supply
    // fine fracture and grit. The quarry planes set the colour of the rock.
    float height = p.y/extent.y;
    float seam = dot(p,fault)+0.057*(tex.r-0.36)+0.062*(iron.g-0.16);
    float split = 1.0-smoothstep(0.002,0.027,abs(seam-0.18));
    float bed = dot(p,slope)+0.044*(tex.r-0.36)+0.056*(iron.g-0.16);
    float slip = smoothstep(-0.027,0.034,seam+0.24);
    float s = bed-0.058*slip;
    float layer = abs(sin(s*9.31+shift));
    float gap = 1.0-smoothstep(0.012,0.21,layer);
    float age = 0.41*COLOR.r+0.59*smoothstep(-0.49,-0.05,height);
    float wear = smoothstep(0.15,0.95,age+0.19*(iron.r-0.25));
    float pores = mix(0.54,1.23,smoothstep(0.02,0.49,tex.g));
    float grain_v = clamp(0.74+1.34*iron.g,0.58,1.37);
    vec3 host = mix(core,skin,wear)*mix(1.0,pores,0.83)*grain_v;
    host *= (0.53+0.55*COLOR.g)*(1.0-0.39*split)*(1.0-0.44*gap);
    // A carbonate seam with a second, discontinuous selvage.
    float vein = abs(s+0.24+0.096*sin(shift)+0.015*sin(p.x*7.0+shift));
    float aa = clamp(fwidth(vein),0.0007,0.016);
    float spar = 1.0-smoothstep(0.001,0.006+aa+0.016*iron.r,vein);
    float hair = (1.0-smoothstep(0.001,0.005+aa,abs(vein-0.038)))*smoothstep(0.17,0.37,iron.r);
    vec3 vein_tint = mix(core,vec3(0.49,0.43,0.345),0.71);
    host = mix(host,vein_tint,(0.32*spar+0.21*hair)*pores);
    float cavity = clamp(0.97+0.92*bump.x-0.85*bump.y+0.38*coarse.x,0.57,1.28);
    vec3 t = normalize(cross(norm,abs(norm.y)>0.88 ? vec3(0,0,1) : vec3(0,1,0)));
    vec3 grain_n = t*(bump.x+0.47*coarse.x)+cross(norm,t)*(bump.y+0.47*coarse.y);
    vec3 blended = mix(NORMAL,to_eye*norm,0.29);
    NORMAL = normalize(blended+to_eye*grain_n*(1.12+0.54*wear));
    ALBEDO = host*cavity*(0.14+0.86*shade)*0.81;
    ROUGHNESS = 0.91-0.19*spar;
    SPECULAR = 0.14+0.09*spar;
}
