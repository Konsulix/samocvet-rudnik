shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D bedrock : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D granite : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D contact_map : repeat_disable, filter_linear_mipmap;
uniform float span;
uniform float phase;
uniform int lithology;
#include "res://shaders/astra/common/limonite_rock.gdshaderinc"

varying vec3 site;
varying vec3 cut;
varying flat vec3 u;
varying flat vec3 v;

void vertex() {
    site = VERTEX;
    cut = NORMAL;
    mat3 m = mat3(MODELVIEW_MATRIX);
    u = normalize(m*vec3(0.94,0.17,0.48));
    v = normalize(m*vec3(-0.15,0.82,-0.88));
}

float mean3(vec3 a) { return dot(a,vec3(0.27,0.57,0.16)); }

void fragment() {
    vec3 n = normalize(cut);
    vec3 p = site*vec3(0.48,0.69,0.51)+vec3(phase,1.37*phase,-0.32*phase);
    vec3 w = n*n;
    w *= w;
    w /= dot(w,vec3(1));
    vec3 scan = w.x*texture(bedrock,p.zy).rgb + w.y*texture(bedrock,p.xz).rgb
            + w.z*texture(bedrock,p.xy).rgb;
    vec2 uv = vec2(dot(site,vec3(0.94,0.17,0.48)),dot(site,vec3(-0.15,0.82,-0.88)))+phase;
    vec3 granules = texture(granite,uv*0.68).rgb;
    vec3 small = texture(granite,uv*1.63+0.7*site.zy).rgb;
    vec3 bump = texture(relief,uv*0.87).xyz*2.0-1.0;
    float grit = mean3(granules);
    float dust = mean3(small);
    float fleck = mean3(scan);
    vec3 t = u*bump.x+v*bump.y;
    NORMAL = normalize(NORMAL+(t-dot(t,NORMAL)*NORMAL)*0.82);
    // A blocky fresh break interrupts the oxide along the older cleft.
    float split = smoothstep(0.085,0.32,UV.x+0.16*(grit-0.31)+0.05*bump.y);
    float crust = clamp(1.0-split*(0.43+0.74*COLOR.g),0.0,1.0);
    float chip = smoothstep(0.13,0.51,0.69*grit+0.31*dust+0.13*bump.x);
    float oxide = smoothstep(0.031,0.172,scan.r-scan.b+0.17*(grit-0.36));
    float layer = site.y+site.x*(0.45*sin(phase*3.13))-site.z*(0.21*cos(phase*4.77))
        +0.094*sin(site.x*3.1+phase)+0.032*sin(site.z*7.82+site.x*5.1)
        +0.091*(grit-0.31)+0.012*(bump.y+COLOR.b)+0.23+0.214*sin(phase);
    float ore = smoothstep(-0.49,0.67,sin(phase*5.39)+0.65*(grit-0.19));
    float band = abs(layer+0.053*(dust-0.31));
    float vein = (1.0-smoothstep(0.002,0.011+0.036*ore,band))*ore;
    float branch = abs(layer+0.058+0.043*sin(phase*1.23+site.x*8.6+site.z*1.2));
    vein += (1.0-smoothstep(0.001,0.015,branch))*0.54*ore*chip;
    float halo = 1.0-smoothstep(0.01,0.112,abs(layer+0.07));
    float fault = 1.0-smoothstep(0.003,0.022,abs(layer+0.057*grit-0.024));
    vec3 dark = vec3(0.105,0.087,0.075);
    vec3 fresh = vec3(0.56,0.525,0.46);
    vec3 weather = vec3(0.335,0.271,0.184);
    vec3 seam = vec3(0.66,0.612,0.545);
    if (lithology==1) {
        dark = vec3(0.025,0.039,0.051);
        fresh = vec3(0.15,0.255,0.272);
        weather = vec3(0.096,0.147,0.137);
        seam = vec3(0.42,0.459,0.401);
    } else if (lithology==2) {
        dark = vec3(0.047,0.040,0.047);
        fresh = vec3(0.377,0.257,0.226);
        weather = vec3(0.30,0.142,0.071);
        seam = vec3(0.59,0.428,0.293);
    }
    vec3 color = mix(dark,mix(fresh,weather,crust),0.31+0.73*chip);
    color = mix(color,vec3(0.275,0.092,0.022),0.54*oxide+0.13*halo);
    color = mix(color,seam,vein*(0.27+0.63*chip));
    color *= 1.0-0.45*fault*(0.43+0.54*split);
    color = mix(color,mix(fresh,seam,0.26*COLOR.g),UV.y*0.46);
    color *= clamp(0.15+1.69*fleck+0.41*dust,0.16,1.42);
    color *= clamp(0.42+0.41*COLOR.b+0.78*dust+0.28*bump.y-0.27*bump.x,0.22,1.5);
    float imprint = texture(contact_map,site.xz/span+0.5).r;
    float shadow = imprint*(1.0-smoothstep(0.08,0.47,UV.x))*(1.0-0.64*UV.y);
    float cavity = (0.42+0.58*COLOR.r)*(1.0-0.89*shadow);
    color *= (1.0-UV.y*0.11)*(1.0+0.21*(COLOR.b-0.5));
    if (limonite) {
        stain_rock(UV.x,1.0-imprint,shadow,fault,scan,grit,1.0-COLOR.r,crust,oxide,color,cavity);
    }
    ALBEDO = color*cavity;
    ROUGHNESS = 0.90-0.08*chip-0.057*vein-0.13*UV.y;
    SPECULAR = 0.085+0.028*chip+0.06*UV.y;
}
