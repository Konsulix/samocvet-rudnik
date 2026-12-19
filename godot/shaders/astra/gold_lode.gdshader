shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform sampler2D joints : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D fields : repeat_enable, filter_linear_mipmap;
uniform sampler2D contact : repeat_disable, filter_linear_mipmap;
uniform mat3 strata;
uniform float phase;
uniform int rock;
uniform vec4 bed; // radius, thickness, strike, reef

varying vec3 site;
varying vec3 normal_site;
varying flat vec3 u;
varying flat vec3 v;

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX)*transpose(strata);
    site = strata*VERTEX;
    normal_site = strata*NORMAL;
    u = normalize(m*vec3(1.0,0.36,-0.65));
    v = normalize(m*vec3(0.22,1.0,0.85));
}

void fragment() {
    vec3 n = normalize(normal_site);
    vec3 w = n*n;
    w *= w;
    w /= dot(w,vec3(1.0));
    vec3 p = site*vec3(0.56,0.64,0.51)+phase;
    vec3 scan = w.x*texture(stone,p.zy).rgb + w.y*texture(stone,p.xz).rgb + w.z*texture(stone,p.xy).rgb;
    float light = dot(scan,vec3(0.32,0.48,0.2));
    vec2 uv = vec2(p.x-0.65*p.z+0.36*p.y,0.22*p.x+p.y+0.85*p.z);
    vec3 cut = texture(joints, vec2(p.x+0.59*p.z,p.y-0.64*p.z)*0.84).rgb;
    float joint = smoothstep(0.018,0.18,dot(cut,vec3(0.28,0.55,0.17)));
    vec3 bump = texture(relief,uv*1.2).xyz*2.0-1.0;
    vec4 fault = texture(fields,uv*0.67+phase);
    vec4 fine = texture(fields,vec2(p.x+0.8*p.z,1.4*p.y-0.56*p.z)*1.63);
    vec3 tangent = u*bump.x+v*bump.y;
    NORMAL = normalize(NORMAL+(tangent-NORMAL*dot(tangent,NORMAL))*0.56);
    float dirt = clamp(0.14+0.91*light+0.19*(fine.b-0.5),0.0,1.0);
    float relief_light = clamp(0.86+0.31*bump.z-0.38*bump.x+0.33*bump.y,0.27,1.63);

    // Quartz and ferric margins occupy the same plane as the ore. Slice
    // through it at any angle to expose different islands of fresh stone.
    float split = site.z-bed.z*site.x+0.46*site.y+0.056*sin(5.6*site.x+phase);
    float wave = split+0.24*(fault.b-0.5)+0.113*(light-0.29)+0.048*bump.x;
    float seam = abs(wave);
    float edge = 0.053+0.29*bed.w+0.046*fine.b;
    float quartz = 1.0-smoothstep(edge-0.048,edge+0.055,seam);
    float veinlet = 1.0-smoothstep(0.003,0.023,abs(wave-0.39-0.21*site.x-0.082*fine.b));
    quartz = max(quartz,veinlet*0.73);
    float folds = site.y+0.22*site.x+0.11*site.z+0.072*fault.b+0.028*light;
    float part = sin(57.0*folds+phase)+0.55*sin(119.0*folds-0.5*phase);
    float flakes = smoothstep(-0.69,1.3,part+0.62*(fine.b-0.5));
    float crack = 1.0-smoothstep(0.001,0.014,abs(folds+bed.y*0.42+0.023*bump.x));
    float weather = smoothstep(0.41,0.73,0.60*fault.b+0.26*fine.b+0.28*COLOR.g+0.12*light);
    float oxide = smoothstep(0.55,0.88,0.26*weather+0.45*fine.b+0.13*light+0.16*(1.0-joint));
    oxide = max(oxide,0.66*(1.0-smoothstep(0.0,0.043,abs(seam-edge)))*weather);

    vec3 chalk = mix(vec3(0.144,0.132,0.127),vec3(0.58,0.57,0.57),dirt);
    vec3 fresh = mix(vec3(0.018,0.020,0.027),vec3(0.125,0.132,0.138),0.57*dirt+0.43*flakes);
    vec3 rind = vec3(0.095,0.067,0.047);
    if (rock==1) {
        fresh = mix(vec3(0.014,0.033,0.034),vec3(0.078,0.188,0.142),0.60*dirt+0.40*flakes);
        rind = vec3(0.06,0.082,0.067);
    } else if (rock==2) {
        fresh = mix(vec3(0.098,0.07,0.047),vec3(0.44,0.386,0.33),dirt+0.10*flakes);
        rind = vec3(0.22,0.11,0.046);
    }
    vec3 base = mix(fresh,rind,weather*0.56);
    base = mix(base,chalk*(1.0+0.68*bed.w),quartz*(0.94-0.20*weather));
    base = mix(base,vec3(0.116,0.039,0.012),oxide*0.73);
    base *= (0.14+1.98*light)*(0.44+0.89*dirt)*relief_light;
    base *= (0.45+0.55*joint+0.16*cut.g)*(0.78+0.22*smoothstep(-bed.y,-0.05,site.y));
    base *= (rock==2 ? 1.48 : 1.0)*(0.66+0.62*COLOR.r)*(1.0-0.51*crack)*(1.0-0.36*fine.a);
    float shadow = texture(contact,site.xz/(2.65*bed.x)+0.5).r;
    shadow *= smoothstep(-0.38,-0.043,site.y+0.04);
    ALBEDO = base*(1.0-0.91*shadow);
    ROUGHNESS = 0.88-0.14*quartz-0.09*flakes;
    SPECULAR = (0.06+0.11*quartz+0.052*flakes)*(1.0-shadow);
}
