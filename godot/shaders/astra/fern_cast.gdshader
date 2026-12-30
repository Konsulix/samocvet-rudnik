shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/astra/fern_press.gdshaderinc"

uniform sampler2D scan : filter_linear_mipmap, repeat_disable;
varying vec3 local;

void vertex() {
    local = VERTEX;
}

void fragment() {
    vec3 n = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
    n *= dot(n,VIEW)>0.0 ? 1.0 : -1.0;
    vec3 data = texture(scan,UV).rgb;
    vec3 grain = texture(film,local.xy*0.53+shift).rgb;
    float ridge = clamp(abs(data.g-0.5)*2.1,0.0,1.0);
    float shine;
    float rough;
    vec3 shell = replace_film(local.xy,grain,data.b-0.5,ridge,abs(dot(n,VIEW)),shine,rough);
    if (metal<0.3) {
        float goethite = smoothstep(0.11,0.85,grain.z+ridge*0.35+0.16*(1.0-data.r));
        shell = mix(shell,vein*0.42+oxide*0.43,goethite*0.82);
    }
    shell += (0.13+0.06*ridge)*vein;
    NORMAL = normalize(n+0.19*vec3(grain.rg-0.5,0.0));
    ALBEDO = shell*(0.62+0.38*UV2.y);
    ROUGHNESS = rough;
    METALLIC = shine;
    SPECULAR = 0.39;
}
