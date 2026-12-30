// A rolled flint caught under the growing lip. The pale vein and its
// weathered crust pass through the stone in local coordinates.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D mineral : filter_linear_mipmap, repeat_enable;
uniform mat3 frame;
uniform vec3 centre;
uniform vec2 offset;
varying vec3 pos;

void vertex() {
    pos = frame*(VERTEX-centre)*4.0;
}

void fragment() {
    vec4 speck = texture(mineral,pos.xy*1.52+pos.z*0.48+offset);
    vec4 grain = texture(mineral,pos.zy*0.55+pos.x*0.14+offset.yx);
    float cut = pos.y-0.39*pos.x+0.17*pos.z+0.32*(grain.r-0.45)+0.084*(speck.g-0.5);
    float vein = 1.0-smoothstep(0.023,0.054,abs(cut+0.13));
    vein += 0.73*(1.0-smoothstep(0.005,0.023,abs(cut+0.231)));
    float rust = smoothstep(0.64,0.84,grain.g+0.43*speck.b+0.22*speck.r);
    vec3 flint = mix(vec3(0.009,0.020,0.038),vec3(0.058,0.213,0.229),grain.r);
    vec3 rind = mix(flint,vec3(0.33,0.19,0.079),rust*0.78);
    vec3 stone = mix(rind,vec3(0.75,0.69,0.52),vein*0.96);
    float light = smoothstep(0.11,0.78,pos.z);
    ALBEDO = stone*(0.23+0.72*light)*(0.71+0.59*speck.a);
    NORMAL = normalize(NORMAL+(speck.gra-0.49)*0.073);
    SPECULAR = 0.42;
    ROUGHNESS = 0.26+0.22*rust+0.21*speck.b;
}
