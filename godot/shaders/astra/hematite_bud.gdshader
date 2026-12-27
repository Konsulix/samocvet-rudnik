shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
#include "res://shaders/astra/common/sprout.gdshaderinc"
uniform sampler2D tent : repeat_enable, filter_linear_mipmap;
uniform sampler2D steps : repeat_enable, filter_linear_mipmap;
varying vec3 site;
varying float role;

void vertex() {
    site = VERTEX;
    role = CUSTOM0.w;
}

void fragment() {
    if (grow_on>0.5 && (grow_h < -999.0 || site.y>grow_h)) discard;
    vec3 n = normalize(NORMAL);
    float edge = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),3.0);
    vec3 ray = normalize(reflect(-VIEW,n)+site*0.66);
    vec2 uv = vec2(0.5+atan(ray.x,ray.z)*0.15915494,0.5-asin(ray.y)*0.31830989);
    vec3 lamp = textureLod(tent,uv,3.8).rgb;
    float heel = smoothstep(0.09,0.78,site.y/bud_extent.y);
    vec4 growth = texture(steps,UV*1.71+COLOR.rb);
    float iron = smoothstep(0.34,0.84,0.48*heel+0.19*growth.b+0.44*growth.a);
    vec3 body = mix(vec3(0.092,0.032,0.029),vec3(0.137,0.161,0.216),iron);
    vec3 flash = sprout_light(site,edge,VIEW*mat3(VIEW_MATRIX*MODEL_MATRIX));
    vec3 light = (body+0.41*edge)*lamp*lamp*6.1;
    light *= (0.32+0.59*heel+0.44*growth.b)*(role>0.5?1.18:0.91);
    EMISSION = light/(1.0+light*0.74)+0.007*body+0.65*flash;
    ROUGHNESS = 0.39;
    METALLIC = 0.93;
    ALBEDO = body*0.036;
}
