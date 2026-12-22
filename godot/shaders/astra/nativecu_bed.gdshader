shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://shaders/astra/common/limonite_rock.gdshaderinc"
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform sampler2D etch : repeat_enable, filter_linear_mipmap;
uniform sampler3D surrounds : filter_linear, repeat_disable;
uniform vec3 volume_origin;
uniform float volume_scale;
uniform mat3 strata;
uniform vec4 seam;
uniform vec4 pockets[12];
uniform float phase;
uniform float chipped;
uniform int rock;

varying vec3 site;
varying vec3 raw;
varying vec3 axis;
varying float contact;
varying flat mat3 to_view;

void vertex() {
    site = strata*VERTEX;
    raw = VERTEX;
    axis = strata*NORMAL;
    mat3 m = mat3(MODELVIEW_MATRIX);
    to_view = (m/length(m[0]))*transpose(strata);
    contact = 0.0;
    for (int i=0; i<12; ++i) {
        vec4 c = pockets[i];
        if (c.w<=0.0) break;
        float d = length((VERTEX-c.xyz)*vec3(1.,1.4,1.))/c.w;
        contact = max(contact,1.0-smoothstep(0.13,1.27,d));
    }
}

void fragment() {
    vec3 w = max(axis*axis,vec3(0.0002));
    w *= sqrt(w);
    w /= dot(w,vec3(1.));
    vec3 p = site*vec3(0.56,0.68,0.59)+phase;
    vec3 scan = texture(stone,p.yz).rgb*w.x + texture(stone,p.xz).rgb*w.y + texture(stone,p.xy).rgb*w.z;
    vec2 uv = vec2(p.x-0.58*p.z,0.78*p.z+p.y-0.18*p.x);
    vec2 side = texture(relief,p.zy*1.64).xy*2.0-1.0;
    vec2 top = texture(relief,p.xz*1.64).xy*2.0-1.0;
    vec2 front = texture(relief,p.xy*1.64).xy*2.0-1.0;
    vec3 bump = w.x*vec3(0.,side.y,side.x)+w.y*vec3(top.x,0.,top.y)+w.z*vec3(front,0.);
    vec4 patch = texture(etch,uv*0.68);
    vec4 speck = texture(etch,uv*3.1+vec2(p.z,p.x));
    vec4 dust = texture(etch,vec2(p.x+p.z*0.59,p.y-0.77*p.z)*7.73);
    float l = dot(scan,vec3(0.29,0.56,0.15));
    float pit = smoothstep(0.39,0.89,patch.a+0.53*speck.a+0.36*dust.a+0.18*speck.b);
    vec3 delta = to_view*(1.17*bump+0.54*(speck.rgb-0.5)+0.41*(dust.rgb-0.5));
    NORMAL = normalize(NORMAL+(delta-NORMAL*dot(delta,NORMAL))*0.88);
    float joint = dot(site,vec3(seam.y,1.,seam.z))+0.08*(patch.b-0.5)+0.025*bump.x+0.012*(dust.b-0.5);
    float strata_k = 0.53+0.27*sin(32.*joint+phase)+0.2*sin(73.*joint+0.6*phase);
    float cutaway = sin(9.7*joint+phase);
    float breaks = 1.-smoothstep(0.003,0.103,abs(cutaway)+0.068*(speck.b-0.51));
    float lip = (1.-smoothstep(0.004,0.086,abs(cutaway-0.115)))*smoothstep(0.33,0.74,patch.r);
    float fault = site.z-seam.x*site.x+0.17*site.y+0.046*sin(8.7*site.x+phase);
    float gap = abs(fault + 0.198*(patch.b-0.5)+0.11*(l-0.23)+0.073*speck.r+0.021*bump.y-0.034);
    float margin = 1.-smoothstep(0.024,0.162,gap);
    float rust = smoothstep(0.36,0.87,patch.b+0.16*bump.x+0.22*margin-0.22*COLOR.r);
    float freshness = smoothstep(0.21,0.79,COLOR.r + 0.55*(patch.b-0.5) + 0.17*chipped);
    vec3 cut = vec3(0.128,0.172,0.212);
    vec3 outer = vec3(0.077,0.074,0.086);
    if (rock==1) {
        cut = vec3(0.407,0.362,0.301);
        outer = vec3(0.157,0.132,0.118);
    } else if (rock==2) {
        cut = vec3(0.134,0.212,0.176);
        outer = vec3(0.066,0.084,0.078);
    }
    vec3 wall = mix(outer,cut,freshness);
    wall *= (0.78+0.25*strata_k+0.61*(speck.b-0.43)+0.8*(dust.b-0.47));
    wall = mix(wall,vec3(0.19,0.074,0.035),rust*0.47);
    // Folds of pale feldspar pierce the fracture and turn around the base.
    float fold = abs(joint+seam.w*0.45+0.095*sin(4.5*site.x-phase)+0.09*(l-0.25));
    float vein = 1.-smoothstep(0.003,0.031,fold+0.012*bump.y+0.026*(speck.b-0.54));
    float crosscut = 1.-smoothstep(0.0,0.013,abs(fault+site.x*0.37-0.31+0.086*speck.b));
    float chips = smoothstep(0.662,0.81,0.46*patch.b+0.38*speck.b+0.29*dust.b+0.031*bump.x);
    float spur = smoothstep(0.33,0.62,speck.r+0.46*(patch.b-0.46));
    wall = mix(wall,vec3(0.54,0.525,0.481),clamp(vein*(0.31+0.25*sin(phase))
        +crosscut*0.51*spur+0.39*chips+0.22*lip,0.,0.83));
    // Narrow copper stains spill down the seam from the actual roots.
    vec3 loc = (raw-volume_origin)*volume_scale+0.5;
    float near = texture(surrounds,loc+vec3(0.,0.074,0.)*volume_scale).r;
    float overhead = texture(surrounds,loc+vec3(0.,0.245,0.)*volume_scale).r;
    float shadow = max(contact,clamp(0.86*near+0.49*overhead,0.,1.));
    float seep = 0.18+0.62*smoothstep(-seam.w*0.89,-0.01,site.y)+0.31*breaks;
    float green = smoothstep(0.46,0.88,margin*seep+0.31*patch.b+0.54*shadow
        +0.86*(speck.b-0.5)+0.42*(dust.g-0.57));
    wall = mix(wall,mix(vec3(0.014,0.047,0.038),vec3(0.061,0.241,0.165),speck.b),green*0.73);
    float shade = (0.29+1.93*l)*(1.02+0.73*bump.y-0.64*bump.x+0.44*bump.z);
    shade *= (1.-0.61*breaks)*(1.-0.69*pit)*(1.-0.84*shadow);
    if (limonite) {
        vec3 bare = wall;
        stain_rock(site.y,1.-shadow,near,breaks,scan,speck.b-0.36,0.6*pit+0.35*vein,
                   1.-freshness,rust,wall,shade);
        wall = mix(bare,wall,0.51+0.27*speck.r);
    }
    ALBEDO = wall*max(0.04,shade);
    SPECULAR = (0.068+0.1*vein)*(1.-shadow);
    ROUGHNESS = 0.94-0.16*vein-0.074*freshness;
}
