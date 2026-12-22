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
    vec3 w = axis*axis;
    w = max(w*w,vec3(0.0002));
    w /= dot(w,vec3(1.));
    vec3 p = site*vec3(0.56,0.68,0.59)+phase;
    vec3 scan = texture(stone,p.yz).rgb*w.x + texture(stone,p.xz).rgb*w.y + texture(stone,p.xy).rgb*w.z;
    vec2 uv = vec2(p.x-0.58*p.z,0.78*p.z+p.y-0.18*p.x);
    vec3 bump = texture(relief,uv*1.41).xyz*2.0-1.0;
    vec4 patch = texture(etch,uv*0.68);
    vec4 speck = texture(etch,uv*3.1+vec2(p.z,p.x));
    float l = dot(scan,vec3(0.29,0.56,0.15));
    float pit = smoothstep(0.42,0.93,patch.a+0.46*speck.a+0.25*speck.b);
    vec3 delta = to_view*vec3(bump.x+0.4*speck.r-0.2,bump.y,0.64*bump.y-0.47*bump.x);
    NORMAL = normalize(NORMAL+(delta-NORMAL*dot(delta,NORMAL))*0.77);
    float joint = dot(site,vec3(seam.y,1.,seam.z))+0.084*(patch.b-0.5)+0.029*bump.x;
    float strata_k = 0.53+0.27*sin(32.*joint+phase)+0.2*sin(73.*joint+0.6*phase);
    float breaks = 1.-smoothstep(0.0,0.10,abs(sin(9.7*joint+phase)));
    float fault = site.z-seam.x*site.x+0.17*site.y+0.046*sin(8.7*site.x+phase);
    float gap = abs(fault + 0.122*(patch.b-0.5)+0.074*(l-0.23)+0.026*bump.y);
    float margin = 1.-smoothstep(0.05,0.21,gap);
    float rust = smoothstep(0.36,0.87,patch.b+0.16*bump.x+0.22*margin-0.22*COLOR.r);
    float freshness = smoothstep(0.21,0.79,COLOR.r + 0.55*(patch.b-0.5) + 0.17*chipped);
    vec3 cut = vec3(0.11,0.142,0.196);
    vec3 outer = vec3(0.066,0.067,0.085);
    if (rock==1) {
        cut = vec3(0.416,0.359,0.291);
        outer = vec3(0.159,0.119,0.109);
    } else if (rock==2) {
        cut = vec3(0.115,0.221,0.189);
        outer = vec3(0.051,0.091,0.084);
    }
    vec3 wall = mix(outer,cut,freshness);
    wall *= (0.76+0.35*strata_k+0.63*(speck.b-0.43));
    wall = mix(wall,vec3(0.19,0.074,0.035),rust*0.47);
    // Folds of pale feldspar pierce the fracture and turn around the base.
    float fold = abs(joint+seam.w*0.45+0.095*sin(4.5*site.x-phase)+0.12*(l-0.25));
    float vein = 1.-smoothstep(0.003,0.031,fold+0.012*bump.y);
    float crosscut = 1.-smoothstep(0.0,0.013,abs(fault+site.x*0.37-0.31+0.086*speck.b));
    wall = mix(wall,vec3(0.49,0.515,0.497),clamp(vein*(0.23+0.28*sin(phase))+crosscut*0.42,0.,0.67));
    // Narrow copper stains spill down the seam from the actual roots.
    vec3 loc = (raw-volume_origin)*volume_scale+0.5;
    float near = texture(surrounds,loc+vec3(0.,0.074,0.)*volume_scale).r;
    float overhead = texture(surrounds,loc+vec3(0.,0.245,0.)*volume_scale).r;
    float shadow = max(contact,clamp(0.86*near+0.49*overhead,0.,1.));
    float green = smoothstep(0.49,0.96,margin*0.75+patch.b*0.56+0.61*shadow-0.28*speck.r);
    wall = mix(wall,mix(vec3(0.013,0.069,0.046),vec3(0.058,0.226,0.174),speck.b),green*0.68);
    float shade = (0.18+2.35*l)*(0.88+0.54*bump.y-0.43*bump.x+0.22*bump.z);
    shade *= (1.-0.66*breaks)*(1.-0.78*pit)*(1.-0.88*shadow);
    if (limonite) {
        vec3 bare = wall;
        stain_rock(site.y,1.-shadow,near,breaks,scan,speck.b-0.36,0.6*pit+0.35*vein,
                   1.-freshness,rust,wall,shade);
        wall = mix(bare,wall,0.63);
    }
    ALBEDO = wall*max(0.04,shade);
    SPECULAR = (0.068+0.1*vein)*(1.-shadow);
    ROUGHNESS = 0.94-0.16*vein-0.074*freshness;
}
