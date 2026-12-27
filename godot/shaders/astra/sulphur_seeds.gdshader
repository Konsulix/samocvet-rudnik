shader_type spatial;
render_mode unshaded, cull_back;
uniform float tint;
uniform sampler2D fields : repeat_enable, filter_linear_mipmap;
varying vec3 site;
varying float height;
varying vec3 in_cell;
varying flat vec4 spin;
varying flat mat3 frame;

#include "res://shaders/astra/common/optics.gdshaderinc"
#include "res://shaders/astra/common/rainbow.gdshaderinc"

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m*rotate_by(CUSTOM1,vec3(1,0,0))),
                 normalize(m*rotate_by(CUSTOM1,vec3(0,1,0))),
                 normalize(m*rotate_by(CUSTOM1,vec3(0,0,1))));
    if (UV.x<0.0) {
        float drift = TIME*(1.41+0.39*COLOR.b)+COLOR.b*13.0;
        VERTEX += vec3(0.023*sin(drift),0.032*cos(drift),0.017*sin(1.42*drift));
    }
    site = VERTEX;
    spin = CUSTOM1;
    in_cell = CUSTOM0.xyz;
    height = CUSTOM0.w;
}

void fragment() {
    vec3 n = normalize(NORMAL);
    vec3 edge = reflect(-VIEW,n);
    vec3 incoming = transpose(frame)*refract(-VIEW,n,0.56);
    vec3 planes = vec3(1.0,1.0/height,1.0/UV.y)/(1.0+COLOR.a/height);
    vec3 p = in_cell*planes;
    vec3 d = incoming*planes;
    vec4 a = p.x*vec4(1,1,-1,-1)+vec4(p.y)+p.z*vec4(1,-1,1,-1);
    vec4 b = d.x*vec4(1,1,-1,-1)+vec4(d.y)+d.z*vec4(1,-1,1,-1);
    vec4 limits = (1.0-a*sign(b))/max(abs(b),vec4(0.0001));
    float span = max(0.001,min(lo(limits.xyz),limits.w));
    vec3 mid = in_cell+0.46*span*incoming;
    vec4 speck = texture(fields,(mid.xy+mid.z*vec2(0.38,0.71))*0.103+COLOR.bg);
    float h = smoothstep(-0.77,0.81,in_cell.y/height);
    float turn = 0.54+0.46*dot(n,vec3(-0.56,0.78,0.27));
    float face = 0.19+0.69*turn+0.34*max(0.0,edge.y);
    float light = COLOR.r*(0.22+0.73*h)*(0.42+0.73*COLOR.b)*(0.64+0.75*speck.b);
    vec3 dye = exp(-vec3(0.31,0.47+tint,4.0)*span);
    vec3 resin = vec3(1.0,0.94,0.41)*dye + vec3(0.20,0.145,0.009)*speck.b;
    resin = mix(resin,vec3(0.72,0.61,0.25),COLOR.g*COLOR.g*0.42);
    vec3 lamp = bank_light(normalize(edge+0.53*studio_normal(site)));
    ALBEDO = light*(resin*face+lamp*0.055+vec3(0.86,0.73,0.36)*speck.a);
    if (irid_area>=0.9999) {
        ALBEDO += rainbow(vec2(0),in_cell.xy,clamp(dot(n,VIEW),0.0,1.0),speck.bgr,COLOR.b,0.102)*light;
    }
}
