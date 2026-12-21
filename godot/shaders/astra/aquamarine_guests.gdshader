shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D steps : repeat_enable, filter_linear_mipmap;
varying flat vec4 spin;
varying flat mat3 frame;
varying vec4 cell;
varying vec3 site;
#include "res://shaders/astra/common/optics.gdshaderinc"

void vertex() {
    spin = CUSTOM1;
    cell = CUSTOM0;
    site = VERTEX;
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m*rotate_by(spin,vec3(1,0,0))),
                 normalize(m*rotate_by(spin,vec3(0,1,0))),
                 normalize(m*rotate_by(spin,vec3(0,0,1))));
}

void fragment() {
    vec3 n = normalize(transpose(frame)*NORMAL);
    vec3 u = normalize(vec3(n.z+0.001,0,-n.x));
    vec3 v = cross(n,u);
    vec2 uv = vec2(dot(cell.xyz,u),dot(cell.xyz,v));
    vec3 field = texture(grain,site.xy*3.9-site.z*vec2(1.38,1.97)+COLOR.r).rgb;
    vec3 ripple = texture(steps,uv.yx*vec2(0.13,0.22)+COLOR.r).rgb;
    float mica = COLOR.g;
    vec2 pitch = mix(vec2((ripple.r-0.5)*0.46,0.012*(field.g-0.5)),0.089*(field.rg-0.5),mica);
    vec3 face = normalize(NORMAL+frame*(u*pitch.x+v*pitch.y));
    vec3 lamp = reflect(-VIEW,face);
    float edge = 1.0-max(0.0,dot(face,VIEW));
    vec3 bank = bank_light(lamp);
    float light = clamp(0.52+0.43*face.y-0.19*face.x+0.24*(field.r-0.5),0.17,1.0);
    float sky = smoothstep(-0.74,0.95,lamp.y-0.48*lamp.x);
    vec3 col;
    if (mica>0.5) {
        float folio = COLOR.b;
        vec3 muscovite = mix(vec3(0.72,0.42,0.169),vec3(0.91,0.87,0.66),COLOR.r);
        vec3 bronze = vec3(0.106,0.062,0.029);
        float ledge = smoothstep(0.56,0.91,cell.y/cell.w);
        float weight = 0.066+0.24*light+0.095*ledge+0.26*folio+0.16*field.g;
        col = mix(bronze,muscovite,weight*COLOR.a)*(0.49+0.51*light);
        col += mix(muscovite,vec3(0.93,0.96,1.0),0.39)*(0.13+0.28*folio)*(bank+vec3(sky*0.73));
        col += muscovite*ledge*(0.032+0.26*field.g+0.12*sky)*(1.0-folio);
        col *= 0.77+0.35*COLOR.a;
    } else {
        float stria = abs(ripple.r-0.5)*1.8;
        float foot = smoothstep(0.01,0.49,cell.y/cell.w);
        col = (vec3(0.008,0.009,0.013)+vec3(0.079,0.065,0.054)*stria*stria)*light;
        col += vec3(0.108,0.124,0.159)*(0.048+0.42*sky+0.16*stria)*(0.35+0.65*light);
        col += bank*(0.092+0.20*edge*edge)*(0.55+0.62*field.g);
        col += vec3(0.09,0.104,0.127)*edge*edge*edge;
        col *= 0.29+0.71*foot;
    }
    ALBEDO = col/(1.0+0.41*hi(col));
}
