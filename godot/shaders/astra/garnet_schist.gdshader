shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform mat3 strata;
uniform vec4 shelf;
uniform vec4 cores[8];
uniform float phase;
uniform bool limonite;

varying vec3 site;
varying vec3 normal_local;
varying flat vec3 u;
varying flat vec3 v;
varying float light;

void vertex() {
    site = strata*VERTEX;
    normal_local = strata*NORMAL;
    mat3 m = mat3(MODELVIEW_MATRIX)*transpose(strata);
    u = normalize(m*vec3(1.0,0.0,0.41));
    v = normalize(m*vec3(0.0,1.0,-0.79));
    light = 1.0;
    for (int i=0; i<8; ++i) {
        vec4 c = cores[i];
        if (c.w<=0.0) break;
        vec3 delta = VERTEX-c.xyz;
        float reach = length(delta)/c.w;
        float shade = length(delta+0.29*transpose(strata)[1]*c.w)/c.w;
        light = min(light,smoothstep(0.68,1.43,min(reach,shade)));
    }
}

float mean3(vec3 a) { return dot(a,vec3(0.27,0.53,0.20)); }

void fragment() {
    vec3 n = normalize(normal_local);
    vec3 p = site * vec3(0.53,0.67,0.62) + phase;
    vec3 w = n*n;
    w *= w;
    w /= dot(w,vec3(1.0));
    vec3 scan = w.x*texture(stone,p.yz).rgb + w.y*texture(stone,p.xz).rgb
              + w.z*texture(stone,p.xy).rgb;
    vec2 uv = vec2(p.x+0.41*p.z,p.y-0.79*p.z);
    vec3 bump = texture(relief,1.43*uv).xyz*2.0-1.0;
    vec3 grain = texture(stone,uv*vec2(0.78,1.7)).rgb;
    vec3 t = u*bump.x + v*bump.y;
    NORMAL = normalize(NORMAL + (t-dot(t,NORMAL)*NORMAL)*0.82);
    float dirt = mean3(grain);
    float vein = site.y + site.x*shelf.z - site.z*0.08
            + 0.051*sin(5.2*site.x+2.6*site.z+phase)
            + 0.034*sin(8.5*site.z-3.1*site.x+phase) + 0.12*(dirt-0.31);
    // Let thin beds pinch out into each other across the broken sides.
    // Sample along the fold, so the two ends of a band stay related.
    float side = 1.0-smoothstep(-0.44,-0.047,site.y);
    vec2 fold = vec2(uv.x*0.46,vein*0.91+0.16*site.z+phase);
    float seam_dust = texture(stone,fold).g;
    float lens = smoothstep(0.09,0.46,seam_dust+0.33*(dirt-0.24));
    float slip = vein*(57.0+3.1*phase)+side*(3.7*seam_dust+0.51*bump.x);
    float layers = sin(slip)+0.61*sin(slip*0.67+2.1*dirt)+0.36*sin(slip*2.7+phase);
    float mica = smoothstep(-0.37,0.94,layers+1.6*side*(lens-0.45));
    float quartz = 1.0-smoothstep(0.007,0.068,abs(vein+0.19+dirt*0.046));
    float iron = smoothstep(0.38,0.57,dirt+0.12*bump.x);
    vec3 base = mix(vec3(0.015,0.020,0.026),vec3(0.112,0.088,0.062),shelf.w);
    vec3 sheet = mix(vec3(0.14,0.162,0.20),vec3(0.47,0.397,0.31),shelf.w);
    vec3 color = mix(base,sheet,0.51*mica+side*(0.092+0.13*lens-0.14*mica));
    color = mix(color,vec3(0.145,0.102,0.064),0.38*side*lens*lens);
    color = mix(color,vec3(0.168,0.067,0.024),iron*0.80);
    color = mix(color,vec3(0.46,0.427,0.366),quartz*0.79);
    float marble = smoothstep(0.66,0.90,shelf.w);
    float seam = abs(vein + 0.18 + (dirt-0.29)*0.20 + 0.31*site.z);
    float line = 1.0-smoothstep(0.012,0.037,abs(seam-0.13));
    float chalk = smoothstep(0.085,0.36,0.68*dirt+0.31*mean3(scan)+0.071*bump.x);
    vec3 ivory = mix(vec3(0.11,0.082,0.049),vec3(0.44,0.405,0.342),chalk);
    ivory = mix(ivory,vec3(0.18,0.071,0.017),iron*0.79);
    color = mix(color,ivory,marble*(0.78-0.52*line));
    float chlorite = smoothstep(0.17,0.51,dirt+0.08*bump.x)*(1.0-smoothstep(0.11,0.39,shelf.w));
    color = mix(color,vec3(0.041,0.093,0.069)*(0.37+mica),chlorite*0.81);
    color *= (0.18+2.31*mean3(scan))*(0.39+1.51*dirt)*mix(0.18,1.31,COLOR.r);
    color *= clamp(0.72+0.39*bump.z + 0.49*bump.y - 0.31*bump.x,0.18,1.52);
    float occlusion = light;
    if (limonite) {
        float stain = (1.0-smoothstep(0.08,0.82,light))*smoothstep(-0.36,-0.05,site.y);
        float oxide = smoothstep(0.37,0.87,0.63*dirt+0.53*mean3(scan)+0.21*bump.x+0.13*(1.0-mica));
        vec3 rust = mix(vec3(0.095,0.013,0.002),vec3(0.39,0.11,0.023),oxide);
        float cover = smoothstep(0.29,0.77,stain*(0.38+oxide));
        color = mix(color,rust*(0.38+0.64*bump.z+0.31*bump.x),cover*0.89);
        occlusion = max(occlusion,0.29*cover);
    }
    ALBEDO = color*(0.073+0.927*occlusion);
    ROUGHNESS = 0.84-0.28*mica-0.10*quartz;
    SPECULAR = 0.04+0.15*mica;
}
