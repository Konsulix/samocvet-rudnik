shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

#include "res://shaders/astra/common/limonite_rock.gdshaderinc"

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform sampler2D joints : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D fields : repeat_enable, filter_linear_mipmap;
uniform sampler2D contact : repeat_disable, filter_linear_mipmap;
uniform mat3 strata;
uniform sampler3D surrounds : filter_linear, repeat_disable;
uniform vec3 volume_origin;
uniform float volume_scale;
uniform float phase;
uniform int rock;
uniform vec2 joint_dir;
uniform vec4 talus; // accessory centre and signed growth radius
uniform vec4 bed; // radius, thickness, strike, reef

varying vec3 site;
varying vec3 normal_site;
varying flat vec3 u;
varying flat vec3 v;

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX)*transpose(strata);
    site = strata*VERTEX;
    normal_site = strata*(COLOR.rgb*2.0-1.0);
    u = normalize(m*vec3(1.0,0.36,-0.65));
    v = normalize(m*vec3(0.22,1.0,0.85));
}

void fragment() {
    vec3 w = normal_site*normal_site;
    w = max(w*w,vec3(0.0003));
    w /= dot(w,vec3(1.0));
    vec3 p = site*vec3(0.56,0.64,0.51)+phase;
    vec3 scan = w.x*texture(stone,p.zy).rgb + w.y*texture(stone,p.xz).rgb + w.z*texture(stone,p.xy).rgb;
    float light = dot(scan,vec3(0.32,0.48,0.2));
    vec2 uv = vec2(p.x-0.65*p.z+0.36*p.y,0.22*p.x+p.y+0.85*p.z);
    vec3 cut = texture(joints,vec2(p.x+0.59*p.z,p.y-0.64*p.z)*0.62).rgb;
    float joint = smoothstep(0.018,0.18,dot(cut,vec3(0.28,0.55,0.17)));
    vec3 bump = texture(relief,uv*1.2).xyz*2.0-1.0;
    vec4 fault = texture(fields,uv*0.67+phase);
    vec4 fine = texture(fields,vec2(p.x+0.8*p.z,1.4*p.y-0.56*p.z)*1.63);
    vec3 tangent = u*bump.x+v*bump.y;
    NORMAL = normalize(NORMAL+(tangent-NORMAL*dot(tangent,NORMAL))*0.56);
    float dirt = clamp(0.12+0.93*light+0.14*(fine.b-0.5),0.0,1.0);
    float relief_light = clamp(0.86+0.31*bump.z-0.38*bump.x+0.33*bump.y,0.27,1.63);

    // Quartz and ferric margins occupy the same plane as the ore. Slice
    // through it at any angle to expose different islands of fresh stone.
    float split = site.z-bed.z*site.x+0.46*site.y+0.056*sin(5.6*site.x+phase);
    float wave = split+0.24*(fault.b-0.5)+0.113*(light-0.29)+0.048*bump.x;
    float seam = abs(wave);
    float edge = 0.071+0.25*bed.w+0.11*fault.b-0.061*fine.b;
    float quartz = 1.0-smoothstep(edge-0.048,edge+0.055,seam);
    float veinlet = 1.0-smoothstep(0.003,0.023,abs(wave-0.39-0.21*site.x-0.082*fine.b));
    quartz = max(quartz,veinlet*0.73);
    float folds = site.y+0.22*site.x+0.11*site.z+0.072*fault.b+0.028*light;
    float part = sin(57.0*folds+phase)+0.55*sin(119.0*folds-0.5*phase);
    float flakes = smoothstep(-0.69,1.3,part+0.62*(fine.b-0.5));
    float crack = 1.0-smoothstep(0.001,0.014,abs(folds+bed.y*0.42+0.023*bump.x));
    float axis = dot(joint_dir,site.xz);
    float heel = dot(joint_dir,vec2(site.z,-site.x));
    float face = smoothstep(-0.49,-0.10,axis/bed.x+0.29*fault.b);
    float chip = smoothstep(0.11,0.28,heel+0.56*site.y+0.31*cut.r+0.08*bump.x);
    float weather = smoothstep(0.40,0.78,0.44*fault.b+0.16*fine.b+0.24*COLOR.a+0.28*face-0.26*chip);
    float oxide = smoothstep(0.55,0.88,0.26*weather+0.45*fine.b+0.13*light+0.16*(1.0-joint));
    oxide = max(oxide,0.66*(1.0-smoothstep(0.0,0.043,abs(seam-edge)))*weather);

    vec3 chalk = mix(vec3(0.144,0.132,0.127),vec3(0.58,0.57,0.57),dirt);
    vec3 fresh = mix(vec3(0.044,0.051,0.061),vec3(0.21,0.233,0.249),0.57*dirt+0.43*flakes);
    vec3 rind = vec3(0.105,0.092,0.087);
    if (rock==1) {
        fresh = mix(vec3(0.023,0.042,0.038),vec3(0.131,0.227,0.187),0.60*dirt+0.40*flakes);
        rind = vec3(0.077,0.104,0.078);
    } else if (rock==2) {
        fresh = mix(vec3(0.098,0.07,0.047),vec3(0.44,0.386,0.33),dirt+0.10*flakes);
        rind = vec3(0.22,0.11,0.046);
    }
    vec3 base = mix(fresh,rind,weather*0.56);
    // A broad cross-break exposes fresh interior. The weathering rind
    // remains mostly on the softer beds and the outside of the slab.
    float inside = 1.0-smoothstep(-0.59,-0.27,site.y/bed.y+0.14*fault.b);
    float slab = smoothstep(0.065,0.195,folds+0.46*bed.y+0.08*cut.g);
    float split_face = max(chip,1.0-face)*(0.57+0.43*inside);
    vec3 core = mix(fresh,chalk,0.38+0.25*slab);
    base = mix(base,core,split_face*(rock==2 ? 0.85 : 0.64));
    vec3 vein = mix(chalk,vec3(0.62,0.59,0.53),0.32*bed.w);
    base = mix(base,vein*(1.0+0.63*bed.w),quartz*(0.94-0.28*weather));
    float lens = 1.0-smoothstep(0.003,0.029,abs(folds+bed.y*0.55+0.036*bump.x));
    base = mix(base,chalk,0.49*lens*(1.0-0.68*weather));
    if (talus.w!=0.0) {
        float reach = length((site-talus.xyz)*vec3(1.0,1.18,1.32))/abs(talus.w);
        float fringe = 1.0-smoothstep(0.29,1.41,reach+0.56*(fine.b-0.5)+0.20*bump.x);
        vec3 stain = talus.w<0.0 ? vec3(0.019,0.109,0.089) : chalk;
        base = mix(base,stain,fringe*min(0.89,0.35+0.91*fault.b));
    }
    base = mix(base,vec3(0.116,0.039,0.012),oxide*0.73);
    base *= (0.124+1.89*light)*(0.53+0.88*dirt)*relief_light;
    base *= (0.45+0.57*joint+0.26*cut.g)*(0.82+0.18*smoothstep(-bed.y,-0.05,site.y));
    base *= (rock==2 ? 1.19 : 1.0)*(0.90+0.16*fault.b)*(1.0-0.51*crack)*(1.0-0.36*fine.a);
    float shadow = texture(contact,site.xz/(2.65*bed.x)+0.5).r;
    shadow *= smoothstep(-0.38,-0.043,site.y+0.04);
    vec3 local = transpose(strata)*site;
    vec3 probe = (local-volume_origin)*volume_scale+0.5;
    vec3 sky = normalize(transpose(strata)[1]+vec3(0.0,0.75,0.0))*volume_scale;
    float near_ore = texture(surrounds,probe+0.084*sky).r;
    float overhang = texture(surrounds,probe+0.216*sky).r;
    float cover = clamp(0.78*near_ore+0.47*overhang,0.0,1.0);
    shadow = max(shadow,cover);
    float shade = 1.0-0.91*shadow;
    if (limonite) {
        float rust = 1.0-smoothstep(0.018,0.17,abs(folds+bed.y*0.42));
        float hollow = (1.0-joint)*0.43+0.57*rust;
        stain_rock(site.y,1.0-shadow,cover,crack,scan,fine.b-0.36,hollow,
                   weather,oxide+rust,base,shade);
    }
    ALBEDO = base*shade;
    ROUGHNESS = 0.88-0.14*quartz-0.09*flakes;
    SPECULAR = (0.06+0.11*quartz+0.052*flakes)*(1.0-shadow);
}
