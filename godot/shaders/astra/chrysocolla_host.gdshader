shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

uniform mat3 strata;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D bump : repeat_enable, filter_linear_mipmap;
uniform sampler2D ore : repeat_enable, filter_linear_mipmap;
uniform sampler2D rind : repeat_enable, filter_linear_mipmap;
uniform sampler2D heights : repeat_disable, filter_linear;
uniform vec2 map_scale;
uniform vec2 joint;
uniform float phase;
uniform int lithology;
uniform vec3 oxide_root;
uniform vec4 accessory;
#include "res://shaders/astra/common/limonite_rock.gdshaderinc"

varying vec3 site;
varying flat mat3 frame;

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX)*transpose(strata);
    frame = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    site = strata*VERTEX;
}

void fragment() {
    vec3 n = transpose(frame)*NORMAL;
    vec3 w = n*n;
    w = max(w*w,vec3(0.0004));
    w /= dot(w,vec3(1));
    vec3 p = site*vec3(0.63,0.72,0.68)+phase;
    vec3 scan = texture(stone,p.xy).rgb*w.z + texture(stone,p.zy).rgb*w.x + texture(stone,p.xz).rgb*w.y;
    vec2 uv = vec2(p.x-0.65*p.z,p.y+0.79*p.z);
    vec3 grain = texture(bump,uv*1.14).rgb*2.0-1.0;
    vec4 vein = texture(ore,uv*0.52+phase);
    vec4 fine = texture(rind,vec2(p.x+0.56*p.z,p.y-0.75*p.z)*1.57);
    vec3 relief = frame*vec3(grain.xy,0.85*grain.y-0.57*grain.x);
    NORMAL = normalize(NORMAL+0.62*(relief-NORMAL*dot(relief,NORMAL)));
    float light = dot(scan,vec3(0.33,0.49,0.18));
    float bed = site.z+dot(joint,site.xy)*0.27+0.09*site.x+0.08*(vein.r-0.5)+0.04*grain.x;
    float slice = smoothstep(-0.02,0.07,site.x+0.38*site.y+0.56*site.z+0.24*(vein.g-0.5));
    float lamina = 0.5+0.31*sin(62.0*bed+phase)+0.19*sin(106.0*bed+vein.b);
    float dirt = clamp(0.82*light+0.26*vein.r+0.25*fine.b+0.20*lamina,0.0,1.0);
    vec3 fresh = mix(vec3(0.022,0.019,0.031),vec3(0.224,0.175,0.146),dirt);
    vec3 old = vec3(0.125,0.061,0.024);
    if (lithology==1) {
        fresh = mix(vec3(0.114,0.084,0.059),vec3(0.59,0.51,0.40),dirt);
        old = vec3(0.244,0.155,0.091);
    } else if (lithology==2) {
        fresh = mix(vec3(0.032,0.016,0.019),vec3(0.176,0.088,0.043),dirt);
        old = vec3(0.082,0.034,0.016);
    }
    float rust = smoothstep(0.41,0.73,0.46*vein.r+0.33*vein.g+0.30*COLOR.g+0.12*grain.y);
    float quartz = 1.0-smoothstep(0.002,0.026,abs(bed+0.28+0.23*site.x));
    float joint_line = 1.0-smoothstep(0.003,0.014,abs(bed+0.193+0.07*vein.g));
    vec3 host = mix(fresh,old,rust);
    host = mix(host,vec3(0.31,0.273,0.231),0.29*slice*(1.0-rust)+quartz*0.51);
    // The same copper-bearing fissure breaks through to the underside.
    float fissure = dot(joint,site.xy)+0.53*site.z+0.26*vein.r-0.062+0.04*grain.x;
    float bleach = 1.0-smoothstep(0.018,0.067,abs(fissure)+0.09*fine.a);
    float copper = (1.0-smoothstep(0.002,0.028,abs(fissure)))*smoothstep(0.18,0.62,vein.g);
    host = mix(host,vec3(0.26,0.24,0.21),bleach*0.63);
    host = mix(host,vec3(0.008,0.24,0.235),copper);
    float pores = mix(0.91,0.31,fine.a)*mix(1.0,0.36,vein.a);
    host *= (0.12+2.32*light)*(0.58+0.91*dirt)*(0.88+0.34*grain.z-0.47*grain.x+0.25*grain.y);
    host *= pores*(1.0-0.53*joint_line)*(0.86+0.37*fine.b);
    float ao = 1.0;
    // Skip contact work on the broken back.
    if (COLOR.b<0.73) {
        vec4 field = texture(heights,site.xy*map_scale+0.5);
        float near = 1.0-smoothstep(0.012,0.18,abs(field.r-site.z));
        float touch = smoothstep(-0.092,0.025,field.b)*near;
        float trace = smoothstep(-0.172,0.054,field.b+0.21*(vein.g-0.5)+0.089*grain.r);
        vec3 seep = mix(vec3(0.002,0.061,0.033),vec3(0.005,0.393,0.406),vein.r);
        host = mix(host,seep*(0.14+1.73*light),0.83*near*trace);
        ao = 1.0-0.77*touch;
    }
    if (limonite) {
        float stain = length((site-oxide_root)*vec3(1.0,1.0,0.82));
        float iron = 1.0-smoothstep(0.13,0.56,stain+0.28*(vein.r-0.5)+0.13*grain.r);
        float deposit = smoothstep(0.12,0.63,0.74*vein.g+0.48*fine.b-0.18*lamina+0.19*grain.g);
        float film = iron*(0.39+0.59*deposit)+0.29*vein.a;
        float recess = smoothstep(0.32,0.68,vein.g+0.48*fine.a);
        vec3 rust_host = host;
        stain_rock(0.025+0.18*stain,1.0-iron,film,vein.a,scan,fine.b-0.4,recess,
                1.0-ao,iron+rust,rust_host,ao);
        host = mix(host,rust_host*(0.47+1.62*light+0.25*grain.y),min(1.0,film+0.29*recess));
    }
    if (accessory.w>0.0) {
        float radius = length(site-accessory.xyz)/accessory.w;
        ao *= 0.27+0.73*smoothstep(0.33,1.53,radius+0.21*(vein.r-0.5));
    }
    ALBEDO = host*ao*0.83;
    ROUGHNESS = 0.93-0.131*lamina-0.066*quartz;
    SPECULAR = (0.064+0.098*quartz+0.061*lamina)*ao;
}
