shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform float tone;
varying vec3 local;

void vertex() {
    local = CUSTOM0.xyz;
}

vec3 silk(vec3 p, vec3 n, vec3 eye, vec4 attr, out float polish) {
    vec3 dark = vec3(0.001,0.014,0.009);
    vec3 green = mix(vec3(0.002,0.123,0.038),vec3(0.003,0.081,0.048),tone);
    vec3 mint = vec3(0.094,0.37,0.155);
    float sheen = pow(1.0-max(0.0,dot(n,eye)),2.0);
    polish = 0.49;
    if (attr.b>0.84) {
        polish = 0.32;
        return mix(green,mint,0.53*attr.r*attr.r)*(0.26+0.69*attr.g+0.35*sheen);
    }
    vec2 uv = p.xz*vec2(0.96,1.1);
    float a = atan(uv.x,uv.y+0.0001);
    float r = length(uv);
    vec4 tuft = texture(grain,vec2(a*0.47746+attr.r,r*0.63+attr.g));
    float stria = tuft.g-0.52;
    if (attr.b<0.28) {
        vec3 soft = mix(dark,green,0.095+0.29*attr.r+tuft.b*0.71);
        float ribs = 0.7+0.3*sin(47.0*a+4.0*tuft.b+attr.g);
        return (soft*(0.65+stria+0.41*ribs)+mint*(0.024+0.29*sheen+stria*0.19))*attr.a;
    }
    uv += vec2(0.46+0.61*attr.r,0.71*attr.g-0.24);
    float drift = 0.052*sin(4.0*a+attr.g)+0.017*sin(7.0*a)+0.014*stria;
    float q = length(uv*vec2(0.74,0.97))*(1.0+drift)*34.0+attr.g*8.0;
    float ring = sin(q)+0.56*sin(0.43*q-attr.r)+0.37*sin(q*2.4);
    vec3 layer = mix(dark,green,smoothstep(-1.4,0.57,ring));
    layer = mix(layer,mint,0.62*smoothstep(0.6,1.41,ring));
    polish = 0.26;
    return layer*(0.74+tuft.b*0.38+0.42*stria);
}

void fragment() {
    float rough;
    vec3 jade = silk(local,NORMAL,VIEW,COLOR,rough);
    ALBEDO = jade*0.72;
    EMISSION = jade*0.083;
    ROUGHNESS = rough;
    SPECULAR = 0.25;
}
