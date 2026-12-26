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
    vec3 tex = stone(bedrock,p*0.63+shift,w);
    vec3 warm = stone(rind,p*0.68+shift*0.62+tex.r*0.047,w);
    vec3 sand = stone(rind,p.zxy*1.95-shift,w.zxy);
    vec3 bump = stone(grain,p*0.98+shift*0.91,w)-0.5;
    vec3 coarse = stone(grain,p.zyx*0.44-shift*0.32,w.zyx)-0.5;
    float height = p.y/extent.y;
    float bed = dot(p,slope)+0.089*(tex.r-0.18)+0.069*(warm.g-0.15);
    float split = 1.0-smoothstep(0.01,0.22,abs(sin(bed*9.31+shift)));
    float cut = dot(p,fault)+0.086*(tex.r-0.17)+0.071*(sand.r-0.25);
    float crevice = 1.0-smoothstep(0.004,0.039,abs(cut-0.18));
    float layer = abs(sin(29.0*bed-1.41+warm.g));
    float stripe = (1.0-smoothstep(0.04,0.26,layer))*smoothstep(0.11,0.32,warm.r);
    float rind_v = COLOR.r*0.42+0.35*smoothstep(-0.62,-0.04,height)+0.16*split+0.81*(warm.r-0.20);
    float brown = smoothstep(0.06,0.32,tex.r+0.83*warm.g+0.57*sand.g-0.166);
    float erosion = smoothstep(0.01,0.94,rind_v+0.54*(brown-0.54));
    float pores = smoothstep(0.02,0.157,tex.g+0.52*(sand.r-0.21));
    float grit = clamp(0.49+2.42*warm.g+1.57*sand.g-0.23,0.41,1.54);
    float fresh = (0.58+0.58*pores)*mix(1.0,grit,0.79);
    vec3 host = mix(core,skin,erosion);
    host *= mix(vec3(0.54,0.49,0.46),vec3(1.14,1.04,0.96),brown);
    host *= (0.49+0.62*COLOR.g)*(1.0-0.48*split)*(1.0-0.55*crevice);
    host *= mix(fresh,grit*(0.34+0.76*pores),erosion);
    float vein = 1.0-smoothstep(0.003,0.023,abs(bed+0.268+0.046*sand.g+0.136*sin(shift)));
    host = mix(host,vec3(0.45,0.375,0.27),0.49*vein*brown+0.11*stripe);
    float cavity = clamp(0.93+1.50*bump.x-1.42*bump.y+0.58*coarse.x,0.36,1.51);
    float meal = clamp(0.79+1.54*sand.r+0.69*warm.g-0.23,0.63,1.41);
    host *= meal;
    vec3 t = normalize(cross(norm,abs(norm.y)>0.88 ? vec3(0,0,1) : vec3(0,1,0)));
    vec3 grain_n = t*(bump.x+0.57*coarse.x)+cross(norm,t)*(bump.y+0.55*coarse.y);
    vec3 blended = mix(NORMAL,to_eye*norm,0.56-0.26*erosion);
    NORMAL = normalize(blended+to_eye*grain_n*(1.17+0.81*erosion));
    ALBEDO = host*cavity*(0.116+0.884*shade)*0.65;
    ROUGHNESS = 0.94;
    SPECULAR = 0.086;
}
