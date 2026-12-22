shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://shaders/astra/common/limonite_rock.gdshaderinc"
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform sampler2D rind : repeat_enable, filter_linear_mipmap;
uniform sampler3D surrounds : filter_linear, repeat_disable;
uniform vec3 volume_origin;
uniform float volume_scale;
uniform vec4 strata;
uniform float phase;
uniform int rock;
uniform vec4 dots[3];
uniform vec3 rust_at;
uniform float quartz;

varying vec3 site;
varying vec3 axis;
varying flat mat3 frame;
varying float tuft_occlusion;

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    site = VERTEX;
    axis = NORMAL;
    tuft_occlusion = 0.0;
    for (int i=0; i<3; i++) {
        if (dots[i].w==0.0) break;
        vec3 u = (site-dots[i].xyz)/dots[i].w;
        tuft_occlusion = max(tuft_occlusion,1.0-dot(u,u));
    }
}

void fragment() {
    vec3 n = normalize(axis);
    vec3 w = n*n;
    w *= w;
    w /= max(0.001,dot(w,vec3(1.0)));
    vec3 p = site*vec3(0.459,0.57,0.483)+phase;
    vec3 scan = texture(stone,p.zy).rgb*w.x+texture(stone,p.xz).rgb*w.y+texture(stone,p.xy).rgb*w.z;
    vec2 fold = vec2(p.x-0.64*p.z,p.y+0.38*p.x+0.71*p.z);
    vec4 wear = texture(rind,fold*0.52);
    vec2 a = texture(relief,p.zy*1.41).xy*2.0-1.0;
    vec2 b = texture(relief,p.xz*1.41).xy*2.0-1.0;
    vec2 c = texture(relief,p.xy*1.41).xy*2.0-1.0;
    vec3 bump = vec3(0,a.y,a.x)*w.x + vec3(b.x,0,b.y)*w.y + vec3(c.x,c.y,0)*w.z;
    vec3 grit = frame*(bump-n*dot(n,bump));
    vec3 plane = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
    plane *= sign(dot(NORMAL,plane));
    NORMAL = normalize(mix(NORMAL,plane,0.28+0.20*COLOR.g)+grit*(0.62+0.46*COLOR.r));
    float l = dot(scan,vec3(0.31,0.53,0.16));
    float stone_grain = texture(stone,vec2(p.x+0.78*p.z,p.y-0.37*p.x+0.53*p.z)*1.8).g;
    float facet = dot(n,normalize(vec3(-0.88,0.19,0.51)));
    float bed = dot(strata,vec4(site,1.0));
    float layer = bed+0.094*(wear.g-0.5)+0.039*(l-0.21)+0.016*grit.y;
    float seam = abs(layer)+0.006*wear.b;
    float crack = 1.0-smoothstep(0.003,0.021,seam);
    float band = smoothstep(0.03,0.059,seam)*(1.0-smoothstep(0.062,0.132,seam));
    float joint = abs(layer+0.18*site.x-0.48*site.z+0.14*wear.r+0.05*wear.a);
    float vein = (1.0-smoothstep(0.001,0.006+0.016*quartz,joint))*quartz;
    vein *= smoothstep(0.05,0.47,wear.g+0.81*wear.b-0.41);
    float plates = 0.5+0.5*sin(71.0*layer+phase+2.6*wear.g);
    float fresh = smoothstep(0.32,0.84,0.62*wear.r+0.71*COLOR.a+0.49*l-0.43*COLOR.r);
    float tone = clamp(0.12+0.66*COLOR.a+0.36*wear.b+0.15*plates-0.19*band,0.0,1.0);
    vec3 chalk = vec3(0.49,0.44,0.37);
    vec3 core = mix(vec3(0.104,0.079,0.055),chalk,tone);
    vec3 crust = vec3(0.155,0.090,0.054);
    if (rock==1) {
        core = mix(vec3(0.032,0.033,0.051),vec3(0.156,0.182,0.212),tone);
        crust = vec3(0.068,0.064,0.075);
        chalk *= 0.56;
    } else if (rock==2) {
        core = mix(vec3(0.13,0.088,0.096),vec3(0.43,0.37,0.36),tone);
        crust = vec3(0.11,0.070,0.069);
    }
    vec3 base = mix(crust,core,0.22+0.78*fresh);
    float seams = smoothstep(0.72,0.95,plates)*wear.b;
    base = mix(base,chalk,clamp(vein*0.77+0.18*band*wear.g+0.16*seams,0.0,1.0));
    if (rock==1) base *= 0.81+0.35*plates;
    base *= (0.19+2.42*l)*(0.58+0.66*wear.b)*(0.67+0.33*COLOR.b);
    base *= (0.61+1.31*stone_grain)*(0.91+0.20*facet);
    base *= clamp(0.89+0.60*grit.y-0.41*grit.x,0.27,1.42)*(1.0-0.27*wear.a-0.53*crack);
    vec3 probe = (site-volume_origin)*volume_scale+0.5;
    float near = texture(surrounds,probe+n*0.067*volume_scale).r;
    float sky = texture(surrounds,probe+(n*0.085+vec3(0,0.117,0))*volume_scale).r;
    float cover = clamp(near*0.82+0.57*sky,0.0,1.0);
    // A little copper carbonate remains in crevices beside the ore.
    float tint = smoothstep(0.026,0.36,near+sky*0.38)*(0.08+0.21*wear.g+0.31*wear.a);
    base = mix(base,vec3(0.017,0.092,0.048)*(0.32+l*2.7),tint);
    float shadow = (1.0-0.81*cover)*(1.0-0.81*tuft_occlusion);
    if (limonite) {
        vec3 bare = base;
        float old = shadow;
        vec3 delta = (site-rust_at)*vec3(0.72,0.72,1.0);
        float pool = 1.0-smoothstep(0.065,0.29,length(delta)+0.14*(wear.r-0.5));
        stain_rock(bed,1.0-cover,sky,crack,scan,wear.b-0.40,1.0-COLOR.b,COLOR.r,wear.g+1.57*pool,base,shadow);
        float runoff = smoothstep(0.36,0.74,0.36*wear.g+0.45*COLOR.a+0.27*wear.b+0.32*crack+0.17*cover-0.09*fresh);
        runoff = max(runoff,pool);
        base = mix(bare,base*(0.39+1.05*l+0.40*grit.y),runoff);
        shadow = mix(old,shadow,runoff);
    }
    ALBEDO = base*shadow;
    ROUGHNESS = 0.92-0.12*fresh;
    SPECULAR = 0.088*shadow;
}
