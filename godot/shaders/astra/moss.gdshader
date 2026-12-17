shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D moss_color : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D moss_normal : hint_normal, repeat_enable, filter_linear_mipmap;
varying vec2 patch_uv;

void vertex() {
    // Diagonal projection stays continuous between the pile and the cushions.
    vec3 warp = vec3(0.91,0.14,0.41);
    patch_uv = vec2(dot(VERTEX,warp), VERTEX.z*0.82-VERTEX.y*0.91-0.11*VERTEX.x);
    vec3 t = cross(NORMAL,warp);
    if (dot(t,t) < 0.0001) t = cross(NORMAL,vec3(0.0,1.0,0.0));
    BINORMAL = normalize(t);
    TANGENT = cross(BINORMAL,NORMAL);
}

void fragment() {
    vec2 uv = patch_uv*0.49;
    vec3 leaf = texture(moss_color,uv).rgb;
    vec3 stain = texture(moss_color,patch_uv.yx*1.29+0.23).rgb;
    vec3 detail = texture(moss_normal,uv).rgb;
    vec3 tinge = mix(vec3(0.40,0.93,1.58),vec3(0.90,1.01,0.97),COLOR.g);
    float depth = mix(0.27,1.25,COLOR.r);
    float nap = mix(1.0,0.44+1.23*COLOR.b,step(0.16,COLOR.b));
    float speckle = clamp(0.94+6.8*(stain.g-0.109)+0.87*(detail.x-0.5),0.34,1.94);
    vec3 moss = leaf*tinge*depth*speckle*nap;
    if (UV.x>0.5) moss = COLOR.rgb*COLOR.rgb*0.68;
    ALBEDO = moss;
    NORMAL_MAP = detail;
    NORMAL_MAP_DEPTH = 1.18;
    ROUGHNESS = 0.92;
    SPECULAR = 0.19;
    RIM = 0.19;
    RIM_TINT = 0.94;
}
